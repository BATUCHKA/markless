extends CharacterBody2D
## Iset. No weapon: she dodges, strikes a boss's points (J -> key test) and uses the skill she
## picked from each mage she beat: sand on Q, wind on E, lightning on R (see Skills).
## The more mages she has beaten, the faster her skills come back (LEVEL_COOLDOWN).
## Perfect dodge: an attack touches her mid-dash -> slow motion, gold flash, the mages are
## exposed for a counter (see Boss.counter). Strikes and perfect dodges fill the Хоосон Сав
## meter (vessel); full -> F unleashes it (ultimate()).

signal died
signal changed  # HP changed (the HUD listens)
signal perfect_dodged
signal unleashed

const SPEED := 80.0
const DASH_SPEED := 220.0
const DASH_TIME := 0.15
const DASH_COOLDOWN := 1.0
const MAX_HP := 3
const HURT_INVULNERABLE := 0.8
const STRIKE_RANGE := 28.0
const PUSH_RANGE := 40.0
const BLINK_DISTANCE := 48.0      # 3 tiles
const BLINK_INVULNERABLE := 0.3
const LEVEL_COOLDOWN := 0.15      # each beaten mage after the first: cooldowns -15 %
const SHOT_SPEED := 130.0
const BLADE_SPEED := 190.0
const CLOAK_TIME := 1.5
const CLOAK_RADIUS := 26.0
const STRIDE_TIME := 1.0
const STRIDE_SPEED := 2.0
const SHIELD_GRACE := 0.4
const RECOIL_DISTANCE := 2.0 * DASH_SPEED * DASH_TIME   # thrown back after a landed strike: 2 dashes
const RECOIL_TIME := 0.2
const PERFECT_SLOW := 0.3          # time scale of the slow motion after a perfect dodge
const PERFECT_TIME := 0.7          # real seconds of slow motion = the counter window
const VESSEL_GAIN := {"perfect": 0.35, "good": 0.2, "counter": 0.3, "dodge": 0.2}
const VESSEL_CHARGE := 1.2         # real seconds she gathers the elements before the release
const VESSEL_SLOW := 0.2           # the world crawls while she gathers
const VESSEL_DAMAGE := 3
const ELEMENT_COLOURS := {"sand": Color(0.95, 0.78, 0.4), "wind": Color(0.45, 0.95, 0.85), "lightning": Color(0.72, 0.6, 1.0), "fire": Color(1.0, 0.5, 0.25)}
const CHANT := "ХҮРЭЛ ДУУЛГА!  ХҮРЭЛ ДУУЛГА!"

var arena: Arena                  # set by the trial
var hp := MAX_HP
var powers: Array = []            # absorbed elements: "sand", "wind", "lightning"
var wall_cooldown_left := 0.0
var wind_cooldown_left := 0.0
var blink_cooldown_left := 0.0      # cooldowns per key: sand (wall_), wind (wind_), lightning (blink_)
var shielded := false
var mouse_aim := false              # true once the mouse moved: skills go toward the cursor
var _aim_point := Vector2.ZERO
var _cloak_left := 0.0
var _stride_left := 0.0
var _cloak_tex: Texture2D = Fx.tex("fx_sandstorm.png")
var _wall: Node2D = null
var facing := Vector2.DOWN
var dash_left := 0.0              # seconds of dash remaining
var dash_cooldown_left := 0.0
var dash_dir := Vector2.ZERO
var power_strike_left := 0.0       # Cassian's duel: her next strike +1 (dashed through a dying flame)
var charge_glow_left := 0.0        # she took the charge of charged ground (lightning duel)
var _on_charge := 0.0              # seconds standing on charged ground
var _charged_fx: Sprite2D
var dash_scale := 1.0              # the wind duel: 2.0 with the wind at her back, 0.5 into it
var invulnerable_time := 0.0      # seconds left where hits are ignored
var anim_time := 0.0
var vessel := 0.0                 # Хоосон Сав meter, 0..1
var unleashing := false
var _dodged_this_dash := false
var _charge_time := 0.0           # real seconds into the gather (drives the swirl)
var _charge_fx: Sprite2D

@onready var sprite: Sprite2D = $Sprite
var strips: Strips                # strike / hurt / dash / cast / blink art (optional)
var _stars := DazeStars.new()     # over her head while she reels from a hit
var _reel_left := 0.0
var recoil_left := 0.0            # seconds of being thrown back after a strike (no i-frames: not a dash)
var _recoil_vel := Vector2.ZERO

func _ready() -> void:
	powers = Game.powers()
	strips = Strips.new(sprite, "nara", ["strike", "hurt", "dash", "cast", "blink"])
	var wade := Fx.tex("iset_wade.png")   # sunk to her shins in the sand noble's quicksand
	if wade:
		strips.strips["wade"] = wade
	Fx.fit(sprite)
	_stars.position = Vector2(0, -24)
	_stars.z_index = 6
	_stars.visible = false
	add_child(_stars)

func _physics_process(delta: float) -> void:
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)
	invulnerable_time = maxf(invulnerable_time - delta, 0.0)
	wall_cooldown_left = maxf(wall_cooldown_left - delta, 0.0)
	wind_cooldown_left = maxf(wind_cooldown_left - delta, 0.0)
	blink_cooldown_left = maxf(blink_cooldown_left - delta, 0.0)
	_reel_left = maxf(_reel_left - delta, 0.0)
	_stars.visible = _reel_left > 0.0
	_stride_left = maxf(_stride_left - delta, 0.0)
	_charged_ground(delta)
	power_strike_left = maxf(power_strike_left - delta, 0.0)
	if mouse_aim:
		_aim_point = get_global_mouse_position()   # the camera moves: keep the cursor's world spot fresh
		queue_redraw()
	if _cloak_left > 0.0:
		_cloak_left = maxf(_cloak_left - delta, 0.0)
		for shot in get_tree().get_nodes_in_group("projectiles"):
			if not shot.reflected and shot.global_position.distance_to(global_position) <= CLOAK_RADIUS:
				shot.queue_free()
		queue_redraw()

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if recoil_left > 0.0001:
		velocity = _recoil_vel * minf(recoil_left, delta) / delta   # the last frame only goes the rest of the way
		recoil_left -= delta
	elif dash_left > 0.0:
		dash_left -= delta
		velocity = dash_dir * DASH_SPEED * dash_scale
	else:
		velocity = input * SPEED * speed_scale()
		if input != Vector2.ZERO:
			facing = input
	move_and_slide()  # slides along walls, so a dash can never end inside one

	_animate(delta, velocity != Vector2.ZERO)
	sprite.visible = unleashing or invulnerable_time <= 0.0 or int(invulnerable_time * 20) % 2 == 0   # no hurt blink while she gathers

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		aim_at(get_global_mouse_position())
		return
	if event.is_action_pressed("dash"):
		dash(facing)
	elif event.is_action_pressed("strike"):
		strike()
	elif event.is_action_pressed("sand_wall"):
		use_power("sand")
	elif event.is_action_pressed("interact"):
		use_power("wind")
	elif event.is_action_pressed("blink"):
		use_power("lightning")
	elif event.is_action_pressed("ultimate"):
		ultimate()

func dash(dir: Vector2) -> void:
	if dash_cooldown_left > 0.0 or dir == Vector2.ZERO:
		return
	dash_dir = dir.normalized()
	dash_left = DASH_TIME
	dash_scale = WindField.dash_scale_in(get_tree(), dash_dir) if is_inside_tree() else 1.0
	if dash_scale > 1.0:   # tailwind: a gust of wind carries her
		var trail := Fx.spawn(get_parent(), "fx_tailwind_dash.png", 6, global_position, 0.35, 4)
		if trail:
			trail.rotation = dash_dir.angle()
			trail.scale = Vector2.ONE * 0.75
	_dodged_this_dash = false
	Sfx.play("dash")
	dash_cooldown_left = DASH_COOLDOWN
	invulnerable_time = maxf(invulnerable_time, DASH_TIME)
	strips.play("dash", 0.3)

## Starts a point strike on the nearest boss (only works during its open window, up close).
func strike() -> bool:
	var best: Node2D = null
	for boss in get_tree().get_nodes_in_group("bosses"):
		if best == null or boss.global_position.distance_to(global_position) < best.global_position.distance_to(global_position):
			best = boss
	if best == null or not best.has_method("try_strike"):
		return false
	var started: bool = best.try_strike(self)
	if started:
		strips.play("strike", 0.45)
	return started

## Uses the skill she picked for `element` (Q sand, E wind, R lightning). False if not ready.
func use_power(element: String) -> bool:
	match Game.skill(element):
		"wall": return use_sand_wall()
		"shot": return _skill_shot("sand", "fx_sand_shot.png", SHOT_SPEED)
		"cloak": return _skill_cloak()
		"push": return use_wind_push()
		"blade": return _skill_shot("wind", "fx_wind_blade.png", BLADE_SPEED)
		"stride": return _skill_stride()
		"blink": return use_blink()
		"bolt": return _skill_bolt()
		"shield": return _skill_shield()
	return false

## Seconds until the `element` key works again; shorter the more mages she has beaten.
func cooldown_for(element: String) -> float:
	var base: float = Skills.info(element, Game.skill(element)).get("cooldown", 3.0)
	return base * maxf(1.0 - LEVEL_COOLDOWN * maxi(powers.size() - 1, 0), 0.4)

## Where her skills go: toward the mouse once it is used, else where she faces.
func aim_dir() -> Vector2:
	if mouse_aim:
		var to := _aim_point - global_position
		if to.length() > 1.0:
			return to.normalized()
	return facing.normalized()

func aim_at(point: Vector2) -> void:
	_aim_point = point
	mouse_aim = true
	queue_redraw()

## The aim arrow is drawn when she has a skill to aim and the mouse is in use.
func show_aim() -> bool:
	return mouse_aim and not powers.is_empty()

## Charged ground hurts when she stands on it too long (dashing across is safe).
func _charged_ground(delta: float) -> void:
	charge_glow_left = maxf(charge_glow_left - delta, 0.0)
	if is_instance_valid(_charged_fx):
		_charged_fx.visible = charge_glow_left > 0.0
		_charged_fx.frame = Fx.loop_frame(4, charge_glow_left, 10.0)
	if dash_left <= 0.0 and ChargedTile.at(get_tree(), global_position):
		_on_charge += delta
		if _on_charge >= ChargedTile.STAND_LIMIT:
			_on_charge = 0.0
			hurt(1)
	else:
		_on_charge = 0.0

## A perfect strike / counter from charged ground: the charge flows into her. True if it did.
func take_charge() -> bool:
	if not is_inside_tree():
		return false
	var tile := ChargedTile.at(get_tree(), global_position)
	if tile == null:
		return false
	tile.drain()
	_on_charge = 0.0
	charge_glow_left = 1.5
	Fx.spawn(get_parent(), "fx_charge_absorb.png", 6, global_position + Vector2(0, -6), 0.4, 6)
	Sfx.play("zap")
	if _charged_fx == null:
		var tex := Fx.tex("iset_charged.png")
		if tex:
			_charged_fx = Sprite2D.new()
			_charged_fx.texture = tex
			_charged_fx.hframes = 4
			_charged_fx.scale = sprite.scale
			_charged_fx.position = sprite.position
			_charged_fx.z_index = 1
			add_child(_charged_fx)
	if is_instance_valid(_charged_fx):
		_charged_fx.visible = true
	return true

## Movement speed multiplier (wind stride).
func speed_scale() -> float:
	var s := STRIDE_SPEED if _stride_left > 0.0 else 1.0
	if is_inside_tree() and (Quicksand.at(get_tree(), global_position) or SandPrison.slows(get_tree(), global_position)):
		s *= Quicksand.WADE_SCALE   # wading through the sand noble's quicksand
	return s

func _ready_for(element: String) -> bool:
	return powers.has(element) and _cooldown_left(element) <= 0.0

func _cooldown_left(element: String) -> float:
	match element:
		"sand": return wall_cooldown_left
		"wind": return wind_cooldown_left
		"lightning": return blink_cooldown_left
	return 0.0

func _start_cooldown(element: String) -> void:
	match element:
		"sand": wall_cooldown_left = cooldown_for(element)
		"wind": wind_cooldown_left = cooldown_for(element)
		"lightning": blink_cooldown_left = cooldown_for(element)

## Sand shot / wind blade: her own fast shot; it dazes the mage it hits.
func _skill_shot(element: String, art: String, speed: float) -> bool:
	if not _ready_for(element):
		return false
	_start_cooldown(element)
	var p := Projectile.new()
	p.arena = arena
	p.speed = speed
	p.reflected = true          # friendly: hits mages (stuns), never her
	var t := Fx.tex(art)
	if t:
		p.texture = t
		p.face_dir = element == "wind"
	get_parent().add_child(p)
	p.launch(global_position + aim_dir() * 8.0, aim_dir())
	strips.play("cast", 0.3)
	Sfx.play("sand" if element == "sand" else "wind")
	return true

func _skill_cloak() -> bool:
	if not _ready_for("sand"):
		return false
	_start_cooldown("sand")
	_cloak_left = CLOAK_TIME
	strips.play("cast", 0.3)
	Sfx.play("sand")
	return true

func _skill_stride() -> bool:
	if not _ready_for("wind"):
		return false
	_start_cooldown("wind")
	_stride_left = STRIDE_TIME
	invulnerable_time = maxf(invulnerable_time, STRIDE_TIME)
	Fx.spawn(get_parent(), "fx_wind_push.png", 3, global_position, 0.3)
	Sfx.play("wind")
	return true

## A bolt from the sky on the nearest mage (it follows him while it warns).
func _skill_bolt() -> bool:
	if not _ready_for("lightning"):
		return false
	var target: Node2D = null
	for b in get_tree().get_nodes_in_group("bosses"):
		if target == null or b.global_position.distance_to(global_position) < target.global_position.distance_to(global_position):
			target = b
	if target == null:
		return false
	_start_cooldown("lightning")
	var bolt := LightningStrike.new()
	bolt.friendly_target = target
	get_parent().add_child(bolt)
	bolt.global_position = target.global_position
	strips.play("cast", 0.3)
	return true

func _skill_shield() -> bool:
	if not _ready_for("lightning"):
		return false
	_start_cooldown("lightning")
	shielded = true
	Fx.spawn(self, "fx_spark.png", 4, global_position, 0.3)
	Sfx.play("zap")
	queue_redraw()
	return true

func _draw() -> void:
	if show_aim():
		var d := aim_dir()
		var tip := d * 22.0 + Vector2(0, -4)
		var c := Color(1, 0.85, 0.4, 0.85)
		draw_line(d * 12.0 + Vector2(0, -4), tip, c, 1.0)
		draw_line(tip, tip - d.rotated(0.5) * 5.0, c, 1.0)
		draw_line(tip, tip - d.rotated(-0.5) * 5.0, c, 1.0)
	if shielded:
		draw_arc(Vector2(0, -6), 13.0, 0.0, TAU, 24, Color(0.75, 0.7, 1.0, 0.8), 1.0)
	if unleashing:   # the absorbed elements swirl round her
		var cols: Array = []
		for p in powers:
			cols.append(ELEMENT_COLOURS.get(p, Color(0.9, 0.7, 0.4)))
		if cols.is_empty():
			cols = [Color(0.85, 0.6, 0.3)]   # no powers yet: bronze
		var n := 9
		var r := 18.0 - 6.0 * minf(_charge_time / VESSEL_CHARGE, 1.0)
		for i in n:
			var a := TAU * i / n + _charge_time * 7.0
			draw_circle(Vector2(cos(a) * r, sin(a) * r * 0.6 - 6.0), 1.6, cols[i % cols.size()])
	if _cloak_left > 0.0:
		var n := 6
		for i in n:
			var a := TAU * i / n + _cloak_left * 6.0
			var pos := Vector2(cos(a) * 16.0, sin(a) * 10.0 - 6.0)
			if _cloak_tex:
				var w := _cloak_tex.get_width() / 4.0
				draw_texture_rect_region(_cloak_tex, Rect2(pos - Vector2(w, w) / 2.0, Vector2(w, w)), Rect2(w * (i % 4), 0, w, w))
			else:
				draw_circle(pos, 2.0, Color(0.9, 0.75, 0.45))

## Raises a sand wall one tile in front of her. One wall at a time.
func use_sand_wall() -> bool:
	if not _ready_for("sand"):
		return false
	if is_instance_valid(_wall):
		_wall.queue_free()
	_wall = SandWall.new()
	get_parent().add_child(_wall)
	_wall.global_position = global_position + aim_dir() * (SandWall.SIZE / 2.0 + 10.0)   # just in front of her
	_start_cooldown("sand")
	strips.play("cast", 0.3)
	Sfx.play("sand")
	return true

## Blows shots back and fire lines out, in front of her.
func use_wind_push() -> bool:
	if not _ready_for("wind"):
		return false
	_start_cooldown("wind")
	strips.play("cast", 0.3)
	var gust := Fx.spawn(get_parent(), "fx_wind_push.png", 3, global_position + aim_dir() * 20.0, 0.3)
	if gust:
		gust.rotation = aim_dir().angle()
	for shot in get_tree().get_nodes_in_group("projectiles"):
		var to: Vector2 = shot.global_position - global_position
		if to.length() <= PUSH_RANGE and to.dot(aim_dir()) > 0.0 and not shot.reflected:
			shot.reflect()
	for hazard in get_tree().get_nodes_in_group("hazards"):
		var d: float = hazard.distance_to_point(global_position) if hazard.has_method("distance_to_point") \
				else hazard.global_position.distance_to(global_position)
		if d <= PUSH_RANGE and hazard.has_method("extinguish"):
			hazard.extinguish()
	Sfx.play("wind")
	return true

## Lightning blink: flashes up to 3 tiles ahead (stopping before walls), briefly untouchable.
func use_blink() -> bool:
	if not _ready_for("lightning"):
		return false
	_start_cooldown("lightning")
	strips.play("blink", 0.25)
	invulnerable_time = maxf(invulnerable_time, BLINK_INVULNERABLE)
	var trail := Fx.spawn(get_parent(), "fx_blink_trail.png", 3, global_position, 0.25)
	if trail:
		trail.flip_h = facing.x < 0.0
	# Teleport: walk the ray in small steps and stop at the last free spot.
	var dir := aim_dir()
	var target := global_position
	for i in range(1, int(BLINK_DISTANCE / 4.0) + 1):
		var p := global_position + dir * 4.0 * i
		if test_move(Transform2D(0.0, global_position), p - global_position):
			break
		target = p
	global_position = target
	Sfx.play("zap")
	return true

## She landed a strike: thrown back RECOIL_DISTANCE from `from`, so she cannot stand there and strike again.
## Cancels a dash (the bounce is not a dodge).
func recoil(from: Vector2) -> void:
	var away := (global_position - from).normalized()
	if away == Vector2.ZERO:
		away = -facing if facing != Vector2.ZERO else Vector2.LEFT
	dash_left = 0.0
	recoil_left = RECOIL_TIME
	_recoil_vel = away * RECOIL_DISTANCE / RECOIL_TIME

## Pushed by a hit or a gust. Slides, so it never ends inside a wall.
func knock(offset: Vector2) -> void:
	move_and_collide(offset)

## `dodgeable` false: a cost she cannot dash out of (a missed strike).
func hurt(amount: int, dodgeable := true) -> void:
	if dodgeable and dash_left > 0.0 and hp > 0:
		if not _dodged_this_dash:
			perfect_dodge()
		return
	if invulnerable_time > 0.0 or hp <= 0:
		return
	if shielded:   # the lightning shield takes this hit
		shielded = false
		invulnerable_time = SHIELD_GRACE
		Fx.spawn(get_parent(), "fx_spark.png", 4, global_position + Vector2(0, -6), 0.3, 6)
		queue_redraw()
		return
	hp = maxi(hp - amount, 0)
	invulnerable_time = HURT_INVULNERABLE
	strips.play("hurt", 0.3)
	_reel_left = HURT_INVULNERABLE
	Sfx.play("hurt")
	changed.emit()
	if hp == 0:
		died.emit()

## An attack touched her mid-dash: slow motion, a gold flash, and every mage is exposed
## for PERFECT_TIME (real seconds): J counters (Boss.counter).
func perfect_dodge() -> void:
	_dodged_this_dash = true
	invulnerable_time = maxf(invulnerable_time, 0.3)
	Fx.spawn(get_parent(), "fx_perfect_dodge.png", 6, global_position + Vector2(0, -6), 0.15, 7)
	Juice.flash(get_tree(), Color(1.0, 0.82, 0.3, 0.35), 0.35)
	Sfx.play("power")
	Juice.slow(get_tree(), PERFECT_SLOW, PERFECT_TIME)
	var bosses := get_tree().get_nodes_in_group("bosses")
	for b in bosses:
		if b.has_method("expose"):
			b.expose(true)
	add_vessel("dodge")
	perfect_dodged.emit()
	await get_tree().create_timer(PERFECT_TIME, true, false, true).timeout
	for b in bosses:
		if is_instance_valid(b) and b.has_method("expose"):
			b.expose(false)

## A strike ("perfect" / "good" / "counter") or a perfect dodge ("dodge") fills the meter.
func add_vessel(kind: String) -> void:
	var was_full := vessel >= 1.0
	vessel = minf(vessel + VESSEL_GAIN.get(kind, 0.0), 1.0)
	if vessel >= 1.0 and not was_full:
		Sfx.play("gong")   # ready: F

## Хоосон Сав: the music stops, her helmet glows, the absorbed elements swirl round her and
## the crowd chants; then the release hits every mage for VESSEL_DAMAGE. False if not ready.
func ultimate() -> bool:
	if vessel < 1.0 or unleashing or hp <= 0 or Engine.time_scale == 0.0:
		return false   # time scale 0: a strike ring is up
	unleashing = true
	vessel = 0.0
	_charge_time = 0.0
	invulnerable_time = maxf(invulnerable_time, VESSEL_CHARGE + 0.4)
	Sfx.hold_music(true)
	Sfx.play("power")
	Sfx.play("win")   # the crowd
	strips.play("cast", VESSEL_CHARGE)
	var charge_tex := Fx.tex("fx_vessel_charge.png")
	if charge_tex:
		_charge_fx = Sprite2D.new()
		_charge_fx.texture = charge_tex
		_charge_fx.hframes = 8
		_charge_fx.position = Vector2(0, -8)
		_charge_fx.z_index = 6
		add_child(_charge_fx)
	_chant()
	Juice.slow(get_tree(), VESSEL_SLOW, VESSEL_CHARGE)
	await get_tree().create_timer(VESSEL_CHARGE, true, false, true).timeout
	if is_instance_valid(_charge_fx):
		_charge_fx.queue_free()
	Juice.end_slow()
	for b in get_tree().get_nodes_in_group("bosses"):
		if b.get("beaten"):
			continue
		var burst := Fx.spawn(get_parent(), "fx_vessel_release.png", 8, b.global_position + Vector2(0, -8), 0.6, 8)
		if burst:
			burst.scale = Vector2.ONE * 0.75
		b.take_hit(VESSEL_DAMAGE, true)   # pierces armour
	Sfx.play("thunder")
	Juice.flash(get_tree(), Color(1, 0.97, 0.85, 0.6), 0.4)
	Juice.shake(get_tree(), 6.0, 0.4)
	Juice.hit_freeze(get_tree(), 0.15)
	Sfx.hold_music(false)
	unleashing = false
	sprite.self_modulate = Color.WHITE
	queue_redraw()
	unleashed.emit()
	return true

## «ХҮРЭЛ ДУУЛГА!» across the top while she gathers.
func _chant() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	var label := Label.new()
	label.text = CHANT
	label.position = Vector2(0, 40)
	label.size = Vector2(320, 20)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	label.add_theme_color_override("font_outline_color", Color(0.16, 0.1, 0.08))
	label.add_theme_constant_override("outline_size", 4)
	layer.add_child(label)
	get_tree().root.add_child(layer)
	var tw := label.create_tween().set_ignore_time_scale(true)
	tw.tween_property(label, "scale", Vector2(1.08, 1.08), 0.2)
	tw.tween_property(label, "scale", Vector2.ONE, 0.2)
	tw.tween_property(label, "scale", Vector2(1.08, 1.08), 0.2)
	tw.tween_property(label, "scale", Vector2.ONE, 0.2)
	tw.tween_property(label, "modulate:a", 0.0, 0.6)
	tw.tween_callback(layer.queue_free)

func _process(_delta: float) -> void:
	if not unleashing:
		return
	_charge_time += get_process_delta_time() / maxf(Engine.time_scale, 0.01)   # real time
	if is_instance_valid(_charge_fx):
		_charge_fx.frame = Fx.loop_frame(8, _charge_time, 12.0)
	var pulse := 1.3 + 0.4 * sin(_charge_time * 14.0)
	sprite.self_modulate = Color(pulse, pulse * 0.9, 0.6)   # the helmet glows
	queue_redraw()

## Sprite strip: frames 0-3 = idle, 4-7 = run. Faces right; flipped when facing left.
func _animate(delta: float, moving: bool) -> void:
	if facing.x != 0.0:
		sprite.flip_h = facing.x < 0
	anim_time += delta * (10.0 if moving else 6.0)
	var wading := moving and dash_left <= 0.0 and is_inside_tree() and Quicksand.at(get_tree(), global_position) != null
	if wading and not strips.busy():
		strips.play("wade", 0.5, Strips.LOOP)
	elif not wading and strips.current == "wade":
		strips.stop()
	# The wade frames are 48 tall, the base 56: keep her feet on the same spot.
	sprite.offset.y = 4.0 if strips.current == "wade" else 0.0
	strips.apply(sprite, delta, (4 if moving else 0) + int(anim_time) % 4)
