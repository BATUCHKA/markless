extends SceneTree
## Run: godot --headless --path . -s tests/test_setup.gd

func _initialize() -> void:
	for a in ["move_up", "move_down", "move_left", "move_right", "dash", "strike", "sand_wall", "interact", "advance", "pause"]:
		TestUtil.check(InputMap.has_action(a), "input action '%s' exists" % a)
	TestUtil.check(not InputMap.has_action("throw"), "no throw action any more")
	TestUtil.check(ResourceLoader.exists("res://assets/ui/PressStart2P.ttf"), "pixel font imported")
	TestUtil.check(ProjectSettings.get_setting("display/window/size/viewport_width") == 320, "viewport is 320 wide")
	var left_click := InputEventMouseButton.new()
	left_click.button_index = MOUSE_BUTTON_LEFT
	left_click.pressed = true
	TestUtil.check(InputMap.event_is_action(left_click, "strike"), "left mouse button strikes (same as J)")
	TestUtil.done(self)
