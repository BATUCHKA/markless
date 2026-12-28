class_name SandPrison
extends Node2D
## The Sand noble's phase 2 "sand prison": a ring of quicksand closes in on the spot where Iset
## stood. The ring itself is quicksand (she wades through it); whoever is still in the middle when
## it collapses is hurt. Dash out, or wade out early.

const START_RADIUS := 44.0
const END_RADIUS := 10.0
const COLLAPSE := 2.2              # seconds to close
const BAND := 7.0                  # half width of the quicksand ring
const PIECE_EVERY := 12.0          # fx_sand_prison tiles along the ring
const SAND := Color(0.45, 0.3, 0.1)

var t := 0.0
var radius := START_RADIUS
var _pieces: Array[Sprite2D] = []
var _tex: Texture2D
var _done := false

## True if `pos` is in the quicksand band of any prison (she wades there).
static func slows(tree: SceneTree, pos: Vector2) -> bool:
	for p in tree.get_nodes_in_group("sand_prisons"):
		if absf(pos.distance_to(p.global_position) - p.radius) <= BAND:
			return true
	return false

func _ready() -> void:
	add_to_group("sand_prisons")
	z_index = -9
	_tex = Fx.tex("fx_sand_prison.png")
	if _tex:
		var n := maxi(int(TAU * START_RADIUS / PIECE_EVERY), 8)
		for i in n:
			var s := Sprite2D.new()
			s.texture = _tex
			s.hframes = 4
			add_child(s)
			_pieces.append(s)
	_update_art()

func _physics_process(delta: float) -> void:
	if _done:
		return
	t += delta
	radius = lerpf(START_RADIUS, END_RADIUS, clampf(t / COLLAPSE, 0.0, 1.0))
	if t >= COLLAPSE:
		_collapse()
		return
	_update_art()

## The centre falls in: anyone still inside is hurt; a patch of quicksand stays.
func _collapse() -> void:
	_done = true
	remove_from_group("sand_prisons")
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and player.global_position.distance_to(global_position) <= END_RADIUS + BAND + 4.0:
		player.hurt(1)
	Fx.spawn(get_parent(), "fx_quicksand_burst.png", 6, global_position, 0.4, 6)
	Quicksand.spawn(get_parent(), global_position)
	get_node("/root/Sfx").play("sand")
	queue_free()

func _update_art() -> void:
	if _pieces.is_empty():
		queue_redraw()
		return
	# Fewer pieces as it shrinks, so they keep touching rather than piling up.
	var shown := maxi(int(TAU * radius / PIECE_EVERY), 6)
	for i in _pieces.size():
		var s := _pieces[i]
		s.visible = i < shown
		if not s.visible:
			continue
		var ang := TAU * i / shown + t * 0.8
		s.position = Vector2.from_angle(ang) * radius
		s.rotation = ang
		s.frame = Fx.loop_frame(4, t + i * 0.1, 8.0)

## No art: a drawn ring.
func _draw() -> void:
	if not _pieces.is_empty():
		return
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(SAND, 0.7), BAND * 2.0)
	draw_arc(Vector2.ZERO, radius, t * 2.0, t * 2.0 + PI, 16, Color(0.95, 0.8, 0.45, 0.6), 1.0)
