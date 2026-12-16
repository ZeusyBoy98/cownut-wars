extends Node2D

@export var speed = 2000
var target: Node2D
var damage = 0
var splash = 0.0
var slowAmount = 1.0
var slowTime = 0.0
var aim: Vector2

func _physics_process(delta: float) -> void:
	if is_instance_valid(target):
		aim = target.global_position
	elif splash == 0.0:
		queue_free()
		return
	var dir = global_position.direction_to(aim)
	rotation = dir.angle()
	global_position += dir * speed * delta
	if global_position.distance_to(aim) < 20:
		hit()
		queue_free()

func hit():
	if is_instance_valid(target) and "incoming" in target:
		target.incoming -= damage
	var victims = []
	if splash > 0.0:
		for rhino in get_tree().get_nodes_in_group("rhinos"):
			if rhino.global_position.distance_to(global_position) <= splash:
				victims.append(rhino)
	elif is_instance_valid(target):
		victims.append(target)
	for victim in victims:
		victim.take_damage(damage)
		if slowTime > 0.0:
			victim.slow(slowAmount, slowTime)
