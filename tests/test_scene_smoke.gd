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
