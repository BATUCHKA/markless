extends CanvasLayer
## Bottom bar: hearts for HP and the current objective.

const HEART := preload("res://assets/dungeon/ui_heart_full.png")

var player
var _powers := {}   # power -> TextureRect, faded while on cooldown
var vessel_bar: TextureProgressBar   # Хоосон Сав meter (top left); F when full (made in bind)
var _vessel_icon: TextureRect
var _vessel_key: Label
var _t := 0.0
var heat_bar: TextureProgressBar   # Cassian's duel: the heat (under the vessel meter)
var _heat_fill: ColorRect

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
	_build_vessel()
	_refresh()

func _build_vessel() -> void:
	vessel_bar = TextureProgressBar.new()
	_vessel_icon = TextureRect.new()
	_vessel_key = Label.new()
	_vessel_icon.texture = Fx.tex("ui_skill_vessel.png")
	_vessel_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vessel_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_vessel_icon.size = Vector2(16, 16)
	_vessel_icon.position = Vector2(4, 4)
	add_child(_vessel_icon)
	vessel_bar.texture_under = Fx.tex("ui_vessel_under.png")
	vessel_bar.texture_progress = Fx.tex("ui_vessel_fill.png")
	vessel_bar.max_value = 1.0
	vessel_bar.step = 0.0
	vessel_bar.position = Vector2(22, 8)
	add_child(vessel_bar)
	_vessel_key.text = "F"
	_vessel_key.position = Vector2(89, 5)
	_vessel_key.add_theme_font_size_override("font_size", 8)
	_vessel_key.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	_vessel_key.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_vessel_key.add_theme_constant_override("outline_size", 2)
	add_child(_vessel_key)

func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	for power in _powers:
		var ready: bool = player.get(POWER_KEYS[power][1]) <= 0.0
		_powers[power].modulate.a = 1.0 if ready else 0.35
	if vessel_bar == null:
		return
	var v: float = player.get("vessel") if player.get("vessel") != null else 0.0
	vessel_bar.value = v
	_t += get_process_delta_time()
	var full := v >= 1.0
	var glow := 1.0 + 0.35 * sin(_t * 8.0) if full else 1.0
	_vessel_icon.modulate = Color(glow, glow, glow, 1.0 if full else 0.6)
	_vessel_key.visible = full
	_update_heat()

## Cassian's duel: the heat bar under the vessel meter (built when the heat appears).
func _update_heat() -> void:
	var meter := HeatMeter.current(get_tree())
	if meter == null:
		if heat_bar:
			heat_bar.visible = false
		return
	if heat_bar == null:
		heat_bar = TextureProgressBar.new()
		heat_bar.texture_under = Fx.tex("ui_heat_under.png")
		heat_bar.texture_progress = Fx.tex("ui_heat_fill.png")
		heat_bar.max_value = 1.0
		heat_bar.step = 0.0
		heat_bar.position = Vector2(22, 18)
		if heat_bar.texture_under == null:   # no art: plain bars
			heat_bar.size = Vector2(64, 6)
			var under := ColorRect.new()
			under.color = Color(0.15, 0.05, 0.03)
			under.size = Vector2(64, 6)
			heat_bar.add_child(under)
			_heat_fill = ColorRect.new()
			_heat_fill.color = Color(0.95, 0.35, 0.1)
			_heat_fill.position = Vector2(1, 1)
			heat_bar.add_child(_heat_fill)
		add_child(heat_bar)
	heat_bar.visible = true
	heat_bar.value = meter.heat
	if _heat_fill:
		_heat_fill.size = Vector2(62.0 * meter.heat, 4)
	var pulse := 1.0 + 0.4 * sin(_t * 12.0) if meter.full() else 1.0
	heat_bar.modulate = Color(pulse, pulse, pulse)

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
