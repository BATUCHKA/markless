extends SceneTree
## Run: tests/run.sh tests/test_dialogue.gd

var finished_count := 0

func _initialize() -> void:
	var box = load("res://scenes/ui/dialogue_box.tscn").instantiate()
	root.add_child(box)
	await process_frame  # let _ready run
	box.finished.connect(func(): finished_count += 1)
	box.play([
		{"who": "Ибра", "text": "Зүгээр л домог, хүүхэд минь."},
		{"who": "Исет", "text": "Тэгвэл яагаад ярьдаг юм бэ?"},
	])
	TestUtil.check(box.is_typing(), "text types out letter by letter")
	box.skip_or_advance()
	TestUtil.check(box.line_index == 0, "first press does not skip the line")
	TestUtil.check(not box.is_typing(), "first press shows the full text")
	paused = true
	var ev := InputEventAction.new()
	ev.action = "advance"
	ev.pressed = true
	box._unhandled_input(ev)
	TestUtil.check(box.line_index == 0, "the pause menu stops the dialogue from advancing")
	paused = false
	box.skip_or_advance()
	TestUtil.check(box.line_index == 1, "second press goes to next line")
	box.skip_or_advance()
	box.skip_or_advance()
	box.skip_or_advance()  # extra spam after the end
	TestUtil.check(finished_count == 1, "finished fires exactly once (got %d)" % finished_count)

	# Story data sanity: every scene has lines, every speaker has a portrait entry.
	var all := {}
	all.merge(Story.SCENES)
	all.merge(Story.BARKS)
	for key in ["prologue", "camp1", "camp2", "finale_reveal", "finale_truth", "epilogue"]:
		TestUtil.check(Story.SCENES.has(key) and Story.SCENES[key].size() > 0, "story scene '%s' has lines" % key)
	for key in ["pit_start", "pit_wave", "pit_win", "maze_start", "maze_sabotage", "maze_win",
			"ring_start", "ring_phase2", "ring_phase3", "ring_win"]:
		TestUtil.check(Story.BARKS.has(key) and Story.BARKS[key].size() > 0, "bark '%s' has lines" % key)
	var bad_speakers := []
	for key in all:
		for line in all[key]:
			if not Cast.PORTRAITS.has(line["who"]):
				bad_speakers.append(line["who"])
	TestUtil.check(bad_speakers.is_empty(), "every speaker is in Cast (unknown: %s)" % str(bad_speakers))
	# Mongolian words are long: a line must fit the box (3 rows of ~31 letters).
	var too_long := []
	for key in all:
		for line in all[key]:
			if line["text"].length() > Story.MAX_LINE:
				too_long.append("%s: %s" % [key, line["text"]])
	TestUtil.check(too_long.is_empty(), "every line fits the box (too long: %s)" % str(too_long))

	# Story scene plays Story.SCENES[Game.story_key], then moves to the next chapter.
	var game = root.get_node("Game")
	game.dry_run = true
	game.index = 0
	game.scene_for("story:prologue")
	var scene = load("res://scenes/story.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var sbox = scene.get_node("DialogueBox")
	TestUtil.check(sbox.lines.size() == Story.SCENES["prologue"].size(), "story scene plays the prologue")
	for i in Story.SCENES["prologue"].size() * 2:
		sbox.skip_or_advance()
	TestUtil.check(game.index == 1, "after the prologue the game moves to the next chapter")
	TestUtil.done(self)
