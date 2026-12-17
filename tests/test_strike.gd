extends SceneTree
## Run: tests/run.sh tests/test_strike.gd
## The strike ring Iset must time to close a mage's point: one press of J (or a click)
## when the ring meets the target.

var grades: Array = []
var bad := 0

func _initialize() -> void:
	var p := StrikePrompt.new()
	root.add_child(p)
	p.succeeded.connect(func(g): grades.append(g))
	p.failed.connect(func(): bad += 1)

	p.start(1.0)
	TestUtil.check(p.active and p.elapsed == 0.0, "the ring starts big")
	TestUtil.check(Engine.time_scale == 0.0, "the world stops while the ring shows")
	p.tick(StrikePrompt.READ_TIME - 0.05)
	TestUtil.check(p.elapsed == 0.0, "the ring waits a moment so she can see it")
	p.press()
	TestUtil.check(p.active and bad == 0, "a press while it waits does nothing")
	p.tick(0.05 + 1.0)
	p.press()
	TestUtil.check(grades == ["perfect"] and not p.active, "pressed as the ring meets the target -> perfect")
	TestUtil.check(Engine.time_scale == 1.0, "time scale restored after the strike")

	p.start(1.0)
	p.tick(StrikePrompt.READ_TIME + 1.0 - 0.12)
	p.press()
	TestUtil.check(grades.back() == "good", "a little early -> good")
	p.start(1.0)
	p.tick(StrikePrompt.READ_TIME + 1.0 + 0.12)
	p.press()
	TestUtil.check(grades.back() == "good", "a little late -> good")

	p.start(1.0)
	p.tick(StrikePrompt.READ_TIME + 0.5)
	p.press()
	TestUtil.check(bad == 1 and not p.active and Engine.time_scale == 1.0, "far too early -> miss, time restored")

	p.start(1.0)
	p.tick(StrikePrompt.READ_TIME + 1.0 + StrikePrompt.GOOD - 0.01)
	TestUtil.check(p.active, "not failed while a late press could still be good")
	p.tick(0.02)
	TestUtil.check(bad == 2 and not p.active, "never pressed -> miss")

	TestUtil.check(StrikePrompt.grade_for(0.0) == "perfect" and StrikePrompt.grade_for(-0.1) == "good" and StrikePrompt.grade_for(0.3) == "miss", "grades by distance from the meeting")

	# Real input: J and the strike action (left mouse) count; other keys and key repeat do not.
	p.start(1.0)
	p.tick(StrikePrompt.READ_TIME + 1.0)
	var other := InputEventKey.new()
	other.physical_keycode = KEY_K
	other.pressed = true
	p._unhandled_input(other)
	TestUtil.check(p.active, "other keys do nothing")
	var held := InputEventKey.new()
	held.physical_keycode = KEY_J
	held.pressed = true
	held.echo = true
	p._unhandled_input(held)
	TestUtil.check(p.active, "holding J down (key repeat) does not count")
	var j := InputEventKey.new()
	j.physical_keycode = KEY_J
	j.pressed = true
	p._unhandled_input(j)
	TestUtil.check(grades.back() == "perfect" and not p.active, "J strikes")
	p.start(1.0)
	p.tick(StrikePrompt.READ_TIME + 1.0)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	p._unhandled_input(click)
	TestUtil.check(not p.active, "left click strikes too")

	# The ring is drawn on the anchor (the mage), and taken off when it ends.
	var anchor := Node2D.new()
	root.add_child(anchor)
	p.start(1.0, anchor)
	TestUtil.check(anchor.get_child_count() == 2, "ring and target sit on the mage")
	p.cancel()
	TestUtil.check(Engine.time_scale == 1.0, "cancel restores time")

	p.start(1.0)
	paused = true
	await process_frame
	await process_frame
	paused = false
	TestUtil.check(p.elapsed == 0.0, "the ring does not run while the tree is paused")

	p.queue_free()
	await process_frame
	TestUtil.check(Engine.time_scale == 1.0, "time scale restored when the prompt is freed mid-test")
	TestUtil.done(self)
