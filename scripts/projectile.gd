class_name Projectile
extends Node2D
## A shot that flies straight: sand ball, wind blade, gust, fireball.
## Hurts and/or pushes Iset, dies on walls and on her sand wall, and can be blown back
## (wind push) to stun the boss that sent it.

const TEX := preload("res://assets/dungeon/fireball.png")
const HIT_RADIUS := 7.0
const BLOCK_RADIUS := 10.0
const FRIENDLY_RADIUS := 14.0       # her own shots hit a mage a little more easily

var arena: Arena
var dir := Vector2.RIGHT
var speed := 110.0
var damage := 1
var push := 0.0                     # knockback in px on hit (gusts)
var hit_radius := HIT_RADIUS        # gusts are wider
var texture: Texture2D = TEX        # 3-frame strip
var tint := Color.WHITE
var source: Node                    # the boss that sent it
var stun_source_on_block := false   # gusts: blocked by a sand wall -> the sender is stunned
var reflected := false
var face_dir := false              # art points right: rotate it along the flight (blades, gusts, bolts)

var sprite := Sprite2D.new()
var anim := 0.0

func _ready() -> void:
	add_to_group("projectiles")
	sprite.texture = texture
	sprite.hframes = 3
	sprite.modulate = tint
	sprite.z_index = 4
	add_child(sprite)

func launch(from: Vector2, direction: Vector2) -> void:
	global_position = from
	dir = direction.normalized()
	_face()

## Wind push: fly back the way it came. A reflected shot only harms bosses (by stunning them).
func reflect() -> void:
	dir = -dir
	reflected = true
	_face()

func _face() -> void:
	if face_dir:
		sprite.rotation = dir.angle()
	else:
		sprite.flip_h = dir.x < 0.0

func _physics_process(delta: float) -> void:
	global_position += dir * speed * delta
	anim += delta * 12.0
	sprite.frame = int(anim) % 3
	if arena == null or arena.blocks_sight(global_position):
		queue_free()
		return
	if not reflected and _hits_wall():   # her own shots fly through her wall
		if stun_source_on_block and is_instance_valid(source):
			source.stun()
		queue_free()
		return
	if reflected:
		var boss := _near("bosses", FRIENDLY_RADIUS)
		if boss:
			boss.take_hit(Boss.SKILL_DAMAGE)
			queue_free()
		return
	var player := _near("player", hit_radius)
	if player:
		if damage > 0:
			player.hurt(damage)
		if push > 0.0 and player.has_method("knock"):
			player.knock(dir * push)
		queue_free()

## A sand wall here? Big walls (SandWall) by their square; anything else by BLOCK_RADIUS.
func _hits_wall() -> bool:
	for w in get_tree().get_nodes_in_group("sand_walls"):
		if w.has_method("covers"):
			if w.covers(global_position, 2.0):
				return true
		elif w is Node2D and w.global_position.distance_to(global_position) < BLOCK_RADIUS:
			return true
	return false

## First node of `group` within `radius`, or null.
func _near(group: String, radius: float) -> Node2D:
	for n in get_tree().get_nodes_in_group(group):
		if n is Node2D and n.global_position.distance_to(global_position) < radius:
			return n
	return null
