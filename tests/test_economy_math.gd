extends TestCase


func test_level_cost_grows() -> void:
	assert_near(EconomyMath.level_cost(10, 1.15, 0), 10.0)
	assert_true(EconomyMath.level_cost(10, 1.15, 10) > EconomyMath.level_cost(10, 1.15, 9))


func test_bulk_cost_matches_sum() -> void:
	var sum := 0.0
	for i in 10:
		sum += 10.0 * pow(1.15, 5 + i)
	assert_near(EconomyMath.bulk_cost(10, 1.15, 5, 10), roundf(sum), 1.0)
	assert_near(EconomyMath.bulk_cost(10, 1.0, 0, 7), 70.0)
	assert_near(EconomyMath.bulk_cost(10, 1.15, 0, 0), 0.0)


func test_max_affordable() -> void:
	var n := EconomyMath.max_affordable(10, 1.15, 0, 1000)
	assert_true(EconomyMath.bulk_cost(10, 1.15, 0, n) <= 1000.0, "n affordable")
	assert_true(EconomyMath.bulk_cost(10, 1.15, 0, n + 1) > 1000.0, "n+1 not affordable")
	assert_eq(EconomyMath.max_affordable(10, 1.15, 0, 5), 0)


func test_sale_value() -> void:
	assert_near(EconomyMath.sale_value(10, 1.5), 15.0)
	assert_near(EconomyMath.sale_value(3, 1.0, 1.5), 4.0, 0.0001, "floored")
	assert_near(EconomyMath.sale_value(-1, 1.0), 0.0)


func test_format_number() -> void:
	assert_eq(EconomyMath.format_number(999), "999")
	assert_eq(EconomyMath.format_number(1234), "1.23K")
	assert_eq(EconomyMath.format_number(56_700_000), "56.7M")
	assert_eq(EconomyMath.format_number(5.6e9), "5.60B")


func test_market_sell() -> void:
	var l := ResourceLedger.new()
	var m := Market.new()
	l.add(ResourceIds.WOOD, 12.7)
	var coins := m.sell(l, ResourceIds.WOOD)
	assert_near(coins, 12.0)
	assert_near(l.get_amount(ResourceIds.COINS), 12.0)
	assert_near(l.get_amount(ResourceIds.WOOD), 0.7, 0.001, "fractional rest stays")
	assert_near(m.sell(l, ResourceIds.WOOD), 0.0, 0.0001, "nothing to sell")
