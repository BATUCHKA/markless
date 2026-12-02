extends Control
## End of the Stage 1 demo.

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("advance"):
		get_tree().change_scene_to_file("res://scenes/title.tscn")
