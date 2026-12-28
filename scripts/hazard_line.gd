class_name HazardLine
extends Node2D
## A line of floor tiles that warns, then hurts: the sand noble's spikes, Cassian's fire line.
## Iset standing on one of the cells while it is active loses 1 heart (once per line).
## Fire lines can be blown out by her wind push.

var arena: Arena
var cells: Array[Vector2i] = []
var tint := Color.WHITE
var warn := 0.6
var active := 0.6
var can_extinguish := false
var t := 0.0
var _hit := false
var art: Texture2D                 # optional 4-frame tile strip: frame 0 = warning, 1..3 = active

func setup(a: Arena, line_cells: Array[Vector2i], colour: Color, warn_time := 0.6, active_time := 0.6, extinguishable := false) -> void:
	arena = a
	cells = line_cells
	tint = colour
	warn = warn_time
	active = active_time
	can_extinguish = extinguishable
	add_to_group("hazards")
	z_index = -9   # on the floor, under people
	if not cells.is_empty():
		global_position = arena.cell_center(cells[0])
	queue_redraw()

## Floor cells on the straight line from `from` toward `to` (not the attacker's own cell),
## at most `length`, stopping at the first wall.
static func cells_toward(a: Arena, from: Vector2, to: Vector2, length: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var dir := (to - from).normalized()
	if dir == Vector2.ZERO:
		return out
	var start := a.cell_of(from)
	var pos := from
	for i in length * 4:
		pos += dir * (Arena.TILE / 2.0)
		if a.blocks_sight(pos):
			break
		var c := a.cell_of(pos)
		if c != start and not out.has(c):
			out.append(c)
			if out.size() >= length:
				break
	return out

## Distance from `pos` to the nearest cell of the line (wind push uses it).
func distance_to_point(pos: Vector2) -> float:
	var best := INF
	for cell in cells:
		best = minf(best, arena.cell_center(cell).distance_to(pos))
	return best

func extinguish() -> void:
	if can_extinguish:
		for f in get_tree().get_nodes_in_group("fire_trails"):
			if f.delay > 0.0 and cells.has(f.cell):
				f.extinguish()   # blown out: it never dies down into embers
		queue_free()

func _physics_process(delta: float) -> void:
	t += delta
	if t >= warn + active:
		queue_free()
		return
	if t >= warn and not _hit:
		var player = get_tree().get_first_node_in_group("player")
		if player and cells.has(arena.cell_of(player.global_position)):
			_hit = true
			player.hurt(1)
	queue_redraw()

func _draw() -> void:
	var on := t >= warn
	if art:
		var n := 4
		var w := art.get_width() / float(n)
		var f := 0 if not on else 1 + mini(int((t - warn) / active * (n - 1)), n - 2)
		var src := Rect2(w * f, 0, w, art.get_height())
		var a := 0.5 + 0.3 * sin(t * 30.0) if not on else 1.0
		for cell in cells:
			var centre := arena.cell_center(cell) - global_position
			draw_texture_rect_region(art, Rect2(centre - Vector2(w, art.get_height()) / 2.0, Vector2(w, art.get_height())), src, Color(1, 1, 1, a))
		return
	var c := tint
	c.a = 0.6 if on else 0.2 + 0.15 * sin(t * 30.0)
	for cell in cells:
		var centre := arena.cell_center(cell) - global_position
		var r := Rect2(centre - Vector2(7, 7), Vector2(14, 14)) if on else Rect2(centre - Vector2(5, 5), Vector2(10, 10))
		draw_rect(r, c)
