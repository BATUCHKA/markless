extends Trial
## One script for all three duels; each scene sets the map, the boss and the bark prefix.
## Map letters: P = Iset's start, B = the boss's start (see arena.gd for the rest).

@export var map: PackedStringArray
@export var boss_scene: PackedScene
@export var bark := "sand"        # barks: <bark>_start, <bark>_win
@export var music := "fight"

var boss: Boss

func _ready() -> void:
	Sfx.music(music)
	build_arena(Array(map))
	spawn_player()
	boss = boss_scene.instantiate()
	boss.arena = arena
	boss.position = arena.cell_center(arena.cells["B"][0])
	world.add_child(boss)
	boss.point_closed.connect(func(_n): _update_objective())
	boss.defeated.connect(func(): win(bark + "_win"))
	_update_objective()
	_say(bark + "_start")

func _update_objective() -> void:
	hud.set_objective("Цэг: %d/%d" % [boss.points_closed, Boss.POINTS])
