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
	TestUtil.check(game.current_scene_path() == "res://scenes/trial_sand.tscn", "chapter 1 is the Sand duel")
	TestUtil.check(game.powers().is_empty(), "no powers in the first duel")
	game.duel_points = 2
	game.restart()
	TestUtil.check(game.index == 1, "restart() stays on the same chapter")
	TestUtil.check(game.duel_points == 0 and game.duel_damage == 0, "restart (died / pause R) starts the duel over: his HP and points are back")
	game.next()
	TestUtil.check(game.duel_points == 0, "next() clears duel points")
	game.next()  # trial_wind
	TestUtil.check(game.powers() == ["sand"], "powers follow the chapter: sand in the wind duel")
	game.next()
	game.next()  # trial_lightning
	TestUtil.check(game.current_scene_path() == "res://scenes/trial_lightning.tscn", "the lightning duel comes after the wind duel")
	TestUtil.check(game.powers() == ["sand", "wind"], "powers follow the chapter: sand + wind in the lightning duel")
	game.next()
	game.next()  # trial_ring
	TestUtil.check(game.current_scene_path() == "res://scenes/trial_ring.tscn", "Cassian's duel comes after the lightning duel")
	TestUtil.check(game.powers() == ["sand", "wind", "lightning"], "powers follow the chapter: sand + wind + lightning vs Cassian")
	for i in game.CHAPTERS.size() + 3:
		game.next()
	TestUtil.check(game.index == game.CHAPTERS.size() - 1, "next() never runs past the last chapter")
	game.duel_points = 1
	game.start_new()
	TestUtil.check(game.duel_points == 0 and game.powers().is_empty(), "new game: no points, no powers")
	TestUtil.check(game.CHAPTERS.has("res://scenes/trial_wind.tscn") and game.CHAPTERS.has("res://scenes/trial_ring.tscn"), "all three duels are in the game")
	TestUtil.check(game.CHAPTERS[-1] == "res://scenes/credits.tscn", "the game ends with the credits")
	game.free()
	TestUtil.done(self)
