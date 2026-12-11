class_name ResourceLedger
extends RefCounted
## Central store for all resource amounts.
##
## The ledger is the single source of truth for "how much of X does the player own".
## It never goes negative and every change is announced through [signal changed],
## so the presentation layer never polls.

signal changed(id: StringName, amount: float, delta: float)

var _amounts: Dictionary = {}  # StringName -> float
var _lifetime: Dictionary = {}  # StringName -> float, total ever earned


func _init() -> void:
	for id in ResourceIds.ALL:
		_amounts[id] = 0.0
		_lifetime[id] = 0.0


func get_amount(id: StringName) -> float:
	return _amounts.get(id, 0.0)


func get_lifetime(id: StringName) -> float:
	return _lifetime.get(id, 0.0)


## Adds a non-negative amount. Returns false (and changes nothing) for invalid input.
func add(id: StringName, amount: float) -> bool:
	if amount < 0.0 or is_nan(amount) or is_inf(amount):
		return false
	if amount == 0.0:
		return true
	_amounts[id] = get_amount(id) + amount
	_lifetime[id] = get_lifetime(id) + amount
	changed.emit(id, _amounts[id], amount)
	return true


func can_afford(id: StringName, amount: float) -> bool:
	return amount >= 0.0 and get_amount(id) + 0.000001 >= amount


## Spends an amount if affordable. Never leaves the balance negative.
func spend(id: StringName, amount: float) -> bool:
	if amount < 0.0 or is_nan(amount) or not can_afford(id, amount):
		return false
	if amount == 0.0:
		return true
	_amounts[id] = maxf(0.0, get_amount(id) - amount)
	changed.emit(id, _amounts[id], -amount)
	return true


## Checks a whole cost table atomically: { id: amount }.
func can_afford_all(costs: Dictionary) -> bool:
	for id in costs:
		if not can_afford(id, float(costs[id])):
			return false
	return true


## Spends a whole cost table or nothing at all.
func spend_all(costs: Dictionary) -> bool:
	if not can_afford_all(costs):
		return false
	for id in costs:
		spend(id, float(costs[id]))
	return true


func to_dict() -> Dictionary:
	return {"amounts": _stringify(_amounts), "lifetime": _stringify(_lifetime)}


func from_dict(data: Dictionary) -> void:
	_load_into(_amounts, data.get("amounts", {}))
	_load_into(_lifetime, data.get("lifetime", {}))
	for id in _amounts:
		changed.emit(id, _amounts[id], 0.0)


static func _stringify(source: Dictionary) -> Dictionary:
	var out := {}
	for key in source:
		out[String(key)] = source[key]
	return out


static func _load_into(target: Dictionary, source: Variant) -> void:
	if typeof(source) != TYPE_DICTIONARY:
		return
	for key in source:
		var value := float(source[key])
		if is_nan(value) or is_inf(value) or value < 0.0:
			value = 0.0
		target[StringName(key)] = value
