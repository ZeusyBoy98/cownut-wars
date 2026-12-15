extends Node

signal wave_end
@export var path: Path2D
@export var rhinoScene: PackedScene
@export var waves: Array[Wave]

var wave = 10
var total = 0
var spawning = false

func start() -> void:
	if not spawning and not wave >= waves.size():
		spawning = true
		for section in waves[wave].sections:
			for i in section.amount:
				spawn(section.rhino)
				await get_tree().create_timer(section.interval, false).timeout
			await get_tree().create_timer(section.after, false).timeout
		spawning = false
		wave += 1
		if not spawning and total == 0:
			wave_end.emit()

func spawn(level: RhinoLevel) -> void:
	var rhino = rhinoScene.instantiate()
	rhino.Level = level
	rhino.died.connect(_on_dead)
	rhino.end.connect(_on_end)
	total += 1
	path.add_child(rhino)

func _on_dead(sprinkles: int) -> void:
	Game.sprinkles += sprinkles
	total -= 1
	if not spawning and total == 0:
		wave_end.emit()

func _on_end(damage: int) -> void:
	Game.lives -= damage
	total -= 1
	if not spawning and total == 0:
		wave_end.emit()
