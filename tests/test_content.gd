extends TestCase


func test_catalog_loads() -> void:
	var c := catalog()
	assert_not_null(c)
	assert_true(c.species.size() >= 3, "at least three species")
	assert_true(c.tools.size() >= 2)


func test_species_are_valid() -> void:
	var ids := {}
	for s in catalog().species:
		assert_false(ids.has(s.id), "unique id %s" % s.id)
		ids[s.id] = true
		assert_true(s.max_hp > 0 and s.wood_yield > 0 and s.regrow_seconds > 0, "positive values %s" % s.id)
		assert_false(s.display_name.is_empty())


func test_tools_progress_monotonically() -> void:
	var c := catalog()
	for i in range(1, c.max_tool_tier() + 1):
		var prev := c.get_tool_by_tier(i - 1)
		var cur := c.get_tool_by_tier(i)
		assert_not_null(cur, "tier %d exists" % i)
		assert_true(cur.damage > prev.damage, "damage rises")
		assert_true(cur.price > prev.price, "price rises")
