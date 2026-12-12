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
	create_timer(60.0).timeout.connect(func(): quit(2))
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
	# Progress: more wood, sell, upgrade tool.
	forest.state.ledger.add(&"wood", 180)
	forest.state.sell_all_wood()
	forest.state.ledger.add(&"wood", 64)
	forest.state.upgrade_tool()
	forest.chop_slot(4)
	await _seconds(2.0)
	await _shot("05_progress_upgraded_axe")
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
