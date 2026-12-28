extends SceneTree
## Run: tests/run.sh tests/test_skip.gd
## The intro (prologue) has a skip button: it goes straight to the first duel. Other story scenes do not.

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	game.index = 0
	game.story_key = "prologue"
	var scene = load("res://scenes/story.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	TestUtil.check(scene.skip_button != null and scene.skip_button.visible, "the intro shows a skip button")
	TestUtil.check(scene.box.active and scene.box.line_index == 0, "the intro starts on its first line")
	scene.skip_button.pressed.emit()
	TestUtil.check(game.index == 1, "skip goes straight to the next chapter (the sand duel)")
	scene.box.finished.emit()
	TestUtil.check(game.index == 1, "skipping and finishing never jump two chapters")
	scene.queue_free()

	game.index = 0
	var tab := InputEventAction.new()
	tab.action = "skip"
	tab.pressed = true
	var scene2 = load("res://scenes/story.tscn").instantiate()
	root.add_child(scene2)
	await process_frame
	scene2._unhandled_input(tab)
	TestUtil.check(game.index == 1, "Tab skips too")
	scene2.queue_free()

	game.index = 2
	game.story_key = "camp1"
	var camp = load("res://scenes/story.tscn").instantiate()
	root.add_child(camp)
	await process_frame
	TestUtil.check(camp.skip_button == null, "the camp scenes have no skip button")
	camp._unhandled_input(tab)
	TestUtil.check(game.index == 2, "Tab does nothing there")
	camp.queue_free()
	await process_frame
	TestUtil.done(self)
