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


## What buying `want` levels (or WorkerSystem.BUY_MAX) would do right now:
## { result, count, cost }. A fixed amount is capped by the max level and by the
## player level requirement of each step; BUY_MAX buys as many as coins allow.
func quote(id: StringName, want: int, coins: float, player_level: int) -> Dictionary:
	var def := get_def(id)
	if def == null:
		return {"result": Purchase.Result.UNKNOWN_ITEM, "count": 0, "cost": INF}
	var lvl := level_of(id)
	if lvl >= def.max_level:
		return {"result": Purchase.Result.MAX_LEVEL, "count": 0, "cost": INF}
	if player_level < def.required_level_for(lvl):
		return {"result": Purchase.Result.LEVEL_TOO_LOW, "count": 1, "cost": def.cost_for_level(lvl)}
	var limit := def.max_level - lvl if want == WorkerSystem.BUY_MAX else maxi(1, want)
	var count := 0
	var cost := 0.0
	while count < limit and lvl + count < def.max_level and player_level >= def.required_level_for(lvl + count):
		var step := def.cost_for_level(lvl + count)
		if want == WorkerSystem.BUY_MAX and count > 0 and coins + 0.000001 < cost + step:
			break
		cost += step
		count += 1
	var result := Purchase.Result.OK if coins + 0.000001 >= cost else Purchase.Result.NOT_ENOUGH_COINS
	return {"result": result, "count": count, "cost": cost}


## Atomic purchase of one level.
func buy(id: StringName, ledger: ResourceLedger, player_level: int) -> Purchase.Result:
	return buy_many(id, 1, ledger, player_level).result


## Atomic bulk purchase: all quoted levels are bought, or nothing changes.
func buy_many(id: StringName, want: int, ledger: ResourceLedger, player_level: int) -> Dictionary:
	var q := quote(id, want, ledger.get_amount(ResourceIds.COINS), player_level)
	if q.result != Purchase.Result.OK:
		return q
	if not ledger.spend(ResourceIds.COINS, q.cost):
		q.result = Purchase.Result.NOT_ENOUGH_COINS
		return q
	_levels[id] = level_of(id) + q.count
	upgrade_purchased.emit(get_def(id), _levels[id])
	return q


func definitions_in(category: UpgradeDefinition.Category) -> Array[UpgradeDefinition]:
	return definitions().filter(func(d): return d.category == category)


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
