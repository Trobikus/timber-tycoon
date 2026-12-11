class_name TreeSlot
extends RefCounted
## Simulation state of one tree position in a forest. Pure data + tiny helpers.

enum State { STANDING, FELLED }

var index: int = 0
var species_id: StringName = &""
var hp: float = 0.0
var max_hp: float = 1.0
var state: State = State.STANDING
## Seconds until the stump has regrown into a full tree.
var regrow_remaining: float = 0.0
var regrow_total: float = 1.0
## Seed for deterministic visual variation of this tree.
var visual_seed: int = 0


func is_standing() -> bool:
	return state == State.STANDING


## 0 = freshly felled, 1 = fully regrown.
func regrow_progress() -> float:
	if state == State.STANDING:
		return 1.0
	return clampf(1.0 - regrow_remaining / maxf(regrow_total, 0.001), 0.0, 1.0)


func to_dict() -> Dictionary:
	return {
		"species": String(species_id),
		"hp": hp,
		"state": state,
		"regrow_remaining": regrow_remaining,
		"regrow_total": regrow_total,
		"seed": visual_seed,
	}


func from_dict(data: Dictionary) -> void:
	species_id = StringName(data.get("species", String(species_id)))
	hp = float(data.get("hp", hp))
	state = int(data.get("state", State.STANDING)) as State
	regrow_remaining = maxf(0.0, float(data.get("regrow_remaining", 0.0)))
	regrow_total = maxf(0.001, float(data.get("regrow_total", 1.0)))
	visual_seed = int(data.get("seed", visual_seed))
