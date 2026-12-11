class_name EconomyMath
extends RefCounted
## Pure, side-effect free formulas for every economic calculation.
## Keeping them here makes balancing a data problem and keeps them unit-testable.


## Cost of buying level `level` -> `level + 1` with exponential growth.
static func level_cost(base_cost: float, growth: float, level: int) -> float:
	return roundf(base_cost * pow(growth, level))


## Total cost of buying `count` consecutive levels starting at `level`.
## Uses the closed geometric-series form so bulk purchases stay O(1).
static func bulk_cost(base_cost: float, growth: float, level: int, count: int) -> float:
	if count <= 0:
		return 0.0
	if is_equal_approx(growth, 1.0):
		return roundf(base_cost * count)
	var first := base_cost * pow(growth, level)
	return roundf(first * (pow(growth, count) - 1.0) / (growth - 1.0))


## How many levels can be bought with `budget` (closed form, clamped).
static func max_affordable(base_cost: float, growth: float, level: int, budget: float) -> int:
	if budget <= 0.0 or base_cost <= 0.0:
		return 0
	var first := base_cost * pow(growth, level)
	if is_equal_approx(growth, 1.0):
		return int(floor(budget / first))
	var n := int(floor(log(budget * (growth - 1.0) / first + 1.0) / log(growth)))
	# Guard against rounding at the boundary.
	while n > 0 and bulk_cost(base_cost, growth, level, n) > budget:
		n -= 1
	return maxi(n, 0)


## Coins received for selling `amount` of a good at `unit_price` with a multiplier.
static func sale_value(amount: float, unit_price: float, multiplier: float = 1.0) -> float:
	if amount <= 0.0 or unit_price <= 0.0:
		return 0.0
	return floorf(amount * unit_price * multiplier)


## Compact human readable number: 1234 -> "1.23K", 5.6e9 -> "5.60B".
static func format_number(value: float) -> String:
	var suffixes := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
	var v := absf(value)
	if v < 1000.0:
		return ("-" if value < 0.0 else "") + str(int(floor(v)))
	var tier := 0
	while v >= 1000.0 and tier < suffixes.size() - 1:
		v /= 1000.0
		tier += 1
	var digits := 2 if v < 10.0 else (1 if v < 100.0 else 0)
	var fmt := "%.0f" if digits == 0 else ("%.1f" if digits == 1 else "%.2f")
	return ("-" if value < 0.0 else "") + (fmt % v) + suffixes[tier]
