extends SceneTree
## Windowed screenshot of a scene:
##   SHOT_SCENE=res://scenes/x.tscn SHOT_OUT=/abs/out.png SHOT_FRAMES=60 godot --path . -s tools/shot.gd
## Optional SHOT_STORY=<key> sets Game.story_key first. SHOT_NO_TALK=1 skips dialogue.

func _initialize() -> void:
	var game = root.get_node("Game")
	game.dry_run = true
	if OS.get_environment("SHOT_STORY") != "":
		game.story_key = OS.get_environment("SHOT_STORY")
	var scene = load(OS.get_environment("SHOT_SCENE")).instantiate()
	if OS.get_environment("SHOT_NO_TALK") != "" and "skip_dialogue" in scene:
		scene.skip_dialogue = true
	root.add_child(scene)
	var n := int(OS.get_environment("SHOT_FRAMES")) if OS.get_environment("SHOT_FRAMES") != "" else 60
	for i in n:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
	quit()
