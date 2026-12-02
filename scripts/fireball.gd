extends Node2D
## Cassian's fireball. Flies straight. Burns Nara, sets off flasks, dies on walls.

const SPEED := 110.0
const TEX := preload("res://assets/dungeon/fireball.png")

var arena: Arena
var dir := Vector2.RIGHT
var sprite := Sprite2D.new()
var anim := 0.0

func _ready() -> void:
	sprite.texture = TEX
	sprite.hframes = 3
	sprite.z_index = 4
	add_child(sprite)

func launch(from: Vector2, direction: Vector2) -> void:
	global_position = from
	dir = direction.normalized()

func _physics_process(delta: float) -> void:
	global_position += dir * SPEED * delta
	anim += delta * 12.0
	sprite.frame = int(anim) % 3
	if arena.blocks_sight(global_position):
		queue_free()
		return
	for jar in get_tree().get_nodes_in_group("jars"):
		if not jar.exploded and jar.global_position.distance_to(global_position) < 9.0:
			jar.explode()
			queue_free()
			return
	var player = get_tree().get_first_node_in_group("player")
	if player and player.global_position.distance_to(global_position) < 7.0:
		player.hurt(1)
		queue_free()
