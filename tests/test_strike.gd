extends SceneTree
## Run: tests/run.sh tests/test_strike.gd
## The strike test Iset must pass to close a mage's point: press J (or click) fast enough.

var ok := 0
var bad := 0

func _initialize() -> void:
	var p := StrikePrompt.new()
	root.add_child(p)
	p.succeeded.connect(func(): ok += 1)
	p.failed.connect(func(): bad += 1)

	p.start(5, 2.5)
	TestUtil.check(p.needed == 5 and p.count == 0 and p.active, "the test asks for a number of J presses")
	TestUtil.check(Engine.time_scale == 0.0, "the world stops while the prompt shows")
	p.tick(StrikePrompt.READ_TIME - 0.05)
	TestUtil.check(is_equal_approx(p.time_left, 2.5), "the clock waits a moment so she can see the prompt")
	for i in 4:
		p.press()
	TestUtil.check(p.count == 4 and ok == 0 and p.active, "4 of 5 presses: not yet a success")
	p.press()
	TestUtil.check(ok == 1 and bad == 0 and not p.active, "enough presses -> success")
	TestUtil.check(Engine.time_scale == 1.0, "time scale restored after success")

	p.start(5, 2.5)
	p.tick(StrikePrompt.READ_TIME)
	p.press()
	p.press()
	p.tick(2.4)
	TestUtil.check(bad == 0 and p.active, "not failed before the time runs out")
	p.tick(0.11)
	TestUtil.check(bad == 1 and not p.active and Engine.time_scale == 1.0, "too slow -> fail, time restored")

	# Real input: J and the strike action (left mouse) count; other keys do not.
	p.start(3, 2.5)
	var j := InputEventKey.new()
	j.physical_keycode = KEY_J
	j.pressed = true
	p._unhandled_input(j)
	var other := InputEventKey.new()
	other.physical_keycode = KEY_K
	other.pressed = true
	p._unhandled_input(other)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	p._unhandled_input(click)
	TestUtil.check(p.count == 2, "J and left click count, other keys do not (%d)" % p.count)
	var held := InputEventKey.new()
	held.physical_keycode = KEY_J
	held.pressed = true
	held.echo = true
	p._unhandled_input(held)
	TestUtil.check(p.count == 2, "holding J down (key repeat) does not count: she must press again")

	paused = true
	await process_frame
	await process_frame
	paused = false
	TestUtil.check(p.time_left > 2.49, "timer does not run while the tree is paused")

	p.queue_free()
	await process_frame
	TestUtil.check(Engine.time_scale == 1.0, "time scale restored when the prompt is freed mid-test")
	TestUtil.done(self)
