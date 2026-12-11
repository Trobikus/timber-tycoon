extends TestCase


func test_starts_empty() -> void:
	var l := ResourceLedger.new()
	for id in ResourceIds.ALL:
		assert_eq(l.get_amount(id), 0.0, String(id))


func test_add_and_spend() -> void:
	var l := ResourceLedger.new()
	assert_true(l.add(ResourceIds.WOOD, 10))
	assert_true(l.spend(ResourceIds.WOOD, 4))
	assert_near(l.get_amount(ResourceIds.WOOD), 6.0)
	assert_near(l.get_lifetime(ResourceIds.WOOD), 10.0, 0.0001, "lifetime ignores spending")


func test_cannot_overspend_or_add_negative() -> void:
	var l := ResourceLedger.new()
	l.add(ResourceIds.COINS, 5)
	assert_false(l.spend(ResourceIds.COINS, 6), "overspend")
	assert_false(l.add(ResourceIds.COINS, -3), "negative add")
	assert_false(l.add(ResourceIds.COINS, NAN), "nan add")
	assert_near(l.get_amount(ResourceIds.COINS), 5.0)


func test_spend_all_is_atomic() -> void:
	var l := ResourceLedger.new()
	l.add(ResourceIds.WOOD, 10)
	l.add(ResourceIds.COINS, 1)
	assert_false(l.spend_all({ResourceIds.WOOD: 5, ResourceIds.COINS: 2}))
	assert_near(l.get_amount(ResourceIds.WOOD), 10.0, 0.0001, "nothing spent")
	assert_true(l.spend_all({ResourceIds.WOOD: 5, ResourceIds.COINS: 1}))
	assert_near(l.get_amount(ResourceIds.WOOD), 5.0)


func test_changed_signal() -> void:
	var l := ResourceLedger.new()
	var log := []
	l.changed.connect(func(id, amount, delta): log.append([id, amount, delta]))
	l.add(ResourceIds.WOOD, 3)
	l.spend(ResourceIds.WOOD, 1)
	assert_eq(log.size(), 2)
	assert_eq(log[1][2], -1.0)


func test_serialization_roundtrip_and_sanitising() -> void:
	var l := ResourceLedger.new()
	l.add(ResourceIds.WOOD, 42)
	var data := JSON.parse_string(JSON.stringify(l.to_dict())) as Dictionary
	var l2 := ResourceLedger.new()
	l2.from_dict(data)
	assert_near(l2.get_amount(ResourceIds.WOOD), 42.0)
	var l3 := ResourceLedger.new()
	l3.from_dict({"amounts": {"wood": -50, "coins": "abc"}})
	assert_near(l3.get_amount(ResourceIds.WOOD), 0.0, 0.0001, "negative sanitised")
