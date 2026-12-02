extends SceneTree
## Run: tests/run.sh tests/test_smoke.gd
## Loads every chapter of the game in order and lets it run a little.
## Any script error makes tests/run.sh fail.

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	for i in game.CHAPTERS.size():
		game.index = i
		var path: String = game.current_scene_path()
		var scene = load(path).instantiate()
		if "skip_dialogue" in scene:
			scene.skip_dialogue = false   # play it like a real player would
		root.add_child(scene)
		for f in 30:
			await process_frame
		TestUtil.check(scene.is_inside_tree(), "chapter %d runs: %s %s" % [i, path, game.story_key])
		scene.queue_free()
		await process_frame
	var title = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	await process_frame
	TestUtil.check(title.is_inside_tree(), "title screen runs")
	quit(TestUtil.fails)
