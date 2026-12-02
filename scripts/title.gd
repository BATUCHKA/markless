extends Node2D
## Title screen: the arena in the dark, Nara alone in the middle. Space / Enter / click starts.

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

var nara := Sprite2D.new()
var t := 0.0

func _ready() -> void:
	Sfx.music("dungeon")
	var arena := Arena.new()
	$Room.add_child(arena)
	arena.build(PackedStringArray(ROOM))
	nara.texture = load("res://assets/dungeon/nara.png")
	nara.hframes = 8
	nara.scale = Vector2(3, 3)
	nara.position = Vector2(160, 112)
	add_child(nara)

func _process(delta: float) -> void:
	t += delta
	nara.frame = int(t * 6.0) % 4
	$UI/Start.visible = int(t * 2.0) % 2 == 0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("advance"):
		Sfx.play("lever")
		Game.start_new()
