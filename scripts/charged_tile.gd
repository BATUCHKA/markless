class_name ChargedTile
extends Node2D
## The Lightning noble's gimmick, "charged ground": every sky bolt that hits the floor leaves
## its cell charged for LIFE seconds. Standing on charged ground for STAND_LIMIT seconds hurts
## Iset; but a perfect strike or a counter landed from charged ground takes the charge into her
## (double Хоосон Сав, a longer stun for the mage).

const LIFE := 6.0
const FADE := 0.5
const STAND_LIMIT := 1.0           # seconds on charged ground before it hurts
const CHARGED_DAZE := 2.5          # the mage's stun x this after a charged strike
const FRAMES := 4
const COLOUR := Color(0.72, 0.6, 1.0)

var cell := Vector2i.ZERO
var life := LIFE
var t := 0.0
var sprite: Sprite2D

## Charges `cell` (renews it if it is already charged).
static func spawn(parent: Node, arena: Arena, at_cell: Vector2i) -> ChargedTile:
	for c in parent.get_tree().get_nodes_in_group("charged_tiles"):
		if c.cell == at_cell:
			c.life = LIFE
			return c
	var tile := ChargedTile.new()
	tile.cell = at_cell
	parent.add_child(tile)
	tile.global_position = arena.cell_center(at_cell)
	return tile

## The charged tile under `pos`, or null.
static func at(tree: SceneTree, pos: Vector2) -> ChargedTile:
	var half := Arena.TILE / 2.0
	for c in tree.get_nodes_in_group("charged_tiles"):
		var d: Vector2 = (pos - c.global_position).abs()
		if d.x <= half and d.y <= half and not c.is_queued_for_deletion():
			return c
	return null

func _ready() -> void:
	add_to_group("charged_tiles")
	z_index = -9   # on the floor, under people
	var tex := Fx.tex("fx_charged_tile.png")
	if tex:
		sprite = Sprite2D.new()
		sprite.texture = tex
		sprite.hframes = FRAMES
		add_child(sprite)

## Iset took the charge: gone.
func drain() -> void:
	remove_from_group("charged_tiles")
	queue_free()

func _physics_process(delta: float) -> void:
	t += delta
	life -= delta
	if life <= 0.0:
		drain()
		return
	if sprite:
		sprite.frame = Fx.loop_frame(FRAMES, t, 10.0)
		sprite.modulate.a = clampf(life / FADE, 0.0, 1.0)
	else:
		queue_redraw()

## No art: drawn sparks.
func _draw() -> void:
	if sprite:
		return
	var a := clampf(life / FADE, 0.0, 1.0)
	var h := Arena.TILE / 2.0
	draw_rect(Rect2(-h, -h, h * 2.0, h * 2.0), Color(COLOUR, 0.25 * a))
	var flick := int(t * 12.0) % 3
	for i in 3:
		var p := Vector2.from_angle(TAU * i / 3.0 + flick) * 4.0
		draw_line(p, p + Vector2.from_angle(t * 9.0 + i) * 4.0, Color(1, 1, 1, 0.8 * a), 1.0)
