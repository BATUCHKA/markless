extends SceneTree
## Run: tests/run.sh tests/test_pit.gd

const SMALL := [
	"##########",
	"#........#",
	"#..S.....#",
	"#........#",
	"##########",
]

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true

	# --- Hound decisions (choose_target) on a small map ---
	var world := Node2D.new()
	root.add_child(world)
	var arena = load("res://scripts/arena.gd").new()
	world.add_child(arena)
	arena.build(PackedStringArray(SMALL))
	var player = load("res://scenes/player.tscn").instantiate()
	player.arena = arena
	world.add_child(player)
	var hound = load("res://scenes/hound.tscn").instantiate()
	hound.arena = arena
	world.add_child(hound)
	await process_frame
	hound.set_physics_process(false)
	player.set_physics_process(false)

	hound.global_position = arena.cell_center(Vector2i(1, 1))
	player.global_position = arena.cell_center(Vector2i(3, 1))  # 32 px away: in sight
	TestUtil.check(hound.choose_target() == player.global_position, "hound chases the player it can see")
	player.global_position = arena.cell_center(Vector2i(8, 3))  # far away
	TestUtil.check(hound.choose_target() == null, "hound with nothing to chase stays put")
	hound.hear(arena.cell_center(Vector2i(6, 3)))
	TestUtil.check(hound.choose_target() == arena.cell_center(Vector2i(6, 3)), "hound runs to a noise it heard")
	player.global_position = arena.cell_center(Vector2i(2, 1))
	TestUtil.check(hound.choose_target() == player.global_position, "seeing the player beats a noise")

	# --- Hound lured onto spikes falls in ---
	player.global_position = arena.cell_center(Vector2i(8, 3))
	hound.noise_target = null
	hound.global_position = arena.cell_center(Vector2i(1, 2))
	hound.set_physics_process(true)
	Lure.make(self, arena.cell_center(Vector2i(3, 2)), 96)
	await TestUtil.frames(self, 120)
	TestUtil.check(hound.trapped, "hound lured onto spikes is trapped")
	world.queue_free()
	await process_frame

	# --- The real trial ---
	var trial = load("res://scenes/trial_pit.tscn").instantiate()
	trial.skip_dialogue = true
	root.add_child(trial)
	await TestUtil.frames(self, 3)
	var hounds: Array = trial.active_hounds()
	TestUtil.check(hounds.size() == 2, "wave 1 has 2 hounds (got %d)" % hounds.size())

	# Pen: hound standing in the pen is caged when the lever closes the gate.
	var pen_cell: Vector2i = trial.arena.cells["p"][0]
	hounds[0].set_physics_process(false)
	hounds[0].global_position = trial.arena.cell_center(pen_cell)
	trial.lever.interact()
	await TestUtil.frames(self, 2)
	TestUtil.check(hounds[0].trapped, "hound in the pen is caged when the lever is pulled")
	TestUtil.check(trial.gates_closed(), "lever closes the gates")

	hounds[1].fall()
	await TestUtil.frames(self, 3)
	TestUtil.check(trial.wave == 1, "all wave-1 hounds trapped -> wave 2 (wave index %d)" % trial.wave)
	TestUtil.check(trial.active_hounds().size() == 3, "wave 2 has 3 hounds")
	TestUtil.check(not trial.gates_closed(), "gates reopen for the next wave")

	# Restart resets everything.
	trial.player.hurt(1)
	trial.player.stones = 0
	trial.queue_free()
	await process_frame
	var again = load("res://scenes/trial_pit.tscn").instantiate()
	again.skip_dialogue = true
	root.add_child(again)
	await TestUtil.frames(self, 3)
	TestUtil.check(again.player.hp == 3 and again.player.stones == 3, "restart resets HP and stones")
	TestUtil.check(again.wave == 0 and not again.gates_closed(), "restart resets wave and gates")
	again.queue_free()

	# Title and ending screens load.
	TestUtil.check(load("res://scenes/title.tscn") != null, "title scene exists")
	TestUtil.check(load("res://scenes/to_be_continued.tscn") != null, "to-be-continued scene exists")
	quit(TestUtil.fails)
