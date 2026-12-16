extends Panel

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/fields.tscn")

func _on_tutorial_pressed() -> void:
	$Tutorial.show()

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_close_pressed() -> void:
	$Tutorial.hide()
