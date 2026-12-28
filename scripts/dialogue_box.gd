extends CanvasLayer
## Shows lines one by one: portrait, name, and text that types out.
## Press "advance" once to show the whole line, again to go to the next one.

signal finished
signal speaker_changed(who: String)   # story scenes use this to animate who talks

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
	# narration uses the whole width; a speaker leaves room for the portrait
	text_label.offset_left = 48.0 if path != "" else 10.0
	speaker_changed.emit(who)
	text_label.text = line["text"]
	shown_chars = 0.0
	text_label.visible_characters = 0

func _process(delta: float) -> void:
	$Box/Next.visible = active and not is_typing() and int(Time.get_ticks_msec() / 400) % 2 == 0
	if is_typing() and not get_tree().paused:
		shown_chars += CHARS_PER_SEC * delta
		text_label.visible_characters = int(shown_chars)

func _unhandled_input(event: InputEvent) -> void:
	if active and not get_tree().paused and event.is_action_pressed("advance"):
		skip_or_advance()
		get_viewport().set_input_as_handled()
