extends Node

signal change_sprinkles(amount: int)
signal change_lives(amount: int)
signal dead

var sprinkles = 150:
	set(amount):
		sprinkles = amount
		change_sprinkles.emit(amount)

var lives = 20:
	set(amount):
		lives = maxi(amount, 0)
		change_lives.emit(lives)
		if lives == 0:
			dead.emit()

func reset() -> void:
	sprinkles = 150
	lives = 20
	Engine.time_scale = 1.0
