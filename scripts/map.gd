extends Node2D

@onready var tilemap = $TileMapLayer

@onready var info = $CanvasLayer/TowerInfo
@onready var infoName = $CanvasLayer/TowerInfo/VBoxContainer/Name
@onready var infoStats = $CanvasLayer/TowerInfo/VBoxContainer/Stats
@onready var targetButton = $CanvasLayer/TowerInfo/VBoxContainer/Target
@onready var upgradeButton = $CanvasLayer/TowerInfo/VBoxContainer/Upgrade
@onready var sellButton = $CanvasLayer/TowerInfo/VBoxContainer/Sell
@onready var healButton = $CanvasLayer/TowerInfo/VBoxContainer/Heal

@export var towers: Array[TowerType]

@export var synergies: Array[Synergy]

@export var music: AudioStream

@export var placeSound: AudioStream
@export var upgradeSound: AudioStream
@export var miniMenuSound: AudioStream
@export var sellSound: AudioStream
@export var buttonSound: AudioStream
@export var waveSound: AudioStream
@export var waveEndSound: AudioStream

const towerBase = preload("res://scenes/tower.tscn")

var used = {}
var current: Node2D = null
var selected: Node2D = null

var buttons = {}

var synergyButtons = {}

var speed = false:
	set(on):
		Sfx.play(buttonSound)
		speed = on
		Engine.time_scale = 2.0 if on else 1.0
		$CanvasLayer/Shop/VBoxContainer/HBoxContainer/Speed.add_theme_color_override("font_color", Color.GREEN if on else Color.WHITE)

func _ready() -> void:
	Music.play_track(music)
	
	$CanvasLayer/Shop/VBoxContainer/Wave.text = "Wave: " + str($Spawner.wave + 1)
	$CanvasLayer/Shop/VBoxContainer/Sprinkles.text = "Sprinkles: " + str(Game.sprinkles)
	$CanvasLayer/Shop/VBoxContainer/Lives.text = "Lives: " + str(Game.lives)
	
	targetButton.pressed.connect(
		func():
			Sfx.play(miniMenuSound)
			selected.targeting = (selected.targeting + 1) % TowerType.Targeting.size()
			refresh()
	)
	upgradeButton.pressed.connect(
		func():
			Sfx.play(upgradeSound)
			selected.upgrade()
			selected.healthBar.hide()
			refresh()
	)
	sellButton.pressed.connect(
		func():
			Sfx.play(sellSound)
			Game.sprinkles += selected.sell_value()
			used.erase(selected.cell)
			Game.towerCount = used.size()
			selected.queue_free()
			select(null)
	)
	healButton.pressed.connect(
		func():
			Sfx.play(miniMenuSound)
			if selected.health < selected.maxHealth:
				selected.health = selected.maxHealth
				selected.healthBar.hide()
				Game.sprinkles -= 50
				refresh()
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
			Sfx.play(waveSound)
			startButton.disabled = true
			$Spawner.start()
	)
	$Spawner.wave_end.connect(
		func():
			startButton.disabled = $Spawner.is_finished()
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
		new.pressed.connect(Sfx.play.bind(buttonSound))
		$CanvasLayer/Shop/VBoxContainer.add_child(new)
	
	for synergy in synergies:
		var button = Button.new()
		button.toggle_mode = true
		button.text = "%s (%d)" % [synergy.name, synergy.cost]
		button.icon = synergy.icon
		button.tooltip_text = synergy.description
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(Game.toggle.bind(synergy))
		button.pressed.connect(Sfx.play.bind(buttonSound))
		synergyButtons[button] = synergy
		$CanvasLayer/Shop/VBoxContainer/Synergies.add_child(button)
	
	Game.change_synergies.connect(refresh_synergies)
	Game.change_synergies.connect(refresh)
	refresh_synergies()
	
	Game.change_sprinkles.connect(
		func(amount):
			for button in buttons:
				button.disabled = amount < buttons[button].levels[0].cost
	)
	
	Game.dead.connect(
		func():
			$CanvasLayer/Dead.show()
			$CanvasLayer/Dead/MarginContainer/VBoxContainer/Waves.text = "Waves Survived: " + str($Spawner.wave if $Spawner.spawning else $Spawner.wave - 1)
			get_tree().paused = true
	)
	
	$Spawner.wave_end.connect(
		func():
			Sfx.play(waveEndSound)
			if $Spawner.is_finished():
				$CanvasLayer/Win.show()
				get_tree().paused = true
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
		$CanvasLayer/Shop/VBoxContainer/HBoxContainer/Start.press()
		return
	if event.is_action_pressed("ui_cancel"):
		select(null)
		return
	if event.is_action_pressed("left") and current != null:
		current.rotation_degrees = current.rotation_degrees - 90
		return
	if event.is_action_pressed("right") and current != null:
		current.rotation_degrees = current.rotation_degrees + 90
		return
	if current != null and (event is InputEventMouseButton and event.pressed):
		if event.button_index == MOUSE_BUTTON_RIGHT:
			current.queue_free()
			current = null
		elif event.button_index == MOUSE_BUTTON_LEFT:
			Sfx.play(placeSound)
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
				Game.towerCount = used.size()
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
		var damageMult = Game.multiplier(Synergy.Stat.Damage, selected.type)
		var rangeMult = Game.multiplier(Synergy.Stat.ShotRange, selected.type)
		var rateMult = Game.multiplier(Synergy.Stat.FireRate, selected.type)
		var healthMult = Game.multiplier(Synergy.Stat.Health, selected.type)
		var slowTimeMult = Game.multiplier(Synergy.Stat.SlowTime, selected.type)
		var next = selected.levels[selected.level + 1] if selected.can_upgrade() else null
		infoStats.text = "\n".join([
			stat("Damage", now.damage, damageMult, next.damage if next else null),
			stat("Range", now.shotRange, rangeMult, next.shotRange if next else null),
			stat("Fire rate", now.fireRate, rateMult, next.fireRate if next else null),
			stat("Health", now.health, healthMult, next.health if next else null),
			stat("Slow time", now.slowTime, slowTimeMult, next.slowTime if next else null),
		])
		if selected.can_upgrade():
			upgradeButton.text = "Upgrade - %s" % next.cost
			upgradeButton.disabled = Game.sprinkles < next.cost
		else:
			upgradeButton.text = "Max level"
			upgradeButton.disabled = true
		targetButton.text = "Target: " + TowerType.Targeting.keys()[selected.targeting]
		sellButton.text = "Sell + %d" % selected.sell_value()
		healButton.text = "Heal - 50"
		healButton.disabled = selected.health == selected.maxHealth or Game.sprinkles < 50

func stat(label: String, base: float, mult: float, nextBase = null) -> String:
	var text = "%s: %s" % [label, String.num(base, 2)]
	if mult != 1.0:
		text += " [color=purple](+%s)[/color]" % String.num(base * mult - base, 2)
	if nextBase != null:
		text += " -> %s" % String.num(nextBase, 2)
		if mult != 1.0:
			text += " [color=purple](+%s)[/color]" % String.num(nextBase * mult - nextBase, 2)
	return text

func refresh_synergies():
	$CanvasLayer/Shop/VBoxContainer/SynergyPoints.text = "Synergy: %d / %d" % [Game.usedPoints(), Game.towerCount]
	for button in synergyButtons:
		var synergy = synergyButtons[button]
		button.set_pressed_no_signal(Game.equipped.has(synergy))
		button.disabled = not (Game.equipped.has(synergy) or Game.canEquip(synergy))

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
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_quit_pressed() -> void:
	Game.reset()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_exit_map_pressed() -> void:
	Sfx.play(buttonSound)
	Game.reset()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")
