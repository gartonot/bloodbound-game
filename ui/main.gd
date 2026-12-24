extends Control

const BattleScene = preload("res://scenes/battle.tscn")
const Hero = preload("res://heroes/hero.gd")


@export var player_one: Hero
@export var player_two: Hero

func _ready() -> void:
	$Menu.bot_requested.connect(start_bot)

func start_bot(difficulty: int) -> void:
	start(clampi(difficulty, 0, 2))

func start(bot_difficulty := -1) -> void:
	var battle = BattleScene.instantiate()
	battle.bot_difficulty = bot_difficulty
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
