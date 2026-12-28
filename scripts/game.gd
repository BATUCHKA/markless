extends Node
## Autoload "Game": remembers which chapter the player is in and switches scenes.

# The order of the whole game. "story:<key>" means: play Story.SCENES[key].
const CHAPTERS: Array[String] = [
	"story:prologue",
	"res://scenes/trial_sand.tscn",
	"story:camp1",
	"res://scenes/trial_wind.tscn",
	"story:camp2",
	"res://scenes/trial_lightning.tscn",
	"story:camp3",
	"res://scenes/trial_ring.tscn",
	"story:finale_truth",
	"story:epilogue",
	"res://scenes/credits.tscn",
]

var index := 0
var story_key := ""
var dry_run := false  # tests set this so no real scene change happens
var chosen := {}       # element -> the skill Iset picked after that mage (see Skills)
var duel_damage := 0  # HP the current mage has lost; cleared on restart and on a new chapter
var duel_points := 0  # points closed in the current duel; cleared on restart and on a new chapter

## Powers Iset has absorbed so far. Derived from the chapter, so skipping chapters (pause menu N)
## still gives her the powers of the duels she skipped.
func powers() -> Array[String]:
	var out: Array[String] = []
	if index > CHAPTERS.find("res://scenes/trial_sand.tscn"):
		out.append("sand")
	if index > CHAPTERS.find("res://scenes/trial_wind.tscn"):
		out.append("wind")
	if index > CHAPTERS.find("res://scenes/trial_lightning.tscn"):
		out.append("lightning")
	return out

## The skill Iset uses for an element: her pick, or the first one if she never picked.
func skill(element: String) -> String:
	return chosen.get(element, Skills.ids(element)[0] if not Skills.ids(element).is_empty() else "")

var quit_requested := false   # tests (dry_run): quit_game() was called

## Closes the game completely (title menu «Гарах», pause X).
func quit_game() -> void:
	quit_requested = true
	if not dry_run and not OS.has_feature("web"):   # a browser tab cannot close itself
		get_tree().quit()

func start_new() -> void:
	index = 0
	chosen = {}
	duel_damage = 0
	duel_points = 0
	_load_current()

func next() -> void:
	index = mini(index + 1, CHAPTERS.size() - 1)
	duel_points = 0
	duel_damage = 0
	_load_current()

## Died or pause R: the duel starts over, the mage back to full HP with all points open.
func restart() -> void:
	duel_points = 0
	duel_damage = 0
	_load_current()

func current_scene_path() -> String:
	return scene_for(CHAPTERS[index])

## Turns a chapter entry into a real scene path.
func scene_for(entry: String) -> String:
	if entry.begins_with("story:"):
		story_key = entry.trim_prefix("story:")
		return "res://scenes/story.tscn"
	return entry

func _load_current() -> void:
	var path := current_scene_path()
	if not dry_run:
		get_tree().change_scene_to_file.call_deferred(path)
