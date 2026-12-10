extends Boss
## Cassian the fire mage (Trial 4, the hardest). At half HP or less he is FURIOUS:
## much faster attacks, two burst rings, five fireballs, and fire lines that fan out in three.
## Cassian of House Fire. Keeps his distance and circles Iset.
## Points close in this order: fire line -> fire burst -> fireball (her wind push counters the
## fireball, so it stays to the end). He does not absorb: when his last point closes his fire
## bursts out of him — that is the finale's explosion and firestorm.

const SPEED := 40.0
const KEEP_DISTANCE := 70.0
const FIRE := Color(0.88, 0.3, 0.2)
const FURY_COOLDOWN := 0.6               # furious: cooldowns x0.6
const FIREBALL_TEX := preload("res://assets/dungeon/fireball.png")

var strafe := 1.0

func _init() -> void:
	element = "fire"
	sheet = "cassian"
	key_time = 0.6
	absorbs = false
	colour = FIRE
	attack_order = ["fire_line", "burst", "fireball"]
	strength = ["burst", "fire_line", "fireball"]
	attack_cooldown = 1.2

func furious() -> bool:
	return hp * 2 <= max_hp and not beaten

func current_cooldown() -> float:
	return super() * (FURY_COOLDOWN if furious() else 1.0)

func _ready() -> void:
	super()
	add_to_group("cassian")

func _move(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to := player.global_position - global_position
	# too far: walk closer. too close: back off. otherwise circle around her.
	if to.length() > KEEP_DISTANCE + 15.0:
		velocity = to.normalized() * SPEED
	elif to.length() < KEEP_DISTANCE - 20.0:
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
		"fireball":
			# A fan of three once it is his last attack left.
			var angles := [0.0] if points_closed < 2 else [-0.3, 0.0, 0.3]
			if furious():
				angles = [-0.5, -0.25, 0.0, 0.25, 0.5]
			for a in angles:
				var p := Projectile.new()
				p.arena = arena
				p.texture = FIREBALL_TEX
				get_parent().add_child(p)
				p.launch(global_position + aim.normalized() * 8.0, aim.rotated(a))
			_sfx("fireball")
			return 0.5
		"fire_line":
			for turn in ([-0.45, 0.0, 0.45] if furious() else [0.0]):
				var h := HazardLine.new()
				h.art = Fx.tex("fx_fire_line.png")
				get_parent().add_child(h)
				var to := global_position + aim.rotated(turn)
				h.setup(arena, HazardLine.cells_toward(arena, global_position, to, 9), FIRE, 0.6, 1.0, true)
			_sfx("fire")
			return 1.4
		"burst":
			var r := RingWave.new()
			r.art = Fx.tex("fx_fire_burst.png")
			get_parent().add_child(r)
			var gap := randf() * TAU
			r.setup(global_position, 0.0, 160.0, 1.5, gap, 0.6, FIRE)
			if furious():   # a second ring right behind, its gap on the other side
				var r2 := RingWave.new()
				r2.art = r.art
				get_parent().add_child(r2)
				r2.setup(global_position, 0.0, 160.0, 2.1, gap + PI, 0.6, FIRE)
			_sfx("boom")
			return 1.5
	return 0.5
