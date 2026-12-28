class_name Quicksand
extends Node2D
## A patch of quicksand the Sand noble's storm leaves on the floor.
## Iset wades through it at half speed; the noble standing on his own sand is armoured
## (strikes and skills bounce off) until his spikes burst the patch or it sinks away.

const RADIUS := 16.0
const LIFE := 9.0
const FADE := 0.6
const MAX_PATCHES := 4
const WADE_SCALE := 0.5          # Iset's walking speed inside a patch
const SAND := Color(0.45, 0.3, 0.1)

const FORM_TIME := 0.4             # the floor cracks and sand rushes in
const FRAMES := 6

var life := LIFE
var t := 0.0
var sprite: Sprite2D               # fx_quicksand / fx_quicksand_form (null: drawn shapes)
var _loop_tex: Texture2D
var _form_tex: Texture2D

## Leaves a patch at `pos` (the oldest one sinks if there are too many).
static func spawn(parent: Node, pos: Vector2) -> Quicksand:
	var all := parent.get_tree().get_nodes_in_group("quicksand")
	if all.size() >= MAX_PATCHES:
		all[0].sink()
	var q := Quicksand.new()
	parent.add_child(q)
	q.global_position = pos
	return q

## The patch under `pos`, or null.
static func at(tree: SceneTree, pos: Vector2) -> Quicksand:
	for q in tree.get_nodes_in_group("quicksand"):
		if not q.is_queued_for_deletion() and q.global_position.distance_to(pos) <= RADIUS:
			return q
	return null

func _ready() -> void:
	add_to_group("quicksand")
	z_index = -9   # over the floor tiles, under people
	_loop_tex = Fx.tex("fx_quicksand.png")
	_form_tex = Fx.tex("fx_quicksand_form.png")
	if _loop_tex:
		sprite = Sprite2D.new()
		sprite.hframes = FRAMES
		add_child(sprite)
		_update_sprite()

func _update_sprite() -> void:
	if sprite == null:
		return
	var forming := t < FORM_TIME and _form_tex != null
	var tex := _form_tex if forming else _loop_tex
	if sprite.texture != tex:
		sprite.texture = tex
	sprite.frame = mini(int(t / FORM_TIME * FRAMES), FRAMES - 1) if forming else Fx.loop_frame(FRAMES, t, 8.0)
	sprite.modulate.a = clampf(life / FADE, 0.0, 1.0)   # sinks away at the end

## The patch is gone (spikes burst it, or a new one pushed it out).
func sink() -> void:
	remove_from_group("quicksand")
	queue_free()

## Spikes tore through it: a puff of sand, then gone.
func burst() -> void:
	if Fx.spawn(get_parent(), "fx_quicksand_burst.png", 6, global_position, 0.4, 6) == null:
		var puff := Fx.spawn(get_parent(), "fx_hit_spark.png", 4, global_position, 0.3, 6)
		if puff:
			puff.modulate = Color(0.95, 0.8, 0.45)
	sink()

func _physics_process(delta: float) -> void:
	t += delta
	life -= delta
	if life <= 0.0:
		sink()
		return
	if sprite:
		_update_sprite()
	else:
		queue_redraw()

## No art: drawn shapes.
func _draw() -> void:
	if sprite:
		return
	var a := clampf(minf(t, life) / FADE, 0.0, 1.0)
	draw_circle(Vector2.ZERO, RADIUS, Color(SAND, 0.6 * a))
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 24, Color(0.3, 0.18, 0.05, 0.8 * a), 1.0)
	draw_circle(Vector2.ZERO, RADIUS * 0.55, Color(SAND.darkened(0.35), 0.6 * a))
	# Slow swirl: the sand is sinking.
	for i in 3:
		var start := t * 1.5 + i * TAU / 3.0
		draw_arc(Vector2.ZERO, RADIUS * (0.35 + 0.2 * i), start, start + 1.6, 8, Color(0.95, 0.8, 0.45, 0.5 * a), 1.0)
