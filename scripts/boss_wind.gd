extends Boss
## The Wind noble (Trial 2). Fast, keeps away from Iset along the arena edges.
## Points close in this order: cyclone -> blades -> gust (Iset's sand wall counters the gust
## and the cyclone, so those stay useful to the end).
## Gimmick, "the eye of the storm" (WindField): the wind turns every few seconds; Iset's dash goes
## twice as far with it, half as far against it. At half HP a cyclone wall closes in.

const SPEED := 55.0
const KEEP_DISTANCE := 80.0
const WIND := Color(0.25, 0.65, 0.63)
const PULL_SPEED := 45.0
const CYCLONE_TIME := 2.5
const CYCLONE_BLADES_EVERY := 0.6
const WALL_HOLD := 20.0      # a sand wall this close holds her against the cyclone

var strafe := 1.0
var _blade_left := 0.0
var field: WindField

func _init() -> void:
	element = "wind"
	sheet = "noble_wind"
	colour = WIND
	attack_order = ["cyclone", "blades", "gust"]
	strength = ["cyclone", "gust", "blades"]
	attack_cooldown = 1.3

func _ready() -> void:
	super()
	field = WindField.new()
	field.arena = arena
	field.boss = self
	get_parent().add_child.call_deferred(field)
	hp_changed.connect(_on_hp_changed)
	defeated.connect(_calm)

## The duel is over: the wind dies down.
func _calm() -> void:
	if is_instance_valid(field):
		field.queue_free()

func _on_hp_changed(now: int, most: int) -> void:
	if now <= 0:
		_calm()   # beaten: the wind dies down at once
	elif now * 2 <= most and is_instance_valid(field):
		field.raise_wall()

func arena_centre() -> Vector2:
	return Vector2(arena.rows[0].length(), arena.rows.size()) * Arena.TILE / 2.0

func _move(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to := player.global_position - global_position
	if to.length() < KEEP_DISTANCE:
		velocity = -to.normalized() * SPEED * RETREAT_SCALE   # slow: she can dash after him
	else:
		velocity = to.normalized().orthogonal() * SPEED * strafe
	var before := global_position
	move_and_slide()
	if is_instance_valid(field) and field.wall_on:
		var inside := field.clamp_inside(global_position)
		if inside != global_position:
			move_and_collide(inside - global_position)   # she flies along the wall's inside edge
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
			var gt := Fx.tex("fx_gust.png")
			if gt:
				g.texture = gt
				g.face_dir = true
				g.tint = Color.WHITE
			else:
				g.sprite.scale = Vector2(1, 3)
			_sfx("wind")
			return 0.6
		"blades":
			_blades(aim)
			return 0.5
		"cyclone":
			_blade_left = CYCLONE_BLADES_EVERY
			_show_cyclone()
			_sfx("wind")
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
		if w.covers(player.global_position, WALL_HOLD - 8.0):
			held = true
	if not held:
		var to := arena_centre() - player.global_position
		if to.length() > 2.0:
			player.knock(to.normalized() * minf(PULL_SPEED * delta, to.length()))
	_blade_left -= delta
	if _blade_left <= 0.0:
		_blade_left = CYCLONE_BLADES_EVERY
		_blades(player.global_position - global_position)

## The spinning cyclone drawn over the arena centre while it pulls.
func _show_cyclone() -> void:
	var t := Fx.tex("fx_cyclone.png")
	if t == null:
		return
	var s := Sprite2D.new()
	s.texture = t
	s.hframes = 4
	s.z_index = -8
	s.modulate.a = 0.8
	get_parent().add_child(s)
	s.global_position = arena_centre()
	var tw := s.create_tween()
	tw.set_loops(int(CYCLONE_TIME / 0.4))
	tw.tween_property(s, "frame", 3, 0.4).from(0)
	s.create_tween().tween_callback(s.queue_free).set_delay(CYCLONE_TIME)

## Five fast wind blades in a fan.
func _blades(aim: Vector2) -> void:
	for i in 5:
		_shot(aim.rotated(lerpf(-0.5, 0.5, i / 4.0)), 150.0)
	_sfx("wind")

func _shot(dir: Vector2, speed: float) -> Projectile:
	var p := Projectile.new()
	p.arena = arena
	p.speed = speed
	var t := Fx.tex("fx_wind_blade.png")
	if t:
		p.texture = t
		p.face_dir = true
	else:
		p.tint = WIND.lightened(0.4)
	get_parent().add_child(p)
	p.launch(global_position, dir)
	return p
