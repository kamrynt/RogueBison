extends Node
## Plays short sound effects: Sfx.play("shoot")

const SOUNDS := {
	"shoot": preload("res://Audio/sfx/shoot.wav"),
	"hit": preload("res://Audio/sfx/hit.wav"),
	"enemy_die": preload("res://Audio/sfx/enemy_die.wav"),
	"boss_die": preload("res://Audio/sfx/boss_die.wav"),
	"hurt": preload("res://Audio/sfx/hurt.wav"),
	"clear": preload("res://Audio/sfx/clear.wav"),
	"summon": preload("res://Audio/sfx/summon.wav"),
	"victory": preload("res://Audio/sfx/victory.wav"),
	"game_over": preload("res://Audio/sfx/game_over.wav"),
	"coin": preload("res://Audio/sfx/coin.wav"),
	"buy": preload("res://Audio/sfx/buy.wav"),
	"levelup": preload("res://Audio/sfx/levelup.wav"),
}
const VOICES := 10
var players: Array[AudioStreamPlayer] = []
var next := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		p.bus = &"SFX BUS"
		add_child(p)
		players.append(p)
	_apply_saved_volumes()

func _apply_saved_volumes() -> void:
	var opts := OptionsResource.load_or_create()
	for pair in [["SFX BUS", opts.sfx_audio_level], ["MUSIC BUS", opts.music_audio_level]]:
		var id := AudioServer.get_bus_index(pair[0])
		if id >= 0:
			AudioServer.set_bus_volume_db(id, linear_to_db(max(pair[1], 0.0001)))
			AudioServer.set_bus_mute(id, pair[1] < 0.01)

func play(name: String) -> void:
	if not SOUNDS.has(name):
		return
	var p := players[next]
	next = (next + 1) % VOICES
	p.stream = SOUNDS[name]
	p.pitch_scale = randf_range(0.95, 1.05)
	p.play()
