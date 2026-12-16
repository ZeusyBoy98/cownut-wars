class_name Synergy
extends Resource

enum Stat {Damage, ShotRange, FireRate, Health, SlowTime}

@export var name: String
@export_multiline var description: String
@export var icon: Texture2D
@export var cost: int = 5
@export var stat: Stat
@export var multiplier: float = 1.1
@export var towers: Array[TowerType]
