extends Control

signal menu_requested

const Battle = preload("res://core/battle.gd")
const Hero = preload("res://heroes/hero.gd")

@export var player_one: Hero = Battle.KNIGHT
@export var player_two: Hero = Battle.KNIGHT

@onready var trial = $Trial
@onready var _log_lines := [$BattleLog/Latest, $BattleLog/Previous, $BattleLog/Oldest]
var game: Battle
var s := {}

func _ready() -> void:
	$BackToMenu.pressed.connect(_exit_battle)
	$Victory/Rematch.pressed.connect(start)
	$Prayer/Continue.pressed.connect(submit.bind({"id":"continue"}))
	trial.completed.connect(submit)
	$Actions.chosen.connect(submit)
	start()

func start() -> void:
	game = Battle.new(player_one, player_two)
	s = game.create()
	render()

func _exit_battle() -> void:
	trial.stop()
	if menu_requested.has_connections():
		menu_requested.emit()
	else:
		# F6 can launch this scene without the menu controller.
		get_tree().change_scene_to_file("res://scenes/main.tscn")

func _input(event: InputEvent) -> void:
	if trial.visible:
		trial.handle_input(event)

func submit(action: Dictionary) -> void:
	var result = game.play(s, s.actor, action)
	if result == null:
		return
	render()
	if result.has("strike"):
		$Arena.strike(result.strike)

func render() -> void:
	$Arena.refresh_state(s, [game.hero(0).max_hp, game.hero(1).max_hp])
	$PlayerOne.update_stats(game, s, 0)
	$PlayerTwo.update_stats(game, s, 1)
	for i in _log_lines.size():
		_log_lines[i].text = s.log[-1-i] if i < s.log.size() else ""

	trial.stop()
	$Actions.visible = s.phase == "choose"
	$Prayer.visible = s.phase == "pray"
	$Victory.visible = s.phase == "over"
	trial.visible = s.phase in ["windup","defend_windup","qte"]
	match s.phase:
		"choose":
			$Heading.text = "Ход игрока %d" % s.actor
			$Actions.refresh(game.choices(s), game.weapon(s.turn-1).attacks)
		"pray":
			var p := game.perk(s.actor-1, s.perks[s.actor-1])
			$Heading.text = "Игрок %d   •   %s" % [s.actor, p.name]
			$Prayer/Description.text = p.desc
		"over":
			$Heading.text = "Победил игрок %d" % s.winner
		_:
			var speed: float = game.windup_speed(s) if s.phase == "windup" else s.defendSpeed
			$Heading.text = trial.begin(s, speed)
