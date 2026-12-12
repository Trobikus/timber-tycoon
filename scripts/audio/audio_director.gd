class_name AudioDirector
extends Node
## Plays all game audio. Listens to simulation signals and scene events; the
## simulation itself never knows about sound. Sounds and music are synthesised
## on start (music in a worker thread so startup is not delayed).

const POOL_SIZE := 10

@export var forest_path: NodePath

var _streams: Dictionary = {}  # StringName -> AudioStreamWAV
var _pool: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _last_played: Dictionary = {}  # StringName -> msec, simple spam guard
var _music_task := -1
var _music_stream: AudioStreamWAV
var _state: GameState


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SettingsService.ensure_buses()
	for s in SoundSynth.SOUNDS:
		_streams[s] = SoundSynth.make(s)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = SettingsService.BUS_SFX
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = SettingsService.BUS_MUSIC
	_music.volume_db = -4.0
	add_child(_music)
	_music_task = WorkerThreadPool.add_task(_compose_music, false, "Compose music")
	Game.state_ready.connect(_bind_state)
	if Game.state:
		_bind_state(Game.state)
	var forest := get_node_or_null(forest_path)
	if forest:
		forest.tree_landed.connect(func(): play(&"tree_thud"))
		forest.wood_collected.connect(func(): play(&"collect"))
	get_tree().node_added.connect(_on_node_added)
	_hook_buttons(get_tree().root)


func _compose_music() -> void:
	_music_stream = MusicComposer.compose()


func _process(_delta: float) -> void:
	# Only runs until the music has been composed, then disables itself.
	if _music_task != -1 and WorkerThreadPool.is_task_completed(_music_task):
		WorkerThreadPool.wait_for_task_completion(_music_task)
		_music_task = -1
		_music.stream = _music_stream
		_music.play()
	if _music_task == -1:
		set_process(false)


func _exit_tree() -> void:
	if _music_task != -1:
		WorkerThreadPool.wait_for_task_completion(_music_task)
		_music_task = -1


## Plays a sound with slight pitch variation; ignores repeats within `min_gap_ms`.
func play(sound: StringName, pitch_jitter: float = 0.06, min_gap_ms: int = 40) -> void:
	if not _streams.has(sound):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sound, -100000)) < min_gap_ms:
		return
	_last_played[sound] = now
	var player := _free_player()
	player.stream = _streams[sound]
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func is_music_ready() -> bool:
	return _music.stream != null


func _free_player() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing:
			return p
	return _pool[0]  # steal the oldest slot


func _bind_state(state: GameState) -> void:
	_state = state
	state.tree_chopped.connect(_on_tree_chopped)
	state.market.sold.connect(func(_g, _a, _c): play(&"sell", 0.02))
	state.purchase_succeeded.connect(func(_k, _id): play(&"upgrade", 0.0))
	state.purchase_failed.connect(func(_k, _id, _r, _d): play(&"error", 0.0, 150))
	state.progression.leveled_up.connect(func(_l): play(&"level_up", 0.0))


func _on_tree_chopped(_slot: int, _damage: float, felled: bool) -> void:
	play(&"axe_hit", 0.1, 20)
	if felled:
		play(&"tree_creak", 0.05)


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		_connect_button(node)


func _hook_buttons(root: Node) -> void:
	for child in root.get_children():
		if child is BaseButton:
			_connect_button(child)
		_hook_buttons(child)


func _connect_button(button: BaseButton) -> void:
	if button.has_meta("no_click_sound") or button.pressed.is_connected(_on_button_pressed):
		return
	button.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	play(&"click", 0.03, 30)
