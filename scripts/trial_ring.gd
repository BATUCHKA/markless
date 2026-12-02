extends Trial
## Trial 3 — The Ring. Boss fight against Cassian.
## Nara kicks fire flasks (J) toward him; his own fireballs set them off.

const MAP := [
	"####################",
	"#..................#",
	"#..J....c..c....J..#",
	"#..................#",
	"#........C.........#",
	"#..c............c..#",
	"#..................#",
	"#..J.....P......J..#",
	"#..................#",
	"#.......c..c.......#",
	"####################",
]

const CASSIAN_SCENE := preload("res://scenes/cassian.tscn")

var cassian

func _ready() -> void:
	Sfx.music("fight")
	build_arena(MAP)
	for cell in arena.cells.get("J", []):
		var jar := Jar.new()
		jar.arena = arena
		jar.position = arena.cell_center(cell)
		world.add_child(jar)
	spawn_player()
	hud.show_stones(false)   # stones are useless against fire
	player.can_throw = false
	cassian = CASSIAN_SCENE.instantiate()
	cassian.arena = arena
	cassian.position = arena.cell_center(arena.cells["C"][0])
	world.add_child(cassian)
	cassian.phase_changed.connect(_on_phase)
	cassian.got_hit.connect(_update_objective)
	cassian.defeated.connect(_on_defeated)
	_update_objective()
	_say("ring_start")

func _update_objective() -> void:
	var left: int = cassian.HITS_PER_PHASE * cassian.PHASES - cassian.hits_taken
	hud.set_objective("Кассиан: %d цохилт" % left)

func _on_phase(phase: int) -> void:
	_say("ring_phase%d" % phase)

func _on_defeated() -> void:
	hud.set_objective("Кассиан уналаа!")
	win("ring_win")
