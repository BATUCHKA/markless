extends CharacterBody2D
## Sand hound (hyena). It can't be fought: Nara must lure it onto spikes
## or into the pen. It runs in a straight line toward its target.

signal got_trapped

const SPEED := 70.0
const SIGHT := 64.0       # sees the player within this many pixels
const BITE_RANGE := 10.0

var arena: Arena
var trapped := false
var noise_target = null   # Vector2 of the last noise heard, or null

@onready var sprite: Sprite2D = $Sprite

func _ready() -> void:
	add_to_group("listeners")
	add_to_group("hounds")

## Called by Lure.make() when a stone lands nearby.
func hear(pos: Vector2) -> void:
	noise_target = pos

## Decides where the hound runs this frame.
## Returns a Vector2 (the spot to run to), or null to stand still.
func choose_target():
	var player = get_tree().get_first_node_in_group("player")
	# Seeing Nara beats any noise: a hound always prefers real prey.
	if player and global_position.distance_to(player.global_position) <= SIGHT:
		return player.global_position
	if noise_target != null:
		return noise_target
	return null

func _physics_process(delta: float) -> void:
	if trapped:
		return
	var target = choose_target()
	if target == null:
		velocity = Vector2.ZERO
	else:
		var to_target: Vector2 = target - global_position
		if to_target.length() < 3.0:
			noise_target = null  # reached the noise, nothing more to find there
			velocity = Vector2.ZERO
		else:
			velocity = to_target.normalized() * SPEED
	move_and_slide()
	_animate(delta)

	if arena and arena.is_trap(global_position):
		fall()
		return
	var player = get_tree().get_first_node_in_group("player")
	if player and global_position.distance_to(player.global_position) < BITE_RANGE:
		player.hurt(1)

## Falls onto the spikes: trapped for good.
func fall() -> void:
	if trapped:
		return
	trapped = true
	velocity = Vector2.ZERO
	$Shape.set_deferred("disabled", true)
	Sfx.play("trap")
	var tween := create_tween()
	tween.tween_property(sprite, "scale", Vector2(0.4, 0.4), 0.3)
	tween.parallel().tween_property(sprite, "modulate", Color(0.6, 0.3, 0.3, 0.7), 0.3)
	got_trapped.emit()

## Locked in the pen: trapped, but stays visible.
func cage() -> void:
	if trapped:
		return
	trapped = true
	velocity = Vector2.ZERO
	sprite.modulate = Color(0.7, 0.7, 0.7)
	Sfx.play("trap")
	got_trapped.emit()

var anim_time := 0.0
func _animate(delta: float) -> void:
	anim_time += delta * 8.0
	if velocity != Vector2.ZERO:
		sprite.flip_h = velocity.x < 0.0
	sprite.frame = (4 if velocity.length() > 1.0 else 0) + int(anim_time) % 4
