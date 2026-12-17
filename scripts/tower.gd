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
var targeting = TowerType.Targeting.First

var dead = false

@onready var collision = $Area2D/CollisionShape2D
@onready var area = $Area2D
@onready var healthBar = $HealthBar

@export var damageSound: AudioStream
@export var shootSound: AudioStream
@export var pierceSound: AudioStream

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
	
	health = maxHealth
	
	if type: 
		targeting = type.targeting
	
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
			if rhino.incoming >= rhino.health:
				continue
			if good == null or score(rhino) > score(good):
				good = rhino
	return good

func score(rhino) -> float:
	if Level.slowTime > 0.0 and rhino.slowTime > 0.0:
		return -INF
	match targeting:
		TowerType.Targeting.First: 
			return rhino.progress
		TowerType.Targeting.Last:
			return -rhino.progress
		TowerType.Targeting.Strong:
			return rhino.health
		_:
			return -global_position.distance_to(rhino.global_position)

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
	if target != null and Level.pierce:
		pierce(target)
		return
	if target != null:
		Sfx.play(shootSound, -10.0)
		var bullet = Level.bullet.instantiate()
		get_tree().current_scene.add_child(bullet)
		bullet.get_node("Sprite2D").texture = Level.bulletTexture
		if Level.textureRotated:
			bullet.get_node("Sprite2D").rotation_degrees = 45
		bullet.global_position = $Marker2D.global_position
		bullet.target = target
		bullet.speed = Level.bulletSpeed
		bullet.damage = damage
		bullet.splash = Level.splash * 64
		bullet.slowAmount = Level.slowAmount
		bullet.slowTime = Level.slowTime * Game.multiplier(Synergy.Stat.SlowTime, type)
		target.incoming += damage

func pierce(target):
	Sfx.play(pierceSound)
	var start = $Marker2D.global_position
	var end = start + start.direction_to(target.global_position) * 64 * shotRange
	for rhino in get_tree().get_nodes_in_group("rhinos"):
		var rhinoPosition = rhino.global_position
		if Geometry2D.get_closest_point_to_segment(rhinoPosition, start, end).distance_to(rhinoPosition) <= 32:
			rhino.take_damage(damage)
	var line = Line2D.new()
	get_tree().current_scene.add_child(line)
	line.points = [line.to_local(start), line.to_local(end)]
	line.width = 10
	line.default_color = Color.YELLOW
	line.create_tween().tween_property(line, "modulate:a", 0.0, 0.25).finished.connect(line.queue_free)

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
			health = maxHealth

func _on_mouse_entered() -> void:
	hovered = true

func _on_mouse_exited() -> void:
	hovered = false

func take_damage(amount: float):
	$HealthBar.show()
	Sfx.play(damageSound)
	if not dead:
		health -= amount
		if health <= 0:
			get_tree().current_scene.used.erase(cell)
			Game.towerCount = get_tree().current_scene.used.size()
			dead = true
			queue_free()
			var map = get_tree().current_scene
			if map.selected == self:
				map.select(null)
