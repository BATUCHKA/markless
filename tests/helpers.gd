class_name TestUtil
## Tiny helpers shared by every test script.

static var fails := 0

static func check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		fails += 1

static func frames(tree: SceneTree, n: int) -> void:
	for i in n:
		await tree.physics_frame

## Lands the strike ring: "perfect", "good" (default) or "miss" (too early).
static func ring(prompt: StrikePrompt, grade := "good") -> void:
	prompt.read_left = 0.0
	var off := {"perfect": 0.0, "good": -(StrikePrompt.PERFECT + StrikePrompt.GOOD) / 2.0, "miss": -0.5}
	prompt.elapsed = prompt.shrink_time + off[grade]
	prompt.press()

## Every test ends with this. run.sh fails a test that never prints DONE (it stopped early).
static func done(tree: SceneTree) -> void:
	print("DONE")
	tree.quit(fails)
