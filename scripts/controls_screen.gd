class_name ControlsScreen
extends CanvasLayer
## «Удирдлага»: every key, on one screen. Opened from the title menu and the pause menu (C).
## Esc, Space, Enter, J or a click closes it.

signal closed

const GOLD := Color(1, 0.85, 0.4)
const DARK := Color(0.16, 0.1, 0.08)
## [key, what it does]. Keep each action short: the column is ~26 letters wide (it wraps).
const ROWS := [
	["WASD / сум", "хөдлөх"],
	["Space", "яг цохих мөчид бултвал J дарж хариу цохино."],
	["J / хулгана", "цагираг байтай давхцахад нэг дарж цохино."],
	["Q  E  R", "элс / салхи / аянгын шид"],
	["Хулгана", "шидээ чиглүүлэх"],
	["F", "Хоосон Сав (хэмжүүр дүүрэхэд)"],
	["Tab", "оршлыг алгасах"],
	["Esc", "түр зогсоох"],
]

func _ready() -> void:
	layer = 30   # above the pause menu
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.02, 0.04, 0.95)
	shade.size = Vector2(320, 180)
	shade.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			close())
	add_child(shade)
	add_child(_label("УДИРДЛАГА", Vector2(0, 6), Vector2(320, 14), 12, GOLD))
	var rows := VBoxContainer.new()
	rows.position = Vector2(8, 26)
	rows.size = Vector2(304, 130)
	rows.add_theme_constant_override("separation", 3)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rows)
	for r in ROWS:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var key := _label(r[0], Vector2.ZERO, Vector2.ZERO, 8, GOLD)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		key.custom_minimum_size = Vector2(92, 0)
		var what := _label(r[1], Vector2.ZERO, Vector2.ZERO, 8, Color.WHITE)
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.custom_minimum_size = Vector2(208, 0)
		row.add_child(key)
		row.add_child(what)
		rows.add_child(row)
	add_child(_label("Esc / Space: буцах", Vector2(0, 166), Vector2(320, 12), 8, GOLD))

func open() -> void:
	visible = true

func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and (event.is_action_pressed("pause") or event.is_action_pressed("advance") or event.is_action_pressed("dash") or event.is_action_pressed("strike")):
		close()
	if get_viewport():
		get_viewport().set_input_as_handled()   # while it shows, nothing else gets the keys

func _label(text: String, pos: Vector2, size: Vector2, font: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	if size != Vector2.ZERO:
		l.size = size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", DARK)
	l.add_theme_constant_override("outline_size", 2)
	return l
