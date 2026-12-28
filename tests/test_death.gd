extends SceneTree
## Run: tests/run.sh tests/test_death.gd
## When Iset falls: a short death scene (she falls, the screen darkens, "defeated"), then the restart.

func _initialize() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var player: Node2D = load("res://scenes/player.tscn").instantiate()
	world.add_child(player)
	await process_frame
	var sprite: Sprite2D = player.get_node("Sprite")

	var scene := DeathScene.new()
	root.add_child(scene)
	var done := [false]
	scene.finished.connect(func(): done[0] = true)
	scene.play(player)
	TestUtil.check(scene.title.text == "ЯЛАГДЛАА" and scene.visible, "the death scene shows 'defeated'")
	await create_timer(DeathScene.DURATION * 0.6).timeout
	TestUtil.check(absf(sprite.rotation) > 0.5, "Iset falls over (rotation %.2f)" % sprite.rotation)
	TestUtil.check(scene.shade.color.a > 0.2, "the screen darkens")
	TestUtil.check(not done[0], "the scene takes a moment")
	await create_timer(DeathScene.DURATION * 0.6).timeout
	TestUtil.check(done[0], "then it finishes (the restart follows)")
	TestUtil.done(self)
