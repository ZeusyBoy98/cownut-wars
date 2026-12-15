extends PathFollow2D

signal died(sprinkles: int)
signal end(damage: int)

@export var Level: RhinoLevel

@onready var healthBar = $Area2D/Overlay/HealthBar
@onready var overlay = $Area2D/Overlay

var speed = 200

var maxHealth = 100.0
var health = 100.0

var dead = false

func _ready() -> void:
	health = Level.health
	maxHealth = Level.health
	speed = Level.speed
	if Level.texture:
		$Area2D/Sprite2D.texture = Level.texture

func _process(delta: float) -> void:
	progress += delta * speed
	if progress_ratio >= 1 and not dead:
		dead = true
		end.emit(Level.damage)
		queue_free()
	
	overlay.global_rotation = 0
	overlay.global_position = global_position + Vector2(0, 32)
	healthBar.value = health / maxHealth

func take_damage(amount: float) -> void:
	if not dead:
		health -= amount
		if health <= 0:
			dead = true
			died.emit(Level.sprinkles)
			queue_free()
