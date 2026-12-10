class_name RingWave
extends Node2D
## A ring around a centre that closes in (sandstorm) or grows out (fire burst), with one gap.
## Crossing the ring outside the gap costs Iset 1 heart (once); a dash (i-frames) passes safely.

const THICKNESS := 6.0

var centre := Vector2.ZERO
var start_radius := 100.0
var end_radius := 0.0
var duration := 1.0
var gap_angle := 0.0
var gap_width := 0.6
var tint := Color.WHITE
var t := 0.0
var radius := 0.0
var _hit := false

func setup(c: Vector2, from_radius: float, to_radius: float, time: float, gap: float, gap_half_width := 0.6, colour := Color.WHITE) -> void:
	centre = c
	start_radius = from_radius
	end_radius = to_radius
	duration = time
	gap_angle = gap
	gap_width = gap_half_width
	tint = colour
	radius = start_radius
	z_index = 3
	global_position = Vector2.ZERO
	queue_redraw()

func _physics_process(delta: float) -> void:
	t += delta
	radius = lerpf(start_radius, end_radius, clampf(t / duration, 0.0, 1.0))
	if not _hit:
		var player = get_tree().get_first_node_in_group("player")
		if player:
			var to: Vector2 = player.global_position - centre
			if absf(to.length() - radius) < THICKNESS and absf(angle_difference(gap_angle, to.angle())) > gap_width:
				_hit = true
				player.hurt(1)
	if t >= duration:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	if radius <= 1.0:
		return
	var c := tint
	c.a = 0.8
	# Arc from the end of the gap all the way round to its start.
	draw_arc(centre, radius, gap_angle + gap_width, gap_angle + TAU - gap_width, 48, c, THICKNESS)
