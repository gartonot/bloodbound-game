extends Control
## Reusable challenge. Input and rendering sample the same clock.

signal completed(action: Dictionary)

const KEYS = {KEY_A: "A", KEY_S: "S", KEY_D: "D", KEY_F: "F"}
const STEP_MS := 20.0

@export var player_one_color := Color("83caff")
@export var player_two_color := Color("ff877e")

@onready var _slider: Control = $Slider
@onready var _track: ColorRect = $Slider/Track
@onready var _mid: ColorRect = $Slider/Track/Mid
@onready var _good: ColorRect = $Slider/Track/Good
@onready var _marker: ColorRect = $Slider/Track/Cursor
@onready var _qte: Control = $QTE
@onready var _key: Label = $QTE/Key
@onready var _remaining: ColorRect = $QTE/Timer/Remaining

var started := 0
var _action: String
var _speed: float
var _duration: int


func _ready() -> void:
	stop()


func begin(state: Dictionary, speed: float) -> String:
	var title := "Игрок %d   •   " % state.actor
	_qte.visible = state.phase == "qte"
	_slider.visible = not _qte.visible
	if _qte.visible:
		_action = "qte"
		_duration = state.qteDuration
		title += "Нажми клавишу"
		_key.text = state.qteKey
		_remaining.color = player_one_color if state.actor == 1 else player_two_color
		_remaining.set_anchor(SIDE_RIGHT, 1.0, true)
	else:
		var defending: bool = state.phase == "defend_windup"
		_action = "block" if defending else "windup"
		_speed = speed
		title += "Защита" if defending else "Замах"
		_mid.visible = defending
		if defending:
			_segment(_mid, state.defendSegments.mid)
		_segment(_good, state.defendSegments.good if defending else state.windupZone)
		_move_cursor(0.0)
	started = Time.get_ticks_msec()
	set_process(true)
	return title


func stop() -> void:
	set_process(false)
	_action = ""


func _finish(action: Dictionary) -> void:
	# The receiver may synchronously start another trial on this same node.
	stop()
	completed.emit(action)


func _segment(rect: ColorRect, zone: Array) -> void:
	rect.set_anchor(SIDE_LEFT, zone[0], true)
	rect.set_anchor(SIDE_RIGHT, zone[1], true)


func _move_cursor(ratio: float) -> void:
	_marker.position.x = _track.size.x * ratio - _marker.size.x * 0.5


func _cursor(ms: int) -> float:
	# The browser game reverses direction on the first 20 ms step reaching either edge.
	var steps := ceili(1.0 / _speed)
	var tick := floori(ms / STEP_MS) % (steps * 2)
	if tick <= steps:
		return minf(1.0, tick * _speed)
	return maxf(0.0, 1.0 - (tick - steps) * _speed)


func _process(_delta: float) -> void:
	var ms := Time.get_ticks_msec() - started
	if _action == "qte":
		_remaining.set_anchor(SIDE_RIGHT, maxf(0.0, 1.0 - float(ms) / _duration), true)
		if ms >= _duration:
			_finish({"id": "qte", "key": null, "ms": ms})
	else:
		_move_cursor(_cursor(ms))


func handle_input(event: InputEvent) -> void:
	if _action.is_empty() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var ms := Time.get_ticks_msec() - started
	if _action == "qte":
		if event.physical_keycode in KEYS:
			_finish({"id": "qte", "key": KEYS[event.physical_keycode], "ms": ms})
	elif event.keycode == KEY_SPACE:
		_finish({"id": _action, "pos": _cursor(ms)})
