extends Node2D

@export var Level: TowerLevel

@onready var collision = $Area2D/CollisionShape2D

func _ready() -> void:
	var circle = CircleShape2D.new()
	circle.size = Vector2.ONE * (64 * Level.shotRange)
	collision.shape = circle
	
