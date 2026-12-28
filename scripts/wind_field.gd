class_name WindField
extends Node2D
## The Wind noble's gimmick, "the eye of the storm".
## The wind blows one way across the arena and turns every SHIFT_EVERY seconds (the floor arrows
## blink toward the new way WARN_TIME first). Iset's dash goes twice as far with the wind at her
## back, half as far into it. At half his HP a cyclone wall rises at the arena's edge and closes
## in: outside it she is pushed back in and hurt.

const SHIFT_EVERY := 5.0
const WARN_TIME := 1.2
const TAIL_SCALE := 2.0            # dash with the wind
const HEAD_SCALE := 0.5            # dash into the wind
const ALIGN := 0.5                 # |dot| above this: with / against the wind
const DIRS := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
const ARROW_EVERY := 64.0          # floor arrows on this grid
const WALL_SHRINK_TIME := 20.0     # seconds from the arena's edge to WALL_MIN
const WALL_MIN := 90.0
const WALL_PUSH := 70.0            # px/s back inside
const WALL_HURT_EVERY := 1.5
const WALL_PIECE_EVERY := 28.0     # cyclone wall sprites along the circle
const WIND := Color(0.25, 0.65, 0.63)

var arena: Arena
var boss: Node2D
var dir: Vector2 = Vector2.RIGHT
var next_dir: Vector2 = Vector2.RIGHT
var shift_left := SHIFT_EVERY
var wall_on := false
var wall_radius := 0.0
var wall_start := 0.0
var t := 0.0
var _hurt_left := 0.0
var _arrows: Array[Sprite2D] = []
var _arrow_tex: Texture2D
var _wall_tex: Texture2D
var _wall_pieces: Array[Sprite2D] = []

## The wind of this duel, or null (every other fight).
static func current(tree: SceneTree) -> WindField:
	return tree.get_first_node_in_group("wind_field") as WindField

## Dash length multiplier for a dash toward `dash_dir` (1.0 when there is no wind).
static func dash_scale_in(tree: SceneTree, dash_dir: Vector2) -> float:
	var f := current(tree)
	return f.dash_scale(dash_dir) if f else 1.0

func dash_scale(dash_dir: Vector2) -> float:
	var d := dash_dir.normalized().dot(dir)
	if d > ALIGN:
		return TAIL_SCALE
	if d < -ALIGN:
		return HEAD_SCALE
	return 1.0

## Sudden reversal: the wind turns round after `warn` seconds (the arrows blink first).
func reverse(warn: float) -> void:
	next_dir = -dir
	shift_left = warn

func warning() -> bool:
	return shift_left <= WARN_TIME

func centre() -> Vector2:
	return Vector2(arena.rows[0].length(), arena.rows.size()) * Arena.TILE / 2.0

func _ready() -> void:
	if arena == null and boss:
		arena = boss.get("arena")   # the trial hands the noble his arena after he is made
	add_to_group("wind_field")
	z_index = -9   # on the floor, under people
	dir = DIRS[randi() % DIRS.size()]
	next_dir = dir
	_arrow_tex = Fx.tex("fx_wind_arrow.png")
	_wall_tex = Fx.tex("fx_cyclone_wall.png")
	if _arrow_tex and arena:
		var size := Vector2(arena.rows[0].length(), arena.rows.size()) * Arena.TILE
		var y := ARROW_EVERY / 2.0
		while y < size.y:
			var x := ARROW_EVERY / 2.0
			while x < size.x:
				if not arena.blocks_sight(Vector2(x, y)):
					var a := Sprite2D.new()
					a.texture = _arrow_tex
					a.hframes = 4
					a.modulate.a = 0.55
					a.position = Vector2(x, y)
					add_child(a)
					_arrows.append(a)
				x += ARROW_EVERY
			y += ARROW_EVERY

## His HP fell to half: the cyclone wall rises at the arena's edge.
func raise_wall() -> void:
	if arena == null and boss:
		arena = boss.get("arena")
	if wall_on or arena == null:
		return
	wall_on = true
	var c := centre()
	wall_start = minf(c.x, c.y) - Arena.TILE
	wall_radius = wall_start
	_hurt_left = 0.0
	get_node("/root/Sfx").play("wind")
	if _wall_tex:
		var n := maxi(int(TAU * wall_start / WALL_PIECE_EVERY), 12)
		for i in n:
			var s := Sprite2D.new()
			s.texture = _wall_tex
			s.hframes = 4
			s.scale = Vector2.ONE * 0.5
			s.z_index = 4   # over people: a wall of wind
			add_child(s)
			_wall_pieces.append(s)

func _physics_process(delta: float) -> void:
	t += delta
	shift_left -= delta
	if shift_left <= WARN_TIME and next_dir == dir:
		var options := DIRS.filter(func(d): return d != dir)
		next_dir = options[randi() % options.size()]
	if shift_left <= 0.0:
		dir = next_dir
		shift_left = SHIFT_EVERY
		get_node("/root/Sfx").play("wind")
	if wall_on:
		wall_radius = maxf(wall_radius - (wall_start - WALL_MIN) / WALL_SHRINK_TIME * delta, WALL_MIN)
		_push_back(delta)
	_update_art()
	queue_redraw()

## Outside the wall: blown back in, and hurt every WALL_HURT_EVERY seconds.
func _push_back(delta: float) -> void:
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var off := player.global_position - centre()
	if off.length() <= wall_radius:
		return
	if player.has_method("knock"):
		player.knock(-off.normalized() * minf(WALL_PUSH * delta, off.length() - wall_radius + 1.0))
	if _hurt_left <= 0.0 and player.has_method("hurt"):
		_hurt_left = WALL_HURT_EVERY
		player.hurt(1, false)

## Keeps `pos` inside the wall (the noble flies along its inside edge).
func clamp_inside(pos: Vector2, margin := 12.0) -> Vector2:
	if not wall_on:
		return pos
	var off := pos - centre()
	var r := wall_radius - margin
	return centre() + off.limit_length(maxf(r, 0.0))

func _update_art() -> void:
	var show := next_dir if warning() and int(t * 8.0) % 2 == 0 else dir
	for a in _arrows:
		a.rotation = show.angle()
		a.frame = Fx.loop_frame(4, t, 8.0)
		a.modulate = Color(1.4, 1.4, 1.4, 0.8) if warning() else Color(1, 1, 1, 0.55)
	if _wall_pieces.is_empty():
		return
	var c := centre()
	for i in _wall_pieces.size():
		var ang := TAU * i / _wall_pieces.size() + t * 0.4
		var s := _wall_pieces[i]
		s.global_position = c + Vector2.from_angle(ang) * wall_radius
		s.rotation = ang + PI / 2.0
		s.frame = Fx.loop_frame(4, t + i * 0.13, 10.0)

## No art: drawn shapes.
func _draw() -> void:
	if arena == null:
		return
	if _arrows.is_empty():
		var show := next_dir if warning() and int(t * 8.0) % 2 == 0 else dir
		var col := Color(WIND.lightened(0.4), 0.8 if warning() else 0.4)
		var size := Vector2(arena.rows[0].length(), arena.rows.size()) * Arena.TILE
		var y := ARROW_EVERY / 2.0
		while y < size.y:
			var x := ARROW_EVERY / 2.0
			while x < size.x:
				var p := Vector2(x, y) + show * fmod(t * 20.0, 12.0)
				draw_line(p - show * 8.0, p + show * 8.0, col, 2.0)
				draw_line(p + show * 8.0, p + show * 3.0 + show.orthogonal() * 4.0, col, 2.0)
				draw_line(p + show * 8.0, p + show * 3.0 - show.orthogonal() * 4.0, col, 2.0)
				x += ARROW_EVERY
			y += ARROW_EVERY
	if wall_on and _wall_pieces.is_empty():
		draw_arc(centre(), wall_radius, t * 0.5, t * 0.5 + TAU, 64, Color(WIND, 0.8), 4.0)
		draw_arc(centre(), wall_radius + 5.0, -t, -t + TAU, 64, Color(WIND.lightened(0.4), 0.5), 2.0)
