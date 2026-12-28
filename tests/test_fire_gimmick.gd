extends SceneTree
## Run: tests/run.sh tests/test_fire_gimmick.gd
## Cassian's gimmick, "the heat meter": heat, embers, a cooling dash + powered strike, his heal.

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	game.index = game.CHAPTERS.find("res://scenes/trial_ring.tscn")
	game.duel_points = 0
	game.duel_damage = 0
	var trial = load("res://scenes/trial_ring.tscn").instantiate()
	trial.skip_dialogue = true
	root.add_child(trial)
	await process_frame
	await process_frame
	var boss = trial.boss
	var player = trial.player
	var arena = trial.arena
	boss.set_physics_process(false)
	player.set_physics_process(false)
	player.invulnerable_time = 99.0

	var heat: HeatMeter = HeatMeter.current(self)
	TestUtil.check(heat != null and heat == boss.heat, "Cassian's duel has a heat meter")
	heat.set_physics_process(false)
	TestUtil.check(heat.heat < 0.01, "it starts cool")
	heat.heat = 0.0

	# Heat rises; faster on embers; the screen turns red; the HUD shows it.
	heat._physics_process(10.0)
	var plain: float = heat.heat
	TestUtil.check(is_equal_approx(plain, HeatMeter.RISE * 10.0), "the arena heats up over time")
	TestUtil.check(heat._tint.color.a > 0.0, "the screen takes a red tint")
	trial.hud._update_heat()
	TestUtil.check(trial.hud.heat_bar != null and trial.hud.heat_bar.visible and is_equal_approx(trial.hud.heat_bar.value, plain), "the HUD shows the heat bar")
	var ember := FireTrail.spawn(trial, arena, arena.cell_of(player.global_position))
	await process_frame
	ember._physics_process(0.01)
	player.dash_left = 0.0
	heat._physics_process(1.0)
	TestUtil.check(heat.heat > plain + HeatMeter.RISE + 0.1, "walking on embers heats her faster")

	# Fire lines die down into embers.
	ember.extinguish()
	await process_frame
	boss.global_position = player.global_position + Vector2(-60, 0)
	boss._perform("fire_line")
	await process_frame
	var trails := get_nodes_in_group("fire_trails")
	TestUtil.check(trails.size() >= 3 and trails.all(func(f): return not f.lit()), "a fire line leaves embers, starting when it dies down")
	for f in trails:
		f._physics_process(f.delay + 0.01)
	TestUtil.check(trails.all(func(f): return f.lit()), "then they burn")
	for h in get_nodes_in_group("hazards").filter(func(n): return n is HazardLine):
		h.queue_free()

	# Wind push / sand wall put embers out.
	var one: FireTrail = trails[0]
	TestUtil.check(one.is_in_group("hazards") and one.has_method("extinguish"), "wind push can blow embers out (hazard with extinguish)")
	player.global_position = trails[1].global_position + Vector2(20, 0)
	player.facing = Vector2.LEFT
	player.wall_cooldown_left = 0.0
	player.use_sand_wall()
	await process_frame
	if is_instance_valid(trails[1]):   # the wall may already have put it out during the frame
		trails[1]._physics_process(0.01)
	await process_frame
	TestUtil.check(not is_instance_valid(trails[1]) or not trails[1].lit(), "a sand wall over embers puts them out")
	for w in get_nodes_in_group("sand_walls"):
		w.queue_free()

	# Dash through a dying flame: cooler, next strike powered up.
	# The ember furthest from where the wall stood (the wall may have covered its neighbours).
	var lit_now: Array = trails.filter(func(f): return is_instance_valid(f) and f.lit())
	lit_now.sort_custom(func(a, b): return a.global_position.distance_to(player.global_position) > b.global_position.distance_to(player.global_position))
	var flame: FireTrail = lit_now[0]
	flame.life = FireTrail.DYING * 0.5
	flame._physics_process(0.0)
	TestUtil.check(flame.dying(), "embers die down at the end")
	heat.heat = 0.8
	player.global_position = flame.global_position
	player.dash_left = 0.1
	heat._physics_process(0.01)
	TestUtil.check(heat.heat < 0.8 - HeatMeter.COOL + 0.05, "a dash through a dying flame cools her")
	TestUtil.check(player.power_strike_left > 0.0, "and powers up her next strike")
	await process_frame
	TestUtil.check(not is_instance_valid(flame) or not flame.lit(), "the flame goes out")
	player.dash_left = 0.0
	var hp: int = boss.hp
	boss.global_position = player.global_position + Vector2(10, 0)
	player.strike()
	TestUtil.ring(boss.prompt, "good")
	TestUtil.check(boss.hp == hp - Boss.POINT_DAMAGE - 1, "the powered-up strike does +1")
	TestUtil.check(player.power_strike_left == 0.0, "only once")
	boss.daze_left = 0.0

	# Full heat: standing still burns; moving does not.
	heat.heat = 1.0
	player.invulnerable_time = 0.0
	player.hp = 3
	heat._last_pos = player.global_position
	for i in 20:
		heat._physics_process(0.05)
	TestUtil.check(player.hp == 2, "at full heat, standing still burns")
	player.invulnerable_time = 0.0
	player.hp = 3
	heat._still = 0.0
	heat._burn_left = 0.0
	for i in 40:
		player.global_position += Vector2(1.5, 0)   # walking (90 px/s)
		heat._physics_process(1.0 / 60.0)
	TestUtil.check(player.hp == 3, "walking at full heat is safe")
	heat.heat = 0.0
	player.invulnerable_time = 99.0

	# Furious: he heals standing in his own fire, up to half HP.
	boss._damage(boss.hp - boss.heal_cap() + 2)
	Engine.time_scale = 1.0
	TestUtil.check(boss.phase2 and boss.phase2_attacks == ["heal"], "furious: healing joins his attacks")
	var low: int = boss.hp
	for f in get_nodes_in_group("fire_trails"):
		f.extinguish()
	await process_frame
	var spot := FireTrail.spawn(trial, arena, arena.cell_of(boss.global_position + Vector2(24, 0)))
	spot._physics_process(0.01)
	boss._current_attack = "heal"
	boss._busy_left = boss._perform("heal")
	TestUtil.check(boss._heal_tile == spot, "he goes for the nearest embers")
	for i in 60:
		boss._during_attack("heal", 1.0 / 60.0)
		if boss.healing:
			break
	TestUtil.check(boss.healing and boss.global_position.distance_to(spot.global_position) <= 3.5, "he walks into his fire and stands in it")
	for i in int(boss.HEAL_EVERY * 60.0) + 2:
		boss._during_attack("heal", 1.0 / 60.0)
	TestUtil.check(boss.hp == low + 1, "standing in it he heals")
	for i in int(boss.HEAL_TIME * 60.0):
		boss._during_attack("heal", 1.0 / 60.0)
	TestUtil.check(boss.hp <= boss.heal_cap(), "never past half HP")
	TestUtil.check(not boss.healing, "after a while he stops")

	# Putting the fire out stops the heal.
	var spot2 := FireTrail.spawn(trial, arena, arena.cell_of(boss.global_position))
	spot2._physics_process(0.01)
	boss._busy_left = boss._perform("heal")
	boss._during_attack("heal", 1.0 / 60.0)
	spot2.extinguish()
	boss._during_attack("heal", 1.0 / 60.0)
	TestUtil.check(not boss.healing and boss._busy_left <= 0.0, "putting his fire out stops the heal")

	# A strike stops it too.
	var spot3 := FireTrail.spawn(trial, arena, arena.cell_of(boss.global_position))
	spot3._physics_process(0.01)
	boss._current_attack = "heal"
	boss._busy_left = boss._perform("heal")
	boss._during_attack("heal", 1.0 / 60.0)
	boss.daze_left = 0.0
	boss.strike_cooldown_left = 0.0
	player.global_position = boss.global_position + Vector2(10, 0)
	player.strike()
	TestUtil.ring(boss.prompt)
	TestUtil.check(not boss.healing, "a strike stops the heal")
	Engine.time_scale = 1.0

	# No embers near: he makes some instead.
	for f in get_nodes_in_group("fire_trails"):
		f.extinguish()
	await process_frame
	boss._perform("heal")
	await process_frame
	TestUtil.check(get_nodes_in_group("hazards").any(func(n): return n is HazardLine), "no fire to stand in: he casts a fire line")

	# The heat goes when he is beaten.
	boss._damage(boss.hp)
	await process_frame
	TestUtil.check(HeatMeter.current(self) == null, "when he is beaten the heat goes")
	TestUtil.done(self)
