extends SceneTree
## Run: tests/run.sh tests/test_projectile.gd
## The shared shot every element uses (sand ball, wind blade, gust, fireball).

const SMALL := [
	"####################",
	"#..................#",
	"#..................#",
	"#..................#",
	"####################",
]

class StubBoss extends Node2D:
	var stunned := 0
	func stun() -> void:
		stunned += 1
	func take_hit(_amount := 1) -> void:   # a reflected / friendly shot: dazed (and hurt)
		stunned += 1

var arena
var world: Node2D

func _initialize() -> void:
	root.get_node("Game").dry_run = true
	world = Node2D.new()
	root.add_child(world)
	arena = load("res://scripts/arena.gd").new()
	world.add_child(arena)
	arena.build(PackedStringArray(SMALL))
	var player = load("res://scenes/player.tscn").instantiate()
	player.arena = arena
	world.add_child(player)
	await process_frame
	player.set_physics_process(false)
	player.global_position = arena.cell_center(Vector2i(10, 2))

	# Hits the player.
	var p := _shot(arena.cell_center(Vector2i(7, 2)), Vector2.RIGHT)
	await TestUtil.frames(self, 40)
	TestUtil.check(player.hp == 2, "a projectile hurts the player (hp %d)" % player.hp)
	TestUtil.check(not is_instance_valid(p), "a projectile is gone after hitting")

	# Dies on a wall.
	player.global_position = arena.cell_center(Vector2i(10, 3))
	var w := _shot(arena.cell_center(Vector2i(10, 1)), Vector2.UP)
	await TestUtil.frames(self, 60)
	TestUtil.check(not is_instance_valid(w), "a projectile dies on a wall")

	# Reflected: stuns the boss, never hurts it, never hurts the player on the way.
	var boss := StubBoss.new()
	boss.add_to_group("bosses")
	world.add_child(boss)
	boss.global_position = arena.cell_center(Vector2i(16, 2))
	var r := _shot(arena.cell_center(Vector2i(12, 2)), Vector2.LEFT)
	r.reflect()
	TestUtil.check(r.reflected and r.dir == Vector2.RIGHT, "reflect() turns the shot around")
	await TestUtil.frames(self, 60)
	TestUtil.check(boss.stunned == 1 and not is_instance_valid(r), "a reflected projectile stuns the boss, does not hurt it")

	# A sand wall stops it.
	player.global_position = arena.cell_center(Vector2i(10, 2))
	player.invulnerable_time = 0.0
	var wall := Node2D.new()
	wall.add_to_group("sand_walls")
	world.add_child(wall)
	wall.global_position = arena.cell_center(Vector2i(8, 2))
	var s := _shot(arena.cell_center(Vector2i(5, 2)), Vector2.RIGHT)
	await TestUtil.frames(self, 60)
	TestUtil.check(player.hp == 2 and not is_instance_valid(s), "a sand wall stops a projectile")

	# A gust blocked by a sand wall stuns whoever sent it.
	var g := _shot(arena.cell_center(Vector2i(5, 2)), Vector2.RIGHT)
	g.damage = 0
	g.push = 48.0
	g.stun_source_on_block = true
	g.source = boss
	await TestUtil.frames(self, 60)
	TestUtil.check(boss.stunned == 2, "a blocked gust stuns its source")
	TestUtil.done(self)

func _shot(from: Vector2, dir: Vector2) -> Projectile:
	var p := Projectile.new()
	p.arena = arena
	world.add_child(p)
	p.launch(from, dir)
	return p
