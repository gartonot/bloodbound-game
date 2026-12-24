extends Control

const BattleScene = preload("res://scenes/battle.tscn")
const Hero = preload("res://heroes/hero.gd")


@export var player_one: Hero
@export var player_two: Hero

func start() -> void:
	var battle = BattleScene.instantiate()
	if player_one:
		battle.player_one = player_one
	if player_two:
		battle.player_two = player_two
	battle.menu_requested.connect(_show_menu.bind(battle))
	$Menu.hide()
	add_child(battle)

func _show_menu(battle: Control) -> void:
	battle.hide()
	battle.queue_free()
	$Menu.show()
