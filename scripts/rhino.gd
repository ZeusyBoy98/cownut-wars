extends PathFollow2D

signal died(sprinkles: int)
signal end(damage: int)

@export var Level: RhinoLevel

@onready var healthBar = $Area2D/Overlay/HealthBar
@onready var overlay = $Area2D/Overlay
@onready var area = $Area2D/Area2D
@onready var collision = $Area2D/Area2D/CollisionShape2D

var speed = 200

var maxHealth = 100.0
var health = 100.0
var shotRange = 1.5

var dead = false

var cooldown = 0.0

var targets: Array[Area2D] = []

func _ready() -> void:
	area.area_entered.connect(
		func(target):
			if not targets.has(target):
				targets.append(target)
	)
	area.area_exited.connect(
		func(target): 
			targets.erase(target)
	)
	
	health = Level.health
	maxHealth = Level.health
	speed = Level.speed
	shotRange = Level.shotRange
	
	if Level.texture:
		$Area2D/Sprite2D.texture = Level.texture
	if collision.shape == null:
		collision.shape = CircleShape2D.new()
	collision.shape.radius = 64 * shotRange

func _physics_process(delta: float) -> void:
	if Level.shoots:
		cooldown = max(cooldown - delta, 0.0)
		if cooldown == 0.0 and get_target() != null:
			shoot()
			cooldown = 1.0 / Level.fireRate

func _process(delta: float) -> void:
	progress += delta * speed
	if progress_ratio >= 1 and not dead:
		dead = true
		end.emit(Level.damage)
		queue_free()
	
	overlay.global_rotation = 0
	overlay.global_position = global_position + Vector2(0, 32)
	healthBar.value = health / maxHealth

func get_target():
	var good = null
	for target in targets:
		if is_instance_valid(target):
			var tower = target.get_parent()
			if good == null:
				good = tower
	return good

func shoot():
	var target = get_target()
	if target != null:
		var bullet = Level.bullet.instantiate()
		get_tree().current_scene.add_child(bullet)
		bullet.get_node("Sprite2D").texture = Level.bulletTexture
		bullet.global_position = $Area2D/Marker2D.global_position
		bullet.target = target
		bullet.damage = Level.towerDamage

func take_damage(amount: float) -> void:
	if not dead:
		health -= amount
		if health <= 0:
			dead = true
			died.emit(Level.sprinkles)
			queue_free()
