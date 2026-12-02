extends Node2D
## Test helper: remembers the last noise it heard.
var heard_at = null
func _ready() -> void:
	add_to_group("listeners")
func hear(pos: Vector2) -> void:
	heard_at = pos
