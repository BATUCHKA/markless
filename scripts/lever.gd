extends Node2D
## Lever: press E next to it to close/open every gate.

signal toggled(closed: bool)

const DUNGEON_TEX := preload("res://assets/tiles/TilesetDungeon.png")

var pulled := false

func _ready() -> void:
	add_to_group("interactable")
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = DUNGEON_TEX
	sprite.region_enabled = true
	add_child(sprite)
	_update_sprite()

func interact() -> void:
	pulled = not pulled
	for gate in get_tree().get_nodes_in_group("gates"):
		gate.set_closed(pulled)
	_update_sprite()
	toggled.emit(pulled)

func reset() -> void:
	if pulled:
		interact()

func _update_sprite() -> void:
	# red switch = gates closed, blue switch = gates open
	$Sprite.region_rect = Rect2(48 if pulled else 64, 48, 16, 16)
