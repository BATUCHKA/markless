extends StaticBody2D
## Iron gate of the pen. Closed = solid block, open = nothing there.

const WALL_TEX := preload("res://assets/dungeon/wall_mid.png")   # closed gate = brick wall

var closed := false

func _ready() -> void:
	add_to_group("gates")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 16)
	shape.shape = rect
	shape.name = "Shape"
	add_child(shape)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = WALL_TEX
	sprite.modulate = Color(1, 0.8, 0.75)
	add_child(sprite)
	set_closed(false)

func set_closed(value: bool) -> void:
	closed = value
	$Shape.set_deferred("disabled", not closed)
	$Sprite.visible = closed
