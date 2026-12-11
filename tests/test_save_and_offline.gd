extends TestCase

const PATH := "user://test_save.json"
var service: SaveService


func before_each() -> void:
	service = SaveService.new(PATH)
	service.delete_all()


func after_each() -> void:
	service.delete_all()


func _played_state() -> GameState:
	var s := GameState.new(catalog(), 7)
	for i in 20:
		s.chop(i % GameState.FOREST_SLOTS)
	s.ledger.add(ResourceIds.COINS, 30)
	s.upgrade_tool()
	s.simulate(3.0)
	return s


func test_roundtrip_preserves_state() -> void:
	var s := _played_state()
	assert_eq(service.save(s.to_dict()), OK)
	var loaded := GameState.new(catalog(), 999)
	loaded.from_dict(service.load_data())
	assert_eq(JSON.stringify(loaded.to_dict()), JSON.stringify(s.to_dict()), "identical after reload")


func test_corrupted_save_falls_back_to_backup() -> void:
	var s := _played_state()
	service.save(s.to_dict())
	s.ledger.add(ResourceIds.WOOD, 1)
	service.save(s.to_dict())  # previous save becomes .bak
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{\"format\":\"timber-tycoon-save\",\"hash\":\"x\",\"payload\":\"{tru")
	f.close()
	var data := service.load_data()
	assert_false(data.is_empty(), "backup used")


func test_garbage_file_yields_empty() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("not json at all")
	f.close()
	assert_true(service.load_data().is_empty())


func test_offline_is_capped_and_ignores_clock_rollback() -> void:
	assert_near(OfflineProgress.effective_seconds(1000, 500), 0.0, 0.0001, "rollback")
	assert_near(OfflineProgress.effective_seconds(0, 500), 0.0, 0.0001, "no timestamp")
	assert_near(OfflineProgress.effective_seconds(0.5, 1e9, 3600), 3600.0, 0.0001, "capped")


func test_offline_progress_is_reproducible() -> void:
	var a := _played_state()
	var b := GameState.new(catalog(), 1)
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	a.last_tick_unix = 1_000_000.0
	b.last_tick_unix = 1_000_000.0
	var ra := OfflineProgress.apply(a, 1_000_000.0 + 600.0)
	var rb := OfflineProgress.apply(b, 1_000_000.0 + 600.0)
	assert_near(ra.seconds, 600.0)
	assert_eq(JSON.stringify(a.to_dict()), JSON.stringify(b.to_dict()), "same result")
	assert_eq(a.forest.standing_count(), GameState.FOREST_SLOTS, "forest regrew offline")
