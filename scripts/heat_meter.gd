class_name HeatMeter
extends Node
## Cassian's gimmick, "the heat meter": the arena keeps getting hotter (a red tint grows over the
## screen; the HUD shows the bar). Embers under her feet heat her faster. At full heat she burns
## if she stands still. A dash through a dying flame (FireTrail) cools her and powers up her next strike.

const RISE := 0.02                 # per second (about 50 s to full)
const EMBER_RISE := 0.25           # per second more, walking on embers
const COOL := 0.35                 # a dash through a dying flame
const STILL_TIME := 0.5            # at full heat: this long without moving -> burn
const STILL_SPEED := 15.0          # px/s: slower than this counts as standing still
const BURN_EVERY := 1.0
const POWER_TIME := 3.0            # her powered-up strike must land within this
const TINT := Color(0.9, 0.2, 0.05)
const TINT_MAX := 0.22

var heat := 0.0
var _still := 0.0
var _burn_left := 0.0
var _last_pos := Vector2.INF
var _tint: ColorRect
var _layer: CanvasLayer

## The heat of this duel, or null (every other fight).
static func current(tree: SceneTree) -> HeatMeter:
	return tree.get_first_node_in_group("heat_meter") as HeatMeter

func _ready() -> void:
	add_to_group("heat_meter")
	_layer = CanvasLayer.new()
	_layer.layer = 7
	add_child(_layer)
	_tint = ColorRect.new()
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.size = Vector2(320, 180)
	_tint.color = Color(TINT, 0.0)
	_layer.add_child(_tint)

func full() -> bool:
	return heat >= 1.0

func cool(amount := COOL) -> void:
	heat = maxf(heat - amount, 0.0)
	_still = 0.0

func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var rise := RISE
	var dashing: bool = player.get("dash_left") > 0.0
	if not dashing and FireTrail.at(get_tree(), player.global_position):
		rise += EMBER_RISE
	heat = minf(heat + rise * delta, 1.0)
	_tint.color = Color(TINT, TINT_MAX * heat)
	# A dash through a dying flame: it goes out, she cools down, her next strike is powered up.
	if dashing:
		var flame := FireTrail.at(get_tree(), player.global_position)
		if flame and flame.dying():
			flame.extinguish()
			cool()
			player.set("power_strike_left", POWER_TIME)
			Fx.spawn(player.get_parent(), "fx_cool_dash.png", 6, player.global_position + Vector2(0, -6), 0.4, 6)
			get_node("/root/Sfx").play("wind")
	# Full heat: standing still burns.
	_burn_left = maxf(_burn_left - delta, 0.0)
	var moved := player.global_position.distance_to(_last_pos) if _last_pos != Vector2.INF else 0.0
	_last_pos = player.global_position
	if not full() or dashing or moved >= STILL_SPEED * delta:
		_still = 0.0
		return
	_still += delta
	if _still >= STILL_TIME and _burn_left <= 0.0:
		_burn_left = BURN_EVERY
		player.hurt(1, false)
		Fx.spawn(player.get_parent(), "fx_hit_spark.png", 4, player.global_position, 0.3, 6)
