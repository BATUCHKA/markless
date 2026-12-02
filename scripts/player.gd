extends CharacterBody2D
## Nara. She cannot attack: she can only move, dash, throw stones and use levers.

signal died
signal changed  # HP or stones changed (the HUD listens)

const SPEED := 80.0
const DASH_SPEED := 220.0
const DASH_TIME := 0.15
const DASH_COOLDOWN := 1.0
const MAX_HP := 3
const MAX_STONES := 5
const START_STONES := 3
const HURT_INVULNERABLE := 0.8
const THROW_RANGE := 96.0
const STONE_SCENE := preload("res://scenes/stone.tscn")

var arena: Arena                  # set by the trial, used to find rubble
var can_throw := true             # the ring turns this off
var hp := MAX_HP
var stones := START_STONES
var facing := Vector2.DOWN
var dash_left := 0.0              # seconds of dash remaining
var dash_cooldown_left := 0.0
var dash_dir := Vector2.ZERO
var invulnerable_time := 0.0      # seconds left where hits are ignored
var anim_time := 0.0

@onready var sprite: Sprite2D = $Sprite

func _physics_process(delta: float) -> void:
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)
	invulnerable_time = maxf(invulnerable_time - delta, 0.0)

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dash_left > 0.0:
		dash_left -= delta
		velocity = dash_dir * DASH_SPEED
	else:
		velocity = input * SPEED
		if input != Vector2.ZERO:
			facing = input
	move_and_slide()  # slides along walls, so a dash can never end inside one

	_check_rubble()
	_animate(delta, velocity != Vector2.ZERO)
	sprite.visible = invulnerable_time <= 0.0 or int(invulnerable_time * 20) % 2 == 0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dash"):
		dash(facing)
	elif event.is_action_pressed("throw"):
		throw_at(get_global_mouse_position())
	elif event.is_action_pressed("interact"):
		_interact()

func dash(dir: Vector2) -> void:
	if dash_cooldown_left > 0.0 or dir == Vector2.ZERO:
		return
	dash_dir = dir.normalized()
	dash_left = DASH_TIME
	Sfx.play("dash")
	dash_cooldown_left = DASH_COOLDOWN
	invulnerable_time = maxf(invulnerable_time, DASH_TIME)

## Throws a stone toward target (at most THROW_RANGE away). False if no stones.
func throw_at(target: Vector2) -> bool:
	if stones <= 0 or not can_throw:
		return false
	stones -= 1
	var offset := target - global_position
	if offset.length() > THROW_RANGE:
		offset = offset.normalized() * THROW_RANGE
	var stone = STONE_SCENE.instantiate()
	get_parent().add_child(stone)
	stone.launch(global_position, global_position + offset)
	Sfx.play("throw")
	changed.emit()
	return true

func hurt(amount: int) -> void:
	if invulnerable_time > 0.0 or hp <= 0:
		return
	hp = maxi(hp - amount, 0)
	invulnerable_time = HURT_INVULNERABLE
	Sfx.play("hurt")
	changed.emit()
	if hp == 0:
		died.emit()

func _check_rubble() -> void:
	if arena and arena.char_at(global_position) == "R" and stones < MAX_STONES:
		stones = MAX_STONES
		Sfx.play("lever")
		changed.emit()

## Uses the closest lever (or anything in group "interactable") within 20 px.
func _interact() -> void:
	var best = null
	var best_dist := 20.0
	for thing in get_tree().get_nodes_in_group("interactable"):
		var d: float = thing.global_position.distance_to(global_position)
		if d <= best_dist:
			best = thing
			best_dist = d
	if best:
		best.interact()

## Sprite strip: frames 0-3 = idle, 4-7 = run. Faces right; flipped when facing left.
func _animate(delta: float, moving: bool) -> void:
	if facing.x != 0.0:
		sprite.flip_h = facing.x < 0
	anim_time += delta * (10.0 if moving else 6.0)
	sprite.frame = (4 if moving else 0) + int(anim_time) % 4
