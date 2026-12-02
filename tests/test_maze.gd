extends SceneTree
## Run: tests/run.sh tests/test_maze.gd

const SMALL := [
	"############",
	"#..........#",
	"#....#.....#",
	"#....#..O..#",
	"############",
]

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true

	# --- Hunter senses on a small map ---
	var world := Node2D.new()
	root.add_child(world)
	var arena = load("res://scripts/arena.gd").new()
	world.add_child(arena)
	arena.build(PackedStringArray(SMALL))
	var player = load("res://scenes/player.tscn").instantiate()
	player.arena = arena
	world.add_child(player)
	var hunter = load("res://scenes/hunter.tscn").instantiate()
	hunter.arena = arena
	world.add_child(hunter)
	await process_frame
	hunter.set_physics_process(false)
	player.set_physics_process(false)

	hunter.global_position = arena.cell_center(Vector2i(1, 1))
	hunter.facing = Vector2.RIGHT
	player.global_position = arena.cell_center(Vector2i(4, 1))   # 48 px straight ahead
	TestUtil.check(hunter.can_see(player.global_position), "hunter sees Nara in front of him")
	hunter.facing = Vector2.LEFT
	TestUtil.check(not hunter.can_see(player.global_position), "hunter can't see behind his back")
	hunter.facing = Vector2.RIGHT
	player.global_position = arena.cell_center(Vector2i(9, 1))   # 128 px: too far
	TestUtil.check(not hunter.can_see(player.global_position), "hunter can't see very far")
	hunter.global_position = arena.cell_center(Vector2i(3, 2))
	player.global_position = arena.cell_center(Vector2i(7, 2))   # wall at (5,2) between
	TestUtil.check(not hunter.can_see(player.global_position), "walls block the hunter's sight")

	player.global_position = arena.cell_center(Vector2i(10, 3))
	hunter.global_position = arena.cell_center(Vector2i(1, 1))
	hunter.hear(arena.cell_center(Vector2i(8, 3)))
	TestUtil.check(hunter.choose_target() == arena.cell_center(Vector2i(8, 3)), "hunter walks to a noise")
	hunter.global_position = arena.cell_center(Vector2i(8, 3))
	hunter.set_physics_process(true)
	await TestUtil.frames(self, 2)
	TestUtil.check(hunter.trapped, "hunter lured onto an open pit falls in")

	# Real physics: a hunter chasing a Nara who stands still must keep grabbing her.
	hunter.trapped = false
	hunter.get_node("Shape").disabled = false
	hunter.sprite.scale = Vector2.ONE
	hunter.global_position = arena.cell_center(Vector2i(1, 1))
	hunter.facing = Vector2.RIGHT
	hunter.noise_target = null
	player.global_position = arena.cell_center(Vector2i(4, 1))
	player.hp = 3
	player.invulnerable_time = 0.0
	hunter.set_physics_process(true)
	player.set_physics_process(true)   # her hurt-timer must count down (no keys pressed: she stands still)
	await TestUtil.frames(self, 360)   # 6 seconds
	player.set_physics_process(false)
	TestUtil.check(player.hp <= 1, "a hunter keeps grabbing a Nara who stands still (hp %d)" % player.hp)

	# A noise he can't reach (inside a wall) is forgotten after a while.
	player.global_position = arena.cell_center(Vector2i(10, 3))
	hunter.global_position = arena.cell_center(Vector2i(3, 2))
	hunter.last_seen = null
	hunter.hear(arena.cell_center(Vector2i(5, 2)))
	await TestUtil.frames(self, 360)
	TestUtil.check(hunter.noise_target == null, "a hunter gives up on a noise he can't reach")
	hunter.set_physics_process(false)

	TestUtil.check(player.collision_mask & Arena.PIT_LAYER != 0, "pits block Nara")
	TestUtil.check(hunter.collision_mask & Arena.PIT_LAYER == 0, "pits don't block hunters")
	world.queue_free()
	await process_frame

	# --- The whole trial ---
	var trial = load("res://scenes/trial_maze.tscn").instantiate()
	trial.skip_dialogue = true
	root.add_child(trial)
	await process_frame
	TestUtil.check(trial.hunters.size() >= 3, "the maze has hunters (%d)" % trial.hunters.size())
	TestUtil.check(not trial.sabotaged, "the shortcut gate starts open")
	trial.player.global_position = trial.arena.cell_center(trial.arena.cells["T"][0])
	await TestUtil.frames(self, 2)
	TestUtil.check(trial.sabotaged, "stepping near the shortcut makes Cassian slam the gate")
	var gate = trial.get_tree().get_nodes_in_group("gates")[0]
	TestUtil.check(gate.closed, "the gate is closed after the sabotage")
	trial.player.hp = 0   # dead Nara can't win
	trial.player.global_position = trial.arena.cell_center(trial.arena.cells["E"][0])
	await TestUtil.frames(self, 2)
	TestUtil.check(not trial.finished, "a dead Nara on the stairs doesn't win")
	trial.player.hp = 3
	await TestUtil.frames(self, 2)
	TestUtil.check(trial.finished, "reaching the stairs finishes the maze")
	TestUtil.check(game.index == 1, "the game moves on after the maze (index %d)" % game.index)
	TestUtil.done(self)
