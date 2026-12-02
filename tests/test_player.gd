extends SceneTree
## Run: tests/run.sh tests/test_player.gd

const MAP := [
	"##########",
	"#P.....R.#",
	"#........#",
	"##########",
]

func _initialize() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var arena = load("res://scripts/arena.gd").new()
	world.add_child(arena)
	arena.build(PackedStringArray(MAP))
	TestUtil.check(arena.char_at(arena.cell_center(Vector2i(7, 1))) == "R", "arena knows rubble cell")
	TestUtil.check(arena.char_at(arena.cell_center(Vector2i(0, 0))) == "#", "arena knows wall cell")

	var player = load("res://scenes/player.tscn").instantiate()
	player.arena = arena
	world.add_child(player)
	player.global_position = arena.player_start
	await TestUtil.frames(self, 2)
	TestUtil.check(player.hp == 3 and player.stones == 3, "player starts with 3 HP and 3 stones")

	# Dash into the left wall: must not end up inside it.
	player.global_position = arena.cell_center(Vector2i(1, 2))
	player.dash(Vector2.LEFT)
	await TestUtil.frames(self, 15)
	TestUtil.check(player.global_position.x >= 16.0, "dash into wall stops at the wall (x=%.1f)" % player.global_position.x)

	# Throwing a stone makes noise near where it lands.
	var near = load("res://tests/dummy_listener.gd").new()
	var far = load("res://tests/dummy_listener.gd").new()
	world.add_child(near)
	world.add_child(far)
	player.global_position = arena.cell_center(Vector2i(1, 1))
	near.global_position = arena.cell_center(Vector2i(4, 2))
	far.global_position = Vector2(2000, 2000)
	TestUtil.check(player.throw_at(arena.cell_center(Vector2i(4, 1))), "throw works with stones left")
	TestUtil.check(player.stones == 2, "throwing uses one stone")
	await TestUtil.frames(self, 40)
	TestUtil.check(near.heard_at != null, "listener near the landing spot hears the stone")
	TestUtil.check(far.heard_at == null, "far listener hears nothing")

	player.stones = 0
	TestUtil.check(not player.throw_at(Vector2(50, 20)), "no stones -> cannot throw")

	# Rubble refills stones (infinite supply keeps trials winnable).
	player.global_position = arena.cell_center(Vector2i(7, 1))
	await TestUtil.frames(self, 3)
	TestUtil.check(player.stones == player.MAX_STONES, "standing on rubble refills stones")

	# Two hits in the same moment only count once (short invulnerability).
	player.hurt(1)
	player.hurt(1)
	TestUtil.check(player.hp == 2, "two hits at once only cost 1 HP (hp=%d)" % player.hp)

	# HUD shows HP, stones and the objective.
	var hud = load("res://scenes/hud.tscn").instantiate()
	root.add_child(hud)
	await process_frame
	hud.bind(player)
	hud.set_objective("Trap the hounds")
	TestUtil.check(hud.hearts_full() == 2, "HUD shows 2 full hearts (got %d)" % hud.hearts_full())
	TestUtil.check(hud.get_node("Bar/Stones").text == "x%d" % player.stones, "HUD shows stone count (%s)" % hud.get_node("Bar/Stones").text)
	TestUtil.check(hud.get_node("Objective").text == "Trap the hounds", "HUD shows objective")

	var died := [false]
	player.died.connect(func(): died[0] = true)
	player.invulnerable_time = 0.0
	player.hurt(2)
	TestUtil.check(died[0], "HP 0 emits died")
	quit(TestUtil.fails)
