extends StaticBody2D
## Iron gate of the pen. Closed = solid block, open = nothing there.

const DUNGEON_TEX := preload("res://assets/tiles/TilesetDungeon.png")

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
	sprite.texture = DUNGEON_TEX
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, 48, 16, 16)
	add_child(sprite)
	set_closed(false)

func set_closed(value: bool) -> void:
	closed = value
	$Shape.set_deferred("disabled", not closed)
	$Sprite.visible = closed
