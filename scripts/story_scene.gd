extends Node2D
## Generic story scene: a small room with the people who speak in it standing side by side.
## Plays the lines for Game.story_key, then goes to the next chapter.
## SKIPPABLE scenes show a skip button (top right; Tab works too) that goes straight on.

const ROOM := [
	"####################",
	"#.c..............c.#",
	"#..................#",
	"#..................#",
	"#x................x#",
	"#xx..............xx#",
	"#..................#",
	"####################",
]
const MUSIC := {
	"prologue": "sad", "camp1": "camp", "camp2": "camp", "camp3": "camp",
	"finale_truth": "ascension", "epilogue": "credits",
}
## Light colour per scene: warm candles indoors, cold blue at night, gold for the emperor.
const LIGHT := {
	"prologue": Color(0.85, 0.75, 0.7),
	"camp1": Color(0.6, 0.65, 0.95),
	"camp2": Color(0.6, 0.65, 0.95),
	"camp3": Color(0.6, 0.65, 0.95),
	"finale_truth": Color(1.0, 0.9, 0.7),
	"epilogue": Color(1.0, 0.95, 0.85),
}

## Scenes that can be skipped (the intro). Add camp1.. here to make those skippable too.
const SKIPPABLE := ["prologue"]

@onready var box = $DialogueBox
var actors := {}   # speaker -> Sprite2D
var skip_button: Button   # null when this scene cannot be skipped
var _done := false

func _ready() -> void:
	var arena := Arena.new()
	$Room.add_child(arena)
	arena.build(PackedStringArray(ROOM))
	$Light.color = LIGHT.get(Game.story_key, Color.WHITE)
	Sfx.music(MUSIC.get(Game.story_key, "dungeon"))
	var lines: Array = Story.SCENES[Game.story_key]
	_place_actors(lines)
	box.speaker_changed.connect(_on_speaker)
	box.finished.connect(_on_finished)
	box.play(lines)
	if SKIPPABLE.has(Game.story_key):
		_add_skip_button()

func _add_skip_button() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 11   # above the dialogue box
	skip_button = Button.new()
	skip_button.text = "Алгасах (Tab)"
	skip_button.focus_mode = Control.FOCUS_NONE   # Space / Enter stay for the dialogue
	skip_button.add_theme_font_size_override("font_size", 8)
	skip_button.pressed.connect(skip)
	layer.add_child(skip_button)
	skip_button.size = skip_button.get_combined_minimum_size()   # as wide as its text
	skip_button.position = Vector2(320 - skip_button.size.x - 4, 4)
	add_child(layer)

func _unhandled_input(event: InputEvent) -> void:
	if skip_button and event.is_action_pressed("skip"):
		skip()
		get_viewport().set_input_as_handled()

## Leaves the scene now, without the rest of the lines.
func skip() -> void:
	box.active = false
	_on_finished()

## Everyone who speaks (and has a body) stands in a row, facing the middle.
func _place_actors(lines: Array) -> void:
	var who_list := []
	for line in lines:
		if Cast.BODIES.has(line["who"]) and not who_list.has(line["who"]):
			who_list.append(line["who"])
	for i in who_list.size():
		var s := Sprite2D.new()
		s.texture = load(Cast.BODIES[who_list[i]])
		s.hframes = 8
		Fx.fit(s)
		var x := 160.0 + (i - (who_list.size() - 1) / 2.0) * 48.0
		s.position = Vector2(x, 74)
		s.flip_h = x > 160.0
		add_child(s)
		actors[who_list[i]] = s

func _process(_delta: float) -> void:
	var f := int(Time.get_ticks_msec() / 150) % 4   # idle animation
	for s in actors.values():
		s.frame = f

## The speaker hops a little so you can see who talks.
func _on_speaker(who: String) -> void:
	if not actors.has(who):
		return
	var s: Sprite2D = actors[who]
	var t := create_tween()
	t.tween_property(s, "position:y", 70.0, 0.08)
	t.tween_property(s, "position:y", 74.0, 0.08)

func _on_finished() -> void:
	if _done:   # skip and the last line together must not jump two chapters
		return
	_done = true
	Game.next()
