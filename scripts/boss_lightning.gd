extends Boss
## The Lightning noble (Trial 3). Keeps a middle distance and hits from the sky.
## Attacks: sky -> blink -> chain; from half HP also cage (a ring of bolts with one gap),
## thunder dash (three blinks in a row, each leaving a line) and storm (sky bolts and chain at once).
## Counters: a sand wall near a warning circle draws the bolt (lightning rod);
## a chain bolt blocked by a sand wall (or blown back by wind) stuns him.
## Gimmick, "charged ground" (ChargedTile): his sky bolts leave the floor charged. Standing on it
## too long hurts; a perfect strike or counter from charged ground takes the charge into Iset.

const SPEED := 40.0
const KEEP_DISTANCE := 64.0
const LIGHTNING := Color(0.55, 0.45, 1.0)
const SKY_BOLTS := 4
const SKY_SPREAD := 2            # extra bolts land within this many cells of Iset
const BLINK_DISTANCE := 32.0
const CHAIN_SPEED := 170.0
const CHAIN_SHOTS := 2
const CHAIN_EVERY := 0.35
const CAGE_BOLTS := 8            # bolts in the ring around Iset (one of them left out: the way out)
const CAGE_RADIUS := 28.0
const DASH_BLINKS := 3
const DASH_EVERY := 0.4

var strafe := 1.0
var _chain_left := 0
var _chain_timer := 0.0
var _blinks_left := 0
var _blink_timer := 0.0

func _init() -> void:
	element = "lightning"
	sheet = "noble_lightning"
	colour = LIGHTNING
	attack_order = ["sky", "blink", "chain"]
	phase2_attacks = ["cage", "thunder_dash", "storm"]
	strength = ["sky", "chain", "blink"]
	attack_cooldown = 1.4

func _move(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to := player.global_position - global_position
	if to.length() > KEEP_DISTANCE + 16.0:
		velocity = to.normalized() * SPEED
	elif to.length() < KEEP_DISTANCE - 16.0:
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
	match attack:
		"sky":
			_sky(player.global_position)
			_sfx("thunder")
			return LightningStrike.WARN + LightningStrike.BOLT + 0.2
		"blink":
			_blink(player.global_position)
			return 0.8
		"chain":
			_chain_left = CHAIN_SHOTS
			_chain_timer = 0.0
			_during_attack("chain", 0.0)
			return CHAIN_SHOTS * CHAIN_EVERY + 0.3
		"cage":
			_cage(player.global_position)
			_sfx("thunder")
			return LightningStrike.WARN + LightningStrike.BOLT + 0.3
		"thunder_dash":
			_blinks_left = DASH_BLINKS
			_blink_timer = 0.0
			_during_attack("thunder_dash", 0.0)
			return DASH_BLINKS * DASH_EVERY + 0.3
		"storm":
			_sky(player.global_position)
			_sfx("thunder")
			_chain_left = CHAIN_SHOTS
			_chain_timer = 0.0
			_during_attack("storm", 0.0)
			return maxf(LightningStrike.WARN + LightningStrike.BOLT, CHAIN_SHOTS * CHAIN_EVERY) + 0.3
	return 0.5

func _during_attack(attack: String, delta: float) -> void:
	if attack == "thunder_dash":
		_thunder_dash_step(delta)
		return
	if not (attack == "chain" or attack == "storm") or _chain_left <= 0:
		return
	_chain_timer -= delta
	if _chain_timer > 0.0:
		return
	_chain_timer = CHAIN_EVERY
	_chain_left -= 1
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var p := Projectile.new()
	p.arena = arena
	p.speed = CHAIN_SPEED
	var t := Fx.tex("fx_chain.png")
	if t:
		p.texture = t
		p.face_dir = true
	else:
		p.tint = LIGHTNING.lightened(0.4)
	p.stun_source_on_block = true
	p.source = self
	get_parent().add_child(p)
	p.launch(global_position, player.global_position - global_position)
	_sfx("zap")

## One bolt on Iset, the rest on random floor cells around her.
func _sky(target: Vector2) -> void:
	var spots: Array[Vector2] = [target]
	var centre := arena.cell_of(target)
	var tries := 0
	while spots.size() < SKY_BOLTS and tries < 50:
		tries += 1
		var cell := centre + Vector2i(randi_range(-SKY_SPREAD, SKY_SPREAD), randi_range(-SKY_SPREAD, SKY_SPREAD))
		var pos := arena.cell_center(cell)
		if arena.blocks_sight(pos) or spots.any(func(s): return s.distance_to(pos) < 8.0):
			continue
		spots.append(pos)
	for pos in spots:
		var s := LightningStrike.new()
		s.arena = arena
		get_parent().add_child(s)
		s.global_position = pos

## Storm cage: a ring of bolts around Iset with one gap, and one on her. Dash out through the gap.
## Every bolt charges the floor: afterwards there is charged ground all round.
func _cage(target: Vector2) -> void:
	var gap := randi() % CAGE_BOLTS
	var spots: Array[Vector2] = [target]
	for i in CAGE_BOLTS:
		if i == gap:
			continue
		var pos := target + Vector2.from_angle(TAU * i / CAGE_BOLTS) * CAGE_RADIUS
		if not arena.blocks_sight(pos):
			spots.append(pos)
	for pos in spots:
		var s := LightningStrike.new()
		s.arena = arena
		get_parent().add_child(s)
		s.global_position = pos

## Thunder dash: one blink every DASH_EVERY seconds, each leaving its electric line.
func _thunder_dash_step(delta: float) -> void:
	if _blinks_left <= 0:
		return
	_blink_timer -= delta
	if _blink_timer > 0.0:
		return
	_blink_timer = DASH_EVERY
	_blinks_left -= 1
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		_blink(player.global_position)

## Flash to a free spot next to Iset, leaving an electric line on the floor behind.
func _blink(target: Vector2) -> void:
	var from := global_position
	var options: Array[Vector2] = []
	for i in 8:
		var pos := target + Vector2.from_angle(TAU * i / 8.0) * BLINK_DISTANCE
		if not arena.blocks_sight(pos) and not arena.blocks_sight(pos + Vector2(6, 0)) and not arena.blocks_sight(pos - Vector2(6, 0)):
			options.append(pos)
	if options.is_empty():
		return
	Fx.spawn(get_parent(), "fx_blink_trail.png", 3, from, 0.3)
	global_position = options.pick_random()
	if strips:
		strips.play("blink", 0.3)
	Fx.spawn(get_parent(), "fx_spark.png", 4, global_position, 0.3)
	var line := HazardLine.new()
	line.art = Fx.tex("fx_electric_line.png")
	get_parent().add_child(line)
	line.setup(arena, HazardLine.cells_toward(arena, from, global_position, 12), LIGHTNING.lightened(0.3), 0.25, 0.6)
	_sfx("zap")
