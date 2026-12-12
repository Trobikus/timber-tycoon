class_name UpgradeDefinition
extends Resource
## Data definition of one upgrade track. All numbers live here; neither the
## simulation nor the UI contains upgrade-specific values.

enum Effect {
	DAMAGE,       ## multiplies damage per hit
	MOVE_SPEED,   ## multiplies the lumberjack's walking speed
	WOOD_PRICE,   ## multiplies the coins received per wood
	SWING_SPEED,  ## multiplies swing speed (shorter time between hits)
	REGROWTH,     ## multiplies how fast felled trees grow back
	WORKER_OUTPUT,  ## multiplies what woodcutters fell per second
	FORESTRY,     ## multiplies the regrowth capacity of the back woods
	HAULING,      ## multiplies what carriers sell per second
	OFFLINE,      ## multiplies the share of production earned while away
}

## Workshop tab the upgrade is listed in.
enum Category { TOOLS, BUSINESS }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var effect: Effect = Effect.DAMAGE
## Additive bonus per level: multiplier = 1 + effect_per_level * level.
## Linear on purpose: costs grow exponentially, benefits stay predictable.
@export var effect_per_level: float = 0.25
@export var max_level: int = 10

@export_group("Cost")
@export var base_cost: float = 10.0
@export var cost_growth: float = 1.5

@export_group("Requirements")
## Player level needed for the first purchase.
@export var required_level: int = 1
## Additional player levels required per owned upgrade level (0.5 = +1 every 2 levels).
@export var level_step: float = 0.5

@export_group("Presentation")
## Short label of the affected stat, e.g. "Schaden".
@export var stat_label: String = ""
@export var category: Category = Category.TOOLS
@export var sort_order: int = 0


func cost_for_level(current_level: int) -> float:
	return EconomyMath.level_cost(base_cost, cost_growth, current_level)


func multiplier_at(level: int) -> float:
	return 1.0 + effect_per_level * clampi(level, 0, max_level)


## Total cost of the next `count` levels from `current_level` (no clamping).
func bulk_cost(current_level: int, count: int) -> float:
	return EconomyMath.bulk_cost(base_cost, cost_growth, current_level, count)


## Player level required to buy the step `current_level -> current_level + 1`.
func required_level_for(current_level: int) -> int:
	return required_level + int(floor(current_level * level_step))
