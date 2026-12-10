extends Boss
## The Wind noble (Trial 2). Fast, keeps away from Iset along the arena edges.
## Points close in this order: cyclone -> blades -> gust (Iset's sand wall counters the gust
## and the cyclone, so those stay useful to the end).

const SPEED := 55.0
const KEEP_DISTANCE := 80.0
const WIND := Color(0.25, 0.65, 0.63)
const PULL_SPEED := 45.0
const CYCLONE_TIME := 2.5
const CYCLONE_BLADES_EVERY := 0.6
const WALL_HOLD := 20.0      # a sand wall this close holds her against the cyclone

var strafe := 1.0
var _blade_left := 0.0

func _init() -> void:
	sheet = "noble_wind"
	key_time = 0.8
	colour = WIND
	attack_order = ["cyclone", "blades", "gust"]
	strength = ["cyclone", "gust", "blades"]
	attack_cooldown = 1.3

func arena_centre() -> Vector2:
	return Vector2(arena.rows[0].length(), arena.rows.size()) * Arena.TILE / 2.0

func _move(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to := player.global_position - global_position
	if to.length() < KEEP_DISTANCE:
		velocity = -to.normalized() * SPEED
	else:
		velocity = to.normalized().orthogonal() * SPEED * strafe
	var before := global_position
	move_and_slide()
	if global_position.distance_to(before) < SPEED * delta * 0.3:
		strafe = -strafe

func _perform(attack: String) -> float:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return 0.5
	var aim := player.global_position - global_position
	match attack:
		"gust":
			var g := _shot(aim, 90.0)
			g.damage = 0
			g.push = 48.0
			g.hit_radius = 14.0
			g.stun_source_on_block = true
			g.source = self
			g.sprite.scale = Vector2(1, 3)
			_sfx("dash")
			return 0.6
		"blades":
			_blades(aim)
			return 0.5
		"cyclone":
			_blade_left = CYCLONE_BLADES_EVERY
			_sfx("power")
			return CYCLONE_TIME
	return 0.5

func _during_attack(attack: String, delta: float) -> void:
	if attack != "cyclone":
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var held := false
	for w in get_tree().get_nodes_in_group("sand_walls"):
		if w.global_position.distance_to(player.global_position) <= WALL_HOLD:
			held = true
	if not held:
		var to := arena_centre() - player.global_position
		if to.length() > 2.0:
			player.knock(to.normalized() * minf(PULL_SPEED * delta, to.length()))
	_blade_left -= delta
	if _blade_left <= 0.0:
		_blade_left = CYCLONE_BLADES_EVERY
		_blades(player.global_position - global_position)

## Five fast wind blades in a fan.
func _blades(aim: Vector2) -> void:
	for i in 5:
		_shot(aim.rotated(lerpf(-0.5, 0.5, i / 4.0)), 150.0)
	_sfx("dash")

func _shot(dir: Vector2, speed: float) -> Projectile:
	var p := Projectile.new()
	p.arena = arena
	p.speed = speed
	p.tint = WIND.lightened(0.4)
	get_parent().add_child(p)
	p.launch(global_position, dir)
	return p
