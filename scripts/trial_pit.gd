extends Node2D
## Trial 1 — The Pit. Survive 3 waves of sand hounds by trapping them:
## lure them onto spikes (S) with stones, or into the pen (p) and pull the lever.

const MAP := [
	"####################",
	"#H.......##.......H#",
	"#...S...#pppp#..S..#",
	"#.......#pppp#.....#",
	"#R......#GGGG#....R#",
	"#...S..........S...#",
	"#........L.........#",
	"#...........S......#",
	"#..S......P.....S..#",
	"#H................H#",
	"####################",
]
const WAVES := [2, 3, 4]   # hounds per wave

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const HOUND_SCENE := preload("res://scenes/hound.tscn")
const GATE_SCRIPT := preload("res://scripts/gate.gd")
const LEVER_SCRIPT := preload("res://scripts/lever.gd")

var skip_dialogue := false   # tests skip the talking
var arena: Arena
var player
var lever
var wave := 0
var hounds: Array = []
var finished := false

@onready var world: Node2D = $World
@onready var hud = $HUD
@onready var dialogue = $DialogueBox

func _ready() -> void:
	arena = Arena.new()
	world.add_child(arena)
	arena.build(PackedStringArray(MAP))

	for cell in arena.cells.get("G", []):
		var gate = GATE_SCRIPT.new()
		gate.position = arena.cell_center(cell)
		world.add_child(gate)
	lever = LEVER_SCRIPT.new()
	lever.position = arena.cell_center(arena.cells["L"][0])
	world.add_child(lever)
	lever.toggled.connect(_on_lever_toggled)

	player = PLAYER_SCENE.instantiate()
	player.arena = arena
	player.position = arena.player_start
	world.add_child(player)
	player.died.connect(_on_player_died)
	hud.bind(player)

	_spawn_wave()
	_say("pit_start")

func active_hounds() -> Array:
	return hounds.filter(func(h): return not h.trapped)

func gates_closed() -> bool:
	return lever.pulled

func _spawn_wave() -> void:
	var spawns: Array = arena.cells["H"]
	for i in WAVES[wave]:
		var h = HOUND_SCENE.instantiate()
		h.arena = arena
		h.position = arena.cell_center(spawns[i % spawns.size()])
		world.add_child(h)
		h.got_trapped.connect(_on_hound_trapped)
		hounds.append(h)
	hud.set_objective("Trap the hounds! Wave %d/%d" % [wave + 1, WAVES.size()])

func _on_lever_toggled(closed: bool) -> void:
	if not closed:
		return
	for h in active_hounds():
		if arena.char_at(h.global_position) == "p":
			h.cage()

## Called every time a hound gets trapped. When none are left, next wave or win.
func _on_hound_trapped() -> void:
	if finished or not active_hounds().is_empty():
		return
	if wave + 1 < WAVES.size():
		wave += 1
		for h in hounds:
			h.queue_free()
		hounds.clear()
		lever.reset()
		_spawn_wave.call_deferred()
		_say("pit_wave")
	else:
		finished = true
		hud.set_objective("Trial complete!")
		_say("pit_win", Game.next)

func _on_player_died() -> void:
	if finished:
		return  # winning counts even if hurt in the same moment
	Game.restart()

## Plays a bark from Story.BARKS. The arena freezes while people talk.
func _say(key: String, then: Callable = Callable()) -> void:
	if skip_dialogue:
		if then.is_valid():
			then.call()
		return
	world.process_mode = Node.PROCESS_MODE_DISABLED
	dialogue.play(Story.BARKS[key])
	await dialogue.finished
	world.process_mode = Node.PROCESS_MODE_INHERIT
	if then.is_valid():
		then.call()
