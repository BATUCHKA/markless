extends SceneTree
## Run: tests/run.sh tests/test_menu.gd
## The title menu (start / controls / quit), the controls screen, and the pause menu's C and X.

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	return e

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	var title = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	await process_frame

	TestUtil.check(title.items.size() == 3 and title.items[0].text.contains("Эхлэх") and title.items[1].text.contains("Удирдлага") and title.items[2].text.contains("Гарах"), "the title menu: start, controls, quit")
	TestUtil.check(title.selected == 0, "start is chosen first")
	title._unhandled_input(_key(KEY_D))
	TestUtil.check(title.selected == 1, "D moves to controls")
	title._unhandled_input(_key(KEY_SPACE))
	TestUtil.check(title.controls.visible, "Space on controls opens the controls screen")
	TestUtil.check(title.controls.ROWS.size() >= 8, "it lists every key")
	title.controls._unhandled_input(_key(KEY_ESCAPE))
	TestUtil.check(not title.controls.visible, "Esc closes it")
	title._unhandled_input(_key(KEY_D))
	title._unhandled_input(_key(KEY_ENTER))
	TestUtil.check(game.quit_requested, "quit closes the game")
	game.quit_requested = false
	title._unhandled_input(_key(KEY_A))
	title._unhandled_input(_key(KEY_A))
	title.items[0].pressed.emit()   # a click on start
	TestUtil.check(game.index == 0 and not game.quit_requested, "start begins a new game")
	title.queue_free()
	await process_frame

	# The controls screen: every row fits on the screen.
	var cs := ControlsScreen.new()
	root.add_child(cs)
	cs.open()
	await process_frame
	await process_frame
	var bottom := 0.0
	for n in cs.get_children():
		if n is VBoxContainer:
			bottom = n.position.y + n.get_combined_minimum_size().y
	TestUtil.check(bottom > 26.0 and bottom <= 164.0, "the key list ends above the footer (%.0f px)" % bottom)
	cs.queue_free()

	# Pause: C opens the controls, X quits.
	var pause = root.get_node("Pause")
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	pause._unhandled_input(_key(KEY_ESCAPE))
	TestUtil.check(pause.visible and paused, "Esc pauses")
	TestUtil.check(pause.label.text.contains("C: удирдлага") and pause.label.text.contains("X: тоглоомоос гарах"), "the pause menu lists C and X")
	pause._unhandled_input(_key(KEY_C))
	TestUtil.check(pause.controls.visible, "C opens the controls")
	pause._unhandled_input(_key(KEY_X))
	TestUtil.check(not game.quit_requested, "keys go to the controls screen while it shows")
	pause.controls._unhandled_input(_key(KEY_ESCAPE))
	TestUtil.check(not pause.controls.visible and pause.visible, "Esc closes the controls, the pause menu stays")
	pause._unhandled_input(_key(KEY_X))
	TestUtil.check(game.quit_requested, "X quits the game")
	pause._set_paused(false)
	TestUtil.done(self)
