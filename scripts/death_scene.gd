class_name DeathScene
extends CanvasLayer
## Iset falls: she spins down onto her side and darkens, the camera leans in, the screen goes dark red
## and "ЯЛАГДЛАА" (defeated) fades in. Emits `finished` after DURATION; the trial then restarts.
## Runs even while the world is frozen (its tweens belong to this node).

signal finished

const DURATION := 2.2
const FALL_TIME := 0.6
const ZOOM := 1.35

var shade := ColorRect.new()
var title := Label.new()
var line := Label.new()

func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	shade.color = Color(0.25, 0.02, 0.02, 0.0)
	shade.size = Vector2(320, 180)
	add_child(shade)
	title.text = "ЯЛАГДЛАА"
	title.position = Vector2(0, 60)
	title.size = Vector2(320, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.95, 0.3, 0.2))
	title.add_theme_color_override("font_outline_color", Color(0.1, 0.02, 0.02))
	title.add_theme_constant_override("outline_size", 6)
	title.modulate.a = 0.0
	add_child(title)
	line.text = "Хүрэл Дуулга унав..."
	line.position = Vector2(0, 94)
	line.size = Vector2(320, 14)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size", 10)
	line.add_theme_color_override("font_color", Color(1, 0.85, 0.7))
	line.modulate.a = 0.0
	add_child(line)
	visible = false

## Plays the scene for `player` (a node with a "Sprite" child).
func play(player: Node2D) -> void:
	visible = true
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("death")
	var sprite := player.get_node_or_null("Sprite") as Sprite2D
	var tw := create_tween().set_parallel(true)
	if sprite:
		var side := -1.0 if sprite.flip_h else 1.0   # falls backwards, away from where she faced
		tw.tween_property(sprite, "rotation", -side * PI / 2.0, FALL_TIME).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(sprite, "position:y", sprite.position.y + 6.0, FALL_TIME)
		tw.tween_property(sprite, "modulate", Color(0.55, 0.45, 0.45), FALL_TIME * 2.0)
	var cam := player.get_viewport().get_camera_2d() if player.get_viewport() else null
	if cam:
		tw.tween_property(cam, "zoom", Vector2.ONE * ZOOM, FALL_TIME * 2.0).set_trans(Tween.TRANS_SINE)
		tw.tween_property(cam, "position", Vector2.ZERO, FALL_TIME * 2.0).set_trans(Tween.TRANS_SINE)   # onto her
	tw.tween_property(shade, "color:a", 0.6, FALL_TIME * 1.5).set_delay(FALL_TIME * 0.5)
	tw.tween_property(title, "modulate:a", 1.0, 0.4).set_delay(FALL_TIME)
	tw.tween_property(line, "modulate:a", 1.0, 0.4).set_delay(FALL_TIME + 0.4)
	await get_tree().create_timer(DURATION, true, false, true).timeout   # real seconds, runs while paused
	finished.emit()
