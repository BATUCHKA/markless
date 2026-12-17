extends Control
## End credits: scroll up, then any key goes back to the title.

const AUTHOR := "Batuchka"   # <- your name here
const SCROLL_SPEED := 14.0

var done := false

func _ready() -> void:
	Sfx.music("credits")
	$Text.text = "\n".join([
		"ТАМГАГҮЙ", "",
		"Бүтээсэн", AUTHOR, "",
		"Санаа, зохиол, дизайн, код", AUTHOR, "",
		"Зураг", "0x72 - DungeonTileset II", "(CC0)", "",
		"Хөгжим", "Spring Spring, polygondan, Eldritch Grim,", "sorth, emmama, haeldb, yd (CC0)",
		"\"Arabesque\" - brainiac256 (CC BY 3.0)", "",
		"Дууны эффект", "Kenney, rubberduck, qubodup, artisticdude,", "remaxim, AuraVoice, fvcalderan, zuvizu (CC0)",
		"Олны алга ташилт - Gregor Quendel (CC BY 4.0)", "",
		"Фонт", "Press Start 2P - CodeMan38", "(OFL)", "",
		"Хөдөлгүүр", "Godot 4", "",
		"Санаа авсан", "Black Clover, Avatar,", "Dune, The Hunger Games", "",
		"", "Тоглосонд баярлалаа!", "", "",
		"SPACE: үндсэн цэс рүү буцах",
	])

func _process(delta: float) -> void:
	var t: Label = $Text
	if t.position.y + t.get_minimum_size().y > 150.0:
		t.position.y -= SCROLL_SPEED * delta
	else:
		done = true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("advance"):
		if done:
			get_tree().change_scene_to_file("res://scenes/title.tscn")
		else:
			$Text.position.y -= 60.0   # pressing speeds it up
