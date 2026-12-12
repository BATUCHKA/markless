extends SceneTree
## Run: tests/run.sh tests/test_audio.gd
## Every sound and music track the game asks for exists and loads (Egyptian-style audio pack).

func _initialize() -> void:
	var sfx = root.get_node("Sfx")
	var names := ["dash", "hurt", "punch", "sand", "impact", "wind", "zap", "thunder", "fire", "power",
		"shake", "gong", "win", "death", "text", "tap"]
	var missing := []
	for n in names:
		if not sfx.SOUNDS.has(n) or load(sfx.SOUNDS[n]) == null:
			missing.append(n)
	TestUtil.check(missing.is_empty(), "every sound name has a file that loads (missing: %s)" % [missing])
	var old := []
	for n in sfx.SOUNDS:
		if not String(sfx.SOUNDS[n]).get_file().begins_with("eg_"):
			old.append(n)
	TestUtil.check(old.is_empty(), "all sounds come from the new Egyptian-style set (old: %s)" % [old])

	var tracks := ["fight", "tension", "sad", "ascension", "credits", "dungeon", "camp", "final"]
	var bad := []
	for t in tracks:
		if sfx.track_stream(t) == null:
			bad.append(t)
	TestUtil.check(bad.is_empty(), "every music track loads, ogg or mp3 (missing: %s)" % [bad])
	TestUtil.check(sfx.track_stream("final") is AudioStreamMP3, "an mp3 track works too")
	var ring = load("res://scenes/trial_ring.tscn").instantiate()
	TestUtil.check(ring.music == "final", "Cassian's duel has its own track")
	ring.free()
	TestUtil.check(load("res://scripts/story_scene.gd").MUSIC["camp1"] == "camp", "the night camps have camp music")
	TestUtil.done(self)
