extends Node

signal wave_end
@export var path: Path2D
@export var rhinoScene: PackedScene
@export var waves: Array[Wave]
@export var totalWaves = 100

@export var amount = 1.0
@export var hard = 1.0

@export var endSound: AudioStream

var wave = 0
var total = 0
var spawning = false

func get_wave(index: int) -> Wave:
	if index < waves.size() and waves[index] != null:
		return waves[index]
	return WaveGenerator.make(index + 1)

func is_finished() -> bool:
	return totalWaves > 0 and wave >= totalWaves

func start() -> void:
	if not spawning and not is_finished():
		spawning = true
		for section in get_wave(wave).sections:
			for i in maxi(1, roundi(section.amount * amount)):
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
	rhino.hard = hard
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
	Sfx.play(endSound)
	Game.lives -= damage
	total -= 1
	if not spawning and total == 0:
		wave_end.emit()
