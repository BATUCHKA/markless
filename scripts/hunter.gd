extends CharacterBody2D
## Orc hunter (Trial 2). Walks back and forth. Has a cone of sight (drawn in red).
## Sees Nara -> chases her. Hears a stone -> goes to look. Steps on an open pit -> falls.

signal got_trapped

const PATROL_SPEED := 30.0
const CHASE_SPEED := 62.0        # slower than Nara (80): she can always run away
const SIGHT := 64.0
const SIGHT_HALF_ANGLE := deg_to_rad(35.0)
const GRAB_RANGE := 13.0         # bodies touch at 10 px, so this must be bigger
const GIVE_UP_TIME := 1.5        # keeps going to the last seen spot this long
const GRAB_PAUSE := 1.5          # after grabbing Nara he stops, so she can escape
const NOISE_PATIENCE := 4.0      # a noise behind a wall is forgotten after this long

var arena: Arena
var trapped := false
var facing := Vector2.RIGHT
var noise_target = null          # Vector2 or null
var noise_left := 0.0
var last_seen = null             # Vector2 or null
var chase_left := 0.0
var pause_left := 0.0
var patrol_a := Vector2.ZERO
var patrol_b := Vector2.ZERO
var going_to_b := true
var anim_time := 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var cone: Polygon2D = $Cone

func _ready() -> void:
	add_to_group("listeners")
	add_to_group("hunters")

## Patrol between the two ends of the longest straight corridor through the start cell.
func setup_patrol() -> void:
	var start := arena.cell_of(global_position)
	var best := [start, start]
	for dir in [Vector2i.RIGHT, Vector2i.DOWN]:
		var a := start
		while not _solid(a - dir):
			a -= dir
		var b := start
		while not _solid(b + dir):
			b += dir
		if (b - a).length() > (best[1] - best[0]).length():
			best = [a, b]
	patrol_a = arena.cell_center(best[0])
	patrol_b = arena.cell_center(best[1])

func _solid(cell: Vector2i) -> bool:
	var pos := arena.cell_center(cell)
	return arena.blocks_sight(pos) or arena.is_trap(pos)

func hear(pos: Vector2) -> void:
	if last_seen == null:
		noise_target = pos
		noise_left = NOISE_PATIENCE

## Nara is seen if she is close, inside the cone, and no wall is in between.
func can_see(pos: Vector2) -> bool:
	var to := pos - global_position
	if to.length() > SIGHT:
		return false
	if to.length() > 4.0 and absf(facing.angle_to(to)) > SIGHT_HALF_ANGLE:
		return false
	return _clear_line(global_position, pos)

func _clear_line(a: Vector2, b: Vector2) -> bool:
	var steps := int(a.distance_to(b) / 4.0)
	for i in steps:
		if arena.blocks_sight(a.lerp(b, float(i) / maxf(steps, 1))):
			return false
	return true

## Where to walk this frame: Nara if seen, then her last seen spot, then a noise, then patrol.
func choose_target():
	var player = get_tree().get_first_node_in_group("player")
	if player and can_see(player.global_position):
		if last_seen == null:
			Sfx.play("alert")   # "!" — he just spotted her
		last_seen = player.global_position
		chase_left = GIVE_UP_TIME
		return last_seen
	if last_seen != null and chase_left > 0.0:
		return last_seen
	last_seen = null
	if noise_target != null:
		return noise_target
	return patrol_b if going_to_b else patrol_a

func _physics_process(delta: float) -> void:
	if trapped:
		return
	chase_left -= delta
	pause_left -= delta
	noise_left -= delta
	if noise_target != null and noise_left <= 0.0:
		noise_target = null
	var target = choose_target()
	var speed := CHASE_SPEED if (last_seen != null or noise_target != null) else PATROL_SPEED
	velocity = Vector2.ZERO
	if pause_left <= 0.0 and target != null:
		var to: Vector2 = target - global_position
		if to.length() < 3.0:
			if target == noise_target:
				noise_target = null
			elif last_seen == null:
				going_to_b = not going_to_b
		else:
			velocity = to.normalized() * speed
			facing = to.normalized()
	move_and_slide()
	_animate(delta)
	_update_cone()

	if arena and arena.is_trap(global_position):
		fall()
		return
	var player = get_tree().get_first_node_in_group("player")
	if player and pause_left <= 0.0 and global_position.distance_to(player.global_position) < GRAB_RANGE:
		player.hurt(1)
		pause_left = GRAB_PAUSE
		last_seen = null

func fall() -> void:
	if trapped:
		return
	trapped = true
	velocity = Vector2.ZERO
	cone.visible = false
	$Shape.set_deferred("disabled", true)
	Sfx.play("trap")
	var tween := create_tween()
	tween.tween_property(sprite, "scale", Vector2(0.3, 0.3), 0.35)
	tween.parallel().tween_property(sprite, "modulate", Color(0.3, 0.2, 0.2, 0.0), 0.35)
	got_trapped.emit()

## The red cone shows exactly what he can see: each ray stops at the first wall.
func _update_cone() -> void:
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in 9:
		var ang := facing.angle() - SIGHT_HALF_ANGLE + SIGHT_HALF_ANGLE * 2.0 * i / 8.0
		var dir := Vector2.from_angle(ang)
		var length := 0.0
		while length < SIGHT and not arena.blocks_sight(global_position + dir * (length + 4.0)):
			length += 4.0
		pts.append(dir * length)
	cone.polygon = pts
	cone.color = Color(1, 0.1, 0.1, 0.35) if last_seen != null else Color(1, 0.35, 0.15, 0.2)

func _animate(delta: float) -> void:
	anim_time += delta * 8.0
	if velocity.x != 0.0:
		sprite.flip_h = velocity.x < 0.0
	sprite.frame = (4 if velocity.length() > 1.0 else 0) + int(anim_time) % 4
