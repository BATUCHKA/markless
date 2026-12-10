extends Node2D
## Finale — Unmasked. Iset's helmet breaks, Cassian sends a firestorm at her,
## and she holds E to pull the fire into herself and throw it at the sky.
## There is no way to fail: the storm stops just before her and waits.

const MAP := [
	"####################",
	"#..................#",
	"#.......c..c.......#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"####################",
]
const FILL_TIME := 2.5        # seconds of holding E to fill the bar
const DRAIN_SPEED := 0.25     # how fast it empties when you let go (per second)
const FLAMES := 24
const FIRE_TEX := preload("res://assets/dungeon/fireball.png")

var skip_dialogue := false
var power := 0.0
var holding_phase := false
var released := false
var nara_sprite := Sprite2D.new()
var cassian_sprite := Sprite2D.new()
var flames: Array = []
var storm_radius := 120.0
var anim := 0.0
var arena: Arena

@onready var world: Node2D = $World

func _ready() -> void:
	Sfx.music("ascension")
	arena = Arena.new()
	arena.y_sort_enabled = true
	world.add_child(arena)
	arena.build(PackedStringArray(MAP))
	nara_sprite.texture = load("res://assets/dungeon/nara_free.png")
	nara_sprite.hframes = 8
	Fx.fit(nara_sprite)
	nara_sprite.position = Vector2(160, 92)
	world.add_child(nara_sprite)
	cassian_sprite.texture = load("res://assets/dungeon/cassian.png")
	cassian_sprite.hframes = 8
	Fx.fit(cassian_sprite)
	cassian_sprite.position = Vector2(160, 40)
	cassian_sprite.flip_h = true
	world.add_child(cassian_sprite)
	if skip_dialogue:
		_start_storm()
	else:
		_flash(0.8)
		$DialogueBox.play(Story.SCENES["finale_reveal"])
		await $DialogueBox.finished
		_start_storm()

## A ring of fire closes in around Iset.
func _start_storm() -> void:
	holding_phase = true
	Sfx.play("fire")
	for i in FLAMES:
		var f := Sprite2D.new()
		f.texture = FIRE_TEX
		f.hframes = 3
		f.z_index = 5
		f.scale = Vector2(2, 2)
		world.add_child(f)
		flames.append(f)
	$UI/Prompt.visible = true
	$UI/BarBack.visible = true

## Holding (or not holding) E for `delta` seconds. Separate from input so tests can call it.
func charge(delta: float, held: bool) -> void:
	if not holding_phase or released:
		return
	if held:
		power = minf(power + delta / FILL_TIME, 1.0)
	else:
		power = maxf(power - delta * DRAIN_SPEED, 0.0)
	$UI/BarBack/Bar.size.x = 118.0 * power
	if power >= 1.0:
		_release()

func _process(delta: float) -> void:
	anim += delta
	nara_sprite.frame = int(anim * 6.0) % 4
	cassian_sprite.frame = 4 + int(anim * 10.0) % 4
	if holding_phase and not released:
		charge(delta, Input.is_action_pressed("interact"))
		# the storm closes in, but stops before it reaches her
		storm_radius = maxf(storm_radius - delta * 25.0, 26.0 - power * 10.0)
		for i in flames.size():
			var ang := TAU * i / flames.size() + anim * (1.0 + power * 4.0)
			flames[i].position = nara_sprite.position + Vector2.from_angle(ang) * storm_radius
			flames[i].frame = int(anim * 12.0 + i) % 3
		nara_sprite.modulate = Color(1, 1, 1).lerp(Color(1, 0.7, 0.3), power)

## The fire goes into Iset, then straight up into the sky.
func _release() -> void:
	released = true
	holding_phase = false
	$UI/Prompt.visible = false
	$UI/BarBack.visible = false
	Sfx.play("power")
	var t := create_tween()
	for f in flames:
		t.parallel().tween_property(f, "position", nara_sprite.position, 0.4)
	t.tween_callback(func():
		Sfx.play("boom")
		_flash(1.0)
		for f in flames:
			var up: Tween = f.create_tween()
			up.tween_property(f, "position", Vector2(f.position.x + randf_range(-60, 60), -40), 0.8)
		nara_sprite.modulate = Color.WHITE)
	t.tween_interval(1.4)
	t.tween_callback(Game.next)

func _flash(strength: float) -> void:
	$UI/Flash.color.a = strength
	create_tween().tween_property($UI/Flash, "color:a", 0.0, 0.6)
