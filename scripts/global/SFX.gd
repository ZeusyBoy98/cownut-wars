extends Node

const VOICES = 12
const MIN_GAP = 0.05

var players: Array[AudioStreamPlayer] = []
var last_played = {}
var next = 0

func _ready() -> void:
	for i in VOICES:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var player = AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		players.append(player)

func play(stream: AudioStream, volume_db = 0.0, pitch_range = 0.1):
	if stream != null:
		var now = Time.get_ticks_msec() / 1000.0
		if not now - last_played.get(stream, -1.0) < MIN_GAP:
			last_played[stream] = now
			var player = players[next]
			next = (next + 1) % VOICES
			player.stream = stream
			player.volume_db = volume_db
			player.pitch_scale = randf_range(1.0 - pitch_range, 1.0 + pitch_range)
			player.play()
