extends Node2D

@onready var tilemap = $TileMapLayer

@onready var info = $CanvasLayer/TowerInfo
@onready var infoName = $CanvasLayer/TowerInfo/VBoxContainer/Name
@onready var infoStats = $CanvasLayer/TowerInfo/VBoxContainer/Stats
@onready var upgradeButton = $CanvasLayer/TowerInfo/VBoxContainer/Upgrade
@onready var sellButton = $CanvasLayer/TowerInfo/VBoxContainer/Sell

@export var towers: Array[TowerType]

const towerBase = preload("res://scenes/tower.tscn")

var used = {}
var current: Node2D = null
var selected: Node2D = null

var buttons = {}

var speed = false:
	set(on):
		speed = on
		Engine.time_scale = 2.0 if on else 1.0
		$CanvasLayer/Shop/VBoxContainer/HBoxContainer/Speed.add_theme_color_override("font_color", Color.GREEN if on else Color.WHITE)

func _ready() -> void:
	$CanvasLayer/Shop/VBoxContainer/Wave.text = "Wave: " + str($Spawner.wave + 1)
	$CanvasLayer/Shop/VBoxContainer/Sprinkles.text = "Sprinkles: " + str(Game.sprinkles)
	$CanvasLayer/Shop/VBoxContainer/Lives.text = "Lives: " + str(Game.lives)
	
	upgradeButton.pressed.connect(
		func():
			selected.upgrade()
			refresh()
	)
	sellButton.pressed.connect(
		func():
			Game.sprinkles += selected.sell_value()
			used.erase(selected.cell)
			selected.queue_free()
			select(null)
	)
	
	Game.change_sprinkles.connect(
		func(_amount):
			refresh()
	)
	
	refresh()
	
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
	
	var startButton = $CanvasLayer/Shop/VBoxContainer/HBoxContainer/Start
	startButton.pressed.connect(
		func():
			startButton.disabled = true
			$Spawner.start()
	)
	$Spawner.wave_end.connect(
		func():
			startButton.disabled = $Spawner.wave >= $Spawner.waves.size()
	)
	
	for tower in towers:
		var new = Button.new()
		buttons[new] = tower
		new.text = "%s - %d" % [tower.name, tower.levels[0].cost]
		new.icon = tower.icon
		new.expand_icon = true
		new.custom_minimum_size = Vector2(0, 64)
		new.focus_mode = Control.FOCUS_NONE
		new.disabled = Game.sprinkles < tower.levels[0].cost
		new.pressed.connect(start_placement.bind(tower))
		$CanvasLayer/Shop/VBoxContainer.add_child(new)
	
	Game.change_sprinkles.connect(
		func(amount):
			for button in buttons:
				button.disabled = amount < buttons[button].levels[0].cost
	)
	
	Game.dead.connect(
		func():
			$CanvasLayer/Dead.show()
	)

func start_placement(type: TowerType) -> void:
	select(null)
	if current: 
		current.queue_free()
	current = towerBase.instantiate()
	current.type = type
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
	if event.is_action_pressed("ui_accept"):
		$Spawner.start()
		return
	if event.is_action_pressed("ui_cancel"):
		select(null)
		return
	if current != null and (event is InputEventMouseButton and event.pressed):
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
				current.spent = cost
				current.cell = cell
				used[cell] = current
				current = null
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			select(used.get(mouse_cell()))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			select(null)

func refresh():
	info.visible = is_instance_valid(selected)
	if info.visible:
		var now = selected.Level
		infoName.text = "%s (Level %d)" % [selected.type.name, selected.level + 1]
		if selected.can_upgrade():
			var next = selected.levels[selected.level + 1]
			infoStats.text = "Damage: %s -> %s\nRange: %s -> %s\nFire rate: %s -> %s" % [now.damage, next.damage, now.shotRange, next.showRange, now.fireRate, next.next.fireRate]
			upgradeButton.text = "Upgrade - %s" % next.cost
			upgradeButton.disabled = Game.sprinkles < next.cost
		else:
			infoStats.text = "Damage: %s\nRange: %s\nFire rate: %s" % [now.damage, now.shotRange, now.fireRate]
			upgradeButton.text = "Max level"
			upgradeButton.disabled = true
		sellButton.text = "Sell + %d" % selected.sell_value()

func select(tower):
	if is_instance_valid(selected):
		selected.selected = false
	selected = tower
	if selected:
		selected.selected = true
	refresh()

func mouse_cell() -> Vector2i:
	return tilemap.local_to_map(tilemap.get_local_mouse_position())
	
func can_place(cell: Vector2i) -> bool:
	var data = tilemap.get_cell_tile_data(cell)
	return data != null and data.get_custom_data("usable") and not used.has(cell)

func _on_speed_pressed() -> void:
	speed = not speed

func _on_restart_pressed() -> void:
	Game.reset()
	get_tree().reload_current_scene()

func _on_quit_pressed() -> void:
	get_tree().quit()
