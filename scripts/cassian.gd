extends CharacterBody2D
## Cassian of House Ardent (Trial 3 boss). Keeps his distance and throws fireballs.
## He can only be hurt by his own fire: a flask exploding next to him.
## 3 phases x 2 hits. Each phase he is faster and throws more fire.

signal phase_changed(phase: int)
signal defeated
signal got_hit

const HITS_PER_PHASE := 2
const PHASES := 3
const SPEED := [35.0, 45.0, 55.0]          # per phase
const FIRE_COOLDOWN := [1.8, 1.35, 1.1]
const KEEP_DISTANCE := 70.0
const HIT_INVULNERABLE := 1.0
const FIREBALL := preload("res://scripts/fireball.gd")

var arena: Arena
var phase := 1
var hits_taken := 0
var invulnerable_time := 0.0
var fire_left := 1.5
var strafe := 1.0
var anim_time := 0.0
var beaten := false

@onready var sprite: Sprite2D = $Sprite

func _ready() -> void:
	add_to_group("cassian")

func hit() -> void:
	if beaten or invulnerable_time > 0.0:
		return
	hits_taken += 1
	invulnerable_time = HIT_INVULNERABLE
	got_hit.emit()
	Sfx.play("hurt")
	if hits_taken >= HITS_PER_PHASE * PHASES:
		beaten = true
		defeated.emit()
	elif hits_taken % HITS_PER_PHASE == 0:
		phase += 1
		phase_changed.emit(phase)

func _physics_process(delta: float) -> void:
	invulnerable_time = maxf(invulnerable_time - delta, 0.0)
	sprite.modulate = Color(1, 0.4, 0.4) if invulnerable_time > 0.0 else Color.WHITE
	if beaten:
		velocity = Vector2.ZERO
		return
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var to: Vector2 = player.global_position - global_position
	var speed: float = SPEED[phase - 1]
	# too far: walk closer. too close: back off. otherwise circle around her.
	if to.length() > KEEP_DISTANCE + 15.0:
		velocity = to.normalized() * speed
	elif to.length() < KEEP_DISTANCE - 20.0:
		velocity = -to.normalized() * speed
	else:
		velocity = to.normalized().orthogonal() * speed * strafe
	var before := global_position
	move_and_slide()
	if global_position.distance_to(before) < speed * delta * 0.3:
		strafe = -strafe   # bumped into something: circle the other way
	fire_left -= delta
	if fire_left <= 0.0:
		fire_left = FIRE_COOLDOWN[phase - 1]
		_throw_fire(to.normalized())
	anim_time += delta * 8.0
	if velocity.x != 0.0:
		sprite.flip_h = to.x < 0.0
	sprite.frame = 4 + int(anim_time) % 4

## Phase 3 throws three at once, in a fan.
func _throw_fire(dir: Vector2) -> void:
	Sfx.play("fireball")
	var angles := [0.0] if phase < 3 else [-0.3, 0.0, 0.3]
	for a in angles:
		var fb = FIREBALL.new()
		fb.arena = arena
		get_parent().add_child(fb)
		fb.launch(global_position + dir * 8.0, dir.rotated(a))
