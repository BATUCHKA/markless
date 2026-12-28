class_name Boss
extends CharacterBody2D
## A noble Iset duels. Everything the three bosses share:
## - He keeps every attack all duel (a struck point stuns him and cuts off the attack he is doing).
##   From half HP his phase2_attacks join the rotation.
## - After every attack (longest after its big one), or when stunned by Iset's power, the boss is open:
##   its next point glows, and Iset can strike (J) -> StrikePrompt timing ring.
##   Perfect timing: PERFECT_DAMAGE, good: POINT_DAMAGE, miss: he hits back.
## - Iset dodged one of his attacks at the last moment: he is exposed (gold) for a moment;
##   J then counters at once (no ring) for COUNTER_DAMAGE, even from a little way off.
## - Right keys: point closed, boss gets angrier. Wrong/slow: she loses a heart and is thrown back.
## - All points closed: the boss's power flows into Iset (absorb), then `defeated`.
## Closed points are kept on Game.duel_points, so dying does not undo them.
## Subclasses set the per-boss values and override _perform() (and _move()).

signal point_closed(points: int)
signal strike_failed
signal struck(grade: String)              # a point was struck: "perfect", "good" or "counter"
signal window_opened
signal armour_clinked                    # a strike or skill bounced off his armour
signal defeated
signal hp_changed(hp: int, max_hp: int)
signal phase_two                         # his HP fell to half: phase 2 attacks join the rotation

const BASE_HP := 6                        # the first mage; +HP_PER_LEVEL for every mage Iset beat before
const HP_PER_LEVEL := 3
const POINT_DAMAGE := 1                   # a struck point (same as a skill hit; the point also stuns)
const SKILL_DAMAGE := 1                   # her sand shot / wind blade / bolt / a reflected shot
const PERFECT_DAMAGE := 3                 # a perfectly timed strike: triple
const COUNTER_DAMAGE := 2                 # J right after a perfect dodge: double
const COUNTER_RANGE := 150.0              # how far she lunges for a counter
const RING_TIME := 1.0                    # real seconds the ring takes to meet the target (first point, first mage)
const RING_PER_POINT := 0.08              # - per point already closed (up to 2 points)
const RING_PER_LEVEL := 0.08              # - per mage Iset already beat
const RING_MIN := 0.6
const WINDOW_TIME := 2.5                  # open_window() default (tests, special cases)
const FLINCH_TIME := 0.4                  # her skill / a reflected attack hits him: a short flinch
const STRIKE_COOLDOWN := 1.0              # after a failed strike she must wait before the next one
const KNOCKBACK := 40.0
const ABSORB_TIME := 1.5
const ANGER_PER_POINT := 0.25
const ANGER_CAP := 4                      # strikes past this do not speed him up any more (cooldowns >= half)
const PHASE2_RECOVERY := 0.6              # extra pause after a phase 2 attack: room to breathe
const PHASE2_GRACE := 1.2                 # the phase change: Iset is safe and he waits this long
const LEVEL_SPEEDUP := 0.1                # per mage Iset already beat: cooldowns -10 %
const DAZE_TIME := 0.6                    # after a point is struck: a short stun (long stuns gave free skill hits)
const CLINK_TIME := 0.4                   # one clank per this many seconds
const RETREAT_SCALE := 0.5                # mages back away from Iset at this part of their speed

# --- per boss (set by subclasses) ---
var element := ""                         # "sand", "wind", "lightning", "fire": the skills she can pick
var absorbs := true                       # Cassian: false (his fire goes to the finale)
var colour := Color.WHITE                 # the element's colour (glow, absorb)
var attack_order: Array[String] = []      # his attacks, used in turn (a struck point never takes one away)
var phase2_attacks: Array[String] = []    # join the rotation from half HP
var strength: Array[String] = []          # strongest first
var phase2 := false
var attack_cooldown := 1.6                # seconds between attacks before anger

var arena: Arena
var points_closed := 0
var window_left := 0.0
var beaten := false
var max_hp := BASE_HP
var hp := BASE_HP
var daze_left := 0.0
var strike_cooldown_left := 0.0
var exposed := false                      # after her perfect dodge: J counters at once
var hit_flash := 0.0                      # seconds of red-white flash after Iset's skill hits him
var prompt := StrikePrompt.new()

var _cooldown_left := 1.0
var _busy_left := 0.0                     # current attack still running
var _current_attack := ""
var _rotation := 0
var _clink_left := 0.0
var _striker: Node2D = null
var _anim := 0.0
var strips: Strips                        # optional attack/tired/hit/drained art (see sheet)
var sheet := ""                           # art prefix, e.g. "noble_sand" -> noble_sand_attack.png ...
var _glow: Sprite2D
var _stars := DazeStars.new()

func _ready() -> void:
	add_to_group("bosses")
	points_closed = _game().duel_points
	attack_cooldown *= 1.0 - LEVEL_SPEEDUP * _game().powers().size()   # later mages are stronger
	add_child(prompt)
	prompt.succeeded.connect(func(grade): _land_point(PERFECT_DAMAGE if grade == "perfect" else POINT_DAMAGE, grade))
	prompt.failed.connect(_on_strike_failed)
	var sprite := get_node_or_null("Sprite") as Sprite2D
	if sprite:
		strips = Strips.new(sprite, sheet, ["attack", "tired", "hit", "drained", "blink", "heal"])
		Fx.fit(sprite)
	_stars.position = Vector2(0, -24)
	_stars.z_index = 6
	_stars.visible = false
	add_child(_stars)
	var glow_tex := Fx.tex("fx_point_glow.png")
	if glow_tex:
		_glow = Sprite2D.new()
		_glow.texture = glow_tex
		_glow.hframes = 4
		_glow.position = Vector2(0, -8)
		_glow.z_index = 5
		_glow.visible = false
		add_child(_glow)
	max_hp = BASE_HP + HP_PER_LEVEL * _game().powers().size()
	hp = maxi(max_hp - _game().duel_damage, 0)
	phase2 = not phase2_attacks.is_empty() and hp > 0 and hp * 2 <= max_hp   # restarted past half HP
	if hp <= 0:
		# Restarted after the last hit but before the next chapter: the duel is already won.
		beaten = true
		defeated.emit.call_deferred()

## His strongest attack.
func big_attack() -> String:
	return strength[0] if not strength.is_empty() else ""

## The attacks he uses now: attack_order; from half HP old and new take turns
## (old, new, old, new...), so the new ones come one at a time, never back to back.
func current_attacks() -> Array[String]:
	if not phase2:
		return attack_order.duplicate()
	var out: Array[String] = []
	for i in maxi(attack_order.size(), phase2_attacks.size()):
		if i < attack_order.size():
			out.append(attack_order[i])
		if i < phase2_attacks.size():
			out.append(phase2_attacks[i])
	return out

## Each closed point makes the boss faster: cooldowns are multiplied by this.
func cooldown_scale() -> float:
	return 1.0 / (1.0 + ANGER_PER_POINT * mini(points_closed, ANGER_CAP))

## Seconds between his attacks right now (subclasses may speed up, e.g. Cassian's fury).
func current_cooldown() -> float:
	return attack_cooldown * cooldown_scale()

## Tired after a big attack, or stunned by Iset's power: open for a strike.
func open_window(time := WINDOW_TIME) -> void:
	if beaten:
		return
	window_left = time
	window_opened.emit()

func stun() -> void:
	open_window(FLINCH_TIME)
	if beaten:
		return
	hit_flash = 0.3
	_sfx("punch")
	if strips:
		strips.play("hit", 0.3)
	var spark := Fx.spawn(get_parent(), "fx_hit_spark.png", 4, global_position + Vector2(0, -10), 0.3, 6)
	if spark:
		spark.scale = Vector2.ONE * 0.6

## Iset pressed strike next to the boss. True if the ring (or a counter) started.
func try_strike(player: Node2D) -> bool:
	if beaten or prompt.active or untargetable():
		return false
	var dist := player.global_position.distance_to(global_position)
	if exposed and dist <= COUNTER_RANGE:
		counter(player)
		return true
	if daze_left > 0.0 or strike_cooldown_left > 0.0 or dist > player.STRIKE_RANGE:
		return false
	if is_armoured():
		clink()
		return false
	_striker = player
	if player.has_signal("died") and not player.died.is_connected(prompt.cancel):
		player.died.connect(prompt.cancel)   # dying mid-test ends it (and the slow motion)
	prompt.start(ring_time(), self)
	return true

## Seconds the ring takes to meet the target now (later points and later mages: faster).
func ring_time() -> float:
	var t: float = RING_TIME - RING_PER_POINT * mini(points_closed, 2) - RING_PER_LEVEL * _game().powers().size()
	return maxf(t, RING_MIN)

## Her perfect dodge opened him (on) or the moment passed (off).
func expose(on: bool) -> void:
	exposed = on and not beaten

## J right after a perfect dodge: she lunges to him and hits at once, double damage.
func counter(player: Node2D) -> void:
	exposed = false
	_striker = player
	var side := (player.global_position - global_position).normalized()
	if side == Vector2.ZERO:
		side = Vector2.RIGHT
	if player is CharacterBody2D:
		var goal := global_position + side * 14.0 - player.global_position
		player.move_and_collide(goal)   # stops at a wall rather than going through it
	_land_point(COUNTER_DAMAGE, "counter")

## A point is struck (ring or counter): closes it, stuns him, takes `damage` HP.
func _land_point(damage: int, grade: String) -> void:
	points_closed += 1
	_game().duel_points = points_closed
	window_left = 0.0
	if _current_attack != "":
		# A struck point stuns him: the attack he was doing stops now.
		_busy_left = 0.0
		_current_attack = ""
		_cooldown_left = current_cooldown()
	_sfx("punch")
	if grade == "good":
		Fx.spawn(get_parent(), "fx_strike_hit.png", 4, global_position + Vector2(0, -8), 0.3, 6)
	else:   # perfect / counter: the gold burst, a hit freeze and a shake
		Fx.spawn(get_parent(), "fx_counter_hit.png", 6, global_position + Vector2(0, -8), 0.4, 7)
		_sfx("thunder")
		Juice.hit_freeze(get_tree(), 0.12)
		Juice.shake(get_tree(), 4.0 if grade == "perfect" else 3.0)
	if strips:
		strips.play("hit", 0.35)
	if is_instance_valid(_striker) and _striker.get("strips"):
		_striker.strips.play("strike", 0.45)
	# Cassian's duel: a dash through a dying flame powered up her next strike: +1.
	if is_instance_valid(_striker) and _striker.get("power_strike_left") != null and _striker.power_strike_left > 0.0:
		_striker.power_strike_left = 0.0
		damage += 1
		var boom := Fx.spawn(get_parent(), "fx_counter_hit.png", 6, global_position + Vector2(0, -8), 0.35, 7)
		if boom:
			boom.modulate = Color(1.0, 0.55, 0.3)
	# Charged ground (lightning duel): a perfect strike / counter from it takes the charge.
	var charged := false
	if grade != "good" and is_instance_valid(_striker) and _striker.has_method("take_charge"):
		charged = _striker.take_charge()
	if is_instance_valid(_striker) and _striker.has_method("recoil"):
		_striker.recoil(global_position)   # out of reach: no standing there striking again
	daze_left = DAZE_TIME * (ChargedTile.CHARGED_DAZE if charged else 1.0)
	# After the stun he only walks for a full pause (no instant attack or blink away): her chance to follow up.
	_cooldown_left = maxf(_cooldown_left, current_cooldown())
	point_closed.emit(points_closed)
	struck.emit(grade)
	if is_instance_valid(_striker) and _striker.has_method("add_vessel"):
		_striker.add_vessel(grade)
		if charged:
			_striker.add_vessel(grade)   # the charge doubles it
	_damage(damage)
	if beaten:
		daze_left = 0.0

## Her skill hit him: dazed (open) and SKILL_DAMAGE off his HP.
## `pierce` (Хоосон Сав) goes through armour.
func take_hit(amount := SKILL_DAMAGE, pierce := false) -> void:
	if beaten:
		return
	if untargetable() and not pierce:
		return
	if is_armoured() and not pierce:
		clink()
		return
	stun()
	_damage(amount)

func _damage(amount: int) -> void:
	hp = maxi(hp - amount, 0)
	_game().duel_damage += amount
	hp_changed.emit(hp, max_hp)
	_check_phase()
	queue_redraw()
	if hp > 0 or beaten:
		return
	beaten = true
	exposed = false
	window_left = 0.0
	if absorbs:
		_absorb()
	else:
		defeated.emit()

func _on_strike_failed() -> void:
	window_left = 0.0
	strike_cooldown_left = STRIKE_COOLDOWN
	if is_instance_valid(_striker):
		_striker.invulnerable_time = 0.0   # a dash during the test does not dodge the cost
		_striker.hurt(1, false)
		var away := (_striker.global_position - global_position).normalized()
		if away == Vector2.ZERO:
			away = Vector2.DOWN
		_striker.knock(away * KNOCKBACK)
	strike_failed.emit()

## The boss's colour flows into Iset, then the duel is won.
func _absorb() -> void:
	var target: Node2D = _striker if is_instance_valid(_striker) else null
	if target:
		for i in 8:
			var dot := Sprite2D.new()
			var absorb_tex := Fx.tex("fx_absorb.png")
			dot.texture = absorb_tex if absorb_tex else Projectile.TEX
			dot.hframes = 4 if absorb_tex else 3
			dot.modulate = colour
			dot.z_index = 6
			get_parent().add_child(dot)
			dot.global_position = global_position + Vector2.from_angle(TAU * i / 8.0) * 12.0
			var tw := dot.create_tween()
			tw.tween_interval(0.08 * i)
			tw.tween_property(dot, "global_position", target.global_position, 0.6)
			tw.tween_callback(dot.queue_free)
	_sfx("shake")
	await get_tree().create_timer(ABSORB_TIME).timeout
	defeated.emit()

func _physics_process(delta: float) -> void:
	_animate(delta)
	if beaten or prompt.active:
		velocity = Vector2.ZERO
		return
	strike_cooldown_left = maxf(strike_cooldown_left - delta, 0.0)
	_clink_left = maxf(_clink_left - delta, 0.0)
	if daze_left <= 0.0:
		_auto_strike()   # Iset walks up to him: the key test starts by itself (any time, J works too)
		if prompt.active:
			velocity = Vector2.ZERO
			return
	if daze_left > 0.0:
		daze_left = maxf(daze_left - delta, 0.0)
		velocity = Vector2.ZERO
		return
	if window_left > 0.0:
		window_left = maxf(window_left - delta, 0.0)
		velocity = Vector2.ZERO
		return
	if _busy_left > 0.0:
		_busy_left -= delta
		_during_attack(_current_attack, delta)
		if _busy_left <= 0.0:
			_attack_finished()
		return
	_move(delta)
	_cooldown_left -= delta
	if _cooldown_left <= 0.0:
		_start_next_attack()

func _start_next_attack() -> void:
	var attack := _next_attack()
	if attack == "":
		return
	_current_attack = attack
	_busy_left = maxf(_perform(attack), 0.01)

func _attack_finished() -> void:
	_cooldown_left = current_cooldown()   # no tired pause: only a struck point stops him
	if phase2_attacks.has(_current_attack):
		_cooldown_left += PHASE2_RECOVERY
	_current_attack = ""

## Override: true while he cannot be reached at all (the sand noble under the sand).
func untargetable() -> bool:
	return false

## Override: true while strikes and skills bounce off him (the sand noble on his quicksand).
## A counter after a perfect dodge and Хоосон Сав still go through.
func is_armoured() -> bool:
	return false

## A strike or skill bounced off his armour: a dull clank and a grey spark, nothing else.
func clink() -> void:
	if _clink_left > 0.0:
		return
	_clink_left = CLINK_TIME
	_sfx("impact")
	if Fx.spawn(get_parent(), "fx_armour_clink.png", 4, global_position + Vector2(0, -10), 0.3, 6) == null:
		var spark := Fx.spawn(get_parent(), "fx_hit_spark.png", 4, global_position + Vector2(0, -10), 0.3, 6)
		if spark:
			spark.modulate = Color(0.6, 0.6, 0.6)
	armour_clinked.emit()

## Iset walks up to an open mage: the key test starts by itself (J works too).
func _auto_strike() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or prompt.active or exposed or player.get("hp") == 0 or is_armoured() or untargetable():
		return   # exposed: J counters, walking up does not start the ring
	if player.global_position.distance_to(global_position) <= player.STRIKE_RANGE and try_strike(player):
		if player.get("strips"):
			player.strips.play("strike", 0.45)

## Half HP: phase 2 attacks join (a flash and the thunder say so).
func _check_phase() -> void:
	if phase2 or phase2_attacks.is_empty() or hp <= 0 or hp * 2 > max_hp:
		return
	phase2 = true
	_rotation = 1   # the first new attack comes next
	_cooldown_left = maxf(_cooldown_left, PHASE2_GRACE)
	var player := get_tree().get_first_node_in_group("player")
	if player and "invulnerable_time" in player:
		player.invulnerable_time = maxf(player.invulnerable_time, PHASE2_GRACE)   # the change never hurts
	_sfx("thunder")
	Juice.flash(get_tree(), Color(colour, 0.45), 0.35)
	Juice.shake(get_tree(), 3.0, 0.3)
	phase_two.emit()

## The next attack, going round current_attacks().
func _next_attack() -> String:
	var all := current_attacks()
	if all.is_empty():
		return ""
	var a := all[_rotation % all.size()]
	_rotation = (_rotation + 1) % all.size()
	return a

## The Game autoload (looked up by path: class scripts compile before autoloads exist in tests).
func _game() -> Node:
	return get_node("/root/Game")

func _sfx(sound: String) -> void:
	get_node("/root/Sfx").play(sound)

## Override: start `attack`, return how long it lasts (seconds).
func _perform(_attack: String) -> float:
	return 0.5

## Strip per state (drained > hit > tired > attack > idle/run); the point glows while open; face Iset.
func _animate(delta: float) -> void:
	var sprite := get_node_or_null("Sprite") as Sprite2D
	if sprite == null:
		return
	var open := window_left > 0.0 or prompt.active or daze_left > 0.0
	_stars.visible = daze_left > 0.0 and not beaten
	sprite.modulate = colour.lightened(0.5) if window_left > 0.0 and (strips == null or not strips.strips.has("tired")) else Color.WHITE
	if exposed:
		sprite.modulate = Color(1.6, 1.3, 0.5)   # gold: counter now
	if hit_flash > 0.0:
		hit_flash = maxf(hit_flash - delta, 0.0)
		sprite.modulate = Color(1.0, 0.45, 0.4) if int(hit_flash * 20.0) % 2 == 0 else Color(2, 2, 2)
	if _glow:
		_glow.visible = (window_left > 0.0 or exposed) and not prompt.active
		_glow.modulate = Color(1.5, 1.2, 0.4) if exposed else Color.WHITE
		_glow.frame = Fx.loop_frame(4, _anim, 1.5)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and not (beaten and absorbs):
		sprite.flip_h = player.global_position.x < global_position.x
	var moving := velocity.length() > 1.0
	_anim += delta * (10.0 if moving else 6.0)
	var base_frame := (4 if moving else 0) + int(_anim) % 4
	if strips == null:
		sprite.frame = base_frame
		return
	if beaten and absorbs:
		strips.play("drained", 0.8, Strips.HOLD)
	elif not strips.busy():
		if open:
			strips.play("tired", 0.7, Strips.LOOP)
		elif _current_attack != "":
			strips.play("attack", 0.35, Strips.HOLD)
		else:
			strips.stop()
	strips.apply(sprite, delta, base_frame)

## His HP bar, over his head.
func _draw() -> void:
	if max_hp <= 0 or beaten:
		return
	var w := 22.0
	var top := Vector2(-w / 2.0, -36)
	draw_rect(Rect2(top - Vector2(1, 1), Vector2(w + 2, 5)), Color(0.12, 0.07, 0.05))
	draw_rect(Rect2(top, Vector2(w * hp / float(max_hp), 3)), colour.lightened(0.2))

## Override: called every physics frame while `attack` is still running.
func _during_attack(_attack: String, _delta: float) -> void:
	pass

## Override: move between attacks.
func _move(_delta: float) -> void:
	pass
