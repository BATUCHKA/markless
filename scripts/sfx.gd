extends Node
## Autoload "Sfx": short sounds by name, plus one music track at a time.

const SOUNDS := {
	"throw": "res://assets/sfx/Whoosh.wav",
	"dash": "res://assets/sfx/Whoosh2.wav",
	"land": "res://assets/sfx/Impact.wav",
	"hurt": "res://assets/sfx/Hit1.wav",
	"trap": "res://assets/sfx/Bounce.wav",
	"growl": "res://assets/sfx/Dog.wav",
	"lever": "res://assets/sfx/Accept.wav",
	"alert": "res://assets/sfx/Alert2.wav",
	"gate": "res://assets/sfx/Impact.wav",
	"fireball": "res://assets/sfx/Fireball.wav",
	"boom": "res://assets/sfx/Explosion.wav",
	"fire": "res://assets/sfx/Fire.wav",
	"power": "res://assets/sfx/PowerUp1.wav",
	"win": "res://assets/sfx/Bonus.wav",
	"text": "res://assets/sfx/Accept.wav",
}

var music_player := AudioStreamPlayer.new()
var current_music := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music_player)
	music_player.volume_db = -10.0

func play(sound: String) -> void:
	if DisplayServer.get_name() == "headless" or not SOUNDS.has(sound):
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(SOUNDS[sound])
	p.volume_db = -6.0
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

## Starts a track from assets/music/ (keeps playing if it's already on).
func music(track: String) -> void:
	if track == current_music or DisplayServer.get_name() == "headless":
		return
	current_music = track
	var stream: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % track)
	stream.loop = true
	music_player.stream = stream
	music_player.play()
