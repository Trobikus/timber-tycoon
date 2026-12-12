class_name WorkerSystem
extends RefCounted
## Hired workers and their production. Pure simulation, no per-worker objects:
## every role is "rate × count × multiplier", which keeps the cost of a tick
## independent of how many workers exist and allows an exact closed form for
## any time span (offline progress needs no stepping).
##
## Model of the back woods:
##   felling capacity  = Σ cutters  × rate × WORKER_OUTPUT
##   regrowth supply   = (base_supply + Σ foresters × rate) × FORESTRY
##   wood per second   = min(felling capacity, regrowth supply)   <- natural bottleneck
##   selling capacity  = Σ carriers × rate × HAULING              (sells from the wood stock)

signal workers_hired(def: WorkerDefinition, count: int, total: int)

## Sentinel for "buy as many as possible".
const BUY_MAX := -1

var _counts: Dictionary = {}  # StringName -> int
var _catalog: ContentCatalog


func _init(catalog: ContentCatalog) -> void:
	_catalog = catalog


func definitions() -> Array[WorkerDefinition]:
	var list: Array[WorkerDefinition] = _catalog.workers.duplicate()
	list.sort_custom(func(a, b): return a.sort_order < b.sort_order)
	return list


func get_def(id: StringName) -> WorkerDefinition:
	return _catalog.get_worker(id)


func count_of(id: StringName) -> int:
	return _counts.get(id, 0)


func total_count() -> int:
	var n := 0
	for id in _counts:
		n += _counts[id]
	return n


func count_by_role(role: WorkerDefinition.Role) -> int:
	var n := 0
	for def in _catalog.workers:
		if def.role == role:
			n += count_of(def.id)
	return n


## What buying `want` workers (or BUY_MAX) would do right now:
## { result: Purchase.Result, count: int, cost: float }.
## For a fixed amount the whole amount must be affordable; BUY_MAX buys as many
## as the coins allow (at least one, otherwise NOT_ENOUGH_COINS with the price of one).
func quote(id: StringName, want: int, coins: float, player_level: int) -> Dictionary:
	var def := get_def(id)
	if def == null:
		return {"result": Purchase.Result.UNKNOWN_ITEM, "count": 0, "cost": INF}
	var owned := count_of(id)
	var count := want
	if want == BUY_MAX:
		count = maxi(1, def.max_affordable(owned, coins))
	count = maxi(1, count)
	var cost := def.bulk_cost(owned, count)
	var result := Purchase.Result.OK
	if player_level < def.required_level:
		result = Purchase.Result.LEVEL_TOO_LOW
	elif coins + 0.000001 < cost:
		result = Purchase.Result.NOT_ENOUGH_COINS
	return {"result": result, "count": count, "cost": cost}


## Atomic hire: coins are spent and the count rises, or nothing changes.
func hire(id: StringName, want: int, ledger: ResourceLedger, player_level: int) -> Dictionary:
	var q := quote(id, want, ledger.get_amount(ResourceIds.COINS), player_level)
	if q.result != Purchase.Result.OK:
		return q
	if not ledger.spend(ResourceIds.COINS, q.cost):
		q.result = Purchase.Result.NOT_ENOUGH_COINS
		return q
	_counts[id] = count_of(id) + q.count
	workers_hired.emit(get_def(id), q.count, _counts[id])
	return q


## Production rates for the given multipliers (all values per second).
func rates(worker_output: float = 1.0, forestry: float = 1.0, hauling: float = 1.0) -> Dictionary:
	var fell := 0.0
	var supply := 0.0
	var sell := 0.0
	for def in _catalog.workers:
		var n := count_of(def.id)
		match def.role:
			WorkerDefinition.Role.CUTTER:
				fell += n * def.rate
			WorkerDefinition.Role.FORESTER:
				supply += def.base_supply + n * def.rate
			WorkerDefinition.Role.CARRIER:
				sell += n * def.rate
	fell *= worker_output
	supply *= forestry
	sell *= hauling
	return {"fell": fell, "supply": supply, "wood": minf(fell, supply), "sell": sell,
		"limited_by_forest": fell > supply + 0.000001}


## Exact result of `seconds` of production with constant rates, starting with
## `stock` wood in storage: { produced, sold }. Carriers sell at most what is in
## storage, so when they are faster than production they first empty the stock
## and then sell exactly what comes in. Splitting a span gives the same result.
static func advance(seconds: float, stock: float, wood_rate: float, sell_rate: float) -> Dictionary:
	if seconds <= 0.0:
		return {"produced": 0.0, "sold": 0.0}
	stock = maxf(stock, 0.0)
	var produced := wood_rate * seconds
	var sold := 0.0
	if sell_rate > 0.0:
		if sell_rate <= wood_rate:
			sold = sell_rate * seconds
		else:
			var drain_time := stock / (sell_rate - wood_rate)
			if drain_time >= seconds:
				sold = sell_rate * seconds
			else:
				sold = sell_rate * drain_time + wood_rate * (seconds - drain_time)
	sold = minf(sold, stock + produced)
	return {"produced": produced, "sold": sold}


func to_dict() -> Dictionary:
	var out := {}
	for id in _counts:
		out[String(id)] = _counts[id]
	return out


func from_dict(data: Dictionary) -> void:
	_counts.clear()
	for key in data:
		var def := get_def(StringName(key))
		if def == null:
			continue  # removed content: ignore safely
		var v = data[key]
		if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
			continue
		_counts[def.id] = clampi(int(v), 0, 1000000)
