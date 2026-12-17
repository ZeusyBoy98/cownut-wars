extends Panel

@export var music: AudioStream
@export var buttonSound: AudioStream

func _ready() -> void:
	Music.play_track(music)

func _on_fields_pressed() -> void:
	Sfx.play(buttonSound)
	get_tree().change_scene_to_file("res://scenes/fields.tscn")

func _on_canyon_pressed() -> void:
	Sfx.play(buttonSound)
	get_tree().change_scene_to_file("res://scenes/canyon.tscn")

func _on_tutorial_pressed() -> void:
	Sfx.play(buttonSound)
	$Tutorial.show()

func _on_settings_pressed() -> void:
	Sfx.play(buttonSound)
	$Settings.show()

func _on_quit_pressed() -> void:
	Sfx.play(buttonSound)
	get_tree().quit()

func _on_close_pressed() -> void:
	Sfx.play(buttonSound)
	$Settings.hide()
	$Tutorial.hide()
