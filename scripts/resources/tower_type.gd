class_name TowerType
extends Resource

enum Targeting {First, Last, Strong, Close}

@export var name: String
@export var icon: Texture2D
@export var levels: Array[TowerLevel]
@export var targeting: Targeting = Targeting.First
