extends CharacterBody2D
## Iset. No weapon: she dodges, strikes a boss's points (J -> key test) and, once absorbed,
## raises a sand wall (Q) and pushes with wind (E).

signal died
signal changed  # HP changed (the HUD listens)

const SPEED := 80.0
const DASH_SPEED := 220.0
const DASH_TIME := 0.15
const DASH_COOLDOWN := 1.0
const MAX_HP := 3
const HURT_INVULNERABLE := 0.8
const STRIKE_RANGE := 20.0
const WALL_COOLDOWN := 4.0
const PUSH_COOLDOWN := 2.0
const PUSH_RANGE := 40.0

var arena: Arena                  # set by the trial
var hp := MAX_HP
var powers: Array = []            # absorbed elements: "sand", "wind"
var wall_cooldown_left := 0.0
var wind_cooldown_left := 0.0
var _wall: Node2D = null
var facing := Vector2.DOWN
var dash_left := 0.0              # seconds of dash remaining
var dash_cooldown_left := 0.0
var dash_dir := Vector2.ZERO
var invulnerable_time := 0.0      # seconds left where hits are ignored
var anim_time := 0.0

@onready var sprite: Sprite2D = $Sprite

func _ready() -> void:
	powers = Game.powers()

func _physics_process(delta: float) -> void:
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)
	invulnerable_time = maxf(invulnerable_time - delta, 0.0)
	wall_cooldown_left = maxf(wall_cooldown_left - delta, 0.0)
	wind_cooldown_left = maxf(wind_cooldown_left - delta, 0.0)

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dash_left > 0.0:
		dash_left -= delta
		velocity = dash_dir * DASH_SPEED
	else:
		velocity = input * SPEED
		if input != Vector2.ZERO:
			facing = input
	move_and_slide()  # slides along walls, so a dash can never end inside one

	_animate(delta, velocity != Vector2.ZERO)
	sprite.visible = invulnerable_time <= 0.0 or int(invulnerable_time * 20) % 2 == 0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dash"):
		dash(facing)
	elif event.is_action_pressed("strike"):
		strike()
	elif event.is_action_pressed("sand_wall"):
		use_sand_wall()
	elif event.is_action_pressed("interact"):
		use_wind_push()

func dash(dir: Vector2) -> void:
	if dash_cooldown_left > 0.0 or dir == Vector2.ZERO:
		return
	dash_dir = dir.normalized()
	dash_left = DASH_TIME
	Sfx.play("dash")
	dash_cooldown_left = DASH_COOLDOWN
	invulnerable_time = maxf(invulnerable_time, DASH_TIME)

## Starts a point strike on the nearest boss (only works during its open window, up close).
func strike() -> bool:
	var best: Node2D = null
	for boss in get_tree().get_nodes_in_group("bosses"):
		if best == null or boss.global_position.distance_to(global_position) < best.global_position.distance_to(global_position):
			best = boss
	if best == null or not best.has_method("try_strike"):
		return false
	return best.try_strike(self)

## Raises a sand wall one tile in front of her. One wall at a time.
func use_sand_wall() -> bool:
	if not powers.has("sand") or wall_cooldown_left > 0.0:
		return false
	if is_instance_valid(_wall):
		_wall.queue_free()
	_wall = SandWall.new()
	get_parent().add_child(_wall)
	_wall.global_position = global_position + facing.normalized() * 16.0
	wall_cooldown_left = WALL_COOLDOWN
	Sfx.play("dash")
	return true

## Blows shots back and fire lines out, in front of her.
func use_wind_push() -> bool:
	if not powers.has("wind") or wind_cooldown_left > 0.0:
		return false
	wind_cooldown_left = PUSH_COOLDOWN
	for shot in get_tree().get_nodes_in_group("projectiles"):
		var to: Vector2 = shot.global_position - global_position
		if to.length() <= PUSH_RANGE and to.dot(facing) > 0.0 and not shot.reflected:
			shot.reflect()
	for hazard in get_tree().get_nodes_in_group("hazards"):
		var d: float = hazard.distance_to_point(global_position) if hazard.has_method("distance_to_point") \
				else hazard.global_position.distance_to(global_position)
		if d <= PUSH_RANGE and hazard.has_method("extinguish"):
			hazard.extinguish()
	Sfx.play("dash")
	return true

## Pushed by a hit or a gust. Slides, so it never ends inside a wall.
func knock(offset: Vector2) -> void:
	move_and_collide(offset)

func hurt(amount: int) -> void:
	if invulnerable_time > 0.0 or hp <= 0:
		return
	hp = maxi(hp - amount, 0)
	invulnerable_time = HURT_INVULNERABLE
	Sfx.play("hurt")
	changed.emit()
	if hp == 0:
		died.emit()

## Sprite strip: frames 0-3 = idle, 4-7 = run. Faces right; flipped when facing left.
func _animate(delta: float, moving: bool) -> void:
	if facing.x != 0.0:
		sprite.flip_h = facing.x < 0
	anim_time += delta * (10.0 if moving else 6.0)
	sprite.frame = (4 if moving else 0) + int(anim_time) % 4
