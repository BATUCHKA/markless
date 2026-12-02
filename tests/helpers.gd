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

## Every test ends with this. run.sh fails a test that never prints DONE (it stopped early).
static func done(tree: SceneTree) -> void:
	print("DONE")
	tree.quit(fails)
