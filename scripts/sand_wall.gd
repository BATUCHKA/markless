class_name SandWall
extends StaticBody2D
## Iset's sand wall (Q, after absorbing sand). One tile; blocks bodies, shots and wind; crumbles after 3 s.

const LIFETIME := 3.0
const TEX := preload("res://assets/dungeon/wall_mid.png")

var life := LIFETIME

func _ready() -> void:
	add_to_group("sand_walls")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 16)
	shape.shape = rect
	add_child(shape)
	var sprite := Sprite2D.new()
	sprite.texture = TEX
	sprite.modulate = Color(1, 0.85, 0.55)
	add_child(sprite)

func _physics_process(delta: float) -> void:
	life -= delta
	modulate.a = clampf(life / 0.5, 0.3, 1.0)   # fades in the last half second
	if life <= 0.0:
		queue_free()
