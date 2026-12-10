class_name StrikePrompt
extends Node
## The key-press test of a point strike. Shows random keys (J/K/L/I); press them in order,
## each within `time_per_key` real seconds. The game runs in slow motion while it shows.
## Knows nothing about bosses: it only says succeeded or failed.

signal succeeded
signal failed

const KEYS := ["J", "K", "L", "I"]
const SLOW := 0.3
const KEYCODES := {KEY_J: "J", KEY_K: "K", KEY_L: "L", KEY_I: "I"}

var sequence: Array[String] = []
var index := 0
var time_left := 0.0
var active := false
var time_per_key := 1.0

var _layer := CanvasLayer.new()
var _label := Label.new()

func _ready() -> void:
	_layer.layer = 9
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(0, 70)
	_label.size = Vector2(320, 16)
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	_label.add_theme_color_override("font_outline_color", Color(0.16, 0.1, 0.08))
	_label.add_theme_constant_override("outline_size", 4)
	_layer.add_child(_label)
	add_child(_layer)
	_layer.visible = false

## Starts a new test of `length` random keys. rng_seed >= 0 makes it repeatable (tests).
func start(length: int, per_key: float, rng_seed: int = -1) -> void:
	var rng := RandomNumberGenerator.new()
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	sequence.clear()
	for i in length:
		sequence.append(KEYS[rng.randi_range(0, KEYS.size() - 1)])
	index = 0
	time_per_key = per_key
	time_left = per_key
	active = true
	Engine.time_scale = SLOW
	_show()

## One key pressed. Only J/K/L/I count; anything else is ignored.
func press(key: String) -> void:
	if not active or not KEYS.has(key):
		return
	if key != sequence[index]:
		_end(false)
		return
	index += 1
	time_left = time_per_key
	if index >= sequence.size():
		_end(true)
	else:
		_show()

## Counts down in real seconds (not slowed down).
func tick(real_delta: float) -> void:
	if not active:
		return
	time_left -= real_delta
	if time_left <= 0.0:
		_end(false)

func _process(delta: float) -> void:
	if active:
		tick(delta / Engine.time_scale)

func _unhandled_input(event: InputEvent) -> void:
	if not active or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key: String = KEYCODES.get(event.physical_keycode, "")
	if key != "":
		get_viewport().set_input_as_handled()
		press(key)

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

## Remaining keys, the current one in brackets: "[K] L I".
func _show() -> void:
	var parts: Array[String] = []
	for i in range(index, sequence.size()):
		parts.append("[%s]" % sequence[i] if i == index else sequence[i])
	_label.text = " ".join(parts)
	_layer.visible = true
