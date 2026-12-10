extends StaticBody2D
## Iron gate of the pen. Closed = solid bars, open = raised gate you can walk under.

const CLOSED_TEX := preload("res://assets/dungeon/gate_closed.png")
const OPEN_TEX := preload("res://assets/dungeon/gate_open.png")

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
	sprite.texture = CLOSED_TEX
	add_child(sprite)
	set_closed(false)

func set_closed(value: bool) -> void:
	closed = value
	$Shape.set_deferred("disabled", not closed)
	$Sprite.texture = CLOSED_TEX if closed else OPEN_TEX
