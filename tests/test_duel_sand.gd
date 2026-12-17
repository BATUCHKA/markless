extends SceneTree
## Run: tests/run.sh tests/test_duel_sand.gd
## Trial 1: the duel against the Sand noble.

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	game.index = 1
	game.duel_points = 0
	var trial = load("res://scenes/trial_sand.tscn").instantiate()
	trial.skip_dialogue = true
	root.add_child(trial)
	await process_frame
	var boss = trial.boss
	var player = trial.player
	TestUtil.check(player != null and boss != null and boss.is_in_group("bosses"), "the sand duel spawns Iset and the sand noble")
	TestUtil.check(boss.attack_order == ["shot", "spikes", "storm"], "sand noble: 1.0 s keys, points shot -> spikes -> storm")
	TestUtil.check(trial.hud.get_node("Objective").text == "Шидтэний амь: 6/6", "objective shows the points")
	TestUtil.check(trial.arena.rows[0].length() * Arena.TILE > 320 and trial.arena.rows.size() * Arena.TILE > 180, "the duel arena is bigger than the screen (colosseum)")
	var art: Array = trial.arena.get_children().filter(func(n): return n is Sprite2D).map(func(n): return n.texture.resource_path.get_file())
	TestUtil.check(art.has("colo_sand_1.png") and art.has("colo_wall.png") and art.any(func(f): return f.begins_with("colo_stands_")), "the duel arena uses colosseum art: sand floor, wall, crowd stands")
	TestUtil.check(art.has("colo_emperor_box.png") and art.has("colo_gate_closed.png") and art.has("colo_banner_sand.png"), "the colosseum has the emperor's box, a gate and element banners")
	TestUtil.check(art.has("colo_statue.png") or art.has("colo_brazier.png"), "the columns are statues / braziers")
	var cam := player.get_node_or_null("Camera") as Camera2D
	TestUtil.check(cam != null and cam.enabled, "the camera follows Iset")
	TestUtil.check(cam.limit_right == trial.arena.rows[0].length() * Arena.TILE and cam.limit_bottom >= trial.arena.rows.size() * Arena.TILE, "the camera stays inside the arena")
	boss.set_physics_process(false)
	player.set_physics_process(false)

	boss._perform("shot")
	await process_frame
	TestUtil.check(get_nodes_in_group("projectiles").size() == 1, "the sand noble's first attack is a sand shot")
	for p in get_nodes_in_group("projectiles"):
		p.queue_free()

	boss._perform("spikes")
	await process_frame
	TestUtil.check(get_nodes_in_group("hazards").size() == 1, "spikes make a hazard line toward Iset")

	# The storm is the big attack: when it ends, the noble is open.
	player.invulnerable_time = 99.0
	boss.set_physics_process(true)
	boss._current_attack = "storm"
	boss._busy_left = boss._perform("storm")
	await create_timer(boss._busy_left + 0.3).timeout
	TestUtil.check(boss.window_left == 0.0, "the storm does not leave him tired: only a struck point stuns")
	boss.set_physics_process(false)
	TestUtil.check(not get_nodes_in_group("quicksand").is_empty(), "the storm leaves quicksand (see test_sand_gimmick)")
	for q in get_nodes_in_group("quicksand"):
		q.sink()   # off his sand: the rest of this test strikes him directly

	# Dying starts the fight over.
	_close_point(boss, player)
	TestUtil.check(boss.points_closed == 1 and trial.hud.get_node("Objective").text == "Шидтэний амь: 5/6", "a strike takes 1 HP and the HUD follows")
	trial._on_player_died()
	TestUtil.check(game.duel_points == 0 and game.duel_damage == 0, "dying starts the fight over: the mage is back to full HP")

	for i in 20:   # strike until his HP is gone
		if boss.beaten:
			break
		_close_point(boss, player)
	await create_timer(Boss.ABSORB_TIME + 0.3).timeout
	TestUtil.check(trial.finished, "strikes until his HP is gone win the duel")
	TestUtil.check(game.index == 2, "the game moves on after the sand duel")
	TestUtil.check(game.chosen.get("sand") == "wall" and trial.pick != null, "after the win she picks a sand skill")
	TestUtil.done(self)

func _close_point(boss, player) -> void:
	boss.daze_left = 0.0   # the daze of the last strike has worn off
	player.global_position = boss.global_position + Vector2(10, 0)
	player.strike()
	TestUtil.ring(boss.prompt)
