extends Boss
## The Sand noble (Trial 1). Slow, stays near the middle of the arena.
## Points close in this order: sand shot -> spikes -> sandstorm.

const SPEED := 25.0
const WANDER := 40.0
const SAND := Color(0.89, 0.72, 0.29)

var home := Vector2.ZERO
var target := Vector2.ZERO
var wander_left := 0.0

func _init() -> void:
	element = "sand"
	sheet = "noble_sand"
	key_time = 1.0
	colour = SAND
	attack_order = ["shot", "spikes", "storm"]
	strength = ["storm", "spikes", "shot"]
	attack_cooldown = 1.6

func _ready() -> void:
	super()
	home = global_position
	target = home

func _move(delta: float) -> void:
	wander_left -= delta
	if wander_left <= 0.0 or global_position.distance_to(target) < 2.0:
		wander_left = randf_range(1.5, 3.0)
		target = home + Vector2.from_angle(randf() * TAU) * randf() * WANDER
	var to := target - global_position
	velocity = to.normalized() * SPEED if to.length() > 2.0 else Vector2.ZERO
	move_and_slide()

func _perform(attack: String) -> float:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return 0.5
	match attack:
		"shot":
			var p := Projectile.new()
			p.arena = arena
			p.speed = 100.0
			var t := Fx.tex("fx_sand_shot.png")
			if t:
				p.texture = t
			else:
				p.tint = SAND
			get_parent().add_child(p)
			p.launch(global_position, player.global_position - global_position)
			_sfx("dash")
			return 0.4
		"spikes":
			var h := HazardLine.new()
			get_parent().add_child(h)
			h.art = Fx.tex("fx_sand_spikes.png")
			h.setup(arena, HazardLine.cells_toward(arena, global_position, player.global_position, 8), SAND, 0.6, 0.6)
			_sfx("land")
			return 1.2
		"storm":
			var r := RingWave.new()
			r.art = Fx.tex("fx_sandstorm.png")
			get_parent().add_child(r)
			r.setup(global_position, 150.0, 0.0, 2.5, randf() * TAU, 0.6, SAND)
			_sfx("boom")
			return 2.5
	return 0.5
