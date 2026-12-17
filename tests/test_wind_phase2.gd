extends SceneTree
## Run: tests/run.sh tests/test_wind_phase2.gd
## The wind noble's phase 2: sudden reversal, twin tornadoes, hurricane rush.

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	game.index = 3
	game.duel_points = 0
	game.duel_damage = 0
	var trial = load("res://scenes/trial_wind.tscn").instantiate()
	trial.skip_dialogue = true
	root.add_child(trial)
	await process_frame
	await process_frame
	var boss = trial.boss
	var player = trial.player
	boss.set_physics_process(false)
	player.set_physics_process(false)
	var field: WindField = WindField.current(self)
	field.set_physics_process(false)

	boss._damage(boss.max_hp - boss.max_hp / 2)
	Engine.time_scale = 1.0
	TestUtil.check(boss.phase2 and boss.phase2_attacks == ["reversal", "tornadoes", "rush"], "wind phase 2: reversal, tornadoes, rush")

	# Sudden reversal: the wind turns round after a short warning, then a strong gust.
	field.dir = Vector2.RIGHT
	field.shift_left = 99.0
	field.next_dir = field.dir
	boss.global_position = field.centre()
	player.global_position = field.centre() + Vector2(60, 0)
	player.invulnerable_time = 99.0
	boss._current_attack = "reversal"
	boss._busy_left = boss._perform("reversal")
	TestUtil.check(field.warning() and field.next_dir == Vector2.LEFT, "the arrows warn: the wind is about to turn round")
	field._physics_process(boss.REVERSAL_WARN + 0.01)
	TestUtil.check(field.dir == Vector2.LEFT, "then it turns round")
	for p in get_nodes_in_group("projectiles"):
		p.queue_free()
	await process_frame
	for i in 3:
		boss._during_attack("reversal", boss.REVERSAL_WARN / 2.0)
	await process_frame
	var gusts := get_nodes_in_group("projectiles")
	TestUtil.check(gusts.size() == 1 and gusts[0].push >= boss.STRONG_PUSH, "with a strong gust at her")
	for p in gusts:
		p.queue_free()

	# Twin tornadoes: two, circling opposite ways.
	boss._perform("tornadoes")
	await process_frame
	var tws := get_nodes_in_group("tornadoes")
	TestUtil.check(tws.size() == 2 and tws[0].direction == -tws[1].direction, "two tornadoes circle the arena in opposite ways")
	var a0: float = tws[0].angle
	tws[0]._physics_process(0.5)
	TestUtil.check(not is_equal_approx(tws[0].angle, a0), "they move along their orbit")
	player.invulnerable_time = 0.0
	player.dash_left = 0.0
	player.hp = 3
	player.global_position = tws[0].global_position
	tws[0]._physics_process(0.0)
	TestUtil.check(player.hp == 2, "touching a tornado hurts")
	player.invulnerable_time = 0.0
	player.global_position = tws[0].global_position
	tws[0]._physics_process(0.0)
	TestUtil.check(player.hp == 2, "not every frame")
	tws[0].life = 0.0
	tws[0]._physics_process(0.01)
	tws[1].queue_free()
	await process_frame
	TestUtil.check(get_nodes_in_group("tornadoes").is_empty(), "the tornadoes die out")

	# Hurricane rush: three rushes; a line shows each path first; a rush through her hurts;
	# a dash through it at the last moment is a perfect dodge -> counter.
	player.hp = 3
	player.invulnerable_time = 0.0
	boss.global_position = field.centre() + Vector2(-60, 0)
	player.global_position = field.centre() + Vector2(0, 0)
	boss._current_attack = "rush"
	boss._busy_left = boss._perform("rush")
	TestUtil.check(boss._rush_line.visible and boss._rushes_left == boss.RUSHES, "she lines up: her path shows")
	var start: Vector2 = boss.global_position
	for i in int((boss.RUSH_AIM + boss.RUSH_TIME) * 60.0) + 2:
		boss._during_attack("rush", 1.0 / 60.0)
	TestUtil.check(boss.global_position.distance_to(start) > 60.0, "she rides the wind across the arena")
	TestUtil.check(player.hp == 2, "a rush through Iset hurts")
	TestUtil.check(boss._rushes_left == boss.RUSHES - 1, "then lines up for the next rush")
	player.invulnerable_time = 0.0
	player.hp = 3
	boss.global_position = player.global_position + Vector2(-60, 0)
	boss._start_rush()
	player.dash_left = 0.1
	player._dodged_this_dash = false
	for i in int((boss.RUSH_AIM + boss.RUSH_TIME) * 60.0):
		boss._during_attack("rush", 1.0 / 60.0)
		if boss.exposed:
			break
	TestUtil.check(player.hp == 3 and boss.exposed, "a last-moment dash through a rush: perfect dodge, she is open for a counter")
	Juice.end_slow()
	Engine.time_scale = 1.0
	TestUtil.done(self)
