extends SceneTree
## Run: tests/run.sh tests/test_duel_wind.gd
## Trial 2: the duel against the Wind noble. Iset already has the sand wall.

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	game.index = 3
	game.duel_points = 0
	var trial = load("res://scenes/trial_wind.tscn").instantiate()
	trial.skip_dialogue = true
	root.add_child(trial)
	await process_frame
	var boss = trial.boss
	var player = trial.player
	var arena = trial.arena
	TestUtil.check(boss != null and player.powers == ["sand"], "the wind duel spawns the wind noble; Iset has the sand wall")
	TestUtil.check(boss.attack_order == ["cyclone", "blades", "gust"], "wind points: cyclone -> blades -> gust")
	boss.set_physics_process(false)
	player.set_physics_process(false)

	# A gust pushes, does not hurt.
	boss.global_position = arena.cell_center(Vector2i(4, 5))
	player.global_position = arena.cell_center(Vector2i(9, 5))
	var x_before: float = player.global_position.x
	boss._perform("gust")
	await TestUtil.frames(self, 60)
	TestUtil.check(player.hp == 3 and player.global_position.x > x_before + 20.0, "a gust pushes Iset without hurting her")

	# A gust into Iset's sand wall stuns the wind noble.
	player.global_position = arena.cell_center(Vector2i(9, 5))
	player.facing = Vector2.LEFT
	player.use_sand_wall()
	boss._perform("gust")
	await TestUtil.frames(self, 60)
	TestUtil.check(boss.window_left > 0.0, "a gust into Iset's sand wall stuns the wind noble")
	boss.window_left = 0.0
	for w in get_nodes_in_group("sand_walls"):
		w.queue_free()
	await process_frame

	# Blades: a fan of five.
	boss._perform("blades")
	await process_frame
	TestUtil.check(get_nodes_in_group("projectiles").size() == 5, "blades fly in a fan of five")
	for p in get_nodes_in_group("projectiles"):
		p.queue_free()

	# The cyclone pulls her to the centre, unless she stands by her sand wall.
	var centre: Vector2 = boss.arena_centre()
	player.global_position = centre + Vector2(80, 0)
	player.invulnerable_time = 99.0
	boss.set_physics_process(true)
	boss._current_attack = "cyclone"
	boss._busy_left = boss._perform("cyclone")
	await TestUtil.frames(self, 60)
	TestUtil.check(player.global_position.distance_to(centre) < 70.0, "the cyclone pulls Iset to the centre")
	player.wall_cooldown_left = 0.0
	player.facing = Vector2.LEFT
	player.use_sand_wall()
	await process_frame
	var held: Vector2 = player.global_position
	await TestUtil.frames(self, 30)
	TestUtil.check(player.global_position.distance_to(held) < 2.0, "a sand wall next to her holds her against the cyclone")
	boss.set_physics_process(false)
	boss._busy_left = 0.0
	for p in get_nodes_in_group("projectiles"):
		p.queue_free()

	# Strikes: 0.8 s per key, three points win.
	player.global_position = boss.global_position + Vector2(10, 0)
	boss.open_window()
	player.strike()
	TestUtil.check(boss.prompt.needed == Boss.MASH_BASE + Boss.MASH_PER_LEVEL, "the 2nd mage needs more presses (%d)" % boss.prompt.needed)
	for k in boss.prompt.needed:
		boss.prompt.press()
	for i in 20:   # strike until his HP is gone
		if boss.beaten:
			break
		boss.daze_left = 0.0
		player.global_position = boss.global_position + Vector2(10, 0)
		boss.open_window()
		player.strike()
		for k in boss.prompt.needed:
			boss.prompt.press()
	await create_timer(Boss.ABSORB_TIME + 0.3).timeout
	TestUtil.check(trial.finished, "strikes until his HP is gone win the wind duel")
	# Backing away is slow (half speed): after a stun she can catch him with a dash.
	var fresh = load("res://scenes/boss_wind.tscn").instantiate()
	fresh.arena = trial.arena
	trial.world.add_child(fresh)
	fresh.global_position = trial.arena.cell_center(Vector2i(16, 10))
	fresh.set_physics_process(false)
	player.global_position = fresh.global_position + Vector2(30, 0)
	fresh._move(0.016)
	TestUtil.check(fresh.velocity.length() <= fresh.SPEED * Boss.RETREAT_SCALE + 0.1, "a mage backs away at half speed (%.0f)" % fresh.velocity.length())
	fresh.queue_free()
	TestUtil.done(self)
