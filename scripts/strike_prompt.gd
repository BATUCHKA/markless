class_name StrikePrompt
extends Node
## The strike test of a point: press J (or click) `needed` times within `total_time` real seconds,
## like a button-mash moment in console games. The world stops while it shows, and the clock
## only starts after READ_TIME, so there is a moment to see it.
## Knows nothing about bosses: it only says succeeded or failed.

signal succeeded
signal failed

const FROZEN := 0.0          # Engine.time_scale while the prompt shows
const READ_TIME := 0.4       # real seconds before the clock starts
const MAX_FRAME := 0.1       # a longer gap (pause menu, hitch) counts as this much
const PRESS_FLASH := 0.08    # the key icon looks pressed this long after each press

var needed := 0
var count := 0
var time_left := 0.0
var total_time := 1.0
var active := false
var read_left := 0.0
var _last_usec := 0
var _flash := 0.0

var _layer := CanvasLayer.new()
var _label := Label.new()               # "J  x5": presses still needed
var _key := TextureRect.new()           # the J key-cap (up / pressed halves of ui_key_J.png)
var _key_atlas: AtlasTexture
var _bar := TextureProgressBar.new()    # time left

func _ready() -> void:
	_layer.layer = 9
	var key_tex := Fx.tex("ui_key_J.png")
	if key_tex:
		_key_atlas = AtlasTexture.new()
		_key_atlas.atlas = key_tex
		var w := key_tex.get_width() / 2.0
		_key_atlas.region = Rect2(0, 0, w, key_tex.get_height())
		_key.texture = _key_atlas
		_key.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_key.stretch_mode = TextureRect.STRETCH_SCALE
		_key.size = Vector2(w, key_tex.get_height()) * 2.0
		_key.position = Vector2(160 - _key.size.x - 4, 18)
		_layer.add_child(_key)
	_label.position = Vector2(164, 22) if key_tex else Vector2(0, 22)
	_label.size = Vector2(156, 20) if key_tex else Vector2(320, 20)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if key_tex else HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	_label.add_theme_color_override("font_outline_color", Color(0.16, 0.1, 0.08))
	_label.add_theme_constant_override("outline_size", 4)
	_layer.add_child(_label)
	var under := Fx.tex("ui_timer_under.png")
	var over := Fx.tex("ui_timer_progress.png")
	if under and over:
		_bar.texture_under = under
		_bar.texture_progress = over
		_bar.position = Vector2(160 - under.get_width() / 2.0, 46)
		_bar.max_value = 1.0
		_bar.step = 0.0
		_layer.add_child(_bar)
	add_child(_layer)
	_layer.visible = false

## Starts a new test: `presses` presses of J within `seconds` (after READ_TIME).
func start(presses: int, seconds: float) -> void:
	needed = maxi(presses, 1)
	count = 0
	total_time = seconds
	time_left = seconds
	read_left = READ_TIME
	active = true
	_last_usec = Time.get_ticks_usec()
	Engine.time_scale = FROZEN
	_show()

## One press of J (or a click).
func press() -> void:
	if not active:
		return
	count += 1
	_flash = PRESS_FLASH
	var sfx := get_tree().root.get_node_or_null("Sfx") if is_inside_tree() else null
	if sfx:
		sfx.play("tap")
	if count >= needed:
		_end(true)
	else:
		_show()

## Counts down in real seconds: first the read time, then the key's time.
func tick(real_delta: float) -> void:
	if not active:
		return
	if read_left > 0.0:
		var used := minf(read_left, real_delta)
		read_left -= used
		real_delta -= used
	time_left -= real_delta
	if time_left <= 0.0:
		_end(false)

func _process(delta: float) -> void:
	# The world is stopped (time_scale 0, so delta is 0): measure real time instead.
	var now := Time.get_ticks_usec()
	var real := minf((now - _last_usec) / 1e6, MAX_FRAME)
	_last_usec = now
	if active:
		tick(real)
		_bar.value = clampf(time_left / total_time, 0.0, 1.0)
		_flash = maxf(_flash - real, 0.0)
		if _key_atlas:
			var w := _key_atlas.atlas.get_width() / 2.0
			_key_atlas.region.position.x = w if _flash > 0.0 else 0.0   # looks pressed right after a press

func _unhandled_input(event: InputEvent) -> void:
	if not active or not event.is_pressed() or event.is_echo():
		return
	var is_j: bool = event is InputEventKey and event.physical_keycode == KEY_J
	if is_j or event.is_action_pressed("strike"):
		press()
		if get_viewport():
			get_viewport().set_input_as_handled()

## Stops the test without a result (Iset died mid-prompt).
func cancel() -> void:
	if not active:
		return
	active = false
	Engine.time_scale = 1.0
	_layer.visible = false

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _end(ok: bool) -> void:
	active = false
	Engine.time_scale = 1.0
	_layer.visible = false
	if ok:
		succeeded.emit()
	else:
		failed.emit()

## "J  x3": presses still needed.
func _show() -> void:
	_label.text = "x%d" % (needed - count) if _key_atlas else "J  x%d" % (needed - count)
	_layer.visible = true
