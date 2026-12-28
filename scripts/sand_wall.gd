class_name SandWall
extends StaticBody2D
## Iset's sand wall (Q, after absorbing sand). 3x3 tiles; blocks bodies, shots and wind; crumbles after 3 s.

const LIFETIME := 3.0
const SIZE := 48.0                 # 3 tiles across (the art is scaled to match)
const TEX := preload("res://assets/dungeon/wall_mid.png")

var life := LIFETIME
var _sprite := Sprite2D.new()
var _art: Texture2D   # 4 frames: rising 0-2, crumbling 3

func _ready() -> void:
	add_to_group("sand_walls")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(SIZE, SIZE)
	shape.shape = rect
	add_child(shape)
	_art = Fx.tex("fx_sand_wall.png")
	_sprite.texture = _art if _art else TEX
	if _art:
		_sprite.hframes = 4
	else:
		_sprite.modulate = Color(1, 0.85, 0.55)
	# Fit the art to SIZE (art of any resolution: 16x24 old, 48x72 now); the taller part rises above it.
	var fw := _sprite.texture.get_width() / float(_sprite.hframes)
	var fh := float(_sprite.texture.get_height())
	_sprite.scale = Vector2.ONE * (SIZE / fw)
	_sprite.offset = Vector2(0, -(fh - fw) / 2.0)
	add_child(_sprite)

## True if `pos` is on the wall, or within `margin` of its square.
func covers(pos: Vector2, margin: float) -> bool:
	var d := (pos - global_position).abs()
	return d.x <= SIZE / 2.0 + margin and d.y <= SIZE / 2.0 + margin

func _physics_process(delta: float) -> void:
	life -= delta
	modulate.a = clampf(life / 0.5, 0.3, 1.0)   # fades in the last half second
	if _art:
		var age := LIFETIME - life
		_sprite.frame = 3 if life < 0.4 else mini(int(age / 0.07), 2)
	if life <= 0.0:
		queue_free()
