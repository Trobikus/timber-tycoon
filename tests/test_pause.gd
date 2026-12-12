extends TestCase
## Pausing must freeze the simulation completely (not only the visuals).


func _game() -> Node:
	var game: Node = tree.root.get_node("Game")
	game.persistence_enabled = false
	game.set_paused(false)
	game.new_game(3)
	return game


func test_simulation_stops_while_paused() -> void:
	var game := _game()
	var s: GameState = game.state
	while s.forest.get_slot(0).is_standing():
		s.chop(0)
	game.set_paused(true)
	assert_true(tree.paused, "scene tree paused")
	var play_before := s.total_play_seconds
	var regrow_before := s.forest.get_slot(0).regrow_remaining
	await tree.create_timer(0.5).timeout
	assert_near(s.total_play_seconds, play_before, 0.0, "no play time while paused")
	assert_near(s.forest.get_slot(0).regrow_remaining, regrow_before, 0.0, "forest frozen")
	game.set_paused(false)
	assert_false(tree.paused)
	await tree.create_timer(0.3).timeout
	assert_true(s.total_play_seconds > play_before, "simulation resumes")
	assert_true(s.forest.get_slot(0).regrow_remaining < regrow_before, "forest grows again")


func test_pause_signal_and_idempotence() -> void:
	var game := _game()
	var log := []
	var cb := func(p): log.append(p)
	game.pause_changed.connect(cb)
	game.set_paused(true)
	game.set_paused(true)
	game.set_paused(false)
	game.pause_changed.disconnect(cb)
	assert_eq(log, [true, false])


func test_paused_time_is_not_offline_time() -> void:
	var game := _game()
	game.set_paused(true)
	game.state.last_tick_unix -= 3600.0  # pretend the pause lasted an hour
	game.set_paused(false)
	var gap: float = Time.get_unix_time_from_system() - game.state.last_tick_unix
	assert_true(gap < 2.0, "resume resets the offline clock")


func test_reset_starts_fresh_and_unpauses() -> void:
	var game := _game()
	game.state.ledger.add(ResourceIds.COINS, 500)
	game.state.progression.level = 4
	game.set_paused(true)
	game.reset_game()
	assert_false(game.paused)
	assert_false(tree.paused)
	assert_near(game.state.ledger.get_amount(ResourceIds.COINS), 0.0)
	assert_eq(game.state.progression.level, 1)
