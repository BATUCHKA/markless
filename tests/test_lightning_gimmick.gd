extends SceneTree
## Run: tests/run.sh tests/test_lightning_gimmick.gd
## The lightning noble's gimmick, "charged ground": bolts charge the floor; standing on it hurts,
## a perfect strike / counter from it takes the charge (double Хоосон Сав, longer stun).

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

	# A sky bolt that hits the floor charges its cell.
	var spot: Vector2 = player.global_position + Vector2(48, 0)
	var bolt := LightningStrike.new()
	bolt.arena = arena
	trial.add_child(bolt)
	bolt.global_position = spot
	bolt._physics_process(LightningStrike.WARN + 0.01)
	TestUtil.check(ChargedTile.at(self, spot) != null, "a sky bolt leaves its floor cell charged")
	TestUtil.check(get_nodes_in_group("charged_tiles").size() == 1, "one charged tile per bolt")
	var tile: ChargedTile = ChargedTile.at(self, spot)
	TestUtil.check(tile.sprite != null or Fx.tex("fx_charged_tile.png") == null, "the charged tile uses its art (when it exists)")
	ChargedTile.spawn(trial, arena, arena.cell_of(spot))
	TestUtil.check(get_nodes_in_group("charged_tiles").size() == 1, "a second bolt on the same cell renews it, no duplicate")

	# The boss's own sky attack hands its bolts the arena.
	boss._sky(player.global_position)
	await process_frame
	var bolts := get_nodes_in_group("hazards").filter(func(n): return n is LightningStrike and n != bolt)
	TestUtil.check(not bolts.is_empty() and bolts.all(func(b): return b.arena == arena), "his sky bolts can charge the floor")
	for b in bolts:
		b.queue_free()

	# Standing on charged ground too long hurts; dashing across does not.
	player.invulnerable_time = 0.0
	player.hp = 3
	player.global_position = spot
	player.dash_left = 0.0
	player._charged_ground(ChargedTile.STAND_LIMIT * 0.6)
	TestUtil.check(player.hp == 3, "a moment on charged ground is safe")
	player._charged_ground(ChargedTile.STAND_LIMIT * 0.6)
	TestUtil.check(player.hp == 2, "standing on it for %.1f s hurts" % ChargedTile.STAND_LIMIT)
	player.invulnerable_time = 0.0
	player.dash_left = 0.1
	player._on_charge = 0.0
	player._charged_ground(ChargedTile.STAND_LIMIT * 2.0)
	TestUtil.check(player.hp == 2, "dashing across charged ground is safe")
	player.dash_left = 0.0
	player.global_position = spot + Vector2(0, 40)
	player._charged_ground(ChargedTile.STAND_LIMIT * 0.9)
	TestUtil.check(player._on_charge == 0.0, "stepping off resets the count")
	player.invulnerable_time = 99.0
	player.hp = 3

	# A perfect strike from charged ground: the charge flows into her.
	boss.global_position = spot + Vector2(10, 0)
	player.global_position = spot
	player.vessel = 0.0
	TestUtil.check(player.strike() and boss.prompt.active, "a strike from charged ground starts the ring")
	TestUtil.ring(boss.prompt, "perfect")
	TestUtil.check(is_equal_approx(player.vessel, 2.0 * player.VESSEL_GAIN["perfect"]), "a charged perfect strike fills Хоосон Сав twice as much")
	TestUtil.check(is_equal_approx(boss.daze_left, Boss.DAZE_TIME * ChargedTile.CHARGED_DAZE), "and stuns him %.1fx longer" % ChargedTile.CHARGED_DAZE)
	TestUtil.check(ChargedTile.at(self, spot) == null, "the charge is used up")
	TestUtil.check(player.charge_glow_left > 0.0, "Iset glows with the charge")
	TestUtil.check(player._charged_fx != null or Fx.tex("iset_charged.png") == null, "the charged art shows on her (when it exists)")
	Engine.time_scale = 1.0

	# A good (not perfect) strike from charged ground does not take it.
	ChargedTile.spawn(trial, arena, arena.cell_of(spot))
	boss.daze_left = 0.0
	boss.strike_cooldown_left = 0.0
	player.global_position = spot
	boss.global_position = spot + Vector2(10, 0)
	player.vessel = 0.0
	player.strike()
	TestUtil.ring(boss.prompt, "good")
	TestUtil.check(is_equal_approx(player.vessel, player.VESSEL_GAIN["good"]) and is_equal_approx(boss.daze_left, Boss.DAZE_TIME), "a good strike gets no charge")
	TestUtil.check(ChargedTile.at(self, spot) != null, "the tile stays")

	# A perfect strike off charged ground is the normal one.
	for c in get_nodes_in_group("charged_tiles"):
		c.drain()
	boss.daze_left = 0.0
	player.global_position = boss.global_position + Vector2(10, 0)
	player.vessel = 0.0
	player.strike()
	TestUtil.ring(boss.prompt, "perfect")
	TestUtil.check(is_equal_approx(player.vessel, player.VESSEL_GAIN["perfect"]) and is_equal_approx(boss.daze_left, Boss.DAZE_TIME), "off charged ground a perfect strike is the usual one")
	Engine.time_scale = 1.0

	# Charged tiles fade.
	var last := ChargedTile.spawn(trial, arena, arena.cell_of(spot))
	last._physics_process(ChargedTile.LIFE + 0.1)
	await process_frame
	TestUtil.check(get_nodes_in_group("charged_tiles").is_empty(), "charged ground fades after %.0f s" % ChargedTile.LIFE)
	TestUtil.done(self)
