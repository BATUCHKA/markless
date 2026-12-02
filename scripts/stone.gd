extends Node2D
## A thrown stone. Flies in an arc to its target, then makes a noise there.

const SPEED := 200.0
const NOISE_RADIUS := 96.0

var start := Vector2.ZERO
var target := Vector2.ZERO
var travelled := 0.0

func launch(from: Vector2, to: Vector2) -> void:
	start = from
	target = to
	global_position = from

func _physics_process(delta: float) -> void:
	var total := start.distance_to(target)
	travelled = minf(travelled + SPEED * delta, total)
	var t := 1.0 if total == 0.0 else travelled / total
	global_position = start.lerp(target, t)
	$Dot.position.y = -sin(t * PI) * 10.0  # little arc in the air
	if t >= 1.0:
		Lure.make(get_tree(), global_position, NOISE_RADIUS)
		Sfx.play("land")
		queue_free()
