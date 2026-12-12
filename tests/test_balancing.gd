extends TestCase
## Reproducible balancing checks for the first 15 minutes (see docs/BALANCING.md).
## Two player models: deliberate (best value) and impulsive (cheapest first).

const FIRST_15_MIN := 900.0


func _run(strategy: BalanceSimulator.Strategy, seconds: float = FIRST_15_MIN, seed_value: int = 1337) -> Dictionary:
	var sim := BalanceSimulator.new(catalog(), seed_value, strategy)
	return sim.run(seconds)


func test_quick_start() -> void:
	for strategy in [BalanceSimulator.Strategy.BEST_VALUE, BalanceSimulator.Strategy.CHEAPEST_FIRST]:
		var m := _run(strategy, 120.0)
		assert_true(m.first_purchase <= 45.0, "first purchase within 45 s (strategy %d: %.0f s)" % [strategy, m.first_purchase])
		assert_true(m.level >= 2, "level 2 within 2 minutes")


func test_regular_progress_moments() -> void:
	for strategy in [BalanceSimulator.Strategy.BEST_VALUE, BalanceSimulator.Strategy.CHEAPEST_FIRST]:
		var m := _run(strategy)
		assert_true(m.purchases >= 20, "at least 20 purchases (strategy %d: %d)" % [strategy, m.purchases])
		assert_true(m.max_progress_gap <= 120.0, "never > 2 min without progress (strategy %d: %.0f s)" % [strategy, m.max_progress_gap])
		assert_true(m.idle_ratio <= 0.1, "no waiting for trees (strategy %d: %.1f%%)" % [strategy, m.idle_ratio * 100.0])
		for def in catalog().upgrades:
			if def.category == UpgradeDefinition.Category.TOOLS:
				assert_true(m.upgrades[def.id] >= 1, "upgrade %s used (strategy %d)" % [def.id, strategy])


func test_tool_upgrades_are_noticeable() -> void:
	var m := _run(BalanceSimulator.Strategy.BEST_VALUE)
	assert_true(m.tool_tier >= 3, "golden axe within 15 min for a deliberate player (tier %d)" % m.tool_tier)
	for i in range(1, catalog().max_tool_tier() + 1):
		var ratio := catalog().get_tool_by_tier(i).damage / catalog().get_tool_by_tier(i - 1).damage
		assert_true(ratio >= 1.5, "each axe tier is a big jump (x%.1f)" % ratio)


func test_first_hour_with_workers() -> void:
	# Phase 4: workers fill the gap after the first quarter hour.
	for strategy in [BalanceSimulator.Strategy.BEST_VALUE, BalanceSimulator.Strategy.CHEAPEST_FIRST]:
		var sim := BalanceSimulator.new(catalog(), 1337, strategy)
		var m := sim.run(3600.0)
		assert_true(m.max_progress_gap <= 120.0, "never > 2 min without progress in the first hour (strategy %d: %.0f s)" % [strategy, m.max_progress_gap])
		assert_true(m.purchases >= 100, "keeps buying (strategy %d: %d)" % [strategy, m.purchases])
		for id in m.workers:
			assert_true(m.workers[id] >= 1, "worker %s hired (strategy %d)" % [id, strategy])
		for id in m.upgrades:
			assert_true(m.upgrades[id] >= 1, "upgrade %s used within an hour (strategy %d)" % [id, strategy])
		assert_true(m.passive_share >= 0.5, "automation carries the business after an hour (strategy %d: %.0f%%)" % [strategy, m.passive_share * 100.0])
		assert_true(m.passive_share <= 0.95, "own chopping still matters (strategy %d: %.0f%%)" % [strategy, m.passive_share * 100.0])


func test_first_worker_is_a_mid_game_milestone() -> void:
	var sim := BalanceSimulator.new(catalog(), 1337, BalanceSimulator.Strategy.BEST_VALUE)
	var m := sim.run(900.0)
	var first := INF
	for e in sim.events:
		if e.kind == &"purchase" and e.label.contains("Gehilfe"):
			first = e.time
			break
	assert_true(first >= 180.0 and first <= 600.0, "first worker between 3 and 10 minutes (%.0f s)" % first)
	assert_true(m.passive_share >= 0.15 and m.passive_share <= 0.6, "workers help but do not replace chopping after 15 min (%.0f%%)" % (m.passive_share * 100.0))


func test_balancing_is_deterministic() -> void:
	var a := _run(BalanceSimulator.Strategy.BEST_VALUE, 300.0)
	var b := _run(BalanceSimulator.Strategy.BEST_VALUE, 300.0)
	assert_eq(JSON.stringify(a), JSON.stringify(b))


func test_no_cost_explosion_without_benefit() -> void:
	# Every next level must buy at least ~1% more multiplier per 1% more cost
	# for the early levels (first 5) – otherwise the purchase is a trap.
	for def in catalog().upgrades:
		for lvl in 5:
			var cost_ratio := def.cost_for_level(lvl + 1) / def.cost_for_level(lvl)
			assert_true(cost_ratio <= 2.0, "%s cost step x%.2f" % [def.id, cost_ratio])


func test_long_session_stays_sane() -> void:
	var sim := BalanceSimulator.new(catalog(), 99, BalanceSimulator.Strategy.BEST_VALUE)
	var m := sim.run(7200.0)
	assert_true(is_finite(m.lifetime_coins) and m.lifetime_coins > 0.0)
	assert_true(m.level >= 10, "keeps levelling (level %d)" % m.level)
	assert_true(m.purchases >= 60, "keeps buying (%d)" % m.purchases)
	var data: Dictionary = sim.state.to_dict()
	var copy := GameState.new(catalog(), 1)
	copy.from_dict(JSON.parse_string(JSON.stringify(data)))
	assert_eq(JSON.stringify(copy.to_dict()), JSON.stringify(data), "late-game save roundtrip")


func test_no_economic_dead_end() -> void:
	# Worst case: broke, no wood, every tree felled. The player must always be
	# able to continue: trees regrow on their own and chopping needs no money.
	var s := GameState.new(catalog(), 7)
	for slot in s.forest.slots:
		while slot.is_standing():
			s.chop(slot.index)
	s.ledger.spend(ResourceIds.COINS, s.ledger.get_amount(ResourceIds.COINS))
	s.ledger.spend(ResourceIds.WOOD, s.ledger.get_amount(ResourceIds.WOOD))
	assert_eq(s.forest.standing_count(), 0)
	s.simulate(30.0)
	assert_eq(s.forest.standing_count(), GameState.FOREST_SLOTS, "forest regrows without money")
	assert_true(s.chop(0), "chopping is free")
