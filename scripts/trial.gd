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

func build_arena(map: Array) -> void:
	arena = Arena.new()
	world.y_sort_enabled = true   # lower on screen = drawn in front (columns, people)
	arena.y_sort_enabled = true
	world.add_child(arena)
	arena.build(PackedStringArray(map))

func spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	player.arena = arena
	player.position = arena.player_start
	world.add_child(player)
	player.died.connect(_on_player_died)
	hud.bind(player)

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
