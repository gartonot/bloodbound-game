extends Control

signal menu_requested

const Battle = preload("res://core/battle.gd")
const Hero = preload("res://heroes/hero.gd")
const ATTACK_PITCH := {"light": 1.08, "medium": 1.0, "heavy": 0.90}

@export var player_one: Hero = Battle.KNIGHT
@export var player_two: Hero = Battle.KNIGHT

@onready var trial = $Trial
@onready var _audio = get_node("/root/GameAudio")
@onready var _log_lines := [$BattleLog/Latest, $BattleLog/Previous, $BattleLog/Oldest]
var game: Battle
var s := {}
var _strike := {}
var _before_block := 0.0
var _feedback_left := 0.0
var _entering := false
var _rest_y: Dictionary[Node, float] = {}
var _rest_alpha: Dictionary[Node, float] = {}

func _ready() -> void:
	$Victory/Rematch.pressed.connect(start)
	$Prayer/Panel/Continue.pressed.connect(submit.bind({"id":"continue"}))
	trial.completed.connect(submit)
	$LeftArsenal.chosen.connect(submit)
	$RightArsenal.chosen.connect(submit)
	$Arena.swing_started.connect(_play_swing)
	$Arena.contact.connect(_show_impact)
	$Arena.recovered.connect(_finish_strike)
	$Arena.intro_progress.connect(_show_intro)
	for node in [$PlayerOne, $PlayerTwo, $PauseButton, $LeftArsenal, $RightArsenal, $BattleLog, $Heading]:
		_rest_y[node] = node.position.y
	start()

func start() -> void:
	game = Battle.new(player_one, player_two)
	s = game.create()
	render()
	for panel in [$LeftArsenal, $RightArsenal, $BattleLog]:
		_rest_alpha[panel] = panel.modulate.a
	$Arena.start_intro()

func _show_intro(seconds: float) -> void:
	# Keep the overlap between panels proportional to the camera move.
	var progress: float = seconds / $Arena.INTRO_TIME
	var header := clampf(inverse_lerp(0.06, 0.42, progress), 0.0, 1.0)
	var cards := clampf(inverse_lerp(0.28, 0.73, progress), 0.0, 1.0)
	$Shade.modulate.a = lerpf(0.32, 1.0, smoothstep(0.08, 0.60, progress))
	for panel in [$PlayerOne, $PlayerTwo, $PauseButton]:
		panel.visible = header > 0
		panel.modulate.a = smoothstep(0.0, 0.55, header)
		panel.position.y = _rest_y[panel] - 68.0 * pow(1.0 - header, 2)
	for panel in [$LeftArsenal, $RightArsenal, $BattleLog]:
		panel.visible = cards > 0
		panel.modulate.a = _rest_alpha[panel] * smoothstep(0.0, 0.64, cards)
		panel.position.y = _rest_y[panel] + 92.0 * pow(1.0 - cards, 2)
	var title := smoothstep(0.63, 0.96, progress)
	$Heading.visible = title > 0.0
	$Heading.modulate.a = title
	$Heading.position.y = _rest_y[$Heading] + 8.0 * (1.0 - title)
	_entering = not is_equal_approx(seconds, $Arena.INTRO_TIME)
	for panel in [$LeftArsenal, $RightArsenal]:
		panel.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if _entering else Control.MOUSE_BEHAVIOR_INHERITED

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

func _process(delta: float) -> void:
	if _feedback_left > 0:
		_feedback_left -= delta
		if _feedback_left <= 0:
			trial.hide()
	if _before_block > 0:
		_before_block -= delta
		if _before_block <= 0:
			render()

func submit(action: Dictionary) -> void:
	if _entering or not _strike.is_empty() or _before_block > 0:
		return
	var result = game.play(s, s.actor, action)
	if result == null:
		return
	if action.id == "pray":
		_audio.play_effect("blessing")
	elif action.id == "defend":
		_audio.play_effect("guard")
	elif s.phase == "windup":
		_audio.play_effect("windup", ATTACK_PITCH.get(s.attack.type, 1.0))
	var reaction: bool = action.id == "qte"
	if reaction:
		trial.show_result(result.success, action.ms)
		# Let the attacker see the result before starting the defender's clock.
		if s.phase == "defend_windup":
			_before_block = .22
			return
	if result.has("strike"):
		_strike = result.strike
		$Heading.text = "Игрок %d   •   Атака" % result.strike.attacker
		if reaction:
			_feedback_left = .16
		else:
			trial.stop()
			trial.hide()
		$Arena.strike(result.strike)
	else:
		render()

func _play_swing() -> void:
	_audio.play_effect("swing", ATTACK_PITCH.get(_strike.type, 1.0))

func _show_impact() -> void:
	_feedback_left = 0.0
	trial.hide()
	var effect := "hit"
	if _strike.dodge:
		effect = "dodge" if _strike.damage == 0 else "block"
	_audio.play_effect(effect, ATTACK_PITCH.get(_strike.type, 1.0))
	_update_fighters()
	_update_arsenals()
	if _strike.dodge:
		$Heading.text = "Уворот" if _strike.damage == 0 else "Блок   ·   %d урона" % _strike.damage
	else:
		$Heading.text = "Удар   ·   %d урона" % _strike.damage

func _finish_strike() -> void:
	_strike = {}
	render()

func _update_fighters() -> void:
	$Arena.refresh_state(s, [game.hero(0).max_hp, game.hero(1).max_hp])
	$PlayerOne.update_stats(game, s, 0)
	$PlayerTwo.update_stats(game, s, 1)
	for i in _log_lines.size():
		_log_lines[i].text = s.log[-1-i] if i < s.log.size() else ""

func _update_arsenals() -> void:
	var choosing: bool = s.phase == "choose" and _strike.is_empty()
	for i in 2:
		var panel = $LeftArsenal if i == 0 else $RightArsenal
		panel.visible = s.phase != "over"
		if panel.visible:
			panel.refresh(game.arsenal(s, i), game.weapon(i).attacks, choosing and s.actor == i+1)

func render() -> void:
	_update_fighters()
	trial.stop()
	_update_arsenals()
	$Prayer.visible = s.phase == "pray"
	$Victory.visible = s.phase == "over"
	trial.visible = s.phase in ["windup","defend_windup","qte"]
	match s.phase:
		"choose", "pray":
			$Heading.text = "Ход игрока %d" % s.actor
			if s.phase == "pray":
				$Prayer.present(s.actor, game.perk(s.actor-1, s.perks[s.actor-1]))
		"over":
			$Heading.text = "Победил игрок %d" % s.winner
		_:
			var speed: float = game.windup_speed(s) if s.phase == "windup" else s.defendSpeed
			$Heading.text = "Ход игрока %d" % s.actor
			trial.begin(s, speed)
