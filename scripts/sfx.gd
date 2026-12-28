extends Node
## Autoload "Sfx": short sounds by name, plus one music track at a time.

## Egyptian-style audio pack (see assets/AUDIO_CREDITS.txt): CC0, except the crowd cheer (CC-BY 4.0).
const D := "res://assets/sfx/"
const SOUNDS := {
	"dash": D + "eg_swish.wav",      # dash, quick moves
	"land": D + "eg_impact.wav",
	"hurt": D + "eg_hurt_clank.wav", # Iset is hit: a clank on her bronze helmet (no voice)
	"punch": D + "eg_punch.wav",     # a mage is hit (strike, skill)
	"tap": D + "eg_click.wav",       # each J press in the strike test
	"sand": D + "eg_sand.wav",
	"impact": D + "eg_impact.wav",   # stone / sand spikes
	"wind": D + "eg_wind.wav",
	"zap": D + "eg_zap.wav",
	"thunder": D + "eg_thunder.wav",
	"fire": D + "eg_fire.wav",
	"fireball": D + "eg_fire.wav",
	"boom": D + "eg_impact.wav",
	"power": D + "eg_power.wav",
	"shake": D + "eg_shake.wav",     # sistrum-like shake: absorbing a power
	"gong": D + "eg_gong.wav",       # a duel begins
	"win": D + "eg_cheer.wav",       # the crowd cheers
	"death": D + "eg_death.wav",
	"text": D + "eg_click.wav",
	"lever": D + "eg_accept.wav",
	"gate": D + "eg_gong.wav",
}

var music_player := AudioStreamPlayer.new()
var current_music := ""
var music_held := false   # paused for a moment (the Хоосон Сав gather)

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

## A track from assets/music/: <name>.ogg, else <name>.mp3 (null if neither exists).
func track_stream(track: String) -> AudioStream:
	for ext in ["ogg", "mp3"]:
		var path := "res://assets/music/%s.%s" % [track, ext]
		if ResourceLoader.exists(path):
			return load(path)
	return null

## Starts a track (keeps playing if it's already on). Tracks loop.
func music(track: String) -> void:
	if track == current_music or DisplayServer.get_name() == "headless":
		return
	var stream := track_stream(track)
	if stream == null:
		return
	current_music = track
	stream.set("loop", true)   # AudioStreamOggVorbis and AudioStreamMP3 both have `loop`
	music_player.stream = stream
	music_player.play()

## Pauses (on) or resumes (off) the current track where it is.
func hold_music(on: bool) -> void:
	music_held = on
	music_player.stream_paused = on
