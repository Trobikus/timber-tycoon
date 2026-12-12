class_name GameState
extends RefCounted
## Complete simulation state of one save game. Composes the individual systems
## and offers the player-facing actions. Contains no rendering code at all,
## so it runs headless in tests exactly as in the game.

signal tree_chopped(slot_index: int, damage: float, felled: bool)

const SAVE_VERSION := 1
const FOREST_SLOTS := 5

var catalog: ContentCatalog
var ledger := ResourceLedger.new()
var progression := ProgressionSystem.new()
var tools: ToolSystem
var forest: ForestSystem
var market := Market.new()
## Unix time (seconds) of the last simulation step; used for offline progress.
var last_tick_unix: float = 0.0
var total_play_seconds: float = 0.0
var trees_felled: int = 0


func _init(content: ContentCatalog, world_seed: int = 1337) -> void:
	catalog = content
	tools = ToolSystem.new(catalog)
	forest = ForestSystem.new(catalog, FOREST_SLOTS, world_seed)


## One chop by the player on a forest slot. Returns true if it hit a standing tree.
func chop(slot_index: int) -> bool:
	var slot := forest.get_slot(slot_index)
	if slot == null or not slot.is_standing():
		return false
	var dmg := tools.damage()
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


func upgrade_tool() -> bool:
	return tools.upgrade(ledger, progression.level)


## Advances the whole simulation by `delta` seconds. The single entry point for time.
func simulate(delta: float) -> void:
	if delta <= 0.0:
		return
	total_play_seconds += delta
	forest.tick(delta, progression.level)


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"ledger": ledger.to_dict(),
		"progression": progression.to_dict(),
		"tools": tools.to_dict(),
		"forest": forest.to_dict(),
		"stats": {"play_seconds": total_play_seconds, "trees_felled": trees_felled},
		"last_tick_unix": last_tick_unix,
	}


func from_dict(data: Dictionary) -> void:
	data = SaveMigrations.migrate(data)
	ledger.from_dict(data.get("ledger", {}))
	progression.from_dict(data.get("progression", {}))
	tools.from_dict(data.get("tools", {}))
	forest.from_dict(data.get("forest", {}))
	var stats: Dictionary = data.get("stats", {})
	total_play_seconds = maxf(0.0, float(stats.get("play_seconds", 0.0)))
	trees_felled = maxi(0, int(stats.get("trees_felled", 0)))
	last_tick_unix = float(data.get("last_tick_unix", 0.0))
