class_name Fx
## Small helpers for effect art in assets/dungeon/ (horizontal frame strips).
## Every helper returns null when the art file is missing, so code works before the art exists.

const DIR := "res://assets/dungeon/"

## The texture `file` in assets/dungeon/, or null if it does not exist (yet).
static func tex(file: String) -> Texture2D:
	var path := DIR + file
	return load(path) if ResourceLoader.exists(path) else null

## A one-shot effect: plays the strip's `frames` once over `life` seconds at `pos`, then frees itself.
static func spawn(parent: Node, file: String, frames: int, pos: Vector2, life: float, z := 5) -> Sprite2D:
	var t := tex(file)
	if t == null or parent == null:
		return null
	var s := Sprite2D.new()
	s.texture = t
	s.hframes = frames
	s.z_index = z
	parent.add_child(s)
	s.global_position = pos
	var tw := s.create_tween()
	tw.tween_property(s, "frame", frames - 1, life).from(0)
	tw.tween_callback(s.queue_free)
	return s

## Character art may be drawn at 2x (48 px wide frames) for more detail: draw it at half size,
## so every character keeps the same on-screen size (the window shows the extra detail).
static func fit(sprite: Sprite2D) -> void:
	if sprite == null or sprite.texture == null:
		return
	var frame_w := sprite.texture.get_width() / float(maxi(sprite.hframes, 1))
	sprite.scale = Vector2.ONE * (0.5 if frame_w >= 40.0 else 1.0)

## A looping strip: frame for time `t` at `fps`.
static func loop_frame(frames: int, t: float, fps := 8.0) -> int:
	return int(t * fps) % frames
