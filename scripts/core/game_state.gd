class_name GameState
extends RefCounted
## Complete simulation state of one save game. Composes the individual systems
## and offers the player-facing actions. Contains no rendering code at all,
## so it runs headless in tests exactly as in the game.

signal tree_chopped(slot_index: int, damage: float, felled: bool)
## kind: &"tool" or &"upgrade"; id: tool id / upgrade id.
signal purchase_succeeded(kind: StringName, id: StringName)
signal purchase_failed(kind: StringName, id: StringName, result: Purchase.Result, detail: Dictionary)
signal level_reward(level: int, coins: float)
## Emitted whenever a derived stat (damage, speeds, price) may have changed.
signal stats_changed

const SAVE_VERSION := 2
const FOREST_SLOTS := 5

## Base gameplay timings. The presentation uses these too, so what the player
## sees and what the balancing simulator assumes are always identical.
const BASE_SWING_SECONDS := 0.6
const BASE_MOVE_SPEED := 360.0
## Coins granted on reaching a new level: LEVEL_REWARD_BASE * new_level.
const LEVEL_REWARD_BASE := 5.0

var catalog: ContentCatalog
var ledger := ResourceLedger.new()
var progression := ProgressionSystem.new()
var tools: ToolSystem
var upgrades: UpgradeSystem
var forest: ForestSystem
var market := Market.new()
## Unix time (seconds) of the last simulation step; used for offline progress.
var last_tick_unix: float = 0.0
var total_play_seconds: float = 0.0
var trees_felled: int = 0


func _init(content: ContentCatalog, world_seed: int = 1337) -> void:
	catalog = content
	tools = ToolSystem.new(catalog)
	upgrades = UpgradeSystem.new(catalog)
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


func buy_upgrade(id: StringName) -> Purchase.Result:
	var result := upgrades.buy(id, ledger, progression.level)
	if result == Purchase.Result.OK:
		_apply_stats()
		purchase_succeeded.emit(&"upgrade", id)
	else:
		purchase_failed.emit(&"upgrade", id, result, _failure_detail(upgrades.next_cost(id), upgrades.required_level(id)))
	return result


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
func simulate(delta: float) -> void:
	if delta <= 0.0:
		return
	total_play_seconds += delta
	forest.tick(delta * regrowth_multiplier(), progression.level)


# --- Persistence ------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"ledger": ledger.to_dict(),
		"progression": progression.to_dict(),
		"tools": tools.to_dict(),
		"upgrades": upgrades.to_dict(),
		"forest": forest.to_dict(),
		"stats": {"play_seconds": total_play_seconds, "trees_felled": trees_felled},
		"last_tick_unix": last_tick_unix,
	}


func from_dict(data: Dictionary) -> void:
	data = SaveMigrations.migrate(data)
	ledger.from_dict(data.get("ledger", {}))
	progression.from_dict(data.get("progression", {}))
	tools.from_dict(data.get("tools", {}))
	upgrades.from_dict(data.get("upgrades", {}))
	forest.from_dict(data.get("forest", {}))
	var stats: Dictionary = data.get("stats", {})
	total_play_seconds = maxf(0.0, float(stats.get("play_seconds", 0.0)))
	trees_felled = maxi(0, int(stats.get("trees_felled", 0)))
	last_tick_unix = float(data.get("last_tick_unix", 0.0))
	_apply_stats()
