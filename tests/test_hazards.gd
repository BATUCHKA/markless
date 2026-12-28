extends SceneTree
## Run: tests/run.sh tests/test_hazards.gd
## Floor lines (sand spikes, fire line) and rings (sandstorm closing in, fire burst growing out).

const MAP := [
	"####################",
	"#..................#",
	"#..................#",
	"#.......#..........#",
	"#..................#",
	"#..................#",
	"####################",
]

var arena
var world: Node2D
var player

func _initialize() -> void:
	root.get_node("Game").dry_run = true
	world = Node2D.new()
	root.add_child(world)
	arena = load("res://scripts/arena.gd").new()
	world.add_child(arena)
	arena.build(PackedStringArray(MAP))
	player = load("res://scenes/player.tscn").instantiate()
	player.arena = arena
	world.add_child(player)
	await process_frame
	player.set_physics_process(false)

	# cells_toward: a straight line of floor cells, stopping at walls.
	var line := HazardLine.cells_toward(arena, arena.cell_center(Vector2i(2, 3)), arena.cell_center(Vector2i(15, 3)), 10)
	TestUtil.check(line.size() > 0 and line[0] == Vector2i(3, 3), "cells_toward starts next to the attacker (%s)" % [line])
	TestUtil.check(not line.has(Vector2i(8, 3)) and not line.has(Vector2i(9, 3)), "cells_toward stops at walls")
	var long := HazardLine.cells_toward(arena, arena.cell_center(Vector2i(2, 1)), arena.cell_center(Vector2i(18, 1)), 5)
	TestUtil.check(long.size() == 5, "cells_toward gives at most `length` cells")

	# A line: warning first (harmless), then it hurts once.
	player.global_position = arena.cell_center(Vector2i(4, 1))
	var h := HazardLine.new()
	world.add_child(h)
	h.setup(arena, [Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1)] as Array[Vector2i], Color.ORANGE, 0.6, 0.6)
	await TestUtil.frames(self, 20)
	TestUtil.check(player.hp == 3, "a hazard line only hurts after its warning")
	await TestUtil.frames(self, 30)
	TestUtil.check(player.hp == 2, "a hazard line hurts when active (hp %d)" % player.hp)
	player.invulnerable_time = 0.0
	await TestUtil.frames(self, 20)
	TestUtil.check(player.hp == 2, "a hazard line hurts once")
	await TestUtil.frames(self, 30)
	TestUtil.check(not is_instance_valid(h), "a hazard line goes away afterwards")

	# Fire lines can be blown out; sand spikes cannot.
	var fire := HazardLine.new()
	world.add_child(fire)
	fire.setup(arena, [Vector2i(10, 5)] as Array[Vector2i], Color.RED, 0.6, 0.6, true)
	fire.extinguish()
	await process_frame
	TestUtil.check(not is_instance_valid(fire), "a fire line can be blown out")
	var spikes := HazardLine.new()
	world.add_child(spikes)
	spikes.setup(arena, [Vector2i(10, 5)] as Array[Vector2i], Color.ORANGE, 0.6, 0.6, false)
	spikes.extinguish()
	await process_frame
	TestUtil.check(is_instance_valid(spikes), "sand spikes cannot be blown out")
	spikes.queue_free()

	# A closing ring: hurts outside the gap, safe in the gap, safe while dashing.
	var centre: Vector2 = arena.cell_center(Vector2i(10, 3))
	player.invulnerable_time = 0.0
	player.hp = 3
	player.global_position = centre + Vector2(40, 0)          # angle 0
	var ring := RingWave.new()
	world.add_child(ring)
	ring.setup(centre, 100.0, 0.0, 1.0, PI)                    # gap on the left
	await TestUtil.frames(self, 70)
	TestUtil.check(player.hp == 2, "a closing ring hurts outside the gap (hp %d)" % player.hp)
	TestUtil.check(not is_instance_valid(ring), "the ring is gone when it ends")

	player.invulnerable_time = 0.0
	player.global_position = centre + Vector2(-40, 0)         # angle PI, in the gap
	ring = RingWave.new()
	world.add_child(ring)
	ring.setup(centre, 100.0, 0.0, 1.0, PI)
	await TestUtil.frames(self, 70)
	TestUtil.check(player.hp == 2, "standing in the gap is safe")

	player.global_position = centre + Vector2(40, 0)
	ring = RingWave.new()
	world.add_child(ring)
	ring.setup(centre, 100.0, 0.0, 1.0, PI)
	player.invulnerable_time = 5.0                             # as if dashing through
	await TestUtil.frames(self, 70)
	TestUtil.check(player.hp == 2, "dashing through the ring is safe")

	# A growing ring (fire burst) hurts on its way out.
	player.invulnerable_time = 0.0
	player.global_position = centre + Vector2(0, 30)           # angle PI/2
	ring = RingWave.new()
	world.add_child(ring)
	ring.setup(centre, 0.0, 120.0, 1.0, -PI / 2)
	await TestUtil.frames(self, 70)
	TestUtil.check(player.hp == 1, "a growing ring hurts on its way out (hp %d)" % player.hp)
	TestUtil.done(self)
