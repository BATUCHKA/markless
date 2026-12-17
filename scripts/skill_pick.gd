class_name SkillPick
extends CanvasLayer
## After a mage is beaten: three cards, one per skill of that element. The player must choose:
## 1/2/3 or a click picks a card; A/D (arrows) highlights one and J/SPACE confirms it. No card is
## highlighted at first, so a stray Space (e.g. the one that closed the dialogue) picks nothing,
## and for INPUT_DELAY after opening every input is ignored.

signal picked(id: String)

const CARD_W := 100.0   # the pixel font is ~8 px a letter: names and texts wrap inside the card
const CARD_H := 118.0
const GAP := 5.0
const INPUT_DELAY := 0.5   # real seconds after opening before any input counts
const GOLD := Color(1, 0.85, 0.4)
const DARK := Color(0.16, 0.1, 0.08)

var element := ""
var cards: Array[Panel] = []
var selected := -1         # highlighted card; -1 = none yet (Space / J then do nothing)
var _ids: Array = []
var _opened_msec := 0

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
	add_child(_label("Нэг шид сонгоно уу", Vector2(0, 12), Vector2(320, 14), 12, GOLD))
	var x0 := (320.0 - CARD_W * 3 - GAP * 2) / 2.0
	for i in _ids.size():
		var info := Skills.info(el, _ids[i])
		var card := Panel.new()
		card.position = Vector2(x0 + i * (CARD_W + GAP), 34)
		card.size = Vector2(CARD_W, CARD_H)
		card.mouse_entered.connect(func():
			selected = i
			_highlight())
		card.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed and ready_for_input():
				choose(i))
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
		card.add_child(_label(info.name, Vector2(3, 25), Vector2(CARD_W - 6, 22), 8, GOLD, true))
		card.add_child(_label(info.desc, Vector2(4, 50), Vector2(CARD_W - 8, 64), 8, Color.WHITE, true))
		cards.append(card)
	add_child(_label("1 / 2 / 3  эсвэл  A/D + Space", Vector2(0, 160), Vector2(320, 12), 8, GOLD))
	selected = -1
	_opened_msec = Time.get_ticks_msec()
	_highlight()
	visible = true

## Picks card `i` (0-based).
func choose(i: int) -> void:
	if not visible or i < 0 or i >= _ids.size():
		return
	visible = false
	picked.emit(_ids[i])

## False right after opening, so a key still held from the dialogue does not pick.
func ready_for_input() -> bool:
	return Time.get_ticks_msec() - _opened_msec >= INPUT_DELAY * 1000.0

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if not ready_for_input():
		get_viewport().set_input_as_handled()
		return
	var key: int = event.physical_keycode
	if key >= KEY_1 and key <= KEY_3:
		choose(key - KEY_1)
	elif event.is_action_pressed("move_left"):
		selected = 2 if selected < 0 else (selected + 2) % 3
		_highlight()
	elif event.is_action_pressed("move_right"):
		selected = 0 if selected < 0 else (selected + 1) % 3
		_highlight()
	elif event.is_action_pressed("strike") or event.is_action_pressed("dash"):
		if selected >= 0:   # nothing highlighted yet: she has not chosen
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

## `wrap`: the text breaks into lines inside `size` (set before the size, or the label grows to one line).
func _label(text: String, pos: Vector2, size: Vector2, font: int, colour: Color, wrap := false) -> Label:
	var l := Label.new()
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.clip_text = true   # never draws outside its box
	l.text = text
	l.position = pos
	l.size = size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", DARK)
	l.add_theme_constant_override("outline_size", 2)
	return l
