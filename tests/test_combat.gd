extends SceneTree
## Run: tests/run.sh tests/test_combat.gd
## Skill combat: perfect timing on the ring, the perfect dodge and its counter, the Хоосон Сав
## meter and its ultimate (F). Played on the sand duel.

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
	boss.prompt.cancel()

	# --- the ring: perfect = triple, good = normal, miss = he hits back ---
	player.global_position = boss.global_position + Vector2(10, 0)
	TestUtil.check(boss.try_strike(player) and boss.prompt.active, "close to the mage, J starts the ring")
	TestUtil.check(boss.prompt._ring.get_parent() == boss, "the ring is drawn on the mage")
	TestUtil.ring(boss.prompt, "perfect")
	TestUtil.check(boss.hp == 6 - Boss.PERFECT_DAMAGE and boss.points_closed == 1, "perfect timing: triple damage (%d HP left)" % boss.hp)
	TestUtil.check(is_equal_approx(player.vessel, player.VESSEL_GAIN["perfect"]), "a perfect strike fills the meter")
	TestUtil.check(player.recoil_left > 0.0, "a landed strike throws her back")
	var from: Vector2 = player.global_position
	player.set_physics_process(true)
	await create_timer(0.6).timeout   # hit freeze + the throw
	player.set_physics_process(false)
	var thrown: float = player.global_position.distance_to(from)
	TestUtil.check(absf(thrown - player.RECOIL_DISTANCE) < 4.0, "thrown back 2 dashes (%.0f px)" % thrown)
	TestUtil.check(player.global_position.distance_to(boss.global_position) > player.STRIKE_RANGE, "out of strike range: no instant second strike")
	TestUtil.check(player.RECOIL_DISTANCE == 2.0 * player.DASH_SPEED * player.DASH_TIME, "2x the dash distance")
	player.global_position = boss.global_position + Vector2(10, 0)
	boss.daze_left = 0.0
	TestUtil.check(boss.try_strike(player), "next strike")
	TestUtil.ring(boss.prompt, "good")
	TestUtil.check(boss.hp == 6 - Boss.PERFECT_DAMAGE - Boss.POINT_DAMAGE, "good timing: normal damage")
	boss.daze_left = 0.0
	player.invulnerable_time = 0.0
	boss.try_strike(player)
	TestUtil.ring(boss.prompt, "miss")
	TestUtil.check(player.hp == 2 and boss.points_closed == 2, "a miss: he hits back, no point")
	await create_timer(0.3).timeout   # hit freeze over
	TestUtil.check(Engine.time_scale == 1.0, "time runs normally after the strikes")

	# --- perfect dodge: an attack touches her mid-dash ---
	player.hp = 3
	boss.hp = 6   # enough left that the counter does not end the duel
	player.invulnerable_time = 0.0
	player.vessel = 0.0
	boss.strike_cooldown_left = 0.0
	var dodged := [0]
	player.perfect_dodged.connect(func(): dodged[0] += 1)
	player.dash_left = 0.1
	player.hurt(1)
	TestUtil.check(dodged[0] == 1 and player.hp == 3, "hit mid-dash: a perfect dodge, no damage")
	TestUtil.check(is_equal_approx(Engine.time_scale, player.PERFECT_SLOW), "time slows down")
	TestUtil.check(boss.exposed, "the mage is exposed")
	player.hurt(1)
	TestUtil.check(dodged[0] == 1, "one perfect dodge per dash")
	TestUtil.check(is_equal_approx(player.vessel, player.VESSEL_GAIN["dodge"]), "a perfect dodge fills the meter")
	player.dash_left = 0.0

	# --- counter: J while exposed, from a little way off, no ring ---
	var hp_before: int = boss.hp
	var points_before: int = boss.points_closed
	player.global_position = boss.global_position + Vector2(80, 0)
	TestUtil.check(player.strike(), "J while he is exposed counters")
	TestUtil.check(not boss.prompt.active, "a counter needs no ring")
	TestUtil.check(boss.hp == maxi(hp_before - Boss.COUNTER_DAMAGE, 0) and boss.points_closed == points_before + 1, "a counter: double damage and a point")
	TestUtil.check(player.global_position.distance_to(boss.global_position) < 20.0, "she lunges to him")
	TestUtil.check(not boss.exposed, "one counter per dodge")
	await create_timer(player.PERFECT_TIME + 0.2).timeout
	TestUtil.check(Engine.time_scale == 1.0, "slow motion ends")

	# The window passes: no counter, and a missed strike cannot be dodged.
	player.dash_left = 0.1
	player._dodged_this_dash = false
	player.hurt(1)
	player.dash_left = 0.0
	await create_timer(player.PERFECT_TIME + 0.1).timeout
	TestUtil.check(not boss.exposed and Engine.time_scale == 1.0, "the counter window closes after %.1f s" % player.PERFECT_TIME)
	player.invulnerable_time = 0.0
	player.dash_left = 0.1
	var hp_now: int = player.hp
	player.hurt(1, false)
	TestUtil.check(player.hp == hp_now - 1, "a missed strike's cost is not dodgeable")
	player.dash_left = 0.0

	# --- Хоосон Сав: full meter -> F ---
	player.vessel = 0.5
	TestUtil.check(not player.ultimate(), "not ready below a full meter")
	player.add_vessel("perfect")
	player.add_vessel("perfect")
	TestUtil.check(player.vessel == 1.0, "the meter caps at full")
	TestUtil.check(trial.hud.vessel_bar.value >= 0.0, "the HUD has the meter")
	boss.hp = 6
	var ev := InputEventAction.new()
	ev.action = "ultimate"
	ev.pressed = true
	player._unhandled_input(ev)
	TestUtil.check(player.unleashing and player.vessel == 0.0, "F unleashes it and empties the meter")
	TestUtil.check(root.get_node("Sfx").music_held, "the music stops")
	TestUtil.check(player.invulnerable_time > 0.0, "she cannot be hit while she gathers")
	await create_timer(player.VESSEL_CHARGE + 0.4).timeout
	TestUtil.check(not player.unleashing and boss.hp == 6 - player.VESSEL_DAMAGE, "the release hits the mage (%d HP left)" % boss.hp)
	TestUtil.check(not root.get_node("Sfx").music_held and Engine.time_scale == 1.0, "music and time come back")
	TestUtil.done(self)
