extends SceneTree
## Run: tests/run.sh tests/test_wind_gimmick.gd
## The wind noble's gimmick, "the eye of the storm": turning wind, wind-scaled dash, cyclone wall.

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
	player.invulnerable_time = 99.0

	var field: WindField = WindField.current(self)
	TestUtil.check(field != null and field == boss.field, "the wind duel has a wind field")
	TestUtil.check(WindField.DIRS.has(field.dir), "the wind blows one of four ways")
	field.set_physics_process(false)

	# Dash with / against / across the wind.
	field.dir = Vector2.RIGHT
	TestUtil.check(field.dash_scale(Vector2.RIGHT) == WindField.TAIL_SCALE, "with the wind at her back the dash goes twice as far")
	TestUtil.check(field.dash_scale(Vector2.LEFT) == WindField.HEAD_SCALE, "into the wind it goes half as far")
	TestUtil.check(field.dash_scale(Vector2.UP) == 1.0, "across the wind it is unchanged")
	player.dash_cooldown_left = 0.0
	player.dash(Vector2.RIGHT)
	TestUtil.check(player.dash_scale == WindField.TAIL_SCALE, "Iset's dash picks up the tailwind")
	TestUtil.check(root.find_children("*", "Sprite2D", true, false).any(func(n): return n.texture and n.texture.resource_path.ends_with("fx_tailwind_dash.png")) or Fx.tex("fx_tailwind_dash.png") == null, "a tailwind dash shows the wind trail (when the art exists)")
	player.dash_left = 0.0
	player.dash_cooldown_left = 0.0
	player.dash(Vector2.LEFT)
	TestUtil.check(player.dash_scale == WindField.HEAD_SCALE, "a dash into the wind is shortened")
	player.dash_left = 0.0

	# The wind turns, with a warning first.
	field.shift_left = WindField.WARN_TIME + 0.05
	field._physics_process(0.1)
	TestUtil.check(field.warning() and field.next_dir != field.dir, "before the wind turns, the arrows warn of the new way")
	var coming: Vector2 = field.next_dir
	field._physics_process(WindField.WARN_TIME)
	TestUtil.check(field.dir == coming and not field.warning(), "then the wind turns")

	# Cyclone wall: only from half HP.
	TestUtil.check(not field.wall_on, "no cyclone wall at full HP")
	boss._damage(boss.max_hp - boss.max_hp / 2)
	TestUtil.check(field.wall_on, "at half HP the cyclone wall rises")
	var r0: float = field.wall_radius
	field._physics_process(5.0)
	TestUtil.check(field.wall_radius < r0, "the wall closes in")
	for i in 10:
		field._physics_process(5.0)
	TestUtil.check(is_equal_approx(field.wall_radius, WindField.WALL_MIN), "it stops at its smallest")

	# Outside the wall: pushed back in, hurt.
	player.invulnerable_time = 0.0
	player.hp = 3
	player.global_position = field.centre() + Vector2(WindField.WALL_MIN + 30.0, 0)
	var out_dist: float = player.global_position.distance_to(field.centre())
	field._hurt_left = 0.0
	field._physics_process(0.1)
	TestUtil.check(player.global_position.distance_to(field.centre()) < out_dist, "outside the wall the wind pushes her back in")
	TestUtil.check(player.hp == 2, "and it hurts")
	player.invulnerable_time = 0.0
	field._physics_process(0.1)
	TestUtil.check(player.hp == 2, "not every frame: once per %.1f s" % WindField.WALL_HURT_EVERY)
	player.invulnerable_time = 99.0
	player.global_position = field.centre()
	player.hp = 3

	# The noble stays inside the wall.
	boss.global_position = field.centre() + Vector2(WindField.WALL_MIN + 40.0, 0)
	player.global_position = boss.global_position + Vector2(200, 0)
	boss._move(1.0 / 60.0)
	TestUtil.check(boss.global_position.distance_to(field.centre()) <= WindField.WALL_MIN, "the noble flies along the inside of the wall")

	# Floor arrows art (when it exists) points the way.
	if field._arrows.size() > 0:
		field._update_art()
		TestUtil.check(is_equal_approx(field._arrows[0].rotation, field.dir.angle()), "the floor arrows point the wind's way")

	# Other duels have no wind.
	boss._damage(boss.hp)
	await TestUtil.frames(self, 3)
	TestUtil.check(WindField.current(self) == null, "when the duel is won the wind dies down")
	TestUtil.check(WindField.dash_scale_in(self, Vector2.RIGHT) == 1.0, "without wind a dash is normal")
	TestUtil.done(self)
