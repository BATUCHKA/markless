class_name Juice
## Game feel: slow motion, hit freeze, screen shake, screen flash.
## Time is measured in real seconds (timers and tweens ignore Engine.time_scale).
## A slow motion only gives time back if nobody changed the scale since (the strike ring
## freezes the world at 0: a slow motion ending under it must not unfreeze it).

const FREEZE_SCALE := 0.05

static var _token := 0
static var _scale := 1.0

## The world runs at `scale` for `real_seconds`, then back to normal.
static func slow(tree: SceneTree, scale: float, real_seconds: float) -> void:
	_token += 1
	var mine := _token
	_scale = scale
	Engine.time_scale = scale
	await tree.create_timer(real_seconds, true, false, true).timeout
	if mine == _token and is_equal_approx(Engine.time_scale, scale):
		Engine.time_scale = 1.0

## Ends a running slow motion now (only if it still owns the time scale).
static func end_slow() -> void:
	_token += 1
	if is_equal_approx(Engine.time_scale, _scale) and Engine.time_scale > 0.0:
		Engine.time_scale = 1.0

## A short stop on a big hit.
static func hit_freeze(tree: SceneTree, real_seconds: float) -> void:
	slow(tree, FREEZE_SCALE, real_seconds)

## Shakes the current camera by `strength` px, fading over `real_seconds`.
static func shake(tree: SceneTree, strength: float, real_seconds := 0.25) -> void:
	var cam := tree.root.get_viewport().get_camera_2d()
	if cam == null:
		return
	var tw := cam.create_tween().set_ignore_time_scale(true)
	var steps := 6
	for i in steps:
		var s := strength * (1.0 - float(i) / steps)
		tw.tween_property(cam, "offset", Vector2(randf_range(-s, s), randf_range(-s, s)), real_seconds / steps)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.03)

## The whole screen flashes `colour` (its alpha = the start strength), fading over `real_seconds`.
static func flash(tree: SceneTree, colour: Color, real_seconds := 0.3) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	var rect := ColorRect.new()
	rect.color = colour
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	tree.root.add_child(layer)
	var tw := rect.create_tween().set_ignore_time_scale(true)
	tw.tween_property(rect, "color:a", 0.0, real_seconds)
	tw.tween_callback(layer.queue_free)
