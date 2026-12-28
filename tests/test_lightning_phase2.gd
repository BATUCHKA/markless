extends SceneTree
## Run: tests/run.sh tests/test_lightning_phase2.gd
## The lightning noble keeps every attack, and from half HP adds cage, thunder dash and storm.

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	game.index = game.CHAPTERS.find("res://scenes/trial_lightning.tscn")
	game.duel_points = 0
	game.duel_damage = 0
	var trial = load("res://scenes/trial_lightning.tscn").instantiate()
	trial.skip_dialogue = true
	root.add_child(trial)
	await process_frame
	var boss = trial.boss
	var player = trial.player
	var arena = trial.arena
	boss.set_physics_process(false)
	player.set_physics_process(false)
	player.invulnerable_time = 99.0

	# Strikes no longer take his attacks away.
	boss.points_closed = 5
	var seen := {}
	for i in 6:
		seen[boss._next_attack()] = true
	TestUtil.check(seen.has("sky") and seen.has("blink") and seen.has("chain"), "after many strikes he still uses sky, blink and chain")
	TestUtil.check(not seen.has("cage"), "no phase 2 attacks above half HP")

	# Half HP: phase 2.
	var phased := [false]
	boss.phase_two.connect(func(): phased[0] = true)
	boss._damage(boss.max_hp - boss.max_hp / 2)
	TestUtil.check(boss.phase2 and phased[0], "at half HP he enters phase 2")
	Engine.time_scale = 1.0
	seen.clear()
	for i in 12:
		seen[boss._next_attack()] = true
	TestUtil.check(seen.has("cage") and seen.has("thunder_dash") and seen.has("storm") and seen.has("sky") and seen.has("chain"), "phase 2: cage, thunder dash and storm join his old attacks")
	phased[0] = false
	boss._damage(1)
	TestUtil.check(not phased[0], "phase 2 starts only once")

	# Cage: a ring of bolts with one gap, plus one on her.
	var target: Vector2 = player.global_position
	boss._perform("cage")
	await process_frame
	var bolts: Array = get_nodes_in_group("hazards").filter(func(n): return n is LightningStrike)
	TestUtil.check(bolts.size() <= boss.CAGE_BOLTS and bolts.size() >= boss.CAGE_BOLTS - 2, "the cage is a ring of bolts with a gap (%d bolts)" % bolts.size())
	TestUtil.check(bolts.any(func(b): return b.global_position.distance_to(target) < 1.0), "one bolt lands right on her: she must move")
	var ring_angles: Array = bolts.filter(func(b): return b.global_position.distance_to(target) > 1.0).map(func(b): return snappedf(fposmod((b.global_position - target).angle(), TAU), 0.01))
	var gaps := 0
	for i in boss.CAGE_BOLTS:
		if not ring_angles.has(snappedf(fposmod(TAU * i / boss.CAGE_BOLTS, TAU), 0.01)):
			gaps += 1
	TestUtil.check(gaps >= 1, "the ring has a way out")
	TestUtil.check(bolts.all(func(b): return b.arena == arena), "cage bolts charge the floor")
	for b in bolts:
		b.queue_free()
	await process_frame

	# Thunder dash: three blinks, each leaving a line.
	boss.global_position = player.global_position + Vector2(60, 0)
	var start_lines := get_nodes_in_group("hazards").size()
	boss._busy_left = boss._perform("thunder_dash")
	for i in 3:
		boss._during_attack("thunder_dash", boss.DASH_EVERY)
	await process_frame
	var lines: int = get_nodes_in_group("hazards").filter(func(n): return n is HazardLine).size()
	TestUtil.check(lines >= boss.DASH_BLINKS - 1 and boss._blinks_left == 0, "thunder dash blinks %d times, leaving lines (%d)" % [boss.DASH_BLINKS, lines])
	for h in get_nodes_in_group("hazards"):
		h.queue_free()
	await process_frame

	# Storm: sky bolts and chain arrows at once.
	boss.global_position = player.global_position + Vector2(60, 0)
	boss._perform("storm")
	for i in 3:
		boss._during_attack("storm", boss.CHAIN_EVERY)
	await process_frame
	var sky: int = get_nodes_in_group("hazards").filter(func(n): return n is LightningStrike).size()
	var arrows: int = get_nodes_in_group("projectiles").size()
	TestUtil.check(sky >= 2 and arrows >= 2, "storm: sky bolts (%d) and chain arrows (%d) together" % [sky, arrows])

	# A restart past half HP starts in phase 2 (no flash again).
	var again = load("res://scenes/boss_lightning.tscn").instantiate()
	again.arena = arena
	trial.add_child(again)
	TestUtil.check(again.phase2, "restarting past half HP: phase 2 at once")
	TestUtil.done(self)
