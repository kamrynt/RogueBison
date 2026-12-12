extends Node
## Looping background music (original chiptune generated for the game).

var player := AudioStreamPlayer.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var stream: AudioStreamWAV = load("res://Audio/music_loop.wav")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = stream.data.size() / 2  # 16-bit mono
	player.stream = stream
	player.volume_db = -10.0
	player.bus = &"MUSIC BUS"
	add_child(player)

func play_game() -> void:
	player.volume_db = -10.0
	if not player.playing:
		player.play()

func play_menu() -> void:
	player.volume_db = -16.0
	if not player.playing:
		player.play()
