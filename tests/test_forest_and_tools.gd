extends TestCase


func _state() -> GameState:
	return GameState.new(catalog(), 42)


func _chop_until_felled(s: GameState, idx: int) -> int:
	var hits := 0
	while s.forest.get_slot(idx).is_standing() and hits < 100:
		s.chop(idx)
		hits += 1
	return hits


func test_forest_is_seeded_deterministically() -> void:
	var a := _state()
	var b := _state()
	for i in a.forest.slots.size():
		assert_eq(a.forest.slots[i].species_id, b.forest.slots[i].species_id)
		assert_eq(a.forest.slots[i].visual_seed, b.forest.slots[i].visual_seed)


func test_felling_yields_wood_and_xp() -> void:
	var s := _state()
	var species := s.forest.species_of(s.forest.get_slot(0))
	var hits := _chop_until_felled(s, 0)
	assert_eq(hits, int(ceil(species.max_hp / 1.0)), "hits with rusty axe")
	assert_near(s.ledger.get_amount(ResourceIds.WOOD), species.wood_yield)
	assert_eq(s.trees_felled, 1)
	assert_false(s.chop(0), "felled tree cannot be chopped")


func test_regrowth_and_split_ticks_are_equivalent() -> void:
	var a := _state()
	var b := _state()
	_chop_until_felled(a, 1)
	_chop_until_felled(b, 1)
	var total := a.forest.get_slot(1).regrow_total
	a.simulate(total + 0.5)
	for i in 10:
		b.simulate((total + 0.5) / 10.0)
	assert_true(a.forest.get_slot(1).is_standing(), "regrown")
	assert_true(b.forest.get_slot(1).is_standing(), "regrown in steps")
	assert_eq(a.forest.get_slot(1).species_id, b.forest.get_slot(1).species_id, "same species")


func test_sprout_signal_fires_once() -> void:
	var s := _state()
	var count := [0]
	s.forest.tree_sprouted.connect(func(_slot): count[0] += 1)
	_chop_until_felled(s, 2)
	for i in 100:
		s.simulate(0.25)
	assert_eq(count[0], 1)


func test_tool_upgrade_requires_coins_and_increases_damage() -> void:
	var s := _state()
	assert_false(s.upgrade_tool(), "no coins yet")
	s.ledger.add(ResourceIds.COINS, 25)
	assert_true(s.upgrade_tool())
	assert_eq(s.tools.tier, 1)
	assert_near(s.tools.damage(), 2.0)
	assert_near(s.ledger.get_amount(ResourceIds.COINS), 0.0)


func test_tool_upgrade_respects_level_gate() -> void:
	var s := _state()
	s.tools.tier = 1
	s.ledger.add(ResourceIds.COINS, 10_000)
	assert_false(s.upgrade_tool(), "steel axe needs level 3")
	s.progression.level = 3
	assert_true(s.upgrade_tool())
