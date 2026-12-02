extends Node2D
## Generic story scene: plays the lines for Game.story_key, then goes to the next chapter.

@onready var box = $DialogueBox

func _ready() -> void:
	box.finished.connect(_on_finished)
	box.play(Story.SCENES[Game.story_key])

func _on_finished() -> void:
	Game.next()
