extends TestCase
## Worker system: hiring, bulk costs, level requirements, production model
## (bottleneck of the back woods, carriers) and exact time splitting.


func _rich_state(level: int = 20, coins: float = 1e9) -> GameState:
	var s := GameState.new(catalog(), 3)
	s.progression.level = level
	s.ledger.add(ResourceIds.COINS, coins)
	return s


func test_catalog_has_three_roles() -> void:
	var roles := {}
	for def in catalog().workers:
		roles[def.role] = true
		assert_true(def.rate > 0.0 and def.base_cost > 0.0 and def.cost_growth > 1.0, "%s sane" % def.id)
	assert_eq(roles.size(), 3, "cutter, forester and carrier exist")


func test_hire_costs_grow_and_are_spent_atomically() -> void:
	var s := _rich_state()
	var def := catalog().get_worker(&"woodcutter")
	var coins := s.ledger.get_amount(ResourceIds.COINS)
	assert_eq(s.hire_worker(&"woodcutter"), Purchase.Result.OK)
	assert_eq(s.workers.count_of(&"woodcutter"), 1)
	assert_near(s.ledger.get_amount(ResourceIds.COINS), coins - def.cost_for(0))
	assert_true(def.cost_for(1) > def.cost_for(0), "second hire costs more")


func test_bulk_hire_uses_geometric_sum() -> void:
	var s := _rich_state()
	var def := catalog().get_worker(&"forester")
	var q := s.workers.quote(&"forester", 10, 1e9, 20)
	assert_eq(q.count, 10)
	assert_near(q.cost, def.bulk_cost(0, 10), 0.5)
	var single_sum := 0.0
	for i in 10:
		single_sum += def.cost_for(i)
	assert_near(q.cost, single_sum, 10.0 * 0.5 + 0.01, "bulk ≈ sum of single prices (rounding only)")
	assert_eq(s.hire_worker(&"forester", 10), Purchase.Result.OK)
	assert_eq(s.workers.count_of(&"forester"), 10)


func test_buy_max_buys_as_many_as_affordable() -> void:
	var def := catalog().get_worker(&"carrier")
	var s := _rich_state(20, def.bulk_cost(0, 7) + 1.0)
	assert_eq(s.hire_worker(&"carrier", WorkerSystem.BUY_MAX), Purchase.Result.OK)
	assert_eq(s.workers.count_of(&"carrier"), 7)
	assert_true(s.ledger.get_amount(ResourceIds.COINS) < def.cost_for(7), "not enough left for an eighth")


func test_missing_coins_and_level_change_nothing() -> void:
	var s := GameState.new(catalog(), 3)
	var def := catalog().get_worker(&"woodcutter")
	var failures := []
	s.purchase_failed.connect(func(kind, id, result, detail): failures.append([kind, id, result, detail]))
	s.progression.level = def.required_level - 1
	s.ledger.add(ResourceIds.COINS, 1e6)
	assert_eq(s.hire_worker(&"woodcutter"), Purchase.Result.LEVEL_TOO_LOW)
	s.progression.level = def.required_level
	s.ledger.spend(ResourceIds.COINS, s.ledger.get_amount(ResourceIds.COINS))
	s.ledger.add(ResourceIds.COINS, def.cost_for(0) - 1.0)
	assert_eq(s.hire_worker(&"woodcutter"), Purchase.Result.NOT_ENOUGH_COINS)
	assert_eq(s.hire_worker(&"woodcutter", 10), Purchase.Result.NOT_ENOUGH_COINS, "x10 needs the full price")
	assert_eq(s.workers.count_of(&"woodcutter"), 0)
	assert_near(s.ledger.get_amount(ResourceIds.COINS), def.cost_for(0) - 1.0, 0.0001, "coins untouched")
	assert_eq(failures.size(), 3)
	assert_eq(failures[0][0], &"worker")
	assert_near(failures[1][3].missing, 1.0, 0.0001, "detail says what is missing")
	assert_eq(s.hire_worker(&"nobody"), Purchase.Result.UNKNOWN_ITEM)


func test_forest_supply_limits_woodcutters() -> void:
	var s := _rich_state()
	var cutter := catalog().get_worker(&"woodcutter")
	var forester := catalog().get_worker(&"forester")
	s.hire_worker(&"woodcutter", 50)
	var r := s.worker_rates()
	assert_near(r.fell, 50 * cutter.rate)
	assert_near(r.supply, forester.base_supply, 0.0001, "no forester: natural regrowth only")
	assert_near(r.wood, forester.base_supply, 0.0001, "felling capped by regrowth")
	assert_true(r.limited_by_forest)
	s.hire_worker(&"forester", 5)
	assert_near(s.worker_rates().supply, forester.base_supply + 5 * forester.rate)


func test_worker_upgrades_multiply_output() -> void:
	var s := _rich_state()
	s.hire_worker(&"woodcutter", 2)
	s.hire_worker(&"forester", 20)
	s.hire_worker(&"carrier", 2)
	var before := s.worker_rates()
	s.buy_upgrade(&"tool_shed", 4)
	s.buy_upgrade(&"ox_cart", 2)
	var after := s.worker_rates()
	var shed := catalog().get_upgrade(&"tool_shed")
	var cart := catalog().get_upgrade(&"ox_cart")
	assert_near(after.fell, before.fell * shed.multiplier_at(4))
	assert_near(after.sell, before.sell * cart.multiplier_at(2))


func test_advance_is_exact_when_split() -> void:
	# Carriers faster than production: they first empty the stock.
	var whole := WorkerSystem.advance(100.0, 30.0, 1.0, 2.5)
	var stock := 30.0
	var sold := 0.0
	var produced := 0.0
	for i in 100:
		var part := WorkerSystem.advance(1.0, stock, 1.0, 2.5)
		stock += part.produced - part.sold
		sold += part.sold
		produced += part.produced
	assert_near(produced, whole.produced, 0.0001)
	assert_near(sold, whole.sold, 0.0001, "split == whole")
	assert_near(whole.sold, 30.0 + 100.0, 0.0001, "stock drained, then sells what comes in")
	var slow := WorkerSystem.advance(10.0, 0.0, 3.0, 1.0)
	assert_near(slow.sold, 10.0, 0.0001, "slow carriers sell at their rate")
	assert_near(WorkerSystem.advance(-5.0, 10.0, 1.0, 1.0).sold, 0.0)


func test_simulation_with_workers_is_deterministic() -> void:
	var a := _rich_state()
	var b := _rich_state()
	for s in [a, b]:
		s.hire_worker(&"woodcutter", 6)
		s.hire_worker(&"forester", 2)
		s.hire_worker(&"carrier", 1)
		s.ledger.add(ResourceIds.WOOD, 25.0)
	a.simulate(90.0)
	for i in 900:
		b.simulate(0.1)
	for id in [ResourceIds.WOOD, ResourceIds.COINS]:
		assert_near(a.ledger.get_amount(id), b.ledger.get_amount(id), 0.01, "%s identical" % id)
	assert_near(a.wood_hauled, b.wood_hauled, 0.01)
	assert_true(a.wood_hauled > 0.0, "carriers sold wood")


func test_carriers_earn_wood_price() -> void:
	var s := _rich_state()
	s.hire_worker(&"carrier", 1)
	s.buy_upgrade(&"timber_trade", 3)
	s.ledger.add(ResourceIds.WOOD, 100.0)
	var coins := s.ledger.get_amount(ResourceIds.COINS)
	var rate: float = s.worker_rates().sell
	s.simulate(10.0)
	assert_near(s.ledger.get_amount(ResourceIds.COINS) - coins, rate * 10.0 * s.wood_price(), 0.01)
	assert_near(s.ledger.get_amount(ResourceIds.WOOD), 100.0 - rate * 10.0, 0.01)


func test_workers_save_roundtrip_and_sanitize() -> void:
	var s := _rich_state()
	s.hire_worker(&"woodcutter", 3)
	s.hire_worker(&"carrier", 2)
	s.simulate(5.0)
	var data: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var copy := GameState.new(catalog(), 3)
	copy.from_dict(data)
	assert_eq(copy.workers.count_of(&"woodcutter"), 3)
	assert_eq(copy.workers.count_of(&"carrier"), 2)
	assert_near(copy.wood_hauled, s.wood_hauled, 0.0001)
	copy.workers.from_dict({"woodcutter": -4, "ghost": 9, "carrier": "lots"})
	assert_eq(copy.workers.count_of(&"woodcutter"), 0, "negative clamped")
	assert_eq(copy.workers.count_of(&"carrier"), 0, "garbage ignored")
	assert_eq(copy.workers.total_count(), 0, "unknown role ignored")
