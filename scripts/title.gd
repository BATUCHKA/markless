extends Node2D
## Title screen: the arena in the dark, Iset alone in the middle, and a menu:
## Эхлэх (start) · Удирдлага (controls) · Гарах (quit). A/D or arrows choose; Space / Enter / J
## or a click activates.

const ROOM := [
	"####################",
	"#..................#",
	"#..c............c..#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..c............c..#",
	"#..................#",
	"#..................#",
	"####################",
]

const MENU := [["start", "Эхлэх"], ["controls", "Удирдлага"], ["quit", "Гарах"]]
## A browser tab cannot close itself, so the web build has no «Гарах».
var menu: Array = MENU.filter(func(m): return m[0] != "quit" or not OS.has_feature("web"))
const GOLD := Color(1, 0.85, 0.4)
const DIM := Color(0.7, 0.62, 0.55)

var nara := Sprite2D.new()
var t := 0.0
var items: Array[Button] = []
var selected := 0
var controls := ControlsScreen.new()

func _ready() -> void:
	Sfx.music("dungeon")
	var arena := Arena.new()
	$Room.add_child(arena)
	arena.build(PackedStringArray(ROOM))
	nara.texture = load("res://assets/dungeon/nara.png")
	nara.hframes = 8
	Fx.fit(nara)
	nara.scale *= 3.0   # after Fx.fit (2x art is drawn at half size)
	nara.position = Vector2(160, 112)
	add_child(nara)
	$UI/Start.visible = false
	_build_menu()
	add_child(controls)

func _build_menu() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.position = Vector2(0, 154)
	row.size = Vector2(320, 14)
	row.add_theme_constant_override("separation", 18)
	$UI.add_child(row)
	for i in menu.size():
		var b := Button.new()
		b.text = menu[i][1]
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 8)
		b.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		b.add_theme_constant_override("outline_size", 2)
		b.mouse_entered.connect(func():
			selected = i
			_highlight())
		b.pressed.connect(func(): activate(menu[i][0]))
		row.add_child(b)
		items.append(b)
	_highlight()

func _highlight() -> void:
	for i in items.size():
		var c := GOLD if i == selected else DIM
		for state in ["font_color", "font_hover_color", "font_pressed_color"]:
			items[i].add_theme_color_override(state, c)
		items[i].text = ("> %s <" if i == selected else "%s") % menu[i][1]

## Does what menu item `id` says.
func activate(id: String) -> void:
	if controls.visible:
		return
	Sfx.play("lever")
	match id:
		"start": Game.start_new()
		"controls": controls.open()
		"quit": Game.quit_game()

func _process(delta: float) -> void:
	t += delta
	nara.frame = int(t * 6.0) % 4

func _unhandled_input(event: InputEvent) -> void:
	if controls.visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.is_action_pressed("move_left"):
		selected = (selected + items.size() - 1) % items.size()
		_highlight()
	elif event.is_action_pressed("move_right"):
		selected = (selected + 1) % items.size()
		_highlight()
	elif event.is_action_pressed("advance") or event.is_action_pressed("strike"):
		activate(menu[selected][0])
	else:
		return
	get_viewport().set_input_as_handled()
