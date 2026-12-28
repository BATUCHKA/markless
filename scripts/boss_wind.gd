extends Boss
## The Wind noble (Trial 2). Fast, keeps away from Iset along the arena edges.
## Attacks: cyclone -> blades -> gust (Iset's sand wall counters the gust and the cyclone).
## Gimmick, "the eye of the storm" (WindField): the wind turns every few seconds; Iset's dash goes
## twice as far with it, half as far against it. At half HP a cyclone wall closes in.
## Phase 2 (half HP): sudden reversal (the wind turns round, then a strong gust), twin tornadoes
## (two circle the arena in opposite ways) and hurricane rush (she rides the wind across the
## arena three times; a perfect dodge of a rush opens her for a counter).

const SPEED := 55.0
const KEEP_DISTANCE := 80.0
const WIND := Color(0.25, 0.65, 0.63)
const PULL_SPEED := 45.0
const CYCLONE_TIME := 2.5
const CYCLONE_BLADES_EVERY := 0.6
const WALL_HOLD := 20.0      # a sand wall this close holds her against the cyclone
const REVERSAL_WARN := 0.7
const STRONG_PUSH := 80.0
const RUSHES := 3
const RUSH_AIM := 0.45       # she lines up (a line shows her path)
const RUSH_TIME := 0.55
const RUSH_SPEED := 280.0
const RUSH_HIT := 14.0

var strafe := 1.0
var _blade_left := 0.0
var field: WindField
var _reversal_left := 0.0
var _rushes_left := 0
var _rush_t := 0.0
var _rush_dir := Vector2.ZERO
var _rush_hit := false
var _rush_line: Line2D

func _init() -> void:
	element = "wind"
	sheet = "noble_wind"
	colour = WIND
	attack_order = ["cyclone", "blades", "gust"]
	phase2_attacks = ["reversal", "tornadoes", "rush"]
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
	if is_instance_valid(_rush_line) and _rush_line.visible:
		_rush_line.visible = false   # a strike cut the rush off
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
		"reversal":
			if is_instance_valid(field):
				field.reverse(REVERSAL_WARN)
			_reversal_left = REVERSAL_WARN
			var swirl := Fx.spawn(self, "fx_wind_reversal.png", 4, global_position + Vector2(0, -6), REVERSAL_WARN, 5)
			if swirl:
				swirl.scale = Vector2.ONE * 0.75
			_sfx("wind")
			return REVERSAL_WARN + 0.5
		"tornadoes":
			for sign in [1.0, -1.0]:
				var tw := Tornado.new()
				tw.centre = arena_centre()
				tw.direction = sign
				tw.angle = 0.0 if sign > 0.0 else PI
				get_parent().add_child(tw)
			_sfx("wind")
			return 1.0
		"rush":
			_rushes_left = RUSHES
			_start_rush()
			return RUSHES * (RUSH_AIM + RUSH_TIME) + 0.3
	return 0.5

func _during_attack(attack: String, delta: float) -> void:
	if attack == "reversal":
		_reversal_left -= delta
		if _reversal_left <= 0.0 and _reversal_left + delta > 0.0:
			_strong_gust()
		return
	if attack == "rush":
		_rush_step(delta)
		return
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

## After the reversal: one wide, strong gust at her.
func _strong_gust() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var g := _shot(player.global_position - global_position, 120.0)
	g.damage = 0
	g.push = STRONG_PUSH
	g.hit_radius = 18.0
	g.stun_source_on_block = true
	g.source = self
	var gt := Fx.tex("fx_gust.png")
	if gt:
		g.texture = gt
		g.face_dir = true
		g.tint = Color.WHITE
	g.scale = Vector2.ONE * 1.4
	_sfx("wind")

## Hurricane rush: line up on her (the path shows), then ride the wind straight through.
func _start_rush() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	_rush_dir = (player.global_position - global_position).normalized() if player else Vector2.RIGHT
	if _rush_dir == Vector2.ZERO:
		_rush_dir = Vector2.RIGHT
	_rush_t = 0.0
	_rush_hit = false
	if not is_instance_valid(_rush_line):
		_rush_line = Line2D.new()
		_rush_line.width = 3.0
		_rush_line.default_color = Color(WIND.lightened(0.4), 0.5)
		_rush_line.z_index = -8
		_rush_line.top_level = true
		add_child(_rush_line)
	_rush_line.points = PackedVector2Array([global_position, global_position + _rush_dir * RUSH_SPEED * RUSH_TIME])
	_rush_line.visible = true

func _rush_step(delta: float) -> void:
	if _rushes_left <= 0:
		return
	_rush_t += delta
	if _rush_t < RUSH_AIM:
		return
	if _rush_t - delta < RUSH_AIM:
		if is_instance_valid(_rush_line):
			_rush_line.visible = false
		var fx := Fx.spawn(self, "fx_hurricane_rush.png", 6, global_position + Vector2(0, -6), RUSH_TIME, 5)
		if fx:
			fx.rotation = _rush_dir.angle()
			fx.scale = Vector2.ONE * 0.75
		_sfx("wind")
	if _rush_t < RUSH_AIM + RUSH_TIME:
		var hit := move_and_collide(_rush_dir * RUSH_SPEED * delta)
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player and not _rush_hit and player.global_position.distance_to(global_position) <= RUSH_HIT:
			_rush_hit = true
			player.hurt(1)   # a dash through her at the last moment: perfect dodge -> counter
		if hit == null or hit.get_collider() == player:
			return
		_rush_t = RUSH_AIM + RUSH_TIME   # a wall stops the rush
	_rushes_left -= 1
	if _rushes_left > 0:
		_start_rush()
	elif is_instance_valid(_rush_line):
		_rush_line.visible = false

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
