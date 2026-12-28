extends CanvasLayer
## Autoload "Pause": ESC stops the game and shows a small menu.
##   ESC  continue    R  restart this chapter    N  skip to next chapter (for demos)
##   Q    back to the title screen    C  the controls    X  quit the game completely

var panel := ColorRect.new()
var label := Label.new()
var controls := ControlsScreen.new()

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.color = Color(0.05, 0.02, 0.04, 0.85)
	panel.size = Vector2(320, 180)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	label.text = "ТҮР ЗОГСЛОО\n\nESC: үргэлжлүүлэх\nR: дахин эхлэх\nN: дараагийн бүлэг\nC: удирдлага\nQ: үндсэн цэс рүү" + ("" if OS.has_feature("web") else "\nX: тоглоомоос гарах")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(320, 150)
	label.position = Vector2(0, 22)
	label.add_theme_constant_override("line_spacing", 6)
	add_child(label)
	add_child(controls)   # its own layer, above this menu
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo) or controls.visible:
		return
	var on_title := get_tree().current_scene != null and get_tree().current_scene.scene_file_path.ends_with("title.tscn")
	if event.is_action_pressed("pause") and not on_title:
		_set_paused(not visible)
	elif visible:
		match event.keycode:
			KEY_R:
				_set_paused(false)
				Game.restart()
			KEY_N:
				_set_paused(false)
				Game.next()
			KEY_Q:
				_set_paused(false)
				get_tree().change_scene_to_file("res://scenes/title.tscn")
			KEY_C:
				controls.open()
			KEY_X:
				Game.quit_game()
	else:
		return
	get_viewport().set_input_as_handled()

func _set_paused(on: bool) -> void:
	visible = on
	get_tree().paused = on
