class_name SettingsService
extends RefCounted
## Player settings: audio volumes and window mode. Persisted separately from
## the save game (resetting progress keeps the settings) in a ConfigFile.

signal changed

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"

var path: String
var master_volume := 0.8
var music_volume := 0.6
var sfx_volume := 0.8
var fullscreen := false


func _init(settings_path: String = "user://settings.cfg") -> void:
	path = settings_path


func set_master_volume(v: float) -> void:
	master_volume = _clamp01(v)
	changed.emit()


func set_music_volume(v: float) -> void:
	music_volume = _clamp01(v)
	changed.emit()


func set_sfx_volume(v: float) -> void:
	sfx_volume = _clamp01(v)
	changed.emit()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	changed.emit()


func save() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("display", "fullscreen", fullscreen)
	return cfg.save(path)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	master_volume = _clamp01(float(cfg.get_value("audio", "master", master_volume)))
	music_volume = _clamp01(float(cfg.get_value("audio", "music", music_volume)))
	sfx_volume = _clamp01(float(cfg.get_value("audio", "sfx", sfx_volume)))
	fullscreen = bool(cfg.get_value("display", "fullscreen", fullscreen))
	changed.emit()


## Pushes the values to the engine: audio buses and window mode.
func apply() -> void:
	ensure_buses()
	_apply_bus(BUS_MASTER, master_volume)
	_apply_bus(BUS_MUSIC, music_volume)
	_apply_bus(BUS_SFX, sfx_volume)
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)


func delete_file() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Creates the Music and SFX buses (routed to Master) if they do not exist yet.
static func ensure_buses() -> void:
	for bus_name in [BUS_MUSIC, BUS_SFX]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, BUS_MASTER)


## Perceptual volume curve: slider 0..1 -> decibels, 0 = muted.
static func linear_to_bus_db(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(v * v)


static func _apply_bus(bus_name: StringName, v: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_bus_db(v))
	AudioServer.set_bus_mute(idx, v <= 0.001)


static func _clamp01(v: float) -> float:
	return 0.0 if is_nan(v) else clampf(v, 0.0, 1.0)
