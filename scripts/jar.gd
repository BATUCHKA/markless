class_name Jar
extends Node2D
## Fire flask (Trial 3). Nara kicks it with E and it rolls away from her.
## Fire makes it explode: anyone close is hit — including Cassian.
## After exploding it comes back at its home spot, so the fight can never get stuck.

const ROLL_SPEED := 150.0
const ROLL_DISTANCE := 96.0
const BLAST_RADIUS := 30.0
const RESPAWN_TIME := 3.0
const EXPLOSION_TEX := preload("res://assets/dungeon/explosion.png")

var arena: Arena
var home := Vector2.ZERO
var roll_dir := Vector2.ZERO
var rolled := 0.0
var exploded := false
var sprite := Sprite2D.new()

func _ready() -> void:
	add_to_group("jars")
	add_to_group("interactable")
	sprite.texture = preload("res://assets/dungeon/flask_big_red.png")
	add_child(sprite)
	if home == Vector2.ZERO:
		home = global_position

func place(pos: Vector2) -> void:
	global_position = pos
	home = pos
	exploded = false
	visible = true
	roll_dir = Vector2.ZERO

## Called by Nara's E key: kick away from her.
func interact() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player:
		kick((global_position - player.global_position).normalized())

func kick(dir: Vector2) -> void:
	if exploded or dir == Vector2.ZERO:
		return
	roll_dir = dir.normalized()
	rolled = 0.0
	Sfx.play("dash")

func _physics_process(delta: float) -> void:
	if roll_dir == Vector2.ZERO or exploded:
		return
	var step := minf(ROLL_SPEED * delta, ROLL_DISTANCE - rolled)
	var next := global_position + roll_dir * step
	var cassian = get_tree().get_first_node_in_group("cassian")
	if arena.blocks_sight(next + roll_dir * 6.0) or rolled >= ROLL_DISTANCE \
			or (cassian and next.distance_to(cassian.global_position) < 12.0):
		roll_dir = Vector2.ZERO   # stops at walls, after a while, or when it bumps Cassian
		return
	global_position = next
	rolled += step
	sprite.rotation += roll_dir.x * step * 0.2

func explode() -> void:
	if exploded:
		return
	exploded = true
	roll_dir = Vector2.ZERO
	visible = false
	Sfx.play("boom")
	_show_blast()
	var cassian = get_tree().get_first_node_in_group("cassian")
	if cassian and cassian.global_position.distance_to(global_position) <= BLAST_RADIUS:
		cassian.hit()
	var player = get_tree().get_first_node_in_group("player")
	if player and player.global_position.distance_to(global_position) <= BLAST_RADIUS * 0.6:
		player.hurt(1)
	get_tree().create_timer(RESPAWN_TIME, false).timeout.connect(func():
		if is_inside_tree():
			place(home))

func _show_blast() -> void:
	var blast := Sprite2D.new()
	blast.texture = EXPLOSION_TEX
	blast.hframes = 4
	blast.global_position = global_position
	blast.z_index = 5
	get_parent().add_child(blast)
	var t := blast.create_tween()
	for f in 4:
		t.tween_callback(func(): blast.frame = f)
		t.tween_interval(0.07)
	t.tween_callback(blast.queue_free)
