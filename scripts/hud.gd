extends CanvasLayer
## Bottom bar: hearts for HP and the current objective.

const HEART := preload("res://assets/dungeon/ui_heart_full.png")

var player
var _powers := {}   # power -> TextureRect, faded while on cooldown

## Absorbed powers in the bar: icon, key, and the cooldown it reads from the player.
const POWER_KEYS := {"sand": ["Q", "wall_cooldown_left"], "wind": ["E", "wind_cooldown_left"], "lightning": ["R", "blink_cooldown_left"]}

func bind(p) -> void:
	player = p
	player.changed.connect(_refresh)
	for i in player.MAX_HP:
		var heart := TextureRect.new()
		heart.texture = HEART
		$Bar/Hearts.add_child(heart)
	var x := 52.0
	for power in player.powers:
		var game := get_node_or_null("/root/Game")
		var tex := Fx.tex("ui_skill_%s.png" % game.skill(power)) if game else null
		if tex == null:
			tex = Fx.tex("ui_power_%s.png" % power)
		if tex == null or not POWER_KEYS.has(power):
			continue
		var icon := TextureRect.new()
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE   # 32 px skill art shown at 16 (2x detail)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size = Vector2(16, 16)
		icon.position = Vector2(x, 1)
		$Bar.add_child(icon)
		var key := Label.new()
		key.text = POWER_KEYS[power][0]
		key.position = Vector2(x + 17, 3)
		key.add_theme_font_size_override("font_size", 8)
		key.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
		$Bar.add_child(key)
		_powers[power] = icon
		x += 30.0
	_refresh()

func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	for power in _powers:
		var ready: bool = player.get(POWER_KEYS[power][1]) <= 0.0
		_powers[power].modulate.a = 1.0 if ready else 0.35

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
