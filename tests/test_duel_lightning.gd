extends SceneTree
## Run: tests/run.sh tests/test_duel_lightning.gd
## Trial 3: the duel against the Lightning noble. Iset has the sand wall and the wind push.

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	game.index = game.CHAPTERS.find("res://scenes/trial_lightning.tscn")
	game.duel_points = 0
	var trial = load("res://scenes/trial_lightning.tscn").instantiate()
	trial.skip_dialogue = true
	root.add_child(trial)
	await process_frame
	var boss = trial.boss
	var player = trial.player
	var arena = trial.arena
	TestUtil.check(boss != null and player.powers == ["sand", "wind"], "the lightning duel spawns the lightning noble; Iset has sand and wind")
	TestUtil.check(boss.attack_order == ["sky", "blink", "chain"], "lightning points: sky -> blink -> chain")
	TestUtil.check(boss.big_attack() == "sky", "the sky strike is the big attack")
	boss.set_physics_process(false)
	player.set_physics_process(false)

	# Sky strike: warning circles (one on Iset), then bolts hurt whoever still stands there.
	boss.global_position = arena.cell_center(Vector2i(4, 5))
	player.global_position = arena.cell_center(Vector2i(12, 5))
	boss._perform("sky")
	await process_frame
	var strikes := get_nodes_in_group("hazards").filter(func(h): return h is LightningStrike)
	TestUtil.check(strikes.size() == boss.SKY_BOLTS, "the sky strike marks %d spots" % boss.SKY_BOLTS)
	TestUtil.check(strikes.any(func(s): return s.global_position.distance_to(player.global_position) < 1.0), "one bolt is aimed at Iset")
	TestUtil.check(player.hp == 3, "the warning does not hurt")
	await create_timer(LightningStrike.WARN + 0.2).timeout
	TestUtil.check(player.hp == 2, "a bolt hurts Iset if she stays in the circle")
	await create_timer(1.0).timeout
	TestUtil.check(get_nodes_in_group("hazards").is_empty(), "the bolts are gone afterwards")

	# A sand wall near the circle draws the bolt (lightning rod): no damage, and the wall turns to glass.
	player.hp = 3
	player.invulnerable_time = 0.0
	player.global_position = arena.cell_center(Vector2i(12, 5))
	boss._perform("sky")
	await process_frame
	player.facing = Vector2.UP
	player.use_sand_wall()
	await create_timer(LightningStrike.WARN + 0.2).timeout
	TestUtil.check(player.hp == 3, "a sand wall next to her draws the bolt away")
	TestUtil.check(get_nodes_in_group("sand_walls").is_empty(), "the bolt shatters the wall (glass)")
	await create_timer(1.0).timeout

	# Blink: he flashes next to Iset and leaves an electric line behind.
	player.global_position = arena.cell_center(Vector2i(12, 5))
	var before: Vector2 = boss.global_position
	boss._perform("blink")
	await process_frame
	TestUtil.check(boss.global_position.distance_to(player.global_position) <= 40.0 and boss.global_position.distance_to(before) > 40.0, "blink puts him next to Iset")
	TestUtil.check(not arena.blocks_sight(boss.global_position), "blink never lands in a wall")
	TestUtil.check(get_nodes_in_group("hazards").any(func(h): return h is HazardLine), "blink leaves an electric line")
	for h in get_nodes_in_group("hazards"):
		h.queue_free()

	# Chain: a fast bolt; Iset's sand wall blocks it and stuns him.
	boss.global_position = arena.cell_center(Vector2i(4, 5))
	player.global_position = arena.cell_center(Vector2i(10, 5))
	player.wall_cooldown_left = 0.0
	player.facing = Vector2.LEFT
	player.use_sand_wall()
	boss._perform("chain")
	await create_timer(0.6).timeout
	TestUtil.check(boss.window_left > 0.0, "a chain bolt into Iset's sand wall stuns the lightning noble")
	boss.window_left = 0.0
	for p in get_nodes_in_group("projectiles"):
		p.queue_free()
	for w in get_nodes_in_group("sand_walls"):
		w.queue_free()
	await create_timer(0.6).timeout

	# Strikes: 0.7 s per key, three points win, and Iset absorbs lightning.
	player.hp = 3
	player.global_position = boss.global_position + Vector2(10, 0)
	boss.open_window()
	player.strike()
	TestUtil.check(boss.prompt.needed == Boss.MASH_BASE + 2 * Boss.MASH_PER_LEVEL, "the 3rd mage needs more presses (%d)" % boss.prompt.needed)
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
	TestUtil.check(trial.finished, "strikes until his HP is gone win the lightning duel")
	TestUtil.done(self)
