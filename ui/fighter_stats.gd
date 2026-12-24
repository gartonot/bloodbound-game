@tool
extends Control

const Heraldry = preload("res://ui/heraldry.gd")
const GOLD := Color("dfa556")
const GLINT := Color("ffe0a1")
const BRONZE := Color("7a4a30")
const SHADOW := Color("180f18")
const BAR_WIDTH := 258.0
const SEGMENTS_WIDTH := 202.0
const HP_DURATION := 0.23
const FALL_DURATION := 0.42
const STAGGER := 0.065

@export var right_side := false:
	set(value):
		right_side = value
		if is_node_ready():
			_layout()

var _hp := 100
var _max_hp := 100
var _energy := 10
var _max_energy := 10
var _active := false
var _match_id := 0
var _shown_hp := 100.0
var _from_hp := 100.0
var _hp_time := HP_DURATION
# Negative ages keep the next crystals lit until their turn to break.
var _falling: Dictionary[int, float] = {}


func _ready() -> void:
	set_process(false)
	_layout()


func _layout() -> void:
	$Title.position.x = 337 if right_side else 76
	$Effects.layout_direction = Control.LAYOUT_DIRECTION_RTL if right_side else Control.LAYOUT_DIRECTION_LTR
	queue_redraw()


func update_stats(game, s, i: int) -> void:
	_active = s.actor == i + 1
	_max_hp = game.hero(i).max_hp
	_max_energy = game.hero(i).max_stamina
	if _match_id != game.get_instance_id():
		_match_id = game.get_instance_id()
		_falling.clear()
		_shown_hp = s.hp[i]
		_hp_time = HP_DURATION
		_energy = s.stamina[i]
	elif _hp != s.hp[i]:
		_from_hp = _shown_hp
		_hp_time = 0.0
	if _max_energy <= 16:
		for slot in range(_energy - 1, s.stamina[i] - 1, -1):
			_falling[slot] = -STAGGER * (_energy - 1 - slot)
	_hp = s.hp[i]
	_energy = s.stamina[i]
	set_process(_hp_time < HP_DURATION or not _falling.is_empty())
	$Effects.refresh(game, s, i)
	queue_redraw()


func _process(delta: float) -> void:
	_hp_time = minf(_hp_time + delta, HP_DURATION)
	_shown_hp = lerpf(_from_hp, _hp, 1.0 - pow(1.0 - _hp_time / HP_DURATION, 2))
	for slot in _falling.keys():
		_falling[slot] += delta
		if _falling[slot] >= FALL_DURATION:
			_falling.erase(slot)
	set_process(_hp_time < HP_DURATION or not _falling.is_empty())
	queue_redraw()


func _draw() -> void:
	# Mirror the ornament, keeping both players' values readable left to right.
	if right_side:
		draw_set_transform(Vector2(524, 0), 0, Vector2(-1, 1))
	_frame()
	draw_set_transform(Vector2.ZERO)
	_shield(Vector2(485 if right_side else 39, 44))
	_bars(73 if right_side else 193)


func _frame() -> void:
	var plate := PackedVector2Array([
		Vector2(43,15), Vector2(464,15), Vector2(471,22), Vector2(478,22),
		Vector2(485,33), Vector2(476,42), Vector2(485,51), Vector2(478,62),
		Vector2(471,62), Vector2(464,69), Vector2(43,69), Vector2(43,15)])
	draw_polyline(plate, SHADOW, 5, true)
	draw_colored_polygon(plate, Color("191319f7"))
	draw_polyline(plate, BRONZE, 3, true)
	draw_polyline(plate, GLINT if _active else GOLD, 1.2, true)
	draw_line(Vector2(76,18), Vector2(461,18), Color("574036"), 1)
	draw_line(Vector2(76,66), Vector2(461,66), Color("574036"), 1)
	draw_line(Vector2(84,55), Vector2(179,55), GOLD, 1.4, true)
	draw_line(Vector2(466,32), Vector2(486,42), GOLD, 1.5, true)
	draw_line(Vector2(486,42), Vector2(519,42), GOLD, 1.5, true)
	for point in [Vector2(84,55), Vector2(179,55), Vector2(131,55), Vector2(519,42)]:
		var large: bool = point.x == 131 or point.x == 519
		draw_circle(point, 4.5 if large else 2, GLINT, true, -1, true)
		if large:
			draw_circle(point, 2.6, Color("589bfd" if not right_side else "e74043") if _active else BRONZE)


func _shield(center: Vector2) -> void:
	draw_set_transform(center)
	var outline := PackedVector2Array([
		Vector2(0,-36), Vector2(12,-32), Vector2(23,-31), Vector2(31,-32),
		Vector2(30,6), Vector2(28,14), Vector2(23,21), Vector2(0,38),
		Vector2(-23,21), Vector2(-28,14), Vector2(-30,6), Vector2(-31,-32),
		Vector2(-23,-31), Vector2(-12,-32), Vector2(0,-36)])
	draw_polyline(outline, SHADOW, 8, true)
	draw_colored_polygon(outline, Color("780e1b" if right_side else "102764"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,-35),Vector2(0,37),Vector2(-23,21),
		Vector2(-28,14),Vector2(-30,6),Vector2(-31,-32),Vector2(-12,-32)]), Color("ffffff0e"))
	draw_polyline(outline, BRONZE, 5, true)
	draw_polyline(outline, GOLD, 2.6, true)
	draw_polyline(outline, GLINT, 0.85, true)
	for shape in Heraldry.polygons(right_side):
		var emblem := PackedVector2Array()
		for p in shape:
			emblem.append((p - Vector2(0.5,0.5)) * Vector2(44,47) - Vector2(0,2))
		draw_colored_polygon(emblem, GOLD)
		emblem.append(emblem[0])
		draw_polyline(emblem, GOLD, 0.7, true)
	draw_set_transform(Vector2.ZERO)


func _bars(x: float) -> void:
	var ratio := clampf(_shown_hp / maxi(_max_hp, 1), 0, 1)
	draw_set_transform(Vector2(x, 22))
	var bar := _bevel(BAR_WIDTH, 18)
	draw_colored_polygon(bar, Color("30212a"))
	draw_polyline(bar, Color("89614b"), 2, true)
	if ratio > 0:
		draw_set_transform(Vector2(x + 3, 31))
		_draw_health_fill(ratio)
	# Above 16 units the individual facets would be narrower than their bevels.
	if _max_energy > 16:
		draw_set_transform(Vector2(x + 3, 49))
		draw_colored_polygon(_bevel(181, 12), Color("43302a"))
		if _energy > 0:
			draw_colored_polygon(_bevel(181.0 * _energy / _max_energy, 12), Color("f49a12"))
	for i in (_max_energy if _max_energy <= 16 else 0):
		var step := SEGMENTS_WIDTH / _max_energy
		draw_set_transform(Vector2(x + 3 + step * i, 49))
		var w := step - 2
		var cut := minf(6, w / 3)
		var pip := PackedVector2Array([Vector2(0,8), Vector2(cut,0), Vector2(w-2,0),
			Vector2(w,4), Vector2(w-cut,12), Vector2(2,12), Vector2(0,8)])
		var lit: bool = i < _energy or _falling.get(i, 0.0) < 0.0
		draw_colored_polygon(pip, Color("f49a12" if lit else "43302a"))
		draw_polyline(pip, GLINT if lit else Color("835934"), 1.1, true)
		if lit:
			draw_line(Vector2(cut,3), Vector2(w - 2,3), Color("ffd444"), 3, true)
		if i in _falling and _falling[i] >= 0:
			_shatter(Vector2(x + 3 + step * i, 49), pip, _falling[i] / FALL_DURATION)
	draw_set_transform(Vector2.ZERO)
	_amount(Vector2(x + BAR_WIDTH - 9, 37), "%d/%d" % [roundi(_shown_hp), _max_hp])
	_amount(Vector2(x + BAR_WIDTH - 9, 61), "%d/%d" % [_energy, _max_energy])


func _draw_health_fill(ratio: float) -> void:
	# Clip the fixed bevel at the current HP instead of scaling its corners.
	const WIDTH := BAR_WIDTH - 6.0
	const HALF := 7.0
	var end := WIDTH * ratio
	var edge := PackedVector2Array([Vector2.ZERO])
	if end > HALF:
		edge.append(Vector2(HALF, -HALF))
	if end > WIDTH - HALF:
		edge.append(Vector2(WIDTH - HALF, -HALF))
	edge.append(Vector2(end, -minf(HALF, minf(end, WIDTH - end))))
	if end < WIDTH:
		edge.append(Vector2(end, 0))
	draw_colored_polygon(edge, Color("ff4035"))
	for i in edge.size():
		edge[i].y = -edge[i].y
	draw_colored_polygon(edge, Color("c91522"))
	if end > HALF:
		draw_line(Vector2(HALF, -6), Vector2(minf(end, WIDTH - HALF), -6), Color("ff8d69"), 1)


func _shatter(origin: Vector2, pip: PackedVector2Array, t: float) -> void:
	# Split the actual hexagon into six facets, rotating each about its centroid.
	var center := (pip[0] + pip[3]) * 0.5
	var alpha := 1.0 - smoothstep(0.25, 1.0, t)
	for k in 6:
		var a := pip[k]
		var b := pip[k + 1]
		var pivot := (a + b + center) / 3.0
		var drift := (pivot - center) * (2.8 * t)
		var fall := Vector2(0, 12.0 * t + 68.0 * t * t)
		draw_set_transform(origin + pivot + drift + fall, t * (3.6 if k % 2 else -4.2))
		var shard := PackedVector2Array([a - pivot, b - pivot, center - pivot])
		var tint := Color("ffdb50") if k < 3 else Color("f79817")
		draw_colored_polygon(shard, Color(tint, alpha))
		draw_line(shard[0], shard[1], Color(GLINT, alpha), 1.2, true)


func _bevel(width: float, height: float) -> PackedVector2Array:
	var cut := minf(height / 2, width / 3)
	return PackedVector2Array([Vector2(0,height/2),Vector2(cut,0),Vector2(width-cut,0),
		Vector2(width,height/2),Vector2(width-cut,height),Vector2(cut,height),Vector2(0,height/2)])


func _amount(at: Vector2, value: String) -> void:
	var font := get_theme_default_font()
	at.x -= font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, SHADOW)
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("fff1d1"))
