class_name FireTrail
extends Node2D
## Cassian's gimmick: when his fire line dies down it leaves embers burning on the floor.
## Walking on embers heats Iset up faster (HeatMeter). In its last DYING seconds the flame is
## dying: a dash through it cools her and powers up her next strike. Cassian, furious, heals
## standing in his fire. Wind push or a sand wall puts embers out.

const LIFE := 4.0
const DYING := 1.2
const FRAMES := 4
const FIRE := Color(0.95, 0.45, 0.2)

var cell := Vector2i.ZERO
var delay := 0.0                  # seconds before it starts (the fire line is still burning)
var life := LIFE
var t := 0.0
var sprite: Sprite2D

## Embers on `at_cell` after `wait` seconds (renews embers already there).
static func spawn(parent: Node, arena: Arena, at_cell: Vector2i, wait := 0.0) -> FireTrail:
	for f in parent.get_tree().get_nodes_in_group("fire_trails"):
		if f.cell == at_cell:
			f.life = LIFE
			f.delay = maxf(f.delay, wait)
			return f
	var trail := FireTrail.new()
	trail.cell = at_cell
	trail.delay = wait
	parent.add_child(trail)
	trail.global_position = arena.cell_center(at_cell)
	return trail

## Burning embers under `pos` (started, not out), or null.
static func at(tree: SceneTree, pos: Vector2) -> FireTrail:
	var half := Arena.TILE / 2.0
	for f in tree.get_nodes_in_group("fire_trails"):
		var d: Vector2 = (pos - f.global_position).abs()
		if d.x <= half and d.y <= half and f.lit():
			return f
	return null

func lit() -> bool:
	return delay <= 0.0 and life > 0.0 and not is_queued_for_deletion()

func dying() -> bool:
	return lit() and life <= DYING

func _ready() -> void:
	add_to_group("fire_trails")
	add_to_group("hazards")   # wind push finds it (extinguish)
	z_index = -9
	var tex := Fx.tex("fx_fire_trail.png")
	if tex:
		sprite = Sprite2D.new()
		sprite.texture = tex
		sprite.hframes = FRAMES
		add_child(sprite)
	visible = false

## Wind push, a sand wall, or her dash through the dying flame: out.
func extinguish() -> void:
	remove_from_group("fire_trails")
	remove_from_group("hazards")
	var puff := Fx.spawn(get_parent(), "fx_hit_spark.png", 4, global_position, 0.25, 6)
	if puff:
		puff.modulate = Color(0.6, 0.6, 0.6)
	queue_free()

func _physics_process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		return
	visible = true
	t += delta
	life -= delta
	if life <= 0.0:
		remove_from_group("fire_trails")
		queue_free()
		return
	for w in get_tree().get_nodes_in_group("sand_walls"):
		if w.covers(global_position, 2.0):
			extinguish()
			return
	var fade := 0.45 + 0.35 * sin(t * 25.0) if dying() else 1.0   # dying: low and flickering
	if sprite:
		sprite.frame = Fx.loop_frame(FRAMES, t, 10.0)
		sprite.modulate = Color(1, 1, 1, fade)
		sprite.scale = Vector2.ONE * (0.7 if dying() else 1.0)
	else:
		modulate.a = fade
		queue_redraw()

## No art: drawn flames.
func _draw() -> void:
	if sprite:
		return
	var h := Arena.TILE / 2.0 - 2.0
	var hot := Color(FIRE, 0.55) if not dying() else Color(0.5, 0.25, 0.15, 0.5)
	draw_rect(Rect2(-h, -h, h * 2.0, h * 2.0), hot)
	for i in 3:
		var x := -4.0 + i * 4.0
		var top := -3.0 - 3.0 * absf(sin(t * 9.0 + i))
		draw_line(Vector2(x, 3), Vector2(x, top), Color(1.0, 0.85, 0.4, 0.8), 1.0)
