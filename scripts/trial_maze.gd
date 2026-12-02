extends Trial
## Trial 2 — The Dark Maze. Reach the stairs (E) without being caught.
## Orc hunters patrol with cones of sight; stones distract them, open pits (O) swallow them.
## Halfway, Cassian slams the shortcut gate (X) when Nara steps on a T cell.
## (Paths checked by hand: 25 steps with the gate open, 35 with it closed.)

const MAP := [
	"####################",
	"#...T......X......E#",
	"#.#########T#####..#",
	"#.#O.h.....T#..O#..#",
	"#.#.######.##.#.#.##",
	"#...#O....R....#.h.#",
	"###.#..h.#.##.#.##.#",
	"#..R....##..O.#....#",
	"#.###O###.###.####.#",
	"#P..........#.....h#",
	"####################",
]

const HUNTER_SCENE := preload("res://scenes/hunter.tscn")
const GATE_SCRIPT := preload("res://scripts/gate.gd")

var hunters: Array = []
var sabotaged := false

func _ready() -> void:
	Sfx.music("crypt")
	build_arena(MAP)
	for cell in arena.cells.get("X", []):
		var gate = GATE_SCRIPT.new()
		gate.position = arena.cell_center(cell)
		world.add_child(gate)
	spawn_player()
	for cell in arena.cells.get("h", []):
		var h = HUNTER_SCENE.instantiate()
		h.arena = arena
		h.position = arena.cell_center(cell)
		world.add_child(h)
		h.setup_patrol()
		hunters.append(h)
	_mark_exit()
	hud.set_objective("Шатаар гар!")
	_say("maze_start")

func _physics_process(_delta: float) -> void:
	if finished or player == null or player.hp <= 0:
		return
	var c: String = arena.char_at(player.global_position)
	if c == "T" and not sabotaged:
		sabotaged = true
		for gate in get_tree().get_nodes_in_group("gates"):
			gate.set_closed(true)
		Sfx.play("gate")
		hud.set_objective("Хаалга хаагдав! Тойрч гар!")
		_say("maze_sabotage")
	elif c == "E":
		hud.set_objective("Сорилт дууслаа!")
		win("maze_win")

## A pulsing label over the stairs so the goal is easy to find in the dark.
func _mark_exit() -> void:
	var label := Label.new()
	label.text = "ГАРЦ"
	label.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	label.position = arena.cell_center(arena.cells["E"][0]) + Vector2(-16, -20)
	label.z_index = 5
	world.add_child(label)
	var t := label.create_tween().set_loops()
	t.tween_property(label, "modulate:a", 0.3, 0.6)
	t.tween_property(label, "modulate:a", 1.0, 0.6)
