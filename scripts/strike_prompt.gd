class_name StrikePrompt
extends Node
## The strike test of a point: a ring shrinks onto the mage's weak point; press J (or click)
## once, when it meets the target. The world stops while it shows, and the ring only starts
## shrinking after READ_TIME, so there is a moment to see it.
##   perfect (within PERFECT s of the meeting) / good (within GOOD s) -> succeeded(grade)
##   too early, too late, or no press -> failed
## Knows nothing about bosses: it only says how well she timed it.

signal succeeded(grade: String)   # "perfect" or "good"
signal failed

const FROZEN := 0.0          # Engine.time_scale while the prompt shows
const READ_TIME := 0.4       # real seconds before the ring starts to shrink
const MAX_FRAME := 0.1       # a longer gap (pause menu, hitch) counts as this much
const PERFECT := 0.07        # seconds either side of the meeting: perfect
const GOOD := 0.18           # seconds either side: good (later than this: miss)
const RING_FRAMES := 9       # ui_strike_ring.png: 0-5 shrinking, 6 = on the target, 7-8 too late
const MEET_FRAME := 6
const RING_SCALE := 0.75     # 48 px art in the world (characters are drawn at half size)

var shrink_time := 1.0       # seconds from the biggest ring to the meeting
var elapsed := 0.0           # seconds the ring has shrunk
var active := false
var read_left := 0.0
var _last_usec := 0

var _layer := CanvasLayer.new()
var _key := TextureRect.new()    # the J key-cap at the top (up / pressed halves of ui_key_J.png)
var _key_atlas: AtlasTexture
var _ring := Sprite2D.new()      # in the world, on the anchor (the mage's point)
var _target := Sprite2D.new()

func _init() -> void:
	for s in [_target, _ring]:
		s.z_index = 20
		s.scale = Vector2.ONE * RING_SCALE
		s.visible = false
	_ring.texture = Fx.tex("ui_strike_ring.png")
	_ring.hframes = RING_FRAMES
	_target.texture = Fx.tex("ui_strike_target.png")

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
		_key.position = Vector2(160 - _key.size.x / 2.0, 18)
		_layer.add_child(_key)
	add_child(_layer)
	_layer.visible = false

## Starts a new test: the ring meets the target `seconds` after READ_TIME.
## `anchor` (the mage) carries the ring at `offset`; without one it is not drawn (tests).
func start(seconds: float, anchor: Node2D = null, offset := Vector2(0, -8)) -> void:
	shrink_time = maxf(seconds, 0.1)
	elapsed = 0.0
	read_left = READ_TIME
	active = true
	_last_usec = Time.get_ticks_usec()
	Engine.time_scale = FROZEN
	for s in [_target, _ring]:
		if s.get_parent():
			s.get_parent().remove_child(s)
		if anchor and s.texture:
			anchor.add_child(s)
			s.position = offset
			s.visible = true
	_ring.frame = 0
	_layer.visible = true

## How a press `off` seconds from the meeting is graded.
static func grade_for(off: float) -> String:
	off = absf(off)
	if off <= PERFECT:
		return "perfect"
	if off <= GOOD:
		return "good"
	return "miss"

## The one press of J (or a click). Ignored while the ring is still waiting to shrink.
func press() -> void:
	if not active or read_left > 0.0:
		return
	var sfx := get_tree().root.get_node_or_null("Sfx") if is_inside_tree() else null
	if sfx:
		sfx.play("tap")
	_end(grade_for(elapsed - shrink_time))

## Counts down in real seconds: first the read time, then the ring.
func tick(real_delta: float) -> void:
	if not active:
		return
	if read_left > 0.0:
		var used := minf(read_left, real_delta)
		read_left -= used
		real_delta -= used
	elapsed += real_delta
	if elapsed > shrink_time + GOOD:
		_end("miss")   # never pressed

func _process(_delta: float) -> void:
	# The world is stopped (time_scale 0, so delta is 0): measure real time instead.
	var now := Time.get_ticks_usec()
	var real := minf((now - _last_usec) / 1e6, MAX_FRAME)
	_last_usec = now
	if not active:
		return
	tick(real)
	if not active:
		return
	# Frames 0..MEET_FRAME shrink evenly up to the meeting; after it the late frames.
	var t := elapsed / shrink_time
	_ring.frame = mini(int(round(t * MEET_FRAME)), RING_FRAMES - 1)
	if _key_atlas:
		var w := _key_atlas.atlas.get_width() / 2.0
		var near := absf(elapsed - shrink_time) <= GOOD
		_key_atlas.region.position.x = w if near else 0.0   # the key looks pressed: now!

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
	_hide()

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	for s in [_target, _ring]:
		if s.get_parent() == null:
			s.free()
		else:
			s.queue_free()

func _end(grade: String) -> void:
	active = false
	Engine.time_scale = 1.0
	_hide()
	if grade == "miss":
		failed.emit()
	else:
		succeeded.emit(grade)

func _hide() -> void:
	_layer.visible = false
	_ring.visible = false
	_target.visible = false
