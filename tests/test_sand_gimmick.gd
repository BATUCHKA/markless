extends SceneTree
## Run: tests/run.sh tests/test_sand_gimmick.gd
## The sand noble's gimmick, "the sinking floor": quicksand, armour, spikes burst it.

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
	player.invulnerable_time = 99.0

	TestUtil.check(get_nodes_in_group("quicksand").is_empty() and not boss.is_armoured(), "no quicksand before his first storm: he is not armoured")

	boss._perform("storm")
	await process_frame
	var patches := get_nodes_in_group("quicksand")
	TestUtil.check(patches.size() == 1 + boss.STORM_PATCHES, "the storm leaves quicksand: one under him and more around")
	TestUtil.check(boss.is_armoured(), "standing on his own sand he is armoured")
	TestUtil.check(patches[0].sprite != null and patches[0].sprite.texture.resource_path.ends_with("fx_quicksand_form.png"), "a new patch plays the forming art")
	patches[0].t = 1.0
	patches[0]._update_sprite()
	TestUtil.check(patches[0].sprite.texture.resource_path.ends_with("fx_quicksand.png"), "then the swirling quicksand loop")
	boss._physics_process(0.0)
	TestUtil.check(boss.armour_fx != null and boss.armour_fx.visible, "the sand armour art shows while he is armoured")

	# Iset wades at half speed in quicksand.
	var free_speed: float = player.speed_scale()
	player.global_position = patches[1].global_position
	TestUtil.check(is_equal_approx(player.speed_scale(), free_speed * Quicksand.WADE_SCALE), "Iset wades through quicksand at half speed")
	player.dash_left = 0.0
	player._animate(0.016, true)
	TestUtil.check(player.strips.current == "wade" and player.sprite.offset.y == 4.0, "walking in quicksand plays the wading art")
	player.global_position = boss.global_position + Vector2(200, 0)
	TestUtil.check(is_equal_approx(player.speed_scale(), free_speed), "out of the sand she walks normally")
	player._animate(0.016, true)
	TestUtil.check(player.strips.current != "wade" and player.sprite.offset.y == 0.0, "out of the sand the normal walk is back")

	# Strikes and skills bounce off.
	var clinks := [0]
	boss.armour_clinked.connect(func(): clinks[0] += 1)
	player.global_position = boss.global_position + Vector2(10, 0)
	TestUtil.check(not player.strike() and not boss.prompt.active, "a strike on the armoured noble does not start the ring")
	TestUtil.check(clinks[0] == 1, "it clanks off his armour")
	var hp: int = boss.hp
	boss._clink_left = 0.0
	boss.take_hit(Boss.SKILL_DAMAGE)
	TestUtil.check(boss.hp == hp and boss.daze_left == 0.0, "a skill hit does nothing while he is armoured")
	TestUtil.check(clinks[0] == 2, "the skill clanks off too")
	boss._physics_process(0.016)
	TestUtil.check(not boss.prompt.active, "walking up to him does not start the ring while he is armoured")

	# Хоосон Сав pierces.
	boss.take_hit(1, true)
	TestUtil.check(boss.hp == hp - 1, "Хоосон Сав goes through the armour")
	hp = boss.hp
	boss.daze_left = 0.0

	# A perfect dodge exposes him: the counter goes through.
	boss.expose(true)
	TestUtil.check(not boss.is_armoured(), "a perfect dodge opens the armour")
	player.global_position = boss.global_position + Vector2(40, 0)
	TestUtil.check(player.strike() and boss.hp == hp - Boss.COUNTER_DAMAGE, "the counter after a perfect dodge hits him on his sand")
	boss.daze_left = 0.0
	boss.expose(false)
	TestUtil.check(boss.is_armoured(), "after the counter he is armoured again (still on his sand)")

	# His spikes burst the sand under him.
	player.global_position = boss.global_position + Vector2(60, 0)
	boss._perform("spikes")
	await process_frame
	TestUtil.check(Quicksand.at(self, boss.global_position) == null and not boss.is_armoured(), "his spikes burst the sand under him: the armour is gone")
	TestUtil.check(root.find_children("*", "Sprite2D", true, false).any(func(n): return n.texture and n.texture.resource_path.ends_with("fx_quicksand_burst.png")), "the burst plays its art")
	boss._physics_process(0.0)
	TestUtil.check(not boss.armour_fx.visible, "the armour art is gone with the armour")
	hp = boss.hp
	player.global_position = boss.global_position + Vector2(10, 0)
	TestUtil.check(player.strike() and boss.prompt.active, "now a strike starts the ring")
	TestUtil.ring(boss.prompt)
	TestUtil.check(boss.hp == hp - Boss.POINT_DAMAGE, "and it lands")

	# He walks back to the nearest patch that is left.
	for q in get_nodes_in_group("quicksand"):
		q.sink()
	var spot: Quicksand = Quicksand.spawn(trial.arena, boss.global_position + Vector2(40, 0))
	await process_frame
	boss.daze_left = 0.0
	boss._cooldown_left = 99.0
	Engine.time_scale = 1.0   # the counter's hit freeze may still be running
	await physics_frame
	player.global_position = boss.global_position + Vector2(-80, 0)   # out of his way
	var before: float = boss.global_position.distance_to(spot.global_position)
	for i in 30:
		boss._move(1.0 / 60.0)
	TestUtil.check(boss.global_position.distance_to(spot.global_position) < before - 5.0, "between attacks he walks back onto his sand")

	# Patches sink away by themselves.
	spot.life = 0.01
	spot._physics_process(0.02)
	await process_frame
	TestUtil.check(get_nodes_in_group("quicksand").is_empty(), "quicksand sinks away after a while")

	# No more than MAX_PATCHES at once.
	for i in Quicksand.MAX_PATCHES + 2:
		Quicksand.spawn(trial.arena, Vector2(i * 40, 0))
	TestUtil.check(get_nodes_in_group("quicksand").size() == Quicksand.MAX_PATCHES, "at most %d patches at once" % Quicksand.MAX_PATCHES)
	TestUtil.done(self)
