extends RefCounted
## A single pending decision. The battle's process clock freezes on pause.

const Brain = preload("res://ai/duel_bot.gd")
var _brain: Brain
var _elapsed := 0.0
var _delay_ms := 0
var _action := {}

func _init(difficulty: int) -> void:
	_brain = Brain.new(difficulty)

func plan(game, state: Dictionary, trial) -> void:
	_elapsed = 0.0
	match state.phase:
		"choose":
			_action = {"id": _brain.choose(game, state)}
			_delay_ms = randi_range(620, 900)
		"pray":
			_action = {"id": "continue"}
			_delay_ms = 2500
		"windup", "defend_windup":
			_action = {"id": "windup" if state.phase == "windup" else "block"}
			_delay_ms = trial.aim_time(_brain.aim(state))
		"qte":
			_action = _brain.reaction(state)
			_action.id = "qte"
			_delay_ms = _action.ms

func advance(delta: float, trial) -> Dictionary:
	if _action.is_empty():
		return {}
	_elapsed += delta
	var ms := roundi(_elapsed * 1000.0)
	if _action.id in ["windup", "block"]:
		# Hold the marker briefly so the player can see where it stopped.
		_action.pos = trial.sample_automatic(mini(ms, _delay_ms))
		if ms < _delay_ms + 140:
			return {}
	elif _action.id == "qte":
		trial.sample_automatic(mini(ms, _delay_ms))
	if ms < _delay_ms:
		return {}
	var result := _action
	_action = {}
	return result
