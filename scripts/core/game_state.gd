class_name GameState
extends RefCounted
## Complete simulation state of one save game. Composes the individual systems
## and offers the player-facing actions. Contains no rendering code at all,
## so it runs headless in tests exactly as in the game.

signal tree_chopped(slot_index: int, damage: float, felled: bool)
## kind: &"tool", &"upgrade" or &"worker"; id: tool / upgrade / worker id.
signal purchase_succeeded(kind: StringName, id: StringName)
signal purchase_failed(kind: StringName, id: StringName, result: Purchase.Result, detail: Dictionary)
signal level_reward(level: int, coins: float)
## Emitted whenever a derived stat (damage, speeds, price) may have changed.
signal stats_changed

const SAVE_VERSION := 3
const FOREST_SLOTS := 5

## Base gameplay timings. The presentation uses these too, so what the player
## sees and what the balancing simulator assumes are always identical.
const BASE_SWING_SECONDS := 0.6
const BASE_MOVE_SPEED := 360.0
## Coins granted on reaching a new level: LEVEL_REWARD_BASE * new_level.
const LEVEL_REWARD_BASE := 5.0
## Share of worker production earned while the game is closed, before upgrades.
const BASE_OFFLINE_FACTOR := 0.5

var catalog: ContentCatalog
var ledger := ResourceLedger.new()
var progression := ProgressionSystem.new()
var tools: ToolSystem
var upgrades: UpgradeSystem
var workers: WorkerSystem
var forest: ForestSystem
var market := Market.new()
## Unix time (seconds) of the last simulation step; used for offline progress.
var last_tick_unix: float = 0.0
var total_play_seconds: float = 0.0
var trees_felled: int = 0
## Wood sold automatically by carriers (statistics).
var wood_hauled: float = 0.0


func _init(content: ContentCatalog, world_seed: int = 1337) -> void:
	catalog = content
	tools = ToolSystem.new(catalog)
	upgrades = UpgradeSystem.new(catalog)
	workers = WorkerSystem.new(catalog)
	forest = ForestSystem.new(catalog, FOREST_SLOTS, world_seed)
	progression.leveled_up.connect(_on_level_up)
	_apply_stats()


# --- Derived stats ------------------------------------------------------------------

func damage_per_hit() -> float:
	return tools.damage() * upgrades.multiplier(UpgradeDefinition.Effect.DAMAGE)


func swing_speed_multiplier() -> float:
	return upgrades.multiplier(UpgradeDefinition.Effect.SWING_SPEED)


func swing_seconds() -> float:
	return BASE_SWING_SECONDS / swing_speed_multiplier()


func move_speed() -> float:
	return BASE_MOVE_SPEED * upgrades.multiplier(UpgradeDefinition.Effect.MOVE_SPEED)


func regrowth_multiplier() -> float:
	return upgrades.multiplier(UpgradeDefinition.Effect.REGROWTH)


func wood_price() -> float:
	return market.prices.get(ResourceIds.WOOD, 0.0) * market.price_multiplier


## Current worker production (per second), see WorkerSystem.rates().
func worker_rates() -> Dictionary:
	return workers.rates(
		upgrades.multiplier(UpgradeDefinition.Effect.WORKER_OUTPUT),
		upgrades.multiplier(UpgradeDefinition.Effect.FORESTRY),
		upgrades.multiplier(UpgradeDefinition.Effect.HAULING))


## Share of worker production earned offline (0.5 … 1.0).
func offline_factor() -> float:
	return clampf(BASE_OFFLINE_FACTOR * upgrades.multiplier(UpgradeDefinition.Effect.OFFLINE), 0.0, 1.0)


func _apply_stats() -> void:
	market.price_multiplier = upgrades.multiplier(UpgradeDefinition.Effect.WOOD_PRICE)
	stats_changed.emit()


# --- Player actions -------------------------------------------------------------------

## One chop by the player on a forest slot. Returns true if it hit a standing tree.
func chop(slot_index: int) -> bool:
	var slot := forest.get_slot(slot_index)
	if slot == null or not slot.is_standing():
		return false
	var dmg := damage_per_hit()
	var felled_species := forest.damage_tree(slot_index, dmg)
	if felled_species:
		trees_felled += 1
		# Progression first, so listeners of ledger changes see the new level.
		progression.add_xp(felled_species.xp_yield)
		ledger.add(ResourceIds.XP, felled_species.xp_yield)
		ledger.add(ResourceIds.WOOD, felled_species.wood_yield)
	tree_chopped.emit(slot_index, dmg, felled_species != null)
	return true


func sell_all_wood() -> float:
	return market.sell(ledger, ResourceIds.WOOD)


func check_tool_upgrade() -> Purchase.Result:
	var nxt := tools.next_tool()
	if nxt == null:
		return Purchase.Result.MAX_LEVEL
	if progression.level < nxt.required_level:
		return Purchase.Result.LEVEL_TOO_LOW
	if not ledger.can_afford(ResourceIds.COINS, nxt.price):
		return Purchase.Result.NOT_ENOUGH_COINS
	return Purchase.Result.OK


func upgrade_tool() -> bool:
	var result := check_tool_upgrade()
	var nxt := tools.next_tool()
	var id: StringName = nxt.id if nxt else &""
	if result == Purchase.Result.OK and tools.upgrade(ledger, progression.level):
		_apply_stats()
		purchase_succeeded.emit(&"tool", id)
		return true
	if result == Purchase.Result.OK:
		result = Purchase.Result.NOT_ENOUGH_COINS
	purchase_failed.emit(&"tool", id, result, _failure_detail(nxt.price if nxt else 0.0, nxt.required_level if nxt else 0))
	return false


## Buys `amount` levels of an upgrade (WorkerSystem.BUY_MAX = as many as affordable).
func buy_upgrade(id: StringName, amount: int = 1) -> Purchase.Result:
	var q := upgrades.buy_many(id, amount, ledger, progression.level)
	if q.result == Purchase.Result.OK:
		_apply_stats()
		purchase_succeeded.emit(&"upgrade", id)
	else:
		var price: float = q.cost if q.result == Purchase.Result.NOT_ENOUGH_COINS else upgrades.next_cost(id)
		purchase_failed.emit(&"upgrade", id, q.result, _failure_detail(price, upgrades.required_level(id)))
	return q.result


## Hires `amount` workers of a role (WorkerSystem.BUY_MAX = as many as affordable).
func hire_worker(id: StringName, amount: int = 1) -> Purchase.Result:
	var q := workers.hire(id, amount, ledger, progression.level)
	var def := workers.get_def(id)
	if q.result == Purchase.Result.OK:
		stats_changed.emit()
		purchase_succeeded.emit(&"worker", id)
	else:
		purchase_failed.emit(&"worker", id, q.result, _failure_detail(q.cost, def.required_level if def else 0))
	return q.result


func _failure_detail(price: float, required_level: int) -> Dictionary:
	var missing := 0.0
	if is_finite(price):
		missing = maxf(0.0, price - ledger.get_amount(ResourceIds.COINS))
	return {"missing": missing, "required_level": required_level}


func _on_level_up(new_level: int) -> void:
	var coins := LEVEL_REWARD_BASE * new_level
	ledger.add(ResourceIds.COINS, coins)
	level_reward.emit(new_level, coins)


## Advances the whole simulation by `delta` seconds. The single entry point for time.
## `worker_factor` scales worker production (offline progress uses offline_factor()).
## Every part is exact for any delta, so simulate(a) + simulate(b) == simulate(a + b).
func simulate(delta: float, worker_factor: float = 1.0) -> void:
	if delta <= 0.0 or is_nan(delta):
		return
	total_play_seconds += delta
	forest.tick(delta * regrowth_multiplier(), progression.level)
	_run_workers(delta, clampf(worker_factor, 0.0, 1.0))


func _run_workers(delta: float, factor: float) -> void:
	if workers.total_count() == 0 or factor <= 0.0:
		return
	var r := worker_rates()
	var out := WorkerSystem.advance(delta, ledger.get_amount(ResourceIds.WOOD), r.wood * factor, r.sell * factor)
	if out.produced > 0.0:
		ledger.add(ResourceIds.WOOD, out.produced)
	if out.sold > 0.0:
		var sold: float = minf(out.sold, ledger.get_amount(ResourceIds.WOOD))
		ledger.spend(ResourceIds.WOOD, sold)
		ledger.add(ResourceIds.COINS, sold * wood_price())
		wood_hauled += sold


# --- Persistence ------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"ledger": ledger.to_dict(),
		"progression": progression.to_dict(),
		"tools": tools.to_dict(),
		"upgrades": upgrades.to_dict(),
		"workers": workers.to_dict(),
		"forest": forest.to_dict(),
		"stats": {"play_seconds": total_play_seconds, "trees_felled": trees_felled, "wood_hauled": wood_hauled},
		"last_tick_unix": last_tick_unix,
	}


func from_dict(data: Dictionary) -> void:
	data = SaveMigrations.migrate(data)
	ledger.from_dict(data.get("ledger", {}))
	progression.from_dict(data.get("progression", {}))
	tools.from_dict(data.get("tools", {}))
	upgrades.from_dict(data.get("upgrades", {}))
	var w = data.get("workers", {})
	workers.from_dict(w if typeof(w) == TYPE_DICTIONARY else {})
	forest.from_dict(data.get("forest", {}))
	var stats: Dictionary = data.get("stats", {})
	total_play_seconds = maxf(0.0, float(stats.get("play_seconds", 0.0)))
	trees_felled = maxi(0, int(stats.get("trees_felled", 0)))
	var hauled := float(stats.get("wood_hauled", 0.0))
	wood_hauled = hauled if is_finite(hauled) and hauled > 0.0 else 0.0
	last_tick_unix = float(data.get("last_tick_unix", 0.0))
	_apply_stats()
