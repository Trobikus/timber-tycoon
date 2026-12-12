extends Node
## Autoload "Game": composition root and the single simulation loop.
##
## Responsibilities (deliberately few):
## * create / load / reset the GameState,
## * advance it once per frame (one loop for the whole simulation),
## * pause: while paused the simulation does not advance at all,
## * apply offline progress on start, autosave periodically and on exit,
## * own the player settings.
## Gameplay rules live in the systems, rendering lives in the scenes.

signal state_ready(state: GameState)
signal offline_progress_applied(summary: Dictionary)
signal pause_changed(paused: bool)

const CATALOG_PATH := "res://resources/catalog.tres"
const AUTOSAVE_INTERVAL := 30.0
## A frame gap longer than this means the app was suspended (hidden browser tab,
## mobile app in the background): the gap is treated as offline time.
const SUSPEND_THRESHOLD := 5.0

var state: GameState
var catalog: ContentCatalog
var save_service := SaveService.new()
var settings := SettingsService.new()
## Disable persistence for tests, screenshots and tools.
var persistence_enabled := true
var paused := false

var _autosave_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	catalog = load(CATALOG_PATH) as ContentCatalog
	assert(catalog != null, "Content catalog missing: %s" % CATALOG_PATH)
	if "--no-save" in OS.get_cmdline_user_args() or "--no-save" in OS.get_cmdline_args():
		persistence_enabled = false
	if persistence_enabled:
		settings.load_settings()
	settings.apply()
	settings.changed.connect(_on_settings_changed)
	new_game()
	if persistence_enabled:
		load_game()


func new_game(world_seed: int = 1337) -> void:
	state = GameState.new(catalog, world_seed)
	state.last_tick_unix = _now()
	state_ready.emit(state)


func load_game() -> bool:
	var data := save_service.load_data()
	if data.is_empty():
		return false
	var loaded := GameState.new(catalog)
	loaded.from_dict(data)
	state = loaded
	var summary := OfflineProgress.apply(state, _now())
	state_ready.emit(state)
	if summary.seconds > 5.0:
		offline_progress_applied.emit(summary)
	return true


func save_game() -> void:
	if not persistence_enabled or state == null:
		return
	state.last_tick_unix = _now()
	var err := save_service.save(state.to_dict())
	if err != OK:
		push_warning("Saving failed: %s" % error_string(err))


## Deletes the save (incl. backup) and starts over. Settings are kept.
func reset_game() -> void:
	if persistence_enabled:
		save_service.delete_all()
	set_paused(false)
	new_game()
	save_game()


func set_paused(value: bool) -> void:
	if paused == value:
		return
	paused = value
	if is_inside_tree():
		get_tree().paused = value
	if not value and state:
		# Paused time is not offline time: resume from "now".
		state.last_tick_unix = _now()
	pause_changed.emit(value)


func quit_game() -> void:
	save_game()
	get_tree().quit()


func _process(delta: float) -> void:
	if state == null or paused:
		return
	var now := _now()
	if state.last_tick_unix > 0.0 and now - state.last_tick_unix > SUSPEND_THRESHOLD:
		var summary := OfflineProgress.apply(state, now)
		offline_progress_applied.emit(summary)
	else:
		state.simulate(delta)
	state.last_tick_unix = now
	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		save_game()


func _on_settings_changed() -> void:
	settings.apply()
	if persistence_enabled:
		settings.save()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			save_game()


func _now() -> float:
	return Time.get_unix_time_from_system()
