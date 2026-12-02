extends Control
## Title screen. Space / Enter / click starts a new game.

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("advance"):
		Game.start_new()
