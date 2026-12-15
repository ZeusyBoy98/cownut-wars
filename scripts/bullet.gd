extends Node2D

@export var speed = 2000
var target: Node2D
var damage = 0

func _physics_process(delta: float) -> void:
	if is_instance_valid(target):
		var dir = global_position.direction_to(target.global_position)
		rotation = dir.angle()
		global_position += dir * speed * delta
		if global_position.distance_to(target.global_position) < 20:
			target.take_damage(damage)
			queue_free()
	else:
		queue_free()
		return
