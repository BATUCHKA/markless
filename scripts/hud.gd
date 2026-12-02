extends CanvasLayer
## Top-of-screen info: HP, stones and the current objective.

var player

func bind(p) -> void:
	player = p
	player.changed.connect(_refresh)
	_refresh()

func set_objective(text: String) -> void:
	$Objective.text = text

func _refresh() -> void:
	$Stats.text = "HP %d/%d   STONES %d/%d" % [player.hp, player.MAX_HP, player.stones, player.MAX_STONES]
