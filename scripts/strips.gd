class_name Strips
extends RefCounted
## Extra animation strips for a character sprite, next to its base 8-frame strip (0-3 idle, 4-7 run).
## Strips are optional files "<prefix>_<name>.png" in assets/dungeon/ with the same frame size as the base;
## a missing file just means that animation is skipped (the base strip keeps playing).

enum { ONCE, HOLD, LOOP }   # play once then back to base / stop on the last frame / repeat

var base: Texture2D
var base_frames := 8
var frame_w := 24
var strips := {}            # name -> Texture2D
var current := ""
var _mode := ONCE
var _t := 0.0
var _length := 0.4

func _init(sprite: Sprite2D, prefix: String, names: Array) -> void:
	base = sprite.texture
	base_frames = sprite.hframes
	frame_w = int(base.get_width() / float(base_frames)) if base else 24
	for n in names:
		var t := Fx.tex("%s_%s.png" % [prefix, n])
		if t:
			strips[n] = t

## Start `name` (if its art exists). Restarting the same LOOP/HOLD strip is ignored.
func play(name: String, length: float, mode := ONCE) -> void:
	if not strips.has(name) or (name == current and mode != ONCE):
		return
	current = name
	_mode = mode
	_t = 0.0
	_length = maxf(length, 0.01)

## True while a ONCE strip is still running (it should not be cut off by idle states).
func busy() -> bool:
	return current != "" and _mode == ONCE and _t < _length

func stop() -> void:
	current = ""

## Draw this frame: the playing strip, or the base strip at `base_frame`.
func apply(sprite: Sprite2D, delta: float, base_frame: int) -> void:
	if current != "":
		_t += delta
		if _mode == ONCE and _t >= _length:
			current = ""
	if current == "":
		if sprite.texture != base:
			sprite.texture = base
			sprite.hframes = base_frames
		sprite.frame = base_frame
		return
	var tex: Texture2D = strips[current]
	var n := maxi(int(tex.get_width() / float(frame_w)), 1)
	if sprite.texture != tex:
		sprite.texture = tex
		sprite.hframes = n
	var f := int(_t / _length * n)
	sprite.frame = f % n if _mode == LOOP else mini(f, n - 1)
