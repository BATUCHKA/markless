class_name DazeStars
extends Node2D
## Little stars circling over someone's head while they are dazed. Drawn in code (no art needed).

const COUNT := 3
const RX := 7.0
const RY := 2.5
const SPEED := 6.0
const COLOUR := Color(1.0, 0.9, 0.4)

var t := 0.0
var _art: Sprite2D      # fx_daze_stars.png (4 frames) if it exists; else drawn in code

func _ready() -> void:
	var tex := Fx.tex("fx_daze_stars.png")
	if tex:
		_art = Sprite2D.new()
		_art.texture = tex
		_art.hframes = 4
		_art.scale = Vector2.ONE * 0.5
		add_child(_art)

func _process(delta: float) -> void:
	if visible:
		t += delta
		queue_redraw()

func _draw() -> void:
	if _art:
		_art.frame = Fx.loop_frame(4, t, 8.0)
		return
	for i in COUNT:
		var a := t * SPEED + TAU * i / COUNT
		var p := Vector2(cos(a) * RX, sin(a) * RY).round()
		var c := COLOUR if sin(a) > 0.0 else COLOUR.darkened(0.35)   # stars behind the head are darker
		draw_rect(Rect2(p - Vector2(1, 0), Vector2(3, 1)), c)
		draw_rect(Rect2(p - Vector2(0, 1), Vector2(1, 3)), c)
