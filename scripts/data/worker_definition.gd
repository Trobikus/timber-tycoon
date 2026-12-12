class_name WorkerDefinition
extends Resource
## Data definition of one worker role. Workers are never simulated one by one:
## production is rate × count × multipliers (see WorkerSystem).

enum Role {
	CUTTER,    ## fells trees in the back woods: demand in wood per second
	FORESTER,  ## replants the back woods: supply in wood per second
	CARRIER,   ## hauls wood to the trader: sells wood per second
}

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var role: Role = Role.CUTTER
## Output of one worker per second (wood felled, wood regrown or wood sold).
@export var rate: float = 0.5
## FORESTER only: natural regrowth of the back woods (wood/s) that exists even
## without any forester. Woodcutters can never fell more than the woods supply.
@export var base_supply: float = 0.0

@export_group("Cost")
@export var base_cost: float = 50.0
## Each hire makes the next one more expensive: cost(n) = base · growth^n.
@export var cost_growth: float = 1.15

@export_group("Requirements")
@export var required_level: int = 1

@export_group("Presentation")
## Unit shown next to the rate, e.g. "Holz/s".
@export var rate_label: String = "Holz/s"
@export var sort_order: int = 0


func cost_for(owned: int) -> float:
	return EconomyMath.level_cost(base_cost, cost_growth, owned)


func bulk_cost(owned: int, count: int) -> float:
	return EconomyMath.bulk_cost(base_cost, cost_growth, owned, count)


func max_affordable(owned: int, budget: float) -> int:
	return EconomyMath.max_affordable(base_cost, cost_growth, owned, budget)
