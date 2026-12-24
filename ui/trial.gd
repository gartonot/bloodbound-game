extends Control
## Reusable challenge. Input and rendering sample the same clock.

signal completed(action: Dictionary)

const KEYS = {KEY_A: "A", KEY_S: "S", KEY_D: "D", KEY_F: "F"}
const STEP_MS := 20.0

@onready var _slider: Control = $Slider
@onready var _track: ColorRect = $Slider/Track
@onready var _mid: ColorRect = $Slider/Track/Mid
@onready var _good: ColorRect = $Slider/Track/Good
@onready var _marker: ColorRect = $Slider/Track/Cursor
@onready var _qte: Control = $QTE
@onready var _key: Label = $QTE/Timer/Key
@onready var _ring = $QTE/Timer

var started := 0
var _action: String
var _speed: float
var _duration: int


func _ready() -> void:
	stop()


func begin(state: Dictionary, speed: float, automatic := false) -> String:
	var title := "ИИ   •   " if automatic else "Игрок %d   •   " % state.actor
	_qte.visible = state.phase == "qte"
	_slider.visible = not _qte.visible
	if _qte.visible:
		_action = "qte"
		_duration = state.qteDuration
		title += "Проверка реакции" if automatic else "Нажми клавишу"
		_key.text = state.qteKey
		_ring.reset()
	else:
		var defending: bool = state.phase == "defend_windup"
		_action = "block" if defending else "windup"
		_speed = speed
		title += "Защита" if defending else "Замах"
		$Slider/Prompt.text = "Ход ИИ" if automatic else "Нажми пробел в зелёной зоне"
		_mid.visible = defending
		if defending:
			_segment(_mid, state.defendSegments.mid)
		_segment(_good, state.defendSegments.good if defending else state.windupZone)
		_move_cursor(0.0)
	$Instruction.text = title
	started = Time.get_ticks_msec()
	set_process(not automatic)
	return title


## Find the closest reachable tick on the first pass of the same slider.
func aim_time(target: float) -> int:
	var tick := roundi(target / _speed)
	var end := ceili(1.0 / _speed)
	if absf(1.0 - target) < absf(target - tick * _speed):
		tick = end
	return int(tick * STEP_MS)


func sample_automatic(ms: int) -> float:
	if _action == "qte":
		_ring.remaining = 1.0 - float(ms) / _duration
		return 0.0
	var pos := _cursor(ms)
	_move_cursor(pos)
	return pos


func show_result(success: bool, elapsed_ms: int) -> void:
	stop()
	$Instruction.text = "Успех" if success else "Ошибка"
	_ring.remaining = 1.0 - float(elapsed_ms) / _duration
	_ring.show_result(success)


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
		_ring.remaining = 1.0 - float(ms) / _duration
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
