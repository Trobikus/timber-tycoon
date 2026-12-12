extends TestCase

const PATH := "user://test_settings.cfg"


func after_each() -> void:
	SettingsService.new(PATH).delete_file()


func test_defaults_and_clamping() -> void:
	var s := SettingsService.new(PATH)
	assert_true(s.master_volume > 0.0 and s.music_volume > 0.0 and s.sfx_volume > 0.0)
	s.set_master_volume(2.0)
	s.set_music_volume(-1.0)
	s.set_sfx_volume(NAN)
	assert_near(s.master_volume, 1.0)
	assert_near(s.music_volume, 0.0)
	assert_near(s.sfx_volume, 0.0)


func test_roundtrip() -> void:
	var s := SettingsService.new(PATH)
	s.set_master_volume(0.3)
	s.set_music_volume(0.15)
	s.set_sfx_volume(0.9)
	s.set_fullscreen(true)
	assert_eq(s.save(), OK)
	var t := SettingsService.new(PATH)
	t.load_settings()
	assert_near(t.master_volume, 0.3)
	assert_near(t.music_volume, 0.15)
	assert_near(t.sfx_volume, 0.9)
	assert_true(t.fullscreen)


func test_corrupt_file_keeps_defaults() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("[audio]\nmaster=\"loud\"\nmusic=7\n")
	f.close()
	var s := SettingsService.new(PATH)
	s.load_settings()
	assert_true(s.master_volume >= 0.0 and s.master_volume <= 1.0)
	assert_near(s.music_volume, 1.0, 0.0001, "out of range clamped")


func test_apply_sets_audio_buses() -> void:
	var s := SettingsService.new(PATH)
	s.set_master_volume(0.5)
	s.set_music_volume(0.0)
	s.set_sfx_volume(1.0)
	s.apply()
	var music := AudioServer.get_bus_index(SettingsService.BUS_MUSIC)
	var sfx := AudioServer.get_bus_index(SettingsService.BUS_SFX)
	assert_true(music != -1 and sfx != -1, "buses exist")
	assert_true(AudioServer.is_bus_mute(music), "music muted at 0")
	assert_near(AudioServer.get_bus_volume_db(sfx), 0.0, 0.01, "sfx full volume")
	assert_near(AudioServer.get_bus_volume_db(0), SettingsService.linear_to_bus_db(0.5), 0.01, "master")
	assert_eq(AudioServer.get_bus_send(sfx), SettingsService.BUS_MASTER)


func test_changed_signal() -> void:
	var s := SettingsService.new(PATH)
	var count := [0]
	s.changed.connect(func(): count[0] += 1)
	s.set_sfx_volume(0.2)
	s.set_fullscreen(false)
	assert_eq(count[0], 2)
