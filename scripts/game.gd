extends Node
## Autoload "Game": remembers which chapter the player is in and switches scenes.

# The order of the whole game. "story:<key>" means: play Story.SCENES[key].
const CHAPTERS: Array[String] = [
	"story:prologue",
	"res://scenes/trial_pit.tscn",
	"story:camp1",
	"res://scenes/trial_maze.tscn",
	"story:camp2",
	"res://scenes/trial_ring.tscn",
	"res://scenes/finale.tscn",
	"story:finale_truth",
	"story:epilogue",
	"res://scenes/credits.tscn",
]

var index := 0
var story_key := ""
var dry_run := false  # tests set this so no real scene change happens

func start_new() -> void:
	index = 0
	_load_current()

func next() -> void:
	index = mini(index + 1, CHAPTERS.size() - 1)
	_load_current()

func restart() -> void:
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
