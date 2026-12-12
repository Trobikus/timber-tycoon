class_name Purchase
extends RefCounted
## Result codes of every purchase in the game plus player-facing texts.
## Systems return a Result; the UI turns it into understandable feedback.

enum Result { OK, NOT_ENOUGH_COINS, LEVEL_TOO_LOW, MAX_LEVEL, UNKNOWN_ITEM }


static func message(result: Result, detail: Dictionary = {}) -> String:
	match result:
		Result.OK:
			return "Gekauft!"
		Result.NOT_ENOUGH_COINS:
			var missing: float = detail.get("missing", 0.0)
			if missing > 0.0:
				return "Dir fehlen noch %s Münzen." % EconomyMath.format_number(ceilf(missing))
			return "Nicht genug Münzen."
		Result.LEVEL_TOO_LOW:
			return "Erfordert Holzfäller-Level %d." % int(detail.get("required_level", 0))
		Result.MAX_LEVEL:
			return "Bereits auf maximaler Stufe."
		_:
			return "Dieser Gegenstand ist nicht verfügbar."
