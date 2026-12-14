extends Node2D

@onready var tilemap = $TileMapLayer

const tower = preload("res://scenes/tower.tscn")

var used = {}
var current: Node2D = null
var speed = false:
	set(on):
		speed = on
		Engine.time_scale = 2.0 if on else 1.0
		$CanvasLayer/Shop/VBoxContainer/HBoxContainer/Speed.add_theme_color_override("font_color", Color.GREEN if on else Color.WHITE)

func _ready() -> void:
	$CanvasLayer/Shop/VBoxContainer/Wave.text = "Wave: " + str($Spawner.wave + 1)
	$CanvasLayer/Shop/VBoxContainer/Sprinkles.text = "Sprinkles: " + str(Game.sprinkles)
	$CanvasLayer/Shop/VBoxContainer/Lives.text = "Lives: " + str(Game.lives)
	
	$Spawner.wave_end.connect(
		func():
			$CanvasLayer/Shop/VBoxContainer/Wave.text = "Wave: " + str($Spawner.wave + 1)
	)
	
	Game.change_sprinkles.connect(
		func(amount):
			$CanvasLayer/Shop/VBoxContainer/Sprinkles.text = "Sprinkles: " + str(amount)
	)
	
	Game.change_lives.connect(
		func(amount):
			$CanvasLayer/Shop/VBoxContainer/Lives.text = "Lives: " + str(amount)
	)
	
	$CanvasLayer/Shop/VBoxContainer/HBoxContainer/Start.pressed.connect($Spawner.start)
	
	$CanvasLayer/Shop/VBoxContainer/Knife.pressed.connect(start_placement.bind(preload("res://towers/knife/knife.tres")))

func start_placement(type: TowerType) -> void:
	if current: 
		current.queue_free()
	current = tower.instantiate()
	current.levels = type.levels
	current.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(current)
	current.showRange = true

func _process(_delta: float) -> void:
	if current != null:
		var cell = mouse_cell()
		current.global_position = tilemap.to_global(tilemap.map_to_local(cell))
		var can = can_place(cell) and Game.sprinkles >= current.levels[0].cost
		current.modulate = Color(0.5, 1, 0.5, 0.7) if can else Color(1, 0.4, 0.4, 0.7)

func _unhandled_input(event: InputEvent) -> void:
	if not current == null and (event is InputEventMouseButton and event.pressed):
		if event.button_index == MOUSE_BUTTON_RIGHT:
			current.queue_free()
			current = null
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var cell = mouse_cell()
			var cost = current.levels[0].cost
			if can_place(cell) and Game.sprinkles >= cost:
				Game.sprinkles -= cost
				current.modulate = Color.WHITE
				current.showRange = false
				current.process_mode = Node.PROCESS_MODE_INHERIT
				used[cell] = current
				current = null
	elif event.is_action_pressed("ui_accept"):
		$Spawner.start()

func mouse_cell() -> Vector2i:
	return tilemap.local_to_map(tilemap.get_local_mouse_position())
	
func can_place(cell: Vector2i) -> bool:
	var data = tilemap.get_cell_tile_data(cell)
	return data != null and data.get_custom_data("usable") and not used.has(cell)


func _on_speed_pressed() -> void:
	speed = not speed
