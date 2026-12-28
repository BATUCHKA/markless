extends SceneTree
## Run: tests/run.sh tests/test_ring.gd
## Trial 3: the duel against Cassian (fire). Iset has the sand wall and the wind push.

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	game.index = game.CHAPTERS.find("res://scenes/trial_ring.tscn")
	game.duel_points = 0
	var trial = load("res://scenes/trial_ring.tscn").instantiate()
	trial.skip_dialogue = true
	root.add_child(trial)
	await process_frame
	var cassian = trial.boss
	var player = trial.player
	var arena = trial.arena
	TestUtil.check(cassian != null and player.powers == ["sand", "wind", "lightning"], "Cassian's duel: Iset has sand, wind and lightning")
	TestUtil.check(cassian.attack_order == ["fire_line", "burst", "fireball"] and not cassian.absorbs, "fire attacks: fire line -> burst -> fireball; Cassian does not absorb")
	TestUtil.check(get_nodes_in_group("jars").is_empty(), "no fire flasks any more")
	cassian.set_physics_process(false)
	player.set_physics_process(false)

	# A fireball blown back stuns Cassian.
	cassian.global_position = arena.cell_center(Vector2i(4, 5))
	player.global_position = arena.cell_center(Vector2i(12, 5))
	player.facing = Vector2.LEFT
	cassian._perform("fireball")
	await TestUtil.frames(self, 50)   # it flies toward her (~36 px away)
	TestUtil.check(player.use_wind_push(), "wind push works in the ring")
	await TestUtil.frames(self, 90)
	TestUtil.check(cassian.window_left > 0.0, "a fireball blown back stuns Cassian")
	TestUtil.check(player.hp == 3, "the blown-back fireball did not hurt Iset")
	cassian.window_left = 0.0

	# Wind blows out a fire line.
	player.wind_cooldown_left = 0.0
	player.global_position = arena.cell_center(Vector2i(8, 5))
	cassian._perform("fire_line")
	await process_frame
	TestUtil.check(get_nodes_in_group("hazards").filter(func(n): return n is HazardLine).size() == 1, "Cassian lays a fire line toward Iset")
	player.use_wind_push()
	await process_frame
	TestUtil.check(get_nodes_in_group("hazards").is_empty() and get_nodes_in_group("fire_trails").is_empty(), "wind blows out a fire line (and it leaves no embers)")

	# Fury: at half HP or less he fights harder.
	TestUtil.check(cassian.max_hp == 15 and not cassian.furious(), "Cassian has 15 HP and starts calm")
	var calm_cd: float = cassian.current_cooldown()
	cassian.take_hit(8)
	cassian.window_left = 0.0
	cassian.daze_left = 0.0
	TestUtil.check(cassian.furious() and cassian.current_cooldown() < calm_cd * 0.75, "at half HP he is furious and attacks much faster")
	for r in get_nodes_in_group("hazards"):
		r.queue_free()
	await process_frame
	cassian._perform("burst")
	await process_frame
	TestUtil.check(trial.world.get_children().filter(func(h): return h is RingWave and not h.is_queued_for_deletion()).size() == 2, "furious: his burst sends two rings")
	for r in trial.world.get_children().filter(func(h): return h is RingWave):
		r.queue_free()
	for p in get_nodes_in_group("projectiles"):
		p.queue_free()
	await process_frame
	cassian._perform("fireball")
	await process_frame
	TestUtil.check(get_nodes_in_group("projectiles").size() == 5, "furious: five fireballs")
	for p in get_nodes_in_group("projectiles"):
		p.queue_free()

	# Strikes: the most presses; no absorb -> defeated at once -> finale.
	for i in 20:
		if cassian.beaten:
			break
		cassian.daze_left = 0.0
		player.global_position = cassian.global_position + Vector2(10, 0)
		cassian.open_window()
		player.strike()
		if i == 0:
			TestUtil.check(cassian.prompt.shrink_time <= Boss.RING_TIME - 3 * Boss.RING_PER_LEVEL + 0.001, "Cassian has the fastest ring (%.2f s)" % cassian.prompt.shrink_time)
		TestUtil.ring(cassian.prompt)
	await process_frame
	TestUtil.check(trial.finished, "Cassian does not absorb: defeated as soon as his HP is gone")
	TestUtil.check(game.CHAPTERS[game.index] == "story:finale_truth", "beating Cassian leads straight to the emperor (no fire-catching scene)")
	TestUtil.done(self)
