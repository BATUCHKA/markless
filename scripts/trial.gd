class_name Trial
extends Node2D
## What every trial has: an arena from an ASCII map, Iset, the HUD, dialogue,
## and "die -> restart this trial". Each trial script extends this one.

const PLAYER_SCENE := preload("res://scenes/player.tscn")

var skip_dialogue := false   # tests skip the talking
var arena: Arena
var player
var finished := false

@onready var world: Node2D = $World
@onready var hud = $HUD
@onready var dialogue = $DialogueBox

func build_arena(map: Array, colosseum := false) -> void:
	arena = Arena.new()
	arena.colosseum = colosseum
	world.y_sort_enabled = true   # lower on screen = drawn in front (columns, people)
	arena.y_sort_enabled = true
	world.add_child(arena)
	arena.build(PackedStringArray(map))

func spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	player.arena = arena
	player.position = arena.player_start
	world.add_child(player)
	_add_camera()
	player.died.connect(_on_player_died)
	hud.bind(player)

## A camera that follows Iset, kept inside the arena (big colosseum maps scroll).
func _add_camera() -> void:
	var cam := Camera2D.new()
	cam.name = "Camera"
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = maxi(arena.rows[0].length() * Arena.TILE, 320)
	cam.limit_bottom = maxi(arena.rows.size() * Arena.TILE + 18, 180)   # + the HUD bar
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	player.add_child(cam)
	cam.make_current()
	cam.reset_smoothing.call_deferred()   # start on her, don't glide in from the corner

## Ends the trial: plays the winning lines, then `then` (default: the next chapter).
func win(bark: String, then: Callable = Callable()) -> void:
	if finished:
		return
	finished = true
	Sfx.play("win")
	_say(bark, then if then.is_valid() else Game.next)

func _on_player_died() -> void:
	if finished:
		return  # winning counts even if hurt in the same moment
	if not skip_dialogue:
		finished = true   # nothing (a last shot hitting him) may win the duel during the fall
		world.process_mode = Node.PROCESS_MODE_DISABLED
		hud.visible = false
		var death := DeathScene.new()
		add_child(death)
		death.play(player)
		await death.finished
	_say("died", Game.restart)

## Plays a bark from Story.BARKS. The arena freezes while people talk.
func _say(key: String, then: Callable = Callable()) -> void:
	if skip_dialogue:
		if then.is_valid():
			then.call()
		return
	world.process_mode = Node.PROCESS_MODE_DISABLED
	hud.visible = false
	dialogue.play(Story.BARKS[key])
	await dialogue.finished
	hud.visible = true
	world.process_mode = Node.PROCESS_MODE_INHERIT
	if then.is_valid():
		then.call()
