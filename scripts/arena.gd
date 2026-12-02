class_name Arena
extends Node2D
## Builds a level from an ASCII map. One character = one 16x16 tile.
##   #  wall          .  sand floor     S  spike trap     R  rubble (refills stones)
##   p  pen floor     G  gate           L  lever          P  player start
##   H  hound spawn
## Actors (P, H) stand on sand floor. The trial script spawns them from `cells`.

const TILE := 16

const FLOOR_TEX := preload("res://assets/tiles/TilesetFloor.png")
const WALL_TEX := preload("res://assets/tiles/TilesetRelief.png")
const DUNGEON_TEX := preload("res://assets/tiles/TilesetDungeon.png")

# Where each tile picture sits inside its tileset image (in tiles, not pixels).
const SAND := Vector2i(7, 2)
const PEN := Vector2i(12, 2)
const RUBBLE := Vector2i(1, 4)
const WALL := Vector2i(5, 6)
const SPIKES := Vector2i(4, 1)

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
			_add_tile(WALL_TEX, WALL, cell)
			_add_wall_body(cell)
		"S":
			_add_tile(DUNGEON_TEX, SPIKES, cell)
		"p":
			_add_tile(FLOOR_TEX, PEN, cell)
		"R":
			_add_tile(FLOOR_TEX, SAND, cell)
			_add_tile(FLOOR_TEX, RUBBLE, cell)
		_:
			_add_tile(FLOOR_TEX, SAND, cell)  # floor under everything else

func _add_tile(tex: Texture2D, atlas: Vector2i, cell: Vector2i) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.region_enabled = true
	s.region_rect = Rect2(atlas * TILE, Vector2(TILE, TILE))
	s.position = cell_center(cell)
	s.z_index = -10
	add_child(s)

func _add_wall_body(cell: Vector2i) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE, TILE)
	shape.shape = rect
	body.add_child(shape)
	body.position = cell_center(cell)
	add_child(body)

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
