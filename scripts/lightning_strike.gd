class_name LightningStrike
extends Node2D
## One bolt from the sky (the Lightning noble's big attack).
## A glowing circle warns for WARN seconds, then the bolt lands:
## - a sand wall within ROD_RADIUS draws it (lightning rod): the wall turns to glass and shatters, nobody is hurt;
## - otherwise Iset loses 1 heart if she stands within HIT_RADIUS.

const WARN := 0.8
const BOLT := 0.3
const HIT_RADIUS := 10.0
const ROD_RADIUS := 24.0
const COLOUR := Color(1.0, 0.9, 0.45)
const FRIENDLY_WARN := 0.5

var t := 0.0
var friendly_target: Node2D = null   # Iset's own bolt: follows this mage and dazes him; never hurts her
var arena: Arena                     # set: the bolt charges the floor cell it hits (charged ground)
var _landed := false
var _warn_tex: Texture2D = Fx.tex("fx_strike_warn.png")

func _ready() -> void:
	add_to_group("hazards")
	z_index = -9

func _physics_process(delta: float) -> void:
	t += delta
	if is_instance_valid(friendly_target) and not _landed:
		global_position = friendly_target.global_position
	if not _landed and t >= _warn():
		_landed = true
		_land()
	if t >= _warn() + BOLT:
		queue_free()
	queue_redraw()

func _warn() -> float:
	return FRIENDLY_WARN if friendly_target else WARN

func _land() -> void:
	if friendly_target:
		Fx.spawn(get_parent(), "fx_bolt.png", 4, global_position + Vector2(0, -20), BOLT, 4)
		get_node("/root/Sfx").play("hurt")
		if is_instance_valid(friendly_target) and friendly_target.global_position.distance_to(global_position) <= HIT_RADIUS * 1.5:
			friendly_target.take_hit(Boss.SKILL_DAMAGE)
		return
	var rod: Node2D = null
	for w in get_tree().get_nodes_in_group("sand_walls"):
		if w.covers(global_position, ROD_RADIUS - 8.0):
			rod = w
	var at := rod.global_position if rod else global_position
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("thunder")
	var bolt := Fx.spawn(get_parent(), "fx_bolt.png", 4, at + Vector2(0, -20), BOLT, 4)
	if bolt == null:
		_flash(at)
	get_node("/root/Sfx").play("hurt")
	if rod:
		Fx.spawn(get_parent(), "fx_glass_wall.png", 4, rod.global_position, 0.4, 3)
		rod.queue_free()
		return
	Fx.spawn(get_parent(), "fx_scorch.png", 3, global_position, 1.0, -8)
	if arena:
		ChargedTile.spawn(get_parent(), arena, arena.cell_of(global_position))
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and player.global_position.distance_to(global_position) <= HIT_RADIUS:
		player.hurt(1)

## Placeholder bolt when the art is missing: a white line from the sky.
func _flash(at: Vector2) -> void:
	var l := Line2D.new()
	l.points = PackedVector2Array([at + Vector2(0, -60), at + Vector2(3, -30), at + Vector2(-2, -12), at])
	l.width = 2.0
	l.default_color = COLOUR
	l.z_index = 4
	get_parent().add_child(l)
	l.create_tween().tween_callback(l.queue_free).set_delay(BOLT)

func _draw() -> void:
	if _landed:
		return
	if _warn_tex:
		var f := Fx.loop_frame(4, t, 10.0)
		var w := _warn_tex.get_width() / 4.0
		draw_texture_rect_region(_warn_tex, Rect2(-w / 2.0, -_warn_tex.get_height() / 2.0, w, _warn_tex.get_height()),
				Rect2(w * f, 0, w, _warn_tex.get_height()))
	else:
		var c := COLOUR
		c.a = 0.35 + 0.4 * (t / _warn())
		draw_arc(Vector2.ZERO, HIT_RADIUS, 0.0, TAU, 20, c, 1.5)
