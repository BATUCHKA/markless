class_name Arena
extends Node2D
## Builds a level from an ASCII map. One character = one 16x16 tile.
##   #  wall          .  sand floor     S  spike trap     R  rubble (refills stones)
##   p  pen floor     G  gate           L  lever          P  player start
##   H  hound spawn   O  open pit (trap)  E  exit stairs  c  column  x  crate
##   any other letter (h, J, C, T, X...) = floor; trial scripts use them as markers.
## Actors (P, H) stand on sand floor. The trial script spawns them from `cells`.

const TILE := 16
const PIT_LAYER := 4   # physics layer 3: open pits block Nara, but enemies can walk in and fall

## Art: 0x72 DungeonTileset II (CC0), one PNG per tile in res://assets/dungeon/.
const DIR := "res://assets/dungeon/%s.png"
const FLOORS := ["floor_1", "floor_1", "floor_1", "floor_1", "floor_2", "floor_3", "floor_4", "floor_1", "floor_5", "floor_6", "floor_1", "floor_7", "floor_8"]
const BANNERS := ["wall_banner_red", "wall_banner_blue", "wall_banner_green", "wall_banner_yellow"]  # the noble houses
const DARK := Color(0.13, 0.08, 0.1)   # inside of thick walls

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

func _build_cell(c: String, cell: Vector2i) -> void:
	match c:
		"#":
			_build_wall(cell)
			_add_wall_body(cell)
		"S":
			_add_img("floor_spikes_anim_f3", cell)
		"O":
			_add_img("hole", cell)
			_add_wall_body(cell).collision_layer = PIT_LAYER
		"E":
			_add_img("floor_stairs", cell)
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
		"p":
			_add_img("floor_1", cell).modulate = Color(0.7, 0.62, 0.6)   # darker pen floor
		"R":
			_add_img(_floor_for(cell), cell)
			var rock := Sprite2D.new()   # grey stone pile: easy to spot
			rock.texture = preload("res://assets/ui/Rock.png")
			rock.position = cell_center(cell)
			rock.z_index = -9
			add_child(rock)
		_:
			_add_img(_floor_for(cell), cell)  # floor under everything else

## A wall that faces the floor shows bricks; a wall with only walls below is dark (we see its top).
func _build_wall(cell: Vector2i) -> void:
	var face := not _is_wall(cell + Vector2i(0, 1))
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
	return FLOORS[absi(n) % FLOORS.size()]

func _add_img(name: String, cell: Vector2i, offset := Vector2.ZERO) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(DIR % name)
	s.position = cell_center(cell) + offset
	s.z_index = -10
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

## Spikes and open pits: anything that steps here falls.
func is_trap(pos: Vector2) -> bool:
	var c := char_at(pos)
	return c == "S" or c == "O"

## True if a wall (or column / crate) is at this world position. Used for line of sight.
func blocks_sight(pos: Vector2) -> bool:
	var c := char_at(pos)
	return c == "#" or c == "c" or c == "x" or c == ""
