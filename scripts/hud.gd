extends CanvasLayer
## Bottom bar: hearts for HP, a rock icon with the stone count, and the current objective.

const HEART := preload("res://assets/dungeon/ui_heart_full.png")

var player

func bind(p) -> void:
	player = p
	player.changed.connect(_refresh)
	for i in player.MAX_HP:
		var heart := TextureRect.new()
		heart.texture = HEART
		$Bar/Hearts.add_child(heart)
	_refresh()

func set_objective(text: String) -> void:
	$Objective.text = text

## How many hearts are drawn full (lost hearts are faded, not removed).
func hearts_full() -> int:
	var n := 0
	for heart in $Bar/Hearts.get_children():
		if heart.modulate.a == 1.0:
			n += 1
	return n

func _refresh() -> void:
	var hearts := $Bar/Hearts.get_children()
	for i in hearts.size():
		hearts[i].modulate.a = 1.0 if i < player.hp else 0.25
	$Bar/Stones.text = "x%d" % player.stones

func show_stones(on: bool) -> void:
	$Bar/RockIcon.visible = on
	$Bar/Stones.visible = on
