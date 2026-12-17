extends SceneTree
## Run: tests/run.sh tests/test_skills.gd
## After each mage Iset picks ONE of three skills of that element (Q sand, E wind, R lightning).

const MAP := [
	"####################",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"####################",
]

class DummyBoss extends Boss:
	func _init() -> void:
		attack_order = ["a", "b", "c"]
		strength = ["a", "b", "c"]

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	game.start_new()

	# The menu: three skills per element, the first one is the default.
	TestUtil.check(Skills.ids("sand") == ["wall", "shot", "cloak"], "sand skills: wall, shot, cloak")
	TestUtil.check(Skills.ids("wind") == ["push", "blade", "stride"], "wind skills: push, blade, stride")
	TestUtil.check(Skills.ids("lightning") == ["blink", "bolt", "shield"], "lightning skills: blink, bolt, shield")
	TestUtil.check(Skills.info("wind", "blade").name != "" and Skills.info("wind", "blade").desc != "", "every skill has a name and a line of text")
	TestUtil.check(game.skill("sand") == "wall", "no pick yet -> the first skill (skipped chapters still work)")
	game.chosen["sand"] = "shot"
	TestUtil.check(game.skill("sand") == "shot", "a pick is remembered")
	game.start_new()
	TestUtil.check(game.skill("sand") == "wall", "a new game forgets the picks")

	# Set up an arena with Iset and a mage.
	var world := Node2D.new()
	root.add_child(world)
	var arena = load("res://scripts/arena.gd").new()
	world.add_child(arena)
	arena.build(PackedStringArray(MAP))
	var player = load("res://scenes/player.tscn").instantiate()
	player.arena = arena
	world.add_child(player)
	var boss := DummyBoss.new()
	boss.arena = arena
	world.add_child(boss)
	await process_frame
	boss.set_physics_process(false)
	player.set_physics_process(false)
	player.powers = ["sand", "wind", "lightning"]
	boss.global_position = arena.cell_center(Vector2i(14, 2))
	player.global_position = arena.cell_center(Vector2i(4, 2))
	player.facing = Vector2.RIGHT

	# Sand shot: a sand ball of hers that dazes the mage it hits.
	game.chosen["sand"] = "shot"
	TestUtil.check(player.use_power("sand"), "Q uses the picked sand skill")
	var shot = get_nodes_in_group("projectiles")[0]
	TestUtil.check(shot.reflected, "her shot is friendly (hits mages, not her)")
	for i in 90:
		shot._physics_process(1.0 / 60.0)
		if not is_instance_valid(shot) or shot.is_queued_for_deletion():
			break
	TestUtil.check(boss.window_left > 0.0, "the sand shot opens the mage's window")
	TestUtil.check(boss.hit_flash > 0.0, "the mage flashes when her shot hits him")
	TestUtil.check(not player.use_power("sand"), "skills have a cooldown")
	boss.window_left = 0.0

	# Sand cloak: enemy shots near her crumble.
	game.chosen["sand"] = "cloak"
	player.wall_cooldown_left = 0.0
	TestUtil.check(player.use_power("sand"), "sand cloak starts")
	var enemy := Projectile.new()
	enemy.arena = arena
	world.add_child(enemy)
	enemy.launch(player.global_position + Vector2(20, 0), Vector2.LEFT)
	await TestUtil.frames(self, 3)
	player._physics_process(1.0 / 60.0)
	TestUtil.check(not is_instance_valid(enemy) or enemy.is_queued_for_deletion(), "the cloak destroys enemy shots near her")

	# Wind blade: friendly and fast.
	game.chosen["wind"] = "blade"
	TestUtil.check(player.use_power("wind"), "E uses the picked wind skill")
	var blade = get_nodes_in_group("projectiles").filter(func(p): return not p.is_queued_for_deletion())[0]
	TestUtil.check(blade.reflected and blade.speed > 150.0, "a wind blade is a fast friendly shot")
	blade.queue_free()

	# Wind stride: faster and untouchable for a moment.
	game.chosen["wind"] = "stride"
	player.wind_cooldown_left = 0.0
	player.invulnerable_time = 0.0
	TestUtil.check(player.use_power("wind"), "wind stride starts")
	TestUtil.check(player.speed_scale() > 1.5 and player.invulnerable_time > 0.0, "stride: double speed and no damage")

	# Lightning bolt: a bolt from the sky on the mage dazes him.
	game.chosen["lightning"] = "bolt"
	TestUtil.check(player.use_power("lightning"), "R uses the picked lightning skill")
	await create_timer(1.0).timeout
	TestUtil.check(boss.window_left > 0.0, "her bolt on the mage opens his window")
	boss.window_left = 0.0

	# Lightning shield: takes the next hit.
	game.chosen["lightning"] = "shield"
	player.blink_cooldown_left = 0.0
	player.invulnerable_time = 0.0
	player.hp = 3
	TestUtil.check(player.use_power("lightning"), "lightning shield starts")
	player.hurt(1)
	TestUtil.check(player.hp == 3 and not player.shielded, "the shield takes one hit and breaks")
	player.invulnerable_time = 0.0
	player.hurt(1)
	TestUtil.check(player.hp == 2, "the next hit hurts again")

	# The pick screen: three cards, keys 1-3 pick one.
	var pick := SkillPick.new()
	root.add_child(pick)
	var got := [""]
	pick.picked.connect(func(id): got[0] = id)
	pick.open("wind")
	TestUtil.check(pick.cards.size() == 3, "the pick screen shows three cards")
	var space := InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	space.pressed = true
	var right := InputEventKey.new()
	right.physical_keycode = KEY_D
	right.pressed = true
	pick._unhandled_input(space)
	TestUtil.check(pick.visible and got[0] == "", "Space right after it opens picks nothing (the dialogue's last press)")
	pick._opened_msec -= 1000   # the input delay has passed
	TestUtil.check(pick.selected == -1, "no card is highlighted at first")
	pick._unhandled_input(space)
	TestUtil.check(pick.visible and got[0] == "", "Space with no card highlighted picks nothing: she must choose")
	pick._unhandled_input(right)
	pick._unhandled_input(right)
	TestUtil.check(pick.selected == 1, "D moves the highlight (card 2)")
	pick._unhandled_input(space)
	TestUtil.check(got[0] == "blade" and not pick.visible, "Space then picks the highlighted card")
	got[0] = ""
	pick.open("wind")
	pick._opened_msec -= 1000
	pick.choose(2)
	TestUtil.check(got[0] == "stride" and not pick.visible, "choosing card 3 picks wind stride")

	# Later levels: her powers are stronger (shorter cooldowns).
	player.powers = ["sand"]
	var early: float = player.cooldown_for("sand")
	player.powers = ["sand", "wind", "lightning"]
	TestUtil.check(player.cooldown_for("sand") < early, "the more mages she beats, the faster her powers come back")
	# Mouse aim: once the mouse moves, skills fly toward the cursor instead of where she faces.
	player.powers = ["sand", "wind", "lightning"]
	game.chosen["sand"] = "shot"
	player.wall_cooldown_left = 0.0
	player.facing = Vector2.RIGHT
	player.aim_at(player.global_position + Vector2(0, -50))
	for p in get_nodes_in_group("projectiles"):
		p.queue_free()
	await process_frame
	player.use_power("sand")
	var aimed = get_nodes_in_group("projectiles").filter(func(p): return not p.is_queued_for_deletion())[0]
	TestUtil.check(aimed.dir.is_equal_approx(Vector2.UP), "her sand shot flies toward the mouse")
	game.chosen["sand"] = "wall"
	player.wall_cooldown_left = 0.0
	player.use_sand_wall()
	var wall = get_nodes_in_group("sand_walls")[0]
	TestUtil.check(wall.global_position.y < player.global_position.y - 8.0, "the sand wall rises toward the mouse")
	TestUtil.check(player.aim_dir().is_equal_approx(Vector2.UP) and player.show_aim(), "an aim arrow shows where her skills will go")
	TestUtil.check(Fx.tex("ui_skill_%s.png" % game.skill("sand")) != null, "every skill has its own icon")
	var h = load("res://scenes/hud.tscn").instantiate()
	game.chosen["sand"] = "shot"
	player.powers = ["sand"]
	root.add_child(h)
	h.bind(player)
	await process_frame
	var icons: Array = h.get_node("Bar").get_children().filter(func(n): return n is TextureRect and n.texture != null)
	TestUtil.check(icons.any(func(n): return n.texture.resource_path.ends_with("ui_skill_shot.png")), "the HUD shows the picked skill's icon")
	h.queue_free()
	# The sand wall is 3x a tile, and shots hitting its edge are stopped; her own shots pass through.
	for w in get_nodes_in_group("sand_walls"):
		w.free()
	var big := SandWall.new()
	root.add_child(big)
	player.hp = 3
	player.invulnerable_time = 99.0
	player.global_position = arena.cell_center(Vector2i(2, 4))
	var c: Vector2 = arena.cell_center(Vector2i(10, 2))
	big.global_position = c
	await process_frame
	TestUtil.check(SandWall.SIZE == 48.0 and big.get_child(0).shape.size == Vector2(48, 48), "the sand wall is 3 tiles big (48 px)")
	var edge_shot := Projectile.new()
	edge_shot.arena = player.arena
	root.add_child(edge_shot)
	edge_shot.launch(c + Vector2(-50, 18), Vector2.RIGHT)   # 18 px below its centre: still inside the big wall
	var last_x: float = edge_shot.global_position.x
	for k in 40:
		await physics_frame
		if not is_instance_valid(edge_shot) or edge_shot.is_queued_for_deletion():
			break
		last_x = edge_shot.global_position.x
	TestUtil.check(absf(last_x - (c.x - 24.0)) < 8.0, "a shot hitting the wall's edge stops at the wall (x %.0f, wall edge %.0f)" % [last_x, c.x - 24.0])
	TestUtil.check(big.covers(c + Vector2(20, 20), 0.0) and not big.covers(c + Vector2(30, 0), 0.0), "covers() knows the wall's square")
	big.queue_free()
	TestUtil.done(self)
