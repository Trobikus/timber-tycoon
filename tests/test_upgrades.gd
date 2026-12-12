extends TestCase


func _state() -> GameState:
	return GameState.new(catalog(), 42)


func test_all_upgrade_definitions_are_valid() -> void:
	var ids := {}
	var effects := {}
	for def in catalog().upgrades:
		assert_false(ids.has(def.id), "unique id %s" % def.id)
		ids[def.id] = true
		effects[def.effect] = true
		assert_true(def.base_cost > 0.0 and def.cost_growth > 1.0, "%s cost curve grows" % def.id)
		assert_true(def.max_level > 0 and def.effect_per_level > 0.0, "%s has levels and effect" % def.id)
		assert_false(def.display_name.is_empty() or def.stat_label.is_empty(), "%s has texts" % def.id)
	for e in [UpgradeDefinition.Effect.DAMAGE, UpgradeDefinition.Effect.MOVE_SPEED, UpgradeDefinition.Effect.WOOD_PRICE, UpgradeDefinition.Effect.SWING_SPEED]:
		assert_true(effects.has(e), "required category %d present" % e)


func test_cost_progression() -> void:
	var def := catalog().get_upgrade(&"axe_sharpness")
	var prev := 0.0
	for lvl in def.max_level:
		var c := def.cost_for_level(lvl)
		assert_near(c, roundf(def.base_cost * pow(def.cost_growth, lvl)), 0.001, "formula level %d" % lvl)
		assert_true(c > prev, "cost rises at level %d" % lvl)
		prev = c


func test_buy_spends_coins_and_raises_level() -> void:
	var s := _state()
	var cost := s.upgrades.next_cost(&"axe_sharpness")
	s.ledger.add(ResourceIds.COINS, cost + 3)
	assert_eq(s.buy_upgrade(&"axe_sharpness"), Purchase.Result.OK)
	assert_eq(s.upgrades.level_of(&"axe_sharpness"), 1)
	assert_near(s.ledger.get_amount(ResourceIds.COINS), 3.0)


func test_missing_coins_changes_nothing_and_reports_missing_amount() -> void:
	var s := _state()
	var failures := []
	s.purchase_failed.connect(func(kind, id, result, detail): failures.append([kind, id, result, detail]))
	s.ledger.add(ResourceIds.COINS, 5)
	assert_eq(s.buy_upgrade(&"axe_sharpness"), Purchase.Result.NOT_ENOUGH_COINS)
	assert_eq(s.upgrades.level_of(&"axe_sharpness"), 0)
	assert_near(s.ledger.get_amount(ResourceIds.COINS), 5.0, 0.0001, "coins untouched")
	assert_eq(failures.size(), 1)
	assert_near(failures[0][3].missing, s.upgrades.next_cost(&"axe_sharpness") - 5.0)
	assert_true(Purchase.message(failures[0][2], failures[0][3]).contains("fehlen"), "readable message")


func test_level_requirements() -> void:
	var s := _state()
	s.ledger.add(ResourceIds.COINS, 1e9)
	var def := catalog().get_upgrade(&"timber_trade")
	assert_true(def.required_level >= 2, "trade is gated")
	assert_eq(s.buy_upgrade(&"timber_trade"), Purchase.Result.LEVEL_TOO_LOW)
	s.progression.level = def.required_level
	assert_eq(s.buy_upgrade(&"timber_trade"), Purchase.Result.OK)
	# Requirements rise with owned levels.
	assert_true(def.required_level_for(10) > def.required_level_for(0))
	assert_true(Purchase.message(Purchase.Result.LEVEL_TOO_LOW, {"required_level": 5}).contains("5"))


func test_max_level() -> void:
	var s := _state()
	s.ledger.add(ResourceIds.COINS, 1e15)
	s.progression.level = 999
	var def := catalog().get_upgrade(&"stamina")
	for i in def.max_level:
		assert_eq(s.buy_upgrade(&"stamina"), Purchase.Result.OK)
	assert_eq(s.buy_upgrade(&"stamina"), Purchase.Result.MAX_LEVEL)
	assert_true(is_inf(s.upgrades.next_cost(&"stamina")))
	assert_eq(s.buy_upgrade(&"does_not_exist"), Purchase.Result.UNKNOWN_ITEM)


func test_multipliers_feed_game_stats() -> void:
	var s := _state()
	s.ledger.add(ResourceIds.COINS, 1e9)
	s.progression.level = 50
	var base_damage := s.damage_per_hit()
	var base_price := s.wood_price()
	var base_swing := s.swing_seconds()
	var base_speed := s.move_speed()
	for id in [&"axe_sharpness", &"timber_trade", &"swing_speed", &"stamina", &"reforestation"]:
		s.buy_upgrade(id)
		s.buy_upgrade(id)
	var sharp := catalog().get_upgrade(&"axe_sharpness")
	assert_near(s.damage_per_hit(), base_damage * sharp.multiplier_at(2), 0.0001, "damage")
	assert_true(s.wood_price() > base_price, "price")
	assert_true(s.swing_seconds() < base_swing, "faster swings")
	assert_true(s.move_speed() > base_speed, "faster walking")
	assert_true(s.regrowth_multiplier() > 1.0, "faster regrowth")
	s.ledger.add(ResourceIds.WOOD, 100)
	var coins_before := s.ledger.get_amount(ResourceIds.COINS)
	s.sell_all_wood()
	assert_near(s.ledger.get_amount(ResourceIds.COINS) - coins_before, floorf(100 * s.wood_price()), 0.001, "sale uses multiplier")


func test_damage_upgrade_reduces_hits_per_tree() -> void:
	var plain := _state()
	var upgraded := _state()
	upgraded.ledger.add(ResourceIds.COINS, 1e9)
	upgraded.progression.level = 50
	for i in 8:
		upgraded.buy_upgrade(&"axe_sharpness")
	var hits_plain := 0
	while plain.forest.get_slot(0).is_standing():
		plain.chop(0)
		hits_plain += 1
	var hits_up := 0
	while upgraded.forest.get_slot(0).is_standing():
		upgraded.chop(0)
		hits_up += 1
	assert_true(hits_up < hits_plain, "%d < %d" % [hits_up, hits_plain])


func test_regrowth_upgrade_speeds_up_forest() -> void:
	var a := _state()
	var b := _state()
	b.ledger.add(ResourceIds.COINS, 1e9)
	b.progression.level = 50
	for i in 4:
		b.buy_upgrade(&"reforestation")
	for s in [a, b]:
		while s.forest.get_slot(0).is_standing():
			s.chop(0)
	var t := a.forest.get_slot(0).regrow_total / b.regrowth_multiplier() + 0.1
	a.simulate(t)
	b.simulate(t)
	assert_false(a.forest.get_slot(0).is_standing(), "normal forest not yet regrown")
	assert_true(b.forest.get_slot(0).is_standing(), "upgraded forest regrown")


func test_upgrades_persist_and_are_sanitised() -> void:
	var s := _state()
	s.ledger.add(ResourceIds.COINS, 1e9)
	s.progression.level = 50
	s.buy_upgrade(&"axe_sharpness")
	s.buy_upgrade(&"timber_trade")
	var data: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var loaded := GameState.new(catalog(), 1)
	loaded.from_dict(data)
	assert_eq(loaded.upgrades.level_of(&"axe_sharpness"), 1)
	assert_near(loaded.wood_price(), s.wood_price(), 0.0001, "price multiplier restored")
	data.upgrades = {"axe_sharpness": 9999, "removed_upgrade": 3, "stamina": -4}
	loaded.from_dict(data)
	assert_eq(loaded.upgrades.level_of(&"axe_sharpness"), catalog().get_upgrade(&"axe_sharpness").max_level, "clamped")
	assert_eq(loaded.upgrades.level_of(&"stamina"), 0, "negative clamped")


func test_tool_purchase_feedback() -> void:
	var s := _state()
	var log := []
	s.purchase_failed.connect(func(k, id, r, d): log.append(r))
	s.purchase_succeeded.connect(func(k, id): log.append(k))
	assert_false(s.upgrade_tool())
	s.ledger.add(ResourceIds.COINS, 1e6)
	assert_true(s.upgrade_tool())
	assert_false(s.upgrade_tool(), "steel axe is level gated")
	assert_eq(log, [Purchase.Result.NOT_ENOUGH_COINS, &"tool", Purchase.Result.LEVEL_TOO_LOW])


func test_level_up_grants_coin_reward() -> void:
	var s := _state()
	var before := s.ledger.get_amount(ResourceIds.COINS)
	s.progression.add_xp(ProgressionSystem.xp_for_level(1))
	assert_near(s.ledger.get_amount(ResourceIds.COINS) - before, GameState.LEVEL_REWARD_BASE * 2)
