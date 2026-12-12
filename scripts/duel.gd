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
	build_arena(Array(map), true)
	spawn_player()
	boss = boss_scene.instantiate()
	boss.arena = arena
	boss.position = arena.cell_center(arena.cells["B"][0])
	world.add_child(boss)
	boss.hp_changed.connect(func(_hp, _max): _update_objective())
	boss.defeated.connect(func(): win(bark + "_win", _pick_skill))
	_update_objective()
	Sfx.play("gong")   # the duel begins
	_say(bark + "_start")

func _update_objective() -> void:
	hud.set_objective("Шидтэний амь: %d/%d" % [boss.hp, boss.max_hp])

## A beaten mage who gave his power: Iset picks one of his three skills, then the next chapter.
var pick: SkillPick

func _pick_skill() -> void:
	if not boss.absorbs or Skills.ids(boss.element).is_empty():
		Game.next()
		return
	pick = SkillPick.new()
	add_child(pick)
	pick.picked.connect(func(id):
		Game.chosen[boss.element] = id
		Game.next())
	pick.open(boss.element)
	if skip_dialogue:   # tests: take the first card
		pick.choose(0)

## The camera looks between Iset and the mage, so both stay on screen when they can.
func _process(_delta: float) -> void:
	var cam := player.get_node_or_null("Camera") as Camera2D if player else null
	if cam == null or not is_instance_valid(boss) or finished:   # fight over: the death scene owns the camera
		return
	var half: Vector2 = (boss.global_position - player.global_position) / 2.0
	cam.position = half.clamp(Vector2(-120, -60), Vector2(120, 60))
