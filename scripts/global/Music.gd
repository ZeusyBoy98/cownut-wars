extends AudioStreamPlayer

func _ready() -> void:
	bus = "Music"
	process_mode = Node.PROCESS_MODE_ALWAYS

func play_track(track: AudioStream):
	if stream == track and playing:
		return
	stream = track
	play()
