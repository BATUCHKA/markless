extends SceneTree
## Run: tests/run.sh tests/test_sand_phase2.gd
## The sand noble's phase 2: sand prison, burrow, shatter.

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	game.index = 1
	game.duel_points = 0
	game.duel_damage = 0
	var trial = load("res://scenes/trial_sand.tscn").instantiate()
	trial.skip_dialogue = true
	root.add_child(trial)
	await process_frame
	var boss = trial.boss
	var player = trial.player
	boss.set_physics_process(false)
	player.set_physics_process(false)

	boss._damage(boss.max_hp - boss.max_hp / 2)
	Engine.time_scale = 1.0
	TestUtil.check(boss.phase2 and boss.phase2_attacks == ["prison", "burrow", "shatter"], "sand phase 2: prison, burrow, shatter")
	TestUtil.check(player.invulnerable_time >= Boss.PHASE2_GRACE - 0.01, "the phase change gives Iset a moment of safety")
	TestUtil.check(boss._next_attack() == "prison", "the first new attack comes right after the change")
	TestUtil.check(boss.current_attacks() == ["shot", "prison", "spikes", "burrow", "storm", "shatter"], "old and new attacks take turns (never two new ones back to back)")
	player.invulnerable_time = 0.0
	player.hp = 3

	# Sand prison: a closing ring; the ring is quicksand; the middle collapses.
	var spot: Vector2 = player.global_position
	boss._perform("prison")
	await process_frame
	var prison: SandPrison = get_nodes_in_group("sand_prisons")[0]
	TestUtil.check(prison.global_position == spot, "the prison closes on where she stands")
	player.global_position = spot + Vector2(prison.radius, 0)
	TestUtil.check(is_equal_approx(player.speed_scale(), Quicksand.WADE_SCALE), "the ring is quicksand: she wades through it")
	player.global_position = spot + Vector2(prison.radius + 30.0, 0)
	TestUtil.check(is_equal_approx(player.speed_scale(), 1.0), "outside the ring she walks normally")
	prison._physics_process(1.0)
	TestUtil.check(prison.radius < SandPrison.START_RADIUS, "the ring closes in")
	player.global_position = spot
	prison._physics_process(SandPrison.COLLAPSE)
	TestUtil.check(player.hp == 2, "still in the middle when it collapses: hurt")
	await process_frame
	TestUtil.check(get_nodes_in_group("sand_prisons").is_empty() and Quicksand.at(self, spot) != null, "it collapses into a patch of quicksand")
	player.invulnerable_time = 0.0
	var p2 := SandPrison.new()
	trial.add_child(p2)
	p2.global_position = spot
	player.global_position = spot + Vector2(80, 0)
	p2._physics_process(SandPrison.COLLAPSE + 0.1)
	TestUtil.check(player.hp == 2, "out of the prison in time: safe")
	for q in get_nodes_in_group("quicksand"):
		q.sink()
	await process_frame

	# Burrow: under the sand he cannot be reached; a trail chases her; he erupts under her.
	player.global_position = boss.global_position + Vector2(60, 0)
	player.invulnerable_time = 0.0
	player.hp = 3
	boss._current_attack = "burrow"
	boss._busy_left = boss._perform("burrow")
	TestUtil.check(boss.burrowed and boss.untargetable() and not boss.get_node("Sprite").visible, "he dives under the sand: gone from sight")
	TestUtil.check(boss._trail != null or Fx.tex("fx_burrow_trail.png") == null, "a trail of churning sand shows where he is")
	var near: Vector2 = player.global_position + Vector2(-10, 0)
	player.global_position = near + Vector2(10, 0)
	TestUtil.check(not player.strike(), "no striking him under the sand")
	var hp: int = boss.hp
	boss.take_hit(1)
	TestUtil.check(boss.hp == hp, "skills miss him under the sand")
	var before: float = boss.global_position.distance_to(player.global_position)
	for i in 30:
		boss._during_attack("burrow", 1.0 / 60.0)
	TestUtil.check(boss.global_position.distance_to(player.global_position) < before, "the trail follows her")
	for i in 200:
		if not boss.burrowed:
			break
		boss._during_attack("burrow", 1.0 / 60.0)
	TestUtil.check(not boss.burrowed and boss.get_node("Sprite").visible, "he erupts after the warning")
	TestUtil.check(player.hp == 2, "erupting right under her hurts")
	TestUtil.check(Quicksand.at(self, boss.global_position) != null, "he comes up on a patch of his sand (armoured again)")
	for q in get_nodes_in_group("quicksand"):
		q.sink()
	await process_frame

	# Хоосон Сав while he is under: he comes up.
	boss._perform("burrow")
	boss.take_hit(1, true)
	TestUtil.check(not boss.burrowed and boss.get_node("Sprite").visible, "Хоосон Сав pulls him up out of the sand")
	boss.window_left = 0.0

	# Shatter: eight shards, the armour bursts, he stands open.
	boss.global_position = boss.home   # the open middle: no shard dies on a wall at once
	player.global_position = boss.home + Vector2(0, 60)
	Quicksand.spawn(trial, boss.global_position)
	await process_frame
	TestUtil.check(boss.is_armoured(), "armoured on his sand before the shatter")
	for p in get_nodes_in_group("projectiles"):
		p.queue_free()
	await process_frame
	boss._perform("shatter")
	await process_frame
	TestUtil.check(get_nodes_in_group("projectiles").size() == boss.SHARDS, "he breaks his armour into %d shards" % boss.SHARDS)
	TestUtil.check(not boss.is_armoured() and is_equal_approx(boss.window_left, boss.SHATTER_OPEN), "then stands open for %.1f s" % boss.SHATTER_OPEN)
	boss.daze_left = 0.0
	boss.strike_cooldown_left = 0.0
	player.global_position = boss.global_position + Vector2(10, 0)
	TestUtil.check(player.strike(), "punish him")
	TestUtil.ring(boss.prompt)
	Engine.time_scale = 1.0

	# A phase 2 attack is followed by a longer pause.
	boss._current_attack = "shatter"
	boss._attack_finished()
	TestUtil.check(boss._cooldown_left >= boss.current_cooldown() + Boss.PHASE2_RECOVERY - 0.01, "after a phase 2 attack he pauses longer")
	boss._current_attack = "shot"
	boss._attack_finished()
	TestUtil.check(is_equal_approx(boss._cooldown_left, boss.current_cooldown()), "after an old attack the normal pause")
	boss.points_closed = 50
	TestUtil.check(boss.cooldown_scale() >= 0.5 - 0.001, "strikes cannot speed him up past the cap")
	TestUtil.done(self)
