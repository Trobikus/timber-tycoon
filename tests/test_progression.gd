extends TestCase


func test_curve_is_increasing() -> void:
	for lvl in range(1, 50):
		assert_true(ProgressionSystem.xp_for_level(lvl + 1) > ProgressionSystem.xp_for_level(lvl))


func test_multi_level_up_carries_overflow() -> void:
	var p := ProgressionSystem.new()
	var need := ProgressionSystem.xp_for_level(1) + ProgressionSystem.xp_for_level(2)
	var gained := p.add_xp(need + 3)
	assert_eq(gained, 2)
	assert_eq(p.level, 3)
	assert_near(p.xp_into_level, 3.0)


func test_ignores_invalid_xp() -> void:
	var p := ProgressionSystem.new()
	assert_eq(p.add_xp(-5), 0)
	assert_eq(p.add_xp(NAN), 0)
	assert_near(p.xp_into_level, 0.0)
