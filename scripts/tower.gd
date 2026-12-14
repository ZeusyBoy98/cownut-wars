extends Node2D

@export var levels: Array[TowerLevel]
var level = 0
var Level: TowerLevel
var targets: Array[Area2D] = []

@onready var collision = $Area2D/CollisionShape2D
@onready var area = $Area2D
@onready var timer = $Timer

func _ready() -> void:
	area.area_entered.connect(func(target): targets.append(target))
	area.area_exited.connect(func(target): targets.erase(target))
	timer.timeout.connect(shoot)
	Level = levels[level]
	if Level.texture:
		$Sprite2D.texture = Level.texture
	var circle = CircleShape2D.new()
	circle.radius = 64 * Level.shotRange
	collision.shape = circle
	timer.wait_time = 1.0 / Level.fireRate
	timer.start()

func get_target():
	var good = null
	for target in targets:
		if is_instance_valid(target):
			var rhino = target.get_parent()
			if good == null or rhino.progress > good.progress:
				good = rhino
	return good

func shoot():
	var target = get_target()
	if target != null:
		var bullet = Level.bullet.instantiate()
		get_tree().current_scene.add_child(bullet)
		bullet.get_node("Sprite2D").texture = Level.bulletTexture
		bullet.global_position = $Marker2D.global_position
		bullet.target = target
		bullet.damage = Level.damage
