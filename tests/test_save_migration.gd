extends TestCase

## A save written by v0.1 (format version 1, before upgrades existed).
const V1_SAVE := {
	"version": 1,
	"ledger": {"amounts": {"wood": 12.0, "coins": 40.0, "xp": 30.0}, "lifetime": {"wood": 50.0, "coins": 60.0, "xp": 30.0}},
	"progression": {"level": 2, "xp_into_level": 10.0},
	"tools": {"tier": 1},
	"forest": {"slots": [{"species": "oak", "hp": 3.0, "state": 0, "regrow_remaining": 0.0, "regrow_total": 1.0, "seed": 99}]},
	"stats": {"play_seconds": 321.0, "trees_felled": 17},
	"last_tick_unix": 1700000000.0,
}


func test_v1_migrates_to_current() -> void:
	var migrated := SaveMigrations.migrate(V1_SAVE)
	assert_eq(int(migrated.version), SaveMigrations.CURRENT)
	assert_eq(migrated.upgrades, {})
	assert_eq(int(V1_SAVE.version), 1, "input not mutated")


func test_v1_save_loads_with_all_data() -> void:
	var s := GameState.new(catalog(), 5)
	s.from_dict(V1_SAVE)
	assert_near(s.ledger.get_amount(ResourceIds.COINS), 40.0)
	assert_eq(s.progression.level, 2)
	assert_eq(s.tools.tier, 1)
	assert_eq(s.trees_felled, 17)
	assert_eq(s.forest.get_slot(0).species_id, &"oak")
	assert_eq(s.upgrades.level_of(&"axe_sharpness"), 0)
	assert_eq(int(s.to_dict().version), GameState.SAVE_VERSION, "re-saved as current version")


func test_missing_version_is_treated_as_v1() -> void:
	var data := V1_SAVE.duplicate(true)
	data.erase("version")
	var migrated := SaveMigrations.migrate(data)
	assert_eq(int(migrated.version), SaveMigrations.CURRENT)


func test_future_version_loads_best_effort() -> void:
	var data := V1_SAVE.duplicate(true)
	data.version = 99
	data["upgrades"] = {"axe_sharpness": 2}
	data["unknown_future_system"] = {"x": 1}
	var s := GameState.new(catalog(), 5)
	s.from_dict(data)
	assert_eq(s.upgrades.level_of(&"axe_sharpness"), 2)


func test_save_versions_are_in_sync() -> void:
	assert_eq(GameState.SAVE_VERSION, SaveMigrations.CURRENT)
