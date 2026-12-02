extends SceneTree
## Run: tests/run.sh tests/test_ring.gd

const SMALL := [
	"####################",
	"#..................#",
	"#..................#",
	"#..................#",
	"####################",
]

var defeated := 0

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	var world := Node2D.new()
	root.add_child(world)
	var arena = load("res://scripts/arena.gd").new()
	world.add_child(arena)
	arena.build(PackedStringArray(SMALL))
	var player = load("res://scenes/player.tscn").instantiate()
	player.arena = arena
	world.add_child(player)
	var cassian = load("res://scenes/cassian.tscn").instantiate()
	cassian.arena = arena
	world.add_child(cassian)
	var jar = load("res://scripts/jar.gd").new()
	jar.arena = arena
	world.add_child(jar)
	await process_frame
	cassian.set_physics_process(false)
	player.set_physics_process(false)
	cassian.defeated.connect(func(): defeated += 1)

	# Kicking a flask rolls it, and it stops by itself.
	player.global_position = arena.cell_center(Vector2i(2, 2))
	jar.place(arena.cell_center(Vector2i(4, 2)))
	cassian.global_position = arena.cell_center(Vector2i(17, 1))
	jar.kick(Vector2.RIGHT)
	await TestUtil.frames(self, 90)
	var moved: float = jar.global_position.x - arena.cell_center(Vector2i(4, 2)).x
	TestUtil.check(moved > 40.0 and moved <= jar.ROLL_DISTANCE + 1.0, "a kicked flask rolls, then stops (%.0f px)" % moved)

	# A flask exploding next to Cassian hurts him; far away it doesn't.
	jar.place(cassian.global_position + Vector2(-12, 0))
	jar.explode()
	TestUtil.check(cassian.hits_taken == 1, "explosion next to Cassian hits him")
	cassian.invulnerable_time = 0.0
	jar.place(arena.cell_center(Vector2i(2, 3)))
	jar.explode()
	TestUtil.check(cassian.hits_taken == 1, "explosion far from Cassian does nothing to him")

	# Phases: 2 hits each, 3 phases.
	cassian.invulnerable_time = 0.0
	cassian.hit()
	TestUtil.check(cassian.phase == 2, "2 hits -> phase 2 (phase %d)" % cassian.phase)
	for i in 4:
		cassian.invulnerable_time = 0.0
		cassian.hit()
	TestUtil.check(defeated == 1, "6 hits -> Cassian is defeated")

	# Fireballs: hurt Nara, set off flasks.
	var fb = load("res://scripts/fireball.gd").new()
	fb.arena = arena
	world.add_child(fb)
	player.global_position = arena.cell_center(Vector2i(10, 2))
	player.invulnerable_time = 0.0
	var hp_before: int = player.hp
	fb.launch(arena.cell_center(Vector2i(7, 2)), Vector2.RIGHT)
	await TestUtil.frames(self, 40)
	TestUtil.check(player.hp == hp_before - 1, "a fireball burns Nara")
	jar.place(arena.cell_center(Vector2i(14, 1)))
	var fb2 = load("res://scripts/fireball.gd").new()
	fb2.arena = arena
	world.add_child(fb2)
	fb2.launch(arena.cell_center(Vector2i(11, 1)), Vector2.RIGHT)
	await TestUtil.frames(self, 40)
	TestUtil.check(jar.exploded, "a fireball that hits a flask makes it explode")
	world.queue_free()
	await process_frame

	# The whole trial.
	var trial = load("res://scenes/trial_ring.tscn").instantiate()
	trial.skip_dialogue = true
	root.add_child(trial)
	await process_frame
	TestUtil.check(trial.get_tree().get_nodes_in_group("jars").size() >= 4, "the ring has flasks")
	TestUtil.check(not trial.player.throw_at(Vector2(100, 100)), "no stone throwing in the ring")
	trial.cassian.defeated.emit()
	await process_frame
	TestUtil.check(trial.finished, "beating Cassian finishes the trial")
	TestUtil.check(game.index == 1, "the game moves on after the ring")
	TestUtil.done(self)
