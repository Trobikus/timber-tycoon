class_name ProgressionSystem
extends RefCounted
## Experience and player level. XP is stored in the ledger (lifetime-safe),
## level progress is derived here so it can never desync from the XP total.

signal leveled_up(new_level: int)

const BASE_XP := 20.0
const EXPONENT := 1.55

var level: int = 1
var xp_into_level: float = 0.0


## XP required to advance from `lvl` to `lvl + 1`.
static func xp_for_level(lvl: int) -> float:
	return roundf(BASE_XP * pow(float(maxi(lvl, 1)), EXPONENT))


## Adds XP and processes any number of level-ups. Returns levels gained.
func add_xp(amount: float) -> int:
	if amount <= 0.0 or is_nan(amount):
		return 0
	xp_into_level += amount
	var gained := 0
	while xp_into_level >= xp_for_level(level):
		xp_into_level -= xp_for_level(level)
		level += 1
		gained += 1
		leveled_up.emit(level)
	return gained


func progress_ratio() -> float:
	return clampf(xp_into_level / xp_for_level(level), 0.0, 1.0)


func to_dict() -> Dictionary:
	return {"level": level, "xp_into_level": xp_into_level}


func from_dict(data: Dictionary) -> void:
	level = maxi(1, int(data.get("level", 1)))
	xp_into_level = maxf(0.0, float(data.get("xp_into_level", 0.0)))
