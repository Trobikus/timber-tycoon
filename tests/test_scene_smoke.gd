extends TestCase
## Integration smoke test: the real main scene runs headless, the lumberjack
## walks to a tree, swings, and the simulation registers the hits.
## Types are untyped on purpose: scene scripts depend on the Game autoload.


func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame


func test_main_scene_chop_loop() -> void:
	var game: Node = tree.root.get_node("Game")
	game.persistence_enabled = false
	game.new_game(1337)
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	tree.root.add_child(main)
	await _frames(5)
	var forest = main.get_node("ForestScene")
	assert_eq(forest.tree_views.size(), GameState.FOREST_SLOTS, "one view per slot")
	var slot = game.state.forest.get_slot(0)
	var hp_before: float = slot.hp
	forest.chop_slot(0)
	# Walking + one swing takes < 2.5 s; run frames with a fixed timestep.
	var waited := 0.0
	while slot.hp >= hp_before and waited < 5.0:
		await tree.create_timer(0.1).timeout
		waited += 0.1
	assert_true(slot.hp < hp_before, "impact damaged the tree (waited %.1fs)" % waited)
	assert_true(forest.tree_at(forest.tree_views[0].global_position + Vector2(0, -100)) == 0, "hit test finds tree 0")
	main.queue_free()
	await _frames(2)


func test_hud_reflects_state() -> void:
	var game: Node = tree.root.get_node("Game")
	game.persistence_enabled = false
	game.new_game(7)
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	tree.root.add_child(main)
	await _frames(3)
	game.state.ledger.add(ResourceIds.WOOD, 30)
	var hud = main.get_node("Hud")
	assert_true(not hud._sell_button.disabled, "sell enabled with wood")
	hud._on_sell_pressed()
	assert_near(game.state.ledger.get_amount(ResourceIds.COINS), 30.0)
	assert_true(not hud._upgrade_button.disabled, "iron axe affordable")
	hud._on_upgrade_pressed()
	assert_eq(game.state.tools.tier, 1)
	main.queue_free()
	await _frames(2)
