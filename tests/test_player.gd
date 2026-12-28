extends SceneTree
## Run: tests/run.sh tests/test_player.gd

const MAP := [
	"##########",
	"#P.......#",
	"#........#",
	"##########",
]

func _initialize() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var arena = load("res://scripts/arena.gd").new()
	world.add_child(arena)
	arena.build(PackedStringArray(MAP))
	TestUtil.check(arena.char_at(arena.cell_center(Vector2i(0, 0))) == "#", "arena knows wall cell")

	var player = load("res://scenes/player.tscn").instantiate()
	player.arena = arena
	world.add_child(player)
	player.global_position = arena.player_start
	await TestUtil.frames(self, 2)
	TestUtil.check(player.hp == 3, "player starts with 3 HP")

	# Dash into the left wall: must not end up inside it.
	player.global_position = arena.cell_center(Vector2i(1, 2))
	player.dash(Vector2.LEFT)
	await TestUtil.frames(self, 15)
	TestUtil.check(player.global_position.x >= 16.0, "dash into wall stops at the wall (x=%.1f)" % player.global_position.x)

	# Two hits in the same moment only count once (short invulnerability).
	player.hurt(1)
	player.hurt(1)
	TestUtil.check(player.hp == 2, "two hits at once only cost 1 HP (hp=%d)" % player.hp)

	# HUD shows HP and the objective.
	var hud = load("res://scenes/hud.tscn").instantiate()
	root.add_child(hud)
	await process_frame
	hud.bind(player)
	hud.set_objective("Цэг: 0/3")
	TestUtil.check(hud.hearts_full() == 2, "HUD shows 2 full hearts (got %d)" % hud.hearts_full())
	TestUtil.check(not hud.has_node("Bar/Stones"), "HUD has no stone counter any more")
	TestUtil.check(hud.get_node("Objective").text == "Цэг: 0/3", "HUD shows objective")

	# Powers: sand wall (Q) and wind push (E), only after absorbing them.
	player.global_position = arena.cell_center(Vector2i(3, 1))
	player.facing = Vector2.RIGHT
	player.powers = []
	TestUtil.check(not player.use_sand_wall(), "no sand wall before absorbing sand")
	player.powers = ["sand"]
	TestUtil.check(player.use_sand_wall(), "sand wall after absorbing sand")
	await process_frame
	TestUtil.check(get_nodes_in_group("sand_walls").size() == 1, "one sand wall stands")
	TestUtil.check(not player.use_sand_wall(), "sand wall has a cooldown")
	await TestUtil.frames(self, 200)   # > 3 s at 60 fps
	TestUtil.check(get_nodes_in_group("sand_walls").is_empty(), "sand wall crumbles after 3 s")
	player.invulnerable_time = 0.0
	player.dash_cooldown_left = 0.0
	var hp_before: int = player.hp
	player.dash(Vector2.RIGHT)
	player.hurt(1)
	TestUtil.check(player.hp == hp_before, "dashing makes her briefly untouchable")
	TestUtil.check(not player.strike(), "strike with no boss around does nothing")
	player.powers = ["sand"]
	TestUtil.check(not player.use_wind_push(), "no wind push before absorbing wind")
	player.powers = ["sand", "wind"]
	player.global_position = arena.cell_center(Vector2i(3, 1))
	player.facing = Vector2.RIGHT
	var shot := Projectile.new()
	shot.arena = arena
	world.add_child(shot)
	shot.launch(player.global_position + Vector2(30, 0), Vector2.LEFT)
	TestUtil.check(player.use_wind_push() and shot.reflected, "wind push sends a shot back")
	var behind := Projectile.new()
	behind.arena = arena
	world.add_child(behind)
	behind.launch(player.global_position + Vector2(-30, 0), Vector2.RIGHT)
	player.wind_cooldown_left = 0.0
	player.use_wind_push()
	TestUtil.check(not behind.reflected, "wind push only blows forward")
	shot.queue_free()
	behind.queue_free()
	player.wall_cooldown_left = 0.0

	# Lightning blink (R): 3 tiles ahead, stops before walls, untouchable while it flashes.
	TestUtil.check(not player.use_blink(), "no blink before absorbing lightning")
	player.powers = ["sand", "wind", "lightning"]
	player.global_position = arena.cell_center(Vector2i(3, 1))
	player.facing = Vector2.RIGHT
	var from: Vector2 = player.global_position
	player.invulnerable_time = 0.0
	TestUtil.check(player.use_blink(), "blink works once lightning is absorbed")
	TestUtil.check(is_equal_approx(player.global_position.x - from.x, player.BLINK_DISTANCE), "blink jumps 3 tiles ahead")
	TestUtil.check(player.invulnerable_time > 0.0, "blink makes her briefly untouchable")
	TestUtil.check(not player.use_blink(), "blink has a cooldown")
	player.blink_cooldown_left = 0.0
	player.facing = Vector2.LEFT
	player.use_blink()
	player.blink_cooldown_left = 0.0
	player.use_blink()
	TestUtil.check(player.global_position.x >= 16.0, "blink never ends inside a wall")
	player.global_position = from
	var start: Vector2 = player.global_position
	player.knock(Vector2(-200, 0))
	TestUtil.check(player.global_position.x >= 16.0 and player.global_position.x < start.x, "knock pushes her but never into a wall")

	var died := [false]
	player.died.connect(func(): died[0] = true)
	player.invulnerable_time = 0.0
	player.dash_left = 0.0   # physics is off here: end the earlier dash (a hit mid-dash is a perfect dodge)
	player.hurt(2)
	TestUtil.check(died[0], "HP 0 emits died")
	TestUtil.done(self)
