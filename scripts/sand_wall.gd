class_name SandWall
extends StaticBody2D
## Iset's sand wall (Q, after absorbing sand). One tile; blocks bodies, shots and wind; crumbles after 3 s.

const LIFETIME := 3.0
const TEX := preload("res://assets/dungeon/wall_mid.png")

var life := LIFETIME
var _sprite := Sprite2D.new()
var _art: Texture2D   # 4 frames: rising 0-2, crumbling 3

func _ready() -> void:
	add_to_group("sand_walls")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 16)
	shape.shape = rect
	add_child(shape)
	_art = Fx.tex("fx_sand_wall.png")
	_sprite.texture = _art if _art else TEX
	if _art:
		_sprite.hframes = 4
		_sprite.offset = Vector2(0, -4)   # 24 px tall: stands on its tile
	else:
		_sprite.modulate = Color(1, 0.85, 0.55)
	add_child(_sprite)

func _physics_process(delta: float) -> void:
	life -= delta
	modulate.a = clampf(life / 0.5, 0.3, 1.0)   # fades in the last half second
	if _art:
		var age := LIFETIME - life
		_sprite.frame = 3 if life < 0.4 else mini(int(age / 0.07), 2)
	if life <= 0.0:
		queue_free()
