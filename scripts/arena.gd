class_name Arena
extends Node2D
## Builds a level from an ASCII map. One character = one 16x16 tile.
##   #  wall          .  sand floor     S  spike trap     R  rubble (refills stones)
##   p  pen floor     G  gate           L  lever          P  player start
##   H  hound spawn
## Actors (P, H) stand on sand floor. The trial script spawns them from `cells`.

const TILE := 16

const FLOOR_TEX := preload("res://assets/tiles/TilesetFloor.png")
const WALL_TEX := preload("res://assets/tiles/TilesetDesert.png")
const DUNGEON_TEX := preload("res://assets/tiles/TilesetDungeon.png")
const ROCK_TEX := preload("res://assets/ui/Rock.png")   # rubble pile: grey rocks, easy to spot

# Where each tile picture sits inside its tileset image (in tiles, not pixels).
const SAND := Vector2i(1, 1)                  # plain sand
const SAND_DETAILS := [Vector2i(0, 4)]       # scratch marks
const PEN := Vector2i(12, 2)
const WALL := Vector2i(15, 8)                 # sandstone block (TilesetDesert)
const WALL_FACE := Vector2i(15, 6)            # sandstone with shadow, faces the floor
const WALL_TINT := Color(0.82, 0.7, 0.6)      # darker than the sand so walls stand out
const CROWD := ["Noble", "Woman", "OldMan3", "Sultan2", "RedGladiator", "FighterRed"]  # all 4x7 sheets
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
			var face := cell.y + 1 < rows.size() and rows[cell.y + 1][cell.x] != "#"
			_add_tile(WALL_TEX, WALL_FACE if face else WALL, cell).modulate = WALL_TINT
			if face:
				_add_wall_shadow(cell + Vector2i(0, 1))
			if cell.y == 0 and cell.x % 2 == 1:
				_add_spectator(cell)
			_add_wall_body(cell)
		"S":
			_add_tile(DUNGEON_TEX, SPIKES, cell)
		"p":
			_add_tile(FLOOR_TEX, PEN, cell)
		"R":
			_add_tile(FLOOR_TEX, SAND, cell)
			var rock := _add_tile(ROCK_TEX, Vector2i.ZERO, cell)
			rock.z_index = -9
		_:
			_add_tile(FLOOR_TEX, _sand_for(cell), cell)  # floor under everything else

## Mostly plain sand, with a scratch or pebble on some cells so the floor isn't flat.
## Chosen from the cell position (not random) so the arena looks the same every time.
func _sand_for(cell: Vector2i) -> Vector2i:
	var n := (cell.x * 7 + cell.y * 13) % 9
	if n < SAND_DETAILS.size():
		return SAND_DETAILS[n]
	return SAND

## A spectator standing on the top wall, gently bobbing.
func _add_spectator(cell: Vector2i) -> void:
	var who: String = CROWD[(cell.x / 2) % CROWD.size()]
	var s := Sprite2D.new()
	s.texture = load("res://assets/chars/%s/SpriteSheet.png" % who)
	s.hframes = 4
	s.vframes = 7
	s.frame = 0    # facing down, toward the pit
	s.position = cell_center(cell) + Vector2(0, -3)
	s.z_index = -5
	add_child(s)
	var t := s.create_tween().set_loops()
	t.tween_property(s, "position:y", s.position.y - 2, 0.4 + 0.1 * (cell.x % 3))
	t.tween_property(s, "position:y", s.position.y, 0.4 + 0.1 * (cell.x % 3))

func _add_tile(tex: Texture2D, atlas: Vector2i, cell: Vector2i) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.region_enabled = true
	s.region_rect = Rect2(atlas * TILE, Vector2(TILE, TILE))
	s.position = cell_center(cell)
	s.z_index = -10
	add_child(s)
	return s

## A soft dark strip at the top of the floor cell under a wall, like the wall's shadow.
func _add_wall_shadow(cell: Vector2i) -> void:
	var r := ColorRect.new()
	r.color = Color(0.25, 0.1, 0.05, 0.25)
	r.position = Vector2(cell * TILE)
	r.size = Vector2(TILE, 5)
	r.z_index = -9
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)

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
