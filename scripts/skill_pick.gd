class_name SkillPick
extends CanvasLayer
## After a mage is beaten: three cards, one per skill of that element. 1/2/3 (or A/D + J/SPACE) picks.

signal picked(id: String)

const CARD_W := 92.0
const CARD_H := 78.0
const GOLD := Color(1, 0.85, 0.4)
const DARK := Color(0.16, 0.1, 0.08)

var element := ""
var cards: Array[Panel] = []
var selected := 0
var _ids: Array = []

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

## Shows the three skills of `element`.
func open(el: String) -> void:
	element = el
	_ids = Skills.ids(el)
	for c in get_children():
		c.queue_free()
	cards.clear()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.size = Vector2(320, 180)
	add_child(shade)
	add_child(_label("Нэг хүчийг сонго", Vector2(0, 18), Vector2(320, 14), 12, GOLD))
	var x0 := (320.0 - CARD_W * 3 - 8 * 2) / 2.0
	for i in _ids.size():
		var info := Skills.info(el, _ids[i])
		var card := Panel.new()
		card.position = Vector2(x0 + i * (CARD_W + 8), 44)
		card.size = Vector2(CARD_W, CARD_H)
		add_child(card)
		var icon := TextureRect.new()
		var skill_tex := Fx.tex("ui_skill_%s.png" % _ids[i])
		icon.texture = skill_tex if skill_tex else Fx.tex("ui_power_%s.png" % el)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size = Vector2(18, 18)
		icon.position = Vector2(CARD_W / 2.0 - 9, 5)
		card.add_child(icon)
		card.add_child(_label("%d" % (i + 1), Vector2(4, 2), Vector2(12, 10), 8, GOLD))
		card.add_child(_label(info.name, Vector2(2, 26), Vector2(CARD_W - 4, 12), 9, GOLD))
		var desc := _label(info.desc, Vector2(4, 40), Vector2(CARD_W - 8, 36), 8, Color.WHITE)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(desc)
		cards.append(card)
	add_child(_label("1 / 2 / 3", Vector2(0, 130), Vector2(320, 12), 8, GOLD))
	selected = 0
	_highlight()
	visible = true

## Picks card `i` (0-based).
func choose(i: int) -> void:
	if not visible or i < 0 or i >= _ids.size():
		return
	visible = false
	picked.emit(_ids[i])

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode
	if key >= KEY_1 and key <= KEY_3:
		choose(key - KEY_1)
	elif event.is_action_pressed("move_left"):
		selected = (selected + 2) % 3
		_highlight()
	elif event.is_action_pressed("move_right"):
		selected = (selected + 1) % 3
		_highlight()
	elif event.is_action_pressed("strike") or event.is_action_pressed("dash"):
		choose(selected)
	else:
		return
	get_viewport().set_input_as_handled()

func _highlight() -> void:
	for i in cards.size():
		var box := StyleBoxFlat.new()
		box.bg_color = DARK
		box.border_color = GOLD if i == selected else Color(0.45, 0.35, 0.25)
		box.set_border_width_all(2 if i == selected else 1)
		cards[i].add_theme_stylebox_override("panel", box)

func _label(text: String, pos: Vector2, size: Vector2, font: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", DARK)
	l.add_theme_constant_override("outline_size", 2)
	return l
