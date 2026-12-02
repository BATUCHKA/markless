extends SceneTree
## Run: godot --headless --path . -s tests/test_game.gd

func _initialize() -> void:
	var game = load("res://scripts/game.gd").new()
	game.dry_run = true  # don't really change scenes inside the test

	TestUtil.check(game.scene_for("story:prologue") == "res://scenes/story.tscn", "story entry maps to story scene")
	TestUtil.check(game.story_key == "prologue", "story key remembered")
	TestUtil.check(game.scene_for("res://scenes/trial_pit.tscn") == "res://scenes/trial_pit.tscn", "scene path passes through")

	game.start_new()
	TestUtil.check(game.index == 0, "new game starts at chapter 0")
	game.next()
	TestUtil.check(game.index == 1, "next() moves to chapter 1")
	TestUtil.check(game.current_scene_path() == "res://scenes/trial_pit.tscn", "chapter 1 is the Pit")
	game.restart()
	TestUtil.check(game.index == 1, "restart() stays on the same chapter")
	game.next()
	game.next()
	TestUtil.check(game.index == game.CHAPTERS.size() - 1, "next() never runs past the last chapter")
	game.free()
	quit(TestUtil.fails)
