class_name UpgradeSystem
extends RefCounted
## Owns the purchased level of every upgrade and derives stat multipliers.
## Pure simulation: no nodes, fully data driven by UpgradeDefinition resources.

signal upgrade_purchased(def: UpgradeDefinition, new_level: int)

var _levels: Dictionary = {}  # StringName -> int
var _catalog: ContentCatalog


func _init(catalog: ContentCatalog) -> void:
	_catalog = catalog


func definitions() -> Array[UpgradeDefinition]:
	var list: Array[UpgradeDefinition] = _catalog.upgrades.duplicate()
	list.sort_custom(func(a, b): return a.sort_order < b.sort_order)
	return list


func get_def(id: StringName) -> UpgradeDefinition:
	return _catalog.get_upgrade(id)


func level_of(id: StringName) -> int:
	return _levels.get(id, 0)


func is_maxed(id: StringName) -> bool:
	var def := get_def(id)
	return def != null and level_of(id) >= def.max_level


## Cost of the next level, or INF when maxed/unknown.
func next_cost(id: StringName) -> float:
	var def := get_def(id)
	if def == null or is_maxed(id):
		return INF
	return def.cost_for_level(level_of(id))


func required_level(id: StringName) -> int:
	var def := get_def(id)
	return def.required_level_for(level_of(id)) if def else 0


func check(id: StringName, ledger: ResourceLedger, player_level: int) -> Purchase.Result:
	var def := get_def(id)
	if def == null:
		return Purchase.Result.UNKNOWN_ITEM
	if is_maxed(id):
		return Purchase.Result.MAX_LEVEL
	if player_level < def.required_level_for(level_of(id)):
		return Purchase.Result.LEVEL_TOO_LOW
	if not ledger.can_afford(ResourceIds.COINS, next_cost(id)):
		return Purchase.Result.NOT_ENOUGH_COINS
	return Purchase.Result.OK


## Atomic purchase: coins are spent and the level rises, or nothing changes.
func buy(id: StringName, ledger: ResourceLedger, player_level: int) -> Purchase.Result:
	var result := check(id, ledger, player_level)
	if result != Purchase.Result.OK:
		return result
	if not ledger.spend(ResourceIds.COINS, next_cost(id)):
		return Purchase.Result.NOT_ENOUGH_COINS
	_levels[id] = level_of(id) + 1
	upgrade_purchased.emit(get_def(id), _levels[id])
	return Purchase.Result.OK


## Product of all upgrades affecting `effect`.
func multiplier(effect: UpgradeDefinition.Effect) -> float:
	var m := 1.0
	for def in _catalog.upgrades:
		if def.effect == effect:
			m *= def.multiplier_at(level_of(def.id))
	return m


func to_dict() -> Dictionary:
	var out := {}
	for id in _levels:
		out[String(id)] = _levels[id]
	return out


func from_dict(data: Dictionary) -> void:
	_levels.clear()
	for key in data:
		var def := get_def(StringName(key))
		if def == null:
			continue  # removed content: ignore safely
		_levels[def.id] = clampi(int(data[key]), 0, def.max_level)
