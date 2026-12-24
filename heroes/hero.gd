class_name HeroDefinition
extends Resource

const Weapon = preload("res://weapons/weapon.gd")

@export var display_name: String
@export_range(1, 9999) var max_hp := 100
@export_range(1, 999) var max_stamina := 10
@export var weapon: Weapon
## Empty means the hero cannot pray.
@export var perk_ids: PackedStringArray
