class_name Arena
extends Node2D
## Builds a level from an ASCII map. One character = one 16x16 tile.
##   #  wall     .  floor     c  column     x  crate
##   P  Iset's start     B  the boss's start (duels)
##   any other letter = floor; scripts may use it as a marker (see `cells`).

const TILE := 16

## Art: 0x72 DungeonTileset II (CC0), one PNG per tile in res://assets/dungeon/.
const DIR := "res://assets/dungeon/%s.png"
const FLOORS := ["floor_1", "floor_1", "floor_1", "floor_1", "floor_2", "floor_3", "floor_4", "floor_1", "floor_5", "floor_6", "floor_1", "floor_7", "floor_8"]
const BANNERS := ["wall_banner_red", "wall_banner_blue", "wall_banner_green", "wall_banner_yellow"]  # the noble houses
const DARK := Color(0.13, 0.08, 0.1)   # inside of thick walls

## Colosseum art (duels): sand floor, a stone wall with crowd stands behind it, the emperor's box,
## a gate, element banners, and statues / braziers for the columns. Art is 32 px per tile, drawn at half size.
const COLO_ELEMENTS := ["sand", "wind", "lightning", "fire"]
const BANNER_FPS := 3.0

var colosseum := false     # set before build()
var _banners: Array[Sprite2D] = []
var _t := 0.0
var rows: PackedStringArray
var cells := {}            # char -> Array of Vector2i grid positions
var player_start := Vector2.ZERO

func build(map: PackedStringArray) -> void:
	rows = map
	for y in rows.size():
		for x in rows[y].length():
			var c := rows[y][x]
			var cell := Vector2i(x, y)
			if not cells.has(c):
				cells[c] = []
			cells[c].append(cell)
			_build_cell(c, cell)
	if cells.has("P"):
		player_start = cell_center(cells["P"][0])
	if colosseum:
		_build_colosseum_extras()

func _process(delta: float) -> void:
	if _banners.is_empty():
		return
	_t += delta
	for i in _banners.size():
		_banners[i].frame = Fx.loop_frame(2, _t + i * 0.37, BANNER_FPS)

## Crowd stands behind every wall (one 64 px picture per 2x2 cells), the emperor's box on the
## top wall and the gate in the bottom wall.
func _build_colosseum_extras() -> void:
	var w := rows[0].length()
	for y in range(0, rows.size(), 2):
		for x in range(0, w, 2):
			var any_wall := false
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				any_wall = any_wall or _is_wall(Vector2i(x, y) + d)
			if any_wall:
				var s := _sprite("colo_stands_%d" % (1 + absi((x * 7 + y * 13) / 2) % 4), Vector2(x + 1, y + 1) * TILE, -12)
				s.scale = Vector2.ONE * 0.5
	var mid := w * TILE / 2.0
	_sprite("colo_emperor_box", Vector2(mid, 6), -9).scale = Vector2.ONE * 0.5
	_sprite("colo_gate_closed", Vector2(mid, rows.size() * TILE - 10), -9).scale = Vector2.ONE * 0.5

func _sprite(name: String, pos: Vector2, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(DIR % name)
	s.position = pos
	s.z_index = z
	add_child(s)
	return s

func _build_cell(c: String, cell: Vector2i) -> void:
	match c:
		"#":
			_build_wall(cell)
			_add_wall_body(cell)
		"c" when colosseum:
			_add_img(_floor_for(cell), cell)
			var prop := _add_img("colo_statue" if (cell.x + cell.y) % 2 == 0 else "colo_brazier", cell)
			prop.offset = Vector2(0, 16 - prop.texture.get_height() / 2.0)   # stands on this cell
			prop.z_index = 0
			_add_wall_body(cell)
		"c":
			_add_img(_floor_for(cell), cell)
			var col := _add_img("column", cell)
			col.offset = Vector2(0, -16)   # tall picture, but it stands on this cell
			col.z_index = 0
			_add_wall_body(cell)
		"x":
			_add_img(_floor_for(cell), cell)
			_add_img("crate", cell).z_index = 0
			_add_wall_body(cell)
		_:
			_add_img(_floor_for(cell), cell)  # floor under everything else

## A wall that faces the floor shows bricks; a wall with only walls below is dark (we see its top).
func _build_wall(cell: Vector2i) -> void:
	var face := not _is_wall(cell + Vector2i(0, 1))
	if colosseum:
		if face:   # the arena wall; the crowd stands behind it are drawn by _build_colosseum_extras
			_add_img("colo_wall", cell)
			if cell.x % 6 == 3:
				var b := _add_img("colo_banner_%s" % COLO_ELEMENTS[(cell.x / 6) % COLO_ELEMENTS.size()], cell, Vector2(0, -2))
				b.hframes = 2
				b.z_index = -9
				_banners.append(b)
		return
	if face:
		var name := "wall_mid"
		if cell.y == 0 and cell.x % 5 == 2:
			name = BANNERS[(cell.x / 5) % BANNERS.size()]
		_add_img(name, cell)
	else:
		var r := ColorRect.new()
		r.color = DARK
		r.position = Vector2(cell * TILE)
		r.size = Vector2(TILE, TILE)
		r.z_index = -10
		add_child(r)
		if not _is_wall(cell + Vector2i(1, 0)):
			_add_img("wall_outer_mid_left", cell).z_index = -8
		if not _is_wall(cell + Vector2i(-1, 0)):
			_add_img("wall_outer_mid_right", cell).z_index = -8
	# light stone rim on top of the wall
	if face or not _is_wall(cell + Vector2i(0, -1)):
		_add_img("wall_top_mid", cell, Vector2(0, -TILE)).z_index = -8

func _is_wall(cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return true
	return rows[cell.y][cell.x] == "#"

## Mostly plain stone, some cracked tiles. Chosen from the cell position (not random)
## so the arena looks the same every time.
func _floor_for(cell: Vector2i) -> String:
	var n := (cell.x * 73856093) ^ (cell.y * 19349663)   # mixes x and y so no pattern shows
	if colosseum:
		return "colo_sand_%d" % (1 + absi(n) % 4)
	return FLOORS[absi(n) % FLOORS.size()]

func _add_img(name: String, cell: Vector2i, offset := Vector2.ZERO) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(DIR % name)
	s.position = cell_center(cell) + offset
	s.z_index = -10
	if name.begins_with("colo_"):
		s.scale = Vector2.ONE * 0.5   # 2x art
	add_child(s)
	return s

func _add_wall_body(cell: Vector2i) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE, TILE)
	shape.shape = rect
	body.add_child(shape)
	body.position = cell_center(cell)
	add_child(body)
	return body

func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE + Vector2(TILE, TILE) / 2.0

func cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / TILE), floori(pos.y / TILE))

## Which map character is at this world position ("" if outside the map).
func char_at(pos: Vector2) -> String:
	var cell := cell_of(pos)
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return ""
	return rows[cell.y][cell.x]

## True if a wall (or column / crate) is at this world position. Used for line of sight.
func blocks_sight(pos: Vector2) -> bool:
	var c := char_at(pos)
	return c == "#" or c == "c" or c == "x" or c == ""
