extends SceneTree
## Renders the prototype and saves screenshots for visual QA / the README.
## Needs a display (e.g. xvfb-run). Example:
##   xvfb-run -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 \
##     -s res://tools/capture_screenshots.gd -- --no-save --out=docs/screenshots

var out_dir := "res://docs/screenshots"


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = "res://" + arg.trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	# Watchdog: never hang CI if something goes wrong.
	create_timer(90.0).timeout.connect(func(): quit(2))
	var game: Node = root.get_node("Game")
	game.persistence_enabled = false
	root.size = Vector2i(1920, 1080)
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	var forest = main.get_node("ForestScene")
	print("main added")
	await _frames(40)
	await _shot("01_forest_start")
	# Walk to a tree and capture mid-swing.
	forest.chop_slot(2)
	await _seconds(1.7)
	await _shot("02_chopping")
	# Fell the tree and capture the fall.
	var guard := 0
	while forest.state.forest.get_slot(2).is_standing() and guard < 40:
		if forest.lumberjack.is_idle():
			forest.chop_slot(2)
		await _seconds(0.1)
		guard += 1
	await _seconds(0.75)
	await _shot("03_tree_falling")
	await _seconds(0.9)
	await _shot("04_logs_and_rewards")
	# Progress: earn, buy tools and upgrades through the real game actions.
	var st = forest.state
	st.progression.add_xp(400.0)
	st.ledger.add(&"wood", 900)
	st.sell_all_wood()
	st.upgrade_tool()
	st.upgrade_tool()
	for id in [&"axe_sharpness", &"axe_sharpness", &"timber_trade", &"swing_speed", &"reforestation", &"stamina"]:
		st.buy_upgrade(id)
	st.ledger.add(&"wood", 64)
	forest.chop_slot(4)
	await _seconds(2.0)
	await _shot("05_progress_upgrades")
	var hud = main.get_node("Hud")
	hud.open_pause_menu()
	await _seconds(0.5)
	await _shot("06_pause_menu")
	hud.open_settings()
	await _seconds(0.5)
	await _shot("07_settings")
	hud.ask_reset()
	await _seconds(0.5)
	await _shot("08_reset_confirmation")
	hud.close_menus()
	# Phase 4: a running business with workers in the scene.
	st.progression.add_xp(2500.0)
	st.ledger.add(&"coins", 60000)
	st.hire_worker(&"woodcutter", 8)
	st.hire_worker(&"forester", 3)
	st.hire_worker(&"carrier", 3)
	for id in [&"tool_shed", &"ox_cart", &"night_shift"]:
		st.buy_upgrade(id, 2)
	st.ledger.spend(&"coins", st.ledger.get_amount(&"coins") - 1480.0)
	await _seconds(3.0)
	await _shot("09_workers")
	hud.upgrade_panel.show_category(1)
	hud.worker_panel.bulk.select(10)
	await _seconds(0.5)
	await _shot("10_business_upgrades")
	st.last_tick_unix = Time.get_unix_time_from_system() - 3.0 * 3600.0
	var summary: Dictionary = OfflineProgress.apply(st, Time.get_unix_time_from_system())
	hud._show_offline_popup(summary)
	await _seconds(0.6)
	await _shot("11_welcome_back")
	quit(0)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _shot(shot_name: String) -> void:
	print("shot ", shot_name)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var path := ProjectSettings.globalize_path(out_dir.path_join(shot_name + ".png"))
	img.save_png(path)
	print("saved ", path, " ", img.get_size())
