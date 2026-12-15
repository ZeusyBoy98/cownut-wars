extends Node2D

@export var levels: Array[TowerLevel]
var type: TowerType
var level = 0
var Level: TowerLevel
var spent = 0
var cell: Vector2i
var targets: Array[Area2D] = []

var cooldown = 0.0

var maxHealth = 100.0
var health = 100.0

var damage: float
var shotRange: float
var fireRate: float

var dead = false

@onready var collision = $Area2D/CollisionShape2D
@onready var area = $Area2D
@onready var healthBar = $HealthBar

var showRange = false:
	set(value):
		showRange = value
		queue_redraw()
var hovered = false:
	set(value):
		hovered = value
		queue_redraw()
var selected = false:
	set(value):
		selected = value
		queue_redraw()

func _draw() -> void:
	if showRange or hovered or selected:
		var radius = 64 * shotRange
		draw_circle(Vector2.ZERO, radius, Color(1, 1, 1, 0.15))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 64, Color(1, 1, 1, 0.6), 2.0)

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
	
	apply()
	
	health = Level.health
	maxHealth = Level.health
	
	Game.change_synergies.connect(apply)

func _physics_process(delta: float) -> void:
	cooldown = max(cooldown - delta, 0.0)
	if cooldown == 0.0 and get_target() != null:
		shoot()
		cooldown = 1.0 / fireRate

func _process(_delta: float) -> void:
	healthBar.value = health / maxHealth

func get_target():
	var good = null
	for target in targets:
		if is_instance_valid(target):
			var rhino = target.get_parent()
			if good == null or rhino.progress > good.progress:
				good = rhino
	return good

func apply():
	Level = levels[level]
	damage = Level.damage * Game.multiplier(Synergy.Stat.Damage, type)
	shotRange = Level.shotRange * Game.multiplier(Synergy.Stat.ShotRange, type)
	fireRate = Level.fireRate * Game.multiplier(Synergy.Stat.FireRate, type)
	var newMax = Level.health * Game.multiplier(Synergy.Stat.Health, type)
	var ratio = health / maxHealth if maxHealth > 0 else 1.0
	maxHealth = newMax
	health = newMax * ratio
	if Level.texture:
		$Sprite2D.texture = Level.texture
	if collision.shape == null:
		collision.shape = CircleShape2D.new()
	collision.shape.radius = 64 * shotRange
	queue_redraw()

func shoot():
	var target = get_target()
	if target != null:
		var bullet = Level.bullet.instantiate()
		get_tree().current_scene.add_child(bullet)
		bullet.get_node("Sprite2D").texture = Level.bulletTexture
		if Level.textureRotated:
			bullet.get_node("Sprite2D").rotation_degrees = 45
		bullet.global_position = $Marker2D.global_position
		bullet.target = target
		bullet.speed = Level.bulletSpeed
		bullet.damage = damage

func can_upgrade() -> bool:
	return level + 1 < levels.size()

func upgrade_cost() -> int:
	return levels[level + 1].cost if can_upgrade() else 0

func sell_value() -> int:
	return int(spent * 0.7)

func upgrade():
	if can_upgrade():
		var cost = upgrade_cost()
		if Game.sprinkles >= cost:
			Game.sprinkles -= cost
			spent += cost
			level += 1
			apply()
			maxHealth = Level.health
			health = maxHealth

func _on_mouse_entered() -> void:
	hovered = true

func _on_mouse_exited() -> void:
	hovered = false

func take_damage(amount: float):
	$HealthBar.show()
	if not dead:
		health -= amount
		if health <= 0:
			get_tree().current_scene.used.erase(cell)
			Game.towerCount = get_tree().current_scene.used.size()
			dead = true
			queue_free()
