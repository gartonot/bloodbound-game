@tool
extends Control

signal swing_started
signal contact
signal recovered
signal intro_progress(seconds: float)

const Knight = preload("res://lowpoly/knight.gd")
const Bridge = preload("res://lowpoly/bridge.gd")
const DURATION = {"heavy":1.10,"medium":.90,"light":.77}
## Zoom the orthographic world independently of the HUD and trial panel.
@export_range(75, 100, 1, "suffix:%") var camera_zoom := 90:
	set(value):
		camera_zoom = clampi(value, 75, 100)
		if _camera:
			_update_zoom()

@export_range(0, 200, 5, "suffix:%") var hit_shake := 100

const ORIGINAL_WIDTH := 7.6
const INTRO_TIME := 1.8
const SWING_PHASE := 0.25
const CONTACT_PHASE := 0.44
const SHAKE_TIME := 0.19
var _intro_elapsed := INTRO_TIME
var _shake_amplitude := 0.0
var fighters: Array[Knight] = []
@onready var bridge := Bridge.new()
var _clock := 0.0
var _state := {}
var _motion := ["",""]
var _duration := .9
var _elapsed := 1.0
var _camera: Camera3D
var _camera_rest: Vector2
@onready var _sparks := MeshInstance3D.new()
var _burst := ImmediateMesh.new()
var _glow := StandardMaterial3D.new()
var _attacker := 0

func _ready() -> void:
	var stage := $View/World/Stage
	_camera = $View/World/Stage/Camera
	_update_zoom()
	_camera_rest = Vector2(_camera.h_offset, _camera.v_offset)
	stage.add_child(bridge)
	bridge.build()
	stage.add_child(_sparks)
	_sparks.mesh = _burst
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.vertex_color_use_as_albedo = true
	_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 2:
		var knight := Knight.new()
		knight.name = "Crimson" if i else "Azure"
		var spawn := stage.get_node("RedKnight" if i else "BlueKnight")
		spawn.add_child(knight)
		knight.setup(i == 1)
		fighters.append(knight)
	advance(0)
	if Engine.is_editor_hint():
		set_process(false)

func start_intro() -> void:
	_intro_elapsed = 0.0
	_shake_amplitude = 0.0
	_update_zoom()
	intro_progress.emit(0.0)

func _update_zoom() -> void:
	var zoom := lerpf(75.0, camera_zoom, smoothstep(0.0, INTRO_TIME, _intro_elapsed))
	_camera.size = ORIGINAL_WIDTH * 100.0 / zoom

func refresh_state(s: Dictionary, limits: Array) -> void:
	_state = s
	for i in 2:
		fighters[i].health = float(s.hp[i])/limits[i]
	if s.log.is_empty():
		_elapsed = _duration
		for knight in fighters:
			knight.guard = 0
			knight.kneel = 0
			knight.charge = 0
		advance(0)

func strike(effect: Dictionary) -> void:
	_attacker = effect.attacker-1
	# Use resolved damage. Diminishing returns keep unusually large hits comfortable.
	var damage := maxf(0.0, effect.damage)
	_shake_amplitude = 0.09 * damage / (damage + 38.0)
	_elapsed = 0
	_duration = DURATION.get(effect.type,.86)
	_motion[effect.attacker-1] = effect.type if effect.type in DURATION else "medium"
	_motion[effect.defender-1] = ("dodge" if effect.damage == 0 else "block") if effect.dodge else "hurt"

func _process(delta: float) -> void:
	advance(delta)

func advance(dt: float) -> void:
	_clock += dt
	if _intro_elapsed < INTRO_TIME:
		_intro_elapsed = minf(_intro_elapsed + dt, INTRO_TIME)
		_update_zoom()
		intro_progress.emit(_intro_elapsed)
	var previous := _elapsed / _duration
	_elapsed += dt
	var p := minf(_elapsed/_duration,1)
	if previous < SWING_PHASE and p >= SWING_PHASE:
		swing_started.emit()
	if previous < CONTACT_PHASE and p >= CONTACT_PHASE:
		contact.emit()
	bridge.animate(_clock)
	for i in 2:
		var action: String = _motion[i] if p < 1 else ""
		var guard: bool = not _state.is_empty() and _state.pendingDefense[i]
		var prepare: bool = not _state.is_empty() and _state.turn == i+1 and _state.phase in ["windup","qte","defend_windup"]
		if prepare and p >= 1:
			action = _state.attack.type if _state.attack.type in DURATION else "medium"
		fighters[i].pose(_clock,dt,action,0.0 if p >= 1 else p,guard,prepare,fighters[i].health <= 0 and p >= .56)
	_shake(_elapsed - CONTACT_PHASE * _duration)
	_impact(p)
	if previous < 1 and p >= 1:
		recovered.emit()

func _shake(seconds: float) -> void:
	var offset := _camera_rest
	if _shake_amplitude > 0.0 and seconds >= 0.0 and seconds < SHAKE_TIME:
		# A short directional kick, with the same decay for every attack speed.
		var t := seconds / SHAKE_TIME
		var direction := 1.0 if _attacker == 0 else -1.0
		var wave := Vector2(direction * sin(TAU * 2.1 * t), 0.52 * sin(TAU * 2.7 * t))
		offset += wave * _shake_amplitude * (hit_shake / 100.0) * (1.0 - t) * (1.0 - t)
	_camera.h_offset = offset.x
	_camera.v_offset = offset.y

func _impact(p: float) -> void:
	_burst.clear_surfaces()
	var reaction: String = _motion[1-_attacker]
	if p < .425 or p > .68 or reaction == "dodge":
		return
	var v := (p-.425)/.255
	var side := 1 if _attacker == 0 else -1
	var centre := Vector3(side*(.98 if reaction == "block" else 1.36),1.14,.43)
	_burst.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_glow)
	for i in 19:
		var theta := i*2.4
		var ray := Vector3(cos(theta),sin(theta),0)
		var spot := centre + ray*(.04+(.36+.24*sin(i*7.1))*v) + Vector3.DOWN*.24*v*v
		var normal := Vector3(-ray.y,ray.x,0)*.017*(1-v)
		_burst.surface_set_color(Color("ffb438") if i%2 else Color("fff9c1"))
		_burst.surface_add_vertex(spot-normal)
		_burst.surface_add_vertex(spot+normal)
		_burst.surface_add_vertex(spot+ray*.21*(1-v))
	_burst.surface_end()
