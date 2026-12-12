extends TestCase
## Bulk buying of upgrades and offline earnings of the workers.


func _state(level: int, coins: float) -> GameState:
	var s := GameState.new(catalog(), 11)
	s.progression.level = level
	s.ledger.add(ResourceIds.COINS, coins)
	return s


func test_upgrade_x10_costs_sum_of_levels() -> void:
	var s := _state(30, 1e9)
	var def := catalog().get_upgrade(&"axe_sharpness")
	var q := s.upgrades.quote(def.id, 10, 1e9, 30)
	var expected := 0.0
	for l in 10:
		expected += def.cost_for_level(l)
	assert_eq(q.count, 10)
	assert_near(q.cost, expected, 0.0001)
	assert_eq(s.buy_upgrade(def.id, 10), Purchase.Result.OK)
	assert_eq(s.upgrades.level_of(def.id), 10)


func test_upgrade_bulk_is_capped_by_level_requirement_and_max() -> void:
	var def := catalog().get_upgrade(&"stamina")
	var s := _state(2, 1e9)
	var allowed := 0
	while def.required_level_for(allowed) <= 2 and allowed < def.max_level:
		allowed += 1
	var q := s.upgrades.quote(def.id, 10, 1e9, 2)
	assert_eq(q.count, allowed, "stops where the player level is too low")
	s.progression.level = 99
	s.buy_upgrade(def.id, 10)
	s.buy_upgrade(def.id, 10)
	assert_eq(s.upgrades.level_of(def.id), def.max_level, "never beyond max level")
	assert_eq(s.buy_upgrade(def.id, 10), Purchase.Result.MAX_LEVEL)


func test_upgrade_buy_max_and_atomic_failure() -> void:
	var def := catalog().get_upgrade(&"timber_trade")
	var budget := def.cost_for_level(0) + def.cost_for_level(1) + def.cost_for_level(2) + 1.0
	var s := _state(30, budget)
	assert_eq(s.buy_upgrade(def.id, WorkerSystem.BUY_MAX), Purchase.Result.OK)
	assert_eq(s.upgrades.level_of(def.id), 3)
	var coins := s.ledger.get_amount(ResourceIds.COINS)
	assert_eq(s.buy_upgrade(def.id, 10), Purchase.Result.NOT_ENOUGH_COINS)
	assert_eq(s.upgrades.level_of(def.id), 3, "nothing bought")
	assert_near(s.ledger.get_amount(ResourceIds.COINS), coins)


func test_offline_factor_starts_at_half_and_caps_at_full() -> void:
	var s := _state(99, 1e9)
	assert_near(s.offline_factor(), GameState.BASE_OFFLINE_FACTOR)
	var def := catalog().get_upgrade(&"night_shift")
	s.buy_upgrade(def.id, WorkerSystem.BUY_MAX)
	assert_eq(s.upgrades.level_of(def.id), def.max_level)
	assert_near(s.offline_factor(), 1.0, 0.0001, "full production offline at max level")


func test_offline_workers_earn_factor_of_live_production() -> void:
	var live := _state(20, 1e6)
	var away := _state(20, 1e6)
	for s in [live, away]:
		s.hire_worker(&"woodcutter", 4)
		s.hire_worker(&"forester", 2)
		s.last_tick_unix = 1_000_000.0
	var wood_live := live.ledger.get_amount(ResourceIds.WOOD)
	live.simulate(3600.0)
	var summary := OfflineProgress.apply(away, 1_000_000.0 + 3600.0)
	var live_gain := live.ledger.get_amount(ResourceIds.WOOD) - wood_live
	assert_near(summary.factor, 0.5, 0.0001)
	assert_near(summary.gains.get(ResourceIds.WOOD, 0.0), live_gain * 0.5, 0.01, "offline = 50 % of live")
	assert_near(summary.seconds, 3600.0, 0.0001)


func test_offline_is_one_step_and_matches_stepping() -> void:
	var a := _state(20, 1e6)
	var b := _state(20, 1e6)
	for s in [a, b]:
		s.hire_worker(&"woodcutter", 3)
		s.hire_worker(&"carrier", 2)
		s.ledger.add(ResourceIds.WOOD, 40.0)
		for slot in s.forest.slots:
			while slot.is_standing():
				s.chop(slot.index)
		s.last_tick_unix = 500.0
	OfflineProgress.apply(a, 500.0 + 8 * 3600.0)
	var f := b.offline_factor()
	for i in 8 * 60:
		b.simulate(60.0, f)
	for id in [ResourceIds.WOOD, ResourceIds.COINS]:
		assert_near(a.ledger.get_amount(id), b.ledger.get_amount(id), 0.5, "%s: one call == 480 steps" % id)
	assert_eq(a.forest.standing_count(), GameState.FOREST_SLOTS, "forest regrew")


func test_offline_popup_text_reports_earnings() -> void:
	var text: String = load("res://scripts/ui/hud.gd").offline_summary_text({"seconds": 5400.0, "gains": {ResourceIds.WOOD: 1200.0, ResourceIds.COINS: 3456.0}, "factor": 0.7})
	assert_true(text.contains("1 Std. 30 Min."), text)
	assert_true(text.contains("+1.20K Holz") and text.contains("+3.46K Münzen"), text)
	assert_true(text.contains("70 %"), text)
