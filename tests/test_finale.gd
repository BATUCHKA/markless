extends SceneTree
## Run: tests/run.sh tests/test_finale.gd

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	game.index = 0
	var finale = load("res://scenes/finale.tscn").instantiate()
	finale.skip_dialogue = true
	root.add_child(finale)
	await process_frame
	TestUtil.check(finale.holding_phase, "after the reveal, the hold-E moment starts")
	TestUtil.check(finale.nara_sprite.texture.resource_path.ends_with("nara_free.png"), "Nara's helmet is gone")
	finale.charge(1.0, true)
	TestUtil.check(finale.power > 0.0 and finale.power < 1.0, "holding E fills the power bar slowly (%.2f)" % finale.power)
	var p: float = finale.power
	finale.charge(0.5, false)
	TestUtil.check(finale.power < p and finale.power > 0.0, "letting go drains it, but not all at once")
	finale.charge(10.0, true)
	TestUtil.check(finale.power >= 1.0, "holding long enough fills the bar")
	TestUtil.check(finale.released, "Nara turns the fire aside")
	await create_timer(3.0).timeout
	TestUtil.check(game.index == 1, "after the fire, the story continues (index %d)" % game.index)

	var credits = load("res://scenes/credits.tscn").instantiate()
	root.add_child(credits)
	await process_frame
	var text: String = credits.get_node("Text").text
	TestUtil.check(text.contains("0x72") and text.contains("CC0"), "credits name the art pack and license")
	TestUtil.check(text.contains("Press Start 2P"), "credits name the font")
	quit(TestUtil.fails)
