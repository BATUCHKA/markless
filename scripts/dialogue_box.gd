extends CanvasLayer
## Shows lines one by one: portrait, name, and text that types out.
## Press "advance" once to show the whole line, again to go to the next one.

signal finished

const CHARS_PER_SEC := 40.0

@onready var portrait: TextureRect = $Box/Portrait
@onready var name_label: Label = $Box/Name
@onready var text_label: RichTextLabel = $Box/Text

var lines: Array = []
var line_index := 0
var shown_chars := 0.0
var active := false

func _ready() -> void:
	visible = false

func play(new_lines: Array) -> void:
	lines = new_lines
	line_index = 0
	active = true
	visible = true
	_show_line()

func is_typing() -> bool:
	return active and text_label.visible_characters < text_label.get_total_character_count()

func skip_or_advance() -> void:
	if not active:
		return
	if is_typing():
		shown_chars = text_label.get_total_character_count()
		text_label.visible_characters = int(shown_chars)  # show everything
		return
	line_index += 1
	if line_index >= lines.size():
		active = false
		visible = false
		finished.emit()
	else:
		_show_line()

func _show_line() -> void:
	var line: Dictionary = lines[line_index]
	var who: String = line["who"]
	name_label.text = who.trim_suffix("?")
	var path: String = Cast.PORTRAITS.get(who, "")
	portrait.texture = load(path) if path != "" else null
	text_label.text = line["text"]
	shown_chars = 0.0
	text_label.visible_characters = 0

func _process(delta: float) -> void:
	if is_typing():
		shown_chars += CHARS_PER_SEC * delta
		text_label.visible_characters = int(shown_chars)

func _unhandled_input(event: InputEvent) -> void:
	if active and event.is_action_pressed("advance"):
		skip_or_advance()
		get_viewport().set_input_as_handled()
