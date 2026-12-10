extends SceneTree
## Run: tests/run.sh tests/test_strike.gd
## The key-press test Iset must pass to close a boss's point.

var ok := 0
var bad := 0

func _initialize() -> void:
	var p := StrikePrompt.new()
	root.add_child(p)
	p.succeeded.connect(func(): ok += 1)
	p.failed.connect(func(): bad += 1)

	p.start(1, 1.0, 7)
	TestUtil.check(p.sequence.size() == 1 and StrikePrompt.KEYS.has(p.sequence[0]), "1-key prompt uses J/K/L/I")
	TestUtil.check(Engine.time_scale == 0.0, "the world stops while the prompt shows")
	p.tick(StrikePrompt.READ_TIME - 0.05)
	TestUtil.check(is_equal_approx(p.time_left, 1.0), "the clock waits a moment so she can read the key")
	p.press(p.sequence[0])
	TestUtil.check(ok == 1 and bad == 0 and not p.active, "right key -> success")
	TestUtil.check(Engine.time_scale == 1.0, "time scale restored after success")

	p.start(3, 1.0, 7)
	p.press(p.sequence[0])
	p.press(p.sequence[1])
	TestUtil.check(ok == 1 and p.index == 2, "3 keys: two right presses are not yet a success")
	p.press(p.sequence[2])
	TestUtil.check(ok == 2, "3 right keys -> success")

	p.start(2, 1.0, 7)
	p.press("K" if p.sequence[0] != "K" else "J")
	TestUtil.check(bad == 1 and not p.active, "wrong key -> fail")

	p.start(1, 0.8, 7)
	p.tick(StrikePrompt.READ_TIME)
	p.tick(0.5)
	TestUtil.check(bad == 1, "not failed before the time runs out")
	p.tick(0.31)
	TestUtil.check(bad == 2 and Engine.time_scale == 1.0, "too slow -> fail, time restored")

	p.start(1, 1.0, 7)
	p.press("W")
	p.press("SPACE")
	p.press("UP")
	TestUtil.check(p.active and bad == 2, "non-prompt keys are ignored")

	paused = true
	await process_frame
	await process_frame
	paused = false
	TestUtil.check(p.time_left > 0.99, "timer does not run while the tree is paused")

	p.queue_free()
	await process_frame
	TestUtil.check(Engine.time_scale == 1.0, "time scale restored when the prompt is freed mid-test")
	TestUtil.done(self)
