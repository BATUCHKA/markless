extends Node2D
## Lever: press E next to it to close/open every gate.

signal toggled(closed: bool)

const LEVER_OFF := preload("res://assets/dungeon/lever_left.png")
const LEVER_ON := preload("res://assets/dungeon/lever_right.png")

var pulled := false

func _ready() -> void:
	add_to_group("interactable")
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	add_child(sprite)
	_update_sprite()

func interact() -> void:
	pulled = not pulled
	Sfx.play("lever")
	for gate in get_tree().get_nodes_in_group("gates"):
		gate.set_closed(pulled)
	_update_sprite()
	toggled.emit(pulled)

func reset() -> void:
	if pulled:
		interact()

func _update_sprite() -> void:
	$Sprite.texture = LEVER_ON if pulled else LEVER_OFF
