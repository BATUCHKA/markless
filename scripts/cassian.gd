extends Boss
## Cassian the fire mage (Trial 4, the hardest). At half HP or less he is FURIOUS:
## much faster attacks, two burst rings, five fireballs, and fire lines that fan out in three.
## Cassian of House Fire. Keeps his distance and circles Iset.
## Attacks: fire line -> fire burst -> fireball (her wind push counters the fireball).
## He does not absorb: when his HP is gone his fire
## bursts out of him — that is the finale's explosion and firestorm.
## Gimmick, "the heat meter" (HeatMeter, FireTrail): the arena heats up; at full heat standing still
## burns her. His fire lines leave embers; a dash through a dying flame cools her and powers up her
## next strike. Furious (half HP), he heals standing in his own fire: put it out (wind push, sand
## wall, a dash through the dying flame) or strike him.

const SPEED := 40.0
const KEEP_DISTANCE := 70.0
const FIRE := Color(0.88, 0.3, 0.2)
const FURY_COOLDOWN := 0.6               # furious: cooldowns x0.6
const FIREBALL_TEX := preload("res://assets/dungeon/fireball.png")
const HEAL_EVERY := 1.2                  # +1 HP per this many seconds standing in his fire
const HEAL_TIME := 3.6                   # the longest he stays in it
const HEAL_SEEK := 160.0                 # he walks to embers this close
const HEAL_WALK := 1.6                   # x SPEED walking to them

var heat: HeatMeter
var _heal_tile: FireTrail
var _heal_t := 0.0
var _heal_tick := 0.0
var healing := false

var strafe := 1.0

func _init() -> void:
	element = "fire"
	sheet = "cassian"
	absorbs = false
	colour = FIRE
	attack_order = ["fire_line", "burst", "fireball"]
	phase2_attacks = ["heal"]
	strength = ["burst", "fire_line", "fireball"]
	attack_cooldown = 1.2

func furious() -> bool:
	return hp * 2 <= max_hp and not beaten

func current_cooldown() -> float:
	return super() * (FURY_COOLDOWN if furious() else 1.0)

func _ready() -> void:
	super()
	add_to_group("cassian")
	heat = HeatMeter.new()
	get_parent().add_child.call_deferred(heat)
	defeated.connect(_cool_down)
	hp_changed.connect(_on_hp)
	point_closed.connect(_on_struck)

func _on_hp(now: int, _most: int) -> void:
	if now <= 0:
		_cool_down()

## A struck point cut his heal off.
func _on_struck(_points: int) -> void:
	if healing:
		_stop_heal()

## The duel is over: the heat goes.
func _cool_down() -> void:
	if is_instance_valid(heat):
		heat.queue_free()

## Healing never takes him back past half HP (he stays furious).
func heal_cap() -> int:
	return max_hp / 2

func _move(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to := player.global_position - global_position
	# too far: walk closer. too close: back off. otherwise circle around her.
	if to.length() > KEEP_DISTANCE + 15.0:
		velocity = to.normalized() * SPEED
	elif to.length() < KEEP_DISTANCE - 20.0:
		velocity = -to.normalized() * SPEED * RETREAT_SCALE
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
				for c in h.cells:   # the line dies down into embers
					FireTrail.spawn(get_parent(), arena, c, h.warn + h.active)
			_sfx("fire")
			return 1.4
		"heal":
			_heal_tile = _nearest_embers()
			if _heal_tile == null:
				return _perform("fire_line")   # no fire to stand in: make some
			healing = false
			_heal_t = 0.0
			_heal_tick = HEAL_EVERY
			return HEAL_TIME + 2.0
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
			_sfx("fire")
			return 1.5
	return 0.5

func _during_attack(attack: String, delta: float) -> void:
	if attack != "heal":
		return
	if not is_instance_valid(_heal_tile) or not _heal_tile.lit():
		_stop_heal()   # his fire was put out
		return
	var to := _heal_tile.global_position - global_position
	if not healing:
		if to.length() > 3.0:
			velocity = to.normalized() * SPEED * HEAL_WALK
			move_and_slide()
			return
		healing = true
		if strips:
			strips.play("heal", 0.6, Strips.LOOP)
	_heal_tile.life = maxf(_heal_tile.life, FireTrail.DYING * 0.8)   # his fire holds while he stands in it
	_heal_t += delta
	_heal_tick -= delta
	if _heal_tick <= 0.0:
		_heal_tick = HEAL_EVERY
		if hp < heal_cap():
			hp += 1
			_game().duel_damage = maxi(_game().duel_damage - 1, 0)
			hp_changed.emit(hp, max_hp)
			queue_redraw()
			_sfx("fire")
	if _heal_t >= HEAL_TIME:
		_stop_heal()

func _stop_heal() -> void:
	healing = false
	_busy_left = 0.0   # the attack ends now
	if strips and strips.current == "heal":
		strips.stop()

func _nearest_embers() -> FireTrail:
	var best: FireTrail = null
	for f in get_tree().get_nodes_in_group("fire_trails"):
		if not f.lit():
			continue
		var d: float = f.global_position.distance_to(global_position)
		if d <= HEAL_SEEK and (best == null or d < best.global_position.distance_to(global_position)):
			best = f
	return best

func _animate(delta: float) -> void:
	super(delta)
	if healing:
		var sprite := get_node_or_null("Sprite") as Sprite2D
		if sprite and (strips == null or not strips.strips.has("heal")):
			sprite.modulate = Color(1.4, 0.8, 0.5)   # no heal art: glow
