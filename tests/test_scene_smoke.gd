extends TestCase
## Integration tests: the real main scene runs headless and the UI is wired to
## the simulation (no decorative buttons).
## Scene types stay untyped on purpose: scene scripts depend on the Game autoload.

var main: Node
var game: Node


func before_each() -> void:
	game = tree.root.get_node("Game")
	game.persistence_enabled = false
	game.set_paused(false)
	game.new_game(1337)
	main = load("res://scenes/main/main.tscn").instantiate()
	tree.root.add_child(main)


func after_each() -> void:
	game.set_paused(false)
	main.queue_free()


func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame


func test_main_scene_chop_loop() -> void:
	await _frames(5)
	var forest = main.get_node("ForestScene")
	assert_eq(forest.tree_views.size(), GameState.FOREST_SLOTS, "one view per slot")
	var slot = game.state.forest.get_slot(0)
	var hp_before: float = slot.hp
	forest.chop_slot(0)
	var waited := 0.0
	while slot.hp >= hp_before and waited < 5.0:
		await tree.create_timer(0.1).timeout
		waited += 0.1
	assert_true(slot.hp < hp_before, "impact damaged the tree (waited %.1fs)" % waited)
	assert_true(forest.tree_at(forest.tree_views[0].global_position + Vector2(0, -100)) == 0, "hit test finds tree 0")


func test_full_loop_through_ui() -> void:
	await _frames(3)
	var hud = main.get_node("Hud")
	var s: GameState = game.state
	s.ledger.add(ResourceIds.WOOD, 40)
	await _frames(1)
	assert_false(hud.action_panel.sell_button.disabled, "sell enabled with wood")
	hud.action_panel.sell_button.pressed.emit()
	assert_near(s.ledger.get_amount(ResourceIds.COINS), 40.0)
	assert_false(hud.action_panel.upgrade_button.disabled, "iron axe affordable")
	hud.action_panel.upgrade_button.pressed.emit()
	assert_eq(s.tools.tier, 1)
	var row = hud.upgrade_panel.rows[&"axe_sharpness"]
	assert_false(row.buy_button.disabled, "sharpness affordable")
	row.buy_button.pressed.emit()
	assert_eq(s.upgrades.level_of(&"axe_sharpness"), 1, "UI buys upgrade")
	assert_true(hud.toast.current_text().contains("Axtschärfe"), "success feedback")


func test_upgrade_rows_come_from_data() -> void:
	await _frames(2)
	var hud = main.get_node("Hud")
	assert_eq(hud.upgrade_panel.rows.size(), catalog().upgrades.size())
	for def in catalog().upgrades:
		assert_true(hud.upgrade_panel.rows.has(def.id), "row for %s" % def.id)


func test_failed_purchase_gives_reason() -> void:
	await _frames(2)
	var hud = main.get_node("Hud")
	var row = hud.upgrade_panel.rows[&"timber_trade"]
	assert_true(row.buy_button.disabled, "locked at level 1")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	row.buy_button.gui_input.emit(click)
	assert_true(hud.toast.current_text().contains("Level"), "explains level requirement: '%s'" % hud.toast.current_text())
	assert_eq(game.state.upgrades.level_of(&"timber_trade"), 0)


func test_pause_menu_flow() -> void:
	await _frames(2)
	var hud = main.get_node("Hud")
	hud.open_pause_menu()
	assert_true(game.paused and tree.paused, "pause menu pauses the game")
	hud.pause_menu.settings_requested.emit()
	assert_not_null(hud.settings_menu, "settings opened from pause")
	hud.settings_menu.music_slider.value = 0.25
	assert_near(game.settings.music_volume, 0.25, 0.001, "slider edits settings")
	hud.settings_menu.close()
	assert_true(hud.pause_menu.visible, "back to pause menu")
	hud.pause_menu.resume_requested.emit()
	assert_false(game.paused, "resumed")


func test_reset_via_menu_requires_confirmation() -> void:
	await _frames(2)
	var hud = main.get_node("Hud")
	game.state.ledger.add(ResourceIds.COINS, 77)
	hud.open_pause_menu()
	hud.pause_menu.reset_requested.emit()
	assert_not_null(hud.confirm_dialog, "safety question shown")
	hud.confirm_dialog.cancel_button.pressed.emit()
	assert_near(game.state.ledger.get_amount(ResourceIds.COINS), 77.0, 0.0001, "cancel keeps progress")
	hud.pause_menu.reset_requested.emit()
	hud.confirm_dialog.confirm_button.pressed.emit()
	await _frames(2)
	assert_near(game.state.ledger.get_amount(ResourceIds.COINS), 0.0, 0.0001, "confirm resets")
	assert_false(game.paused, "game resumes after reset")
	assert_eq(hud.state, game.state, "HUD rebound to new state")
	var forest = main.get_node("ForestScene")
	assert_eq(forest.state, game.state, "forest rebound to new state")


func test_audio_director_reacts_to_events() -> void:
	await _frames(2)
	var audio = main.get_node("AudioDirector")
	var s: GameState = game.state
	s.chop(0)
	var playing := 0
	for p in audio._pool:
		if p.playing:
			playing += 1
	assert_true(playing >= 1, "axe hit plays a sound")


func test_worker_panel_hires_through_ui_and_crew_appears() -> void:
	await _frames(3)
	var hud = main.get_node("Hud")
	var forest = main.get_node("ForestScene")
	var s: GameState = game.state
	assert_false(hud.worker_panel.visible, "hidden in the first minutes")
	s.progression.level = 5
	s.ledger.add(ResourceIds.COINS, 5000)
	await _frames(2)
	hud.refresh(false)
	assert_true(hud.worker_panel.visible, "appears when hiring gets close")
	assert_eq(hud.worker_panel.rows.size(), catalog().workers.size(), "rows come from data")
	var row = hud.worker_panel.rows[&"woodcutter"]
	assert_false(row.hire_button.disabled)
	row.hire_button.pressed.emit()
	assert_eq(s.workers.count_of(&"woodcutter"), 1, "UI hires a worker")
	assert_true(hud.toast.current_text().contains("Gehilfe"), "success feedback")
	hud.worker_panel.bulk.select(10)
	hud.refresh(false)
	assert_true(row.hire_button.text.begins_with("×10"), "bulk price shown: %s" % row.hire_button.text)
	row.hire_button.pressed.emit()
	assert_eq(s.workers.count_of(&"woodcutter"), 11, "x10 through the UI")
	await _frames(2)
	assert_eq(forest.crew.visible_count(WorkerDefinition.Role.CUTTER), WorkerCrew.MAX_FIGURES[WorkerDefinition.Role.CUTTER], "figures capped")
	var wood: float = s.ledger.get_amount(ResourceIds.WOOD)
	await tree.create_timer(0.5).timeout
	assert_true(s.ledger.get_amount(ResourceIds.WOOD) > wood, "workers produce in the live game loop")
	assert_true(hud.worker_panel.hint_label.text != "", "bottleneck hint shown")


func test_workshop_tabs_and_bulk_buttons() -> void:
	await _frames(3)
	var hud = main.get_node("Hud")
	var panel = hud.upgrade_panel
	assert_true(panel.rows[&"axe_sharpness"].visible and not panel.rows[&"tool_shed"].visible, "tool tab first")
	panel.tab_buttons[1].pressed.emit()
	assert_true(panel.rows[&"tool_shed"].visible and not panel.rows[&"axe_sharpness"].visible, "business tab")
	game.state.progression.level = 9
	game.state.ledger.add(ResourceIds.COINS, 1e6)
	panel.bulk.select(WorkerSystem.BUY_MAX)
	hud.refresh(false)
	panel.rows[&"night_shift"].buy_button.pressed.emit()
	assert_true(game.state.upgrades.level_of(&"night_shift") > 1, "max buys several levels")


func test_suspended_app_catches_up_as_offline_time() -> void:
	await _frames(3)
	var s: GameState = game.state
	s.progression.level = 10
	s.ledger.add(ResourceIds.COINS, 1e5)
	s.hire_worker(&"woodcutter", 3)
	var got := []
	game.offline_progress_applied.connect(func(summary): got.append(summary))
	s.last_tick_unix = Time.get_unix_time_from_system() - 600.0
	await _frames(2)
	assert_eq(got.size(), 1, "a long frame gap is treated as offline time")
	if got.size() == 1:
		assert_near(got[0].seconds, 600.0, 2.0)
		assert_true(got[0].gains.get(ResourceIds.WOOD, 0.0) > 0.0, "workers earned while suspended")
