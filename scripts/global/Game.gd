extends Node

signal change_sprinkles(amount: int)
signal change_synergies
signal change_lives(amount: int)
signal dead

var equipped: Array[Synergy] = []

var sprinkles = 2000:
	set(amount):
		sprinkles = amount
		change_sprinkles.emit(amount)

var towerCount = 0:
	set(amount):
		towerCount = amount
		while usedPoints() > towerCount and not equipped.is_empty():
			equipped.pop_back()
		change_synergies.emit()

var lives = 20:
	set(amount):
		lives = maxi(amount, 0)
		change_lives.emit(lives)
		if lives == 0:
			dead.emit()

func usedPoints() -> int:
	var total = 0
	for synergy in equipped:
		total += synergy.cost
	return total

func canEquip(synergy: Synergy) -> bool:
	return not equipped.has(synergy) and usedPoints() + synergy.cost <= towerCount

func toggle(synergy: Synergy):
	if equipped.has(synergy):
		equipped.erase(synergy)
	elif canEquip(synergy):
		equipped.append(synergy)
	else:
		return
	change_synergies.emit()

func multiplier(stat: Synergy.Stat, type: TowerType) -> float:
	var mult = 1.0
	for synergy in equipped:
		if synergy.stat == stat and (synergy.towers.is_empty() or synergy.towers.has(type)):
			mult *= synergy.multiplier
	return mult

func reset() -> void:
	equipped.clear()
	towerCount = 0
	sprinkles = 150
	lives = 20
	Engine.time_scale = 1.0
