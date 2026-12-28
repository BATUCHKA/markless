class_name Tornado
extends Node2D
## The Wind noble's phase 2 "twin tornadoes": a small tornado circling the arena centre.
## Touching it hurts Iset and throws her aside (a dash through it at the last moment is a perfect dodge).

const LIFE := 5.0
const ORBIT := 80.0                 # radius around the arena centre
const SPIN := 1.1                   # radians per second along the orbit
const HIT_RADIUS := 12.0
const HIT_EVERY := 0.8
const THROW := 28.0
const WIND := Color(0.25, 0.65, 0.63)

var centre := Vector2.ZERO
var angle := 0.0
var direction := 1.0                # +1 / -1: the two tornadoes go opposite ways
var life := LIFE
var t := 0.0
var sprite: Sprite2D
var _hit_left := 0.0

func _ready() -> void:
	add_to_group("tornadoes")
	add_to_group("hazards")
	z_index = 3
	var tex := Fx.tex("fx_tornado.png")
	if tex:
		sprite = Sprite2D.new()
		sprite.texture = tex
		sprite.hframes = 4
		sprite.scale = Vector2.ONE * 0.75
		sprite.position = Vector2(0, -8)
		add_child(sprite)
	_place()

func _place() -> void:
	global_position = centre + Vector2.from_angle(angle) * ORBIT

func _physics_process(delta: float) -> void:
	t += delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	angle += SPIN * direction * delta
	_place()
	_hit_left = maxf(_hit_left - delta, 0.0)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and _hit_left <= 0.0 and player.global_position.distance_to(global_position) <= HIT_RADIUS:
		_hit_left = HIT_EVERY
		player.hurt(1)
		if player.has_method("knock") and player.get("dash_left") <= 0.0:
			var away := (player.global_position - global_position).normalized()
			player.knock((away if away != Vector2.ZERO else Vector2.RIGHT) * THROW)
	if sprite:
		sprite.frame = Fx.loop_frame(4, t, 12.0)
		sprite.modulate.a = clampf(minf(t, life) / 0.3, 0.0, 1.0)
	else:
		queue_redraw()

## No art: a drawn whirl.
func _draw() -> void:
	if sprite:
		return
	for i in 3:
		var r := 4.0 + i * 3.0
		draw_arc(Vector2(0, -4 - i * 4), r, t * 8.0 + i, t * 8.0 + i + PI * 1.4, 10, Color(WIND.lightened(0.3), 0.8), 1.5)
