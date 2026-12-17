extends Boss
## The Sand noble (Trial 1). Slow, stays near the middle of the arena.
## Points close in this order: sand shot -> spikes -> sandstorm.
## Gimmick, "the sinking floor": his storm leaves quicksand (Iset wades at half speed).
## Standing on his own sand he is armoured: strikes and skills bounce off. His spikes burst
## the sand they come out of; a perfect dodge (counter) and Хоосон Сав go through anyway.

const SPEED := 25.0
const WANDER := 40.0
const SAND := Color(0.89, 0.72, 0.29)
const STORM_PATCHES := 2         # quicksand around him after a storm (plus one under him)
const PATCH_SPREAD := Vector2(30, 60)
const SEEK_RANGE := 120.0        # he walks back to his sand from this far

var home := Vector2.ZERO
var target := Vector2.ZERO
var wander_left := 0.0
var armour_fx: Sprite2D          # fx_sand_armour, shown while he is armoured
var _armour_t := 0.0

func _init() -> void:
	element = "sand"
	sheet = "noble_sand"
	colour = SAND
	attack_order = ["shot", "spikes", "storm"]
	strength = ["storm", "spikes", "shot"]
	attack_cooldown = 1.6

func _ready() -> void:
	super()
	home = global_position
	target = home
	var t := Fx.tex("fx_sand_armour.png")
	if t:
		armour_fx = Sprite2D.new()
		armour_fx.texture = t
		armour_fx.hframes = 4
		armour_fx.scale = Vector2.ONE * 0.5   # drawn at 2x like the characters
		armour_fx.position = Vector2(0, -6)
		armour_fx.z_index = 1
		armour_fx.visible = false
		add_child(armour_fx)

func is_armoured() -> bool:
	return not exposed and not beaten and is_inside_tree() and Quicksand.at(get_tree(), global_position) != null

func _move(delta: float) -> void:
	var sand := _nearest_sand()
	if sand:
		var to_sand := sand.global_position - global_position
		velocity = to_sand.normalized() * SPEED if to_sand.length() > 3.0 else Vector2.ZERO
		move_and_slide()
		return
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
			_sfx("sand")
			return 0.4
		"spikes":
			var h := HazardLine.new()
			get_parent().add_child(h)
			h.art = Fx.tex("fx_sand_spikes.png")
			h.setup(arena, HazardLine.cells_toward(arena, global_position, player.global_position, 8), SAND, 0.6, 0.6)
			_burst_sand(h)
			_sfx("impact")
			return 1.2
		"storm":
			var r := RingWave.new()
			r.art = Fx.tex("fx_sandstorm.png")
			get_parent().add_child(r)
			r.setup(global_position, 150.0, 0.0, 2.5, randf() * TAU, 0.6, SAND)
			_leave_sand()
			_sfx("sand")
			return 2.5
	return 0.5

## The storm sinks the floor: one patch under him, more around.
func _leave_sand() -> void:
	Quicksand.spawn(get_parent(), global_position)
	for i in STORM_PATCHES:
		for tries in 6:
			var pos := global_position + Vector2.from_angle(randf() * TAU) * randf_range(PATCH_SPREAD.x, PATCH_SPREAD.y)
			if arena == null or not arena.blocks_sight(pos):
				Quicksand.spawn(get_parent(), pos)
				break

## Spikes come up through the sand under him and along the line: those patches burst.
func _burst_sand(line: HazardLine) -> void:
	for q in get_tree().get_nodes_in_group("quicksand"):
		var near_him: bool = q.global_position.distance_to(global_position) <= Quicksand.RADIUS + 4.0
		if near_him or (arena and line.distance_to_point(q.global_position) <= Quicksand.RADIUS):
			q.burst()

func _nearest_sand() -> Quicksand:
	var best: Quicksand = null
	for q in get_tree().get_nodes_in_group("quicksand"):
		var d: float = q.global_position.distance_to(global_position)
		if d <= SEEK_RANGE and (best == null or d < best.global_position.distance_to(global_position)):
			best = q
	return best

## Armoured: a ring of sand turning around him (drawn shapes when the art is missing).
func _draw() -> void:
	super()
	if armour_fx == null and is_armoured():
		var t := Time.get_ticks_msec() / 1000.0
		draw_arc(Vector2(0, -6), 13.0, t * 2.0, t * 2.0 + TAU * 0.8, 20, Color(SAND.lightened(0.2), 1.0), 2.0)
		draw_arc(Vector2(0, -6), 10.0, -t * 3.0, -t * 3.0 + TAU * 0.5, 14, Color(SAND.lightened(0.3), 0.7), 1.0)

func _physics_process(delta: float) -> void:
	super(delta)
	if armour_fx:
		armour_fx.visible = is_armoured()
		_armour_t += delta
		armour_fx.frame = Fx.loop_frame(4, _armour_t, 8.0)
	else:
		queue_redraw()
