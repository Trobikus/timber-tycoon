class_name Market
extends RefCounted
## Converts goods into coins. Prices are data, the math lives in EconomyMath.

signal sold(good: StringName, amount: float, coins: float)

var prices: Dictionary = {ResourceIds.WOOD: 1.0}
var price_multiplier: float = 1.0


func quote(good: StringName, amount: float) -> float:
	return EconomyMath.sale_value(amount, prices.get(good, 0.0), price_multiplier)


## Sells `amount` (or everything when amount < 0). Returns coins earned.
func sell(ledger: ResourceLedger, good: StringName, amount: float = -1.0) -> float:
	var owned := floorf(ledger.get_amount(good))
	var qty := owned if amount < 0.0 else minf(floorf(amount), owned)
	if qty <= 0.0:
		return 0.0
	var coins := quote(good, qty)
	if coins <= 0.0:
		return 0.0
	ledger.spend(good, qty)
	ledger.add(ResourceIds.COINS, coins)
	sold.emit(good, qty, coins)
	return coins
