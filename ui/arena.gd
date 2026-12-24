extends Control

const CYCLES = [[], [0,0,1,1,1,0,0,0], [0,1,2,2,1,0,0,0], [0,1,2,3,2,1,0,0]]
const INTERVALS = [0,290,215,155]
const COLORS = ["blue", "red"]
const FALLEN = Color("795668")

@onready var fighters: Array[TextureRect] = [$BlueKnight, $RedKnight]
var _origins: Array[Vector2] = []
var _tints: Array[Color] = []
var _rest_colors: Array[Color] = []
var _stages: Array[int] = [0, 0]
var _frames := {}
var _strike: Tween

func _ready() -> void:
	set_process(false)
	for i in fighters.size():
		var fighter := fighters[i]
		_origins.append(fighter.position)
		_tints.append(fighter.modulate)
		_rest_colors.append(fighter.modulate)
		_frames[COLORS[i]] = fighter.texture
		for stage in range(1, CYCLES.size()):
			for lift in range(stage + 1):
				var key := "%s_%d_%d" % [COLORS[i], stage, lift]
				_frames[key] = load("res://assets/" + key + ".png")

func refresh_state(s: Dictionary, limits: Array) -> void:
	for i in fighters.size():
		var hp: int = s.hp[i]
		var health: float = float(hp) / limits[i]
		_stages[i] = int(health <= 0.75) + int(health <= 0.50) + int(health <= 0.25)
		_rest_colors[i] = FALLEN if hp <= 0 else _tints[i]
	_reset_pose()
	var breathing: bool = s.phase != "over" and _stages.max() > 0
	set_process(breathing)
	_show_frames(Time.get_ticks_msec() if breathing else 0)

func _show_frames(ms: int) -> void:
	for i in fighters.size():
		var stage := _stages[i]
		var key: String = COLORS[i]
		if stage:
			var index: int = floori(float(ms) / INTERVALS[stage]) % CYCLES[stage].size()
			key += "_%d_%d" % [stage, CYCLES[stage][index]]
		if fighters[i].texture != _frames[key]:
			fighters[i].texture = _frames[key]

func _process(_delta: float) -> void:
	_show_frames(Time.get_ticks_msec())

func _reset_pose() -> void:
	# A new action can arrive before the previous lunge finishes.
	if _strike and _strike.is_valid():
		_strike.kill()
	_strike = null
	for i in fighters.size():
		fighters[i].position = _origins[i]
		fighters[i].modulate = _rest_colors[i]

func strike(effect: Dictionary) -> void:
	_reset_pose()
	var a: int = effect.attacker - 1
	var actor := fighters[a]
	var target := fighters[1 - a]
	var direction := 1 if a == 0 else -1
	var recoil := (55 if effect.dodge else 20) * direction
	var flash := Color("ff7474") if effect.damage else Color("9deaff")
	_strike = create_tween()
	_strike.tween_property(actor, "position:x", actor.position.x + 94 * direction, 0.11)
	_strike.tween_property(actor, "position:x", _origins[a].x, 0.19)
	_strike.parallel().tween_property(target, "position:x", target.position.x + recoil, 0.08)
	_strike.parallel().tween_property(target, "modulate", flash, 0.07)
	_strike.tween_property(target, "position:x", _origins[1 - a].x, 0.12)
	_strike.parallel().tween_property(target, "modulate", _rest_colors[1 - a], 0.12)
