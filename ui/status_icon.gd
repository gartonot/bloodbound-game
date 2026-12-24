extends Control
## Small heraldic medallion. The sign keeps the status readable without colour.

const INK := Color("140f1b")
const GOLD := Color("ffdf91")
const BRONZE := Color("c57d3b")
const STEEL := Color("e8f3ff")
const BLOOD := Color("ff5258")

var _id: String
var _negative: bool

func setup(id: String, negative: bool) -> void:
	_id = id
	_negative = negative
	custom_minimum_size = Vector2(36, 36)
	size_flags_horizontal = SIZE_SHRINK_CENTER
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_PASS
	queue_redraw()

func _draw() -> void:
	var rim := Color("ff6561") if _negative else Color("65ebaf")
	var center := size * 0.5
	draw_circle(center, 17.5, INK, true, -1, true)
	draw_circle(center, 15.5, rim, false, 2, true)
	draw_circle(center, 13.5, Color("40202e") if _negative else Color("133137"), true, -1, true)
	draw_arc(center, 15.5, PI * 1.1, PI * 1.7, 20, Color("ffefc4"), 1, true)
	draw_set_transform(center)
	_symbol()
	draw_set_transform(center + Vector2(11, 11))
	draw_circle(Vector2.ZERO, 6.7, INK, true, -1, true)
	draw_circle(Vector2.ZERO, 5.5, rim, true, -1, true)
	draw_line(Vector2(-3.2, 0), Vector2(3.2, 0), INK, 2, true)
	if not _negative:
		draw_line(Vector2(0, -3.2), Vector2(0, 3.2), INK, 2, true)

func _shape(points: PackedVector2Array, colour: Color) -> void:
	draw_colored_polygon(points, colour)
	points.append(points[0])
	draw_polyline(points, colour, 0.8, true)

func _sword(angle: float) -> void:
	draw_set_transform(size * 0.5, angle)
	_shape([Vector2(0,-12), Vector2(2,-8), Vector2(1,5), Vector2(-1,5), Vector2(-2,-8)], STEEL)
	draw_line(Vector2(-4,5), Vector2(4,5), GOLD, 2, true)
	draw_line(Vector2(0,6), Vector2(0,10), BRONZE, 2, true)
	draw_circle(Vector2(0,10), 1.5, GOLD, true, -1, true)

func _symbol() -> void:
	match _id:
		"bloodsucker":
			_shape([Vector2(-10,-6), Vector2(10,-6), Vector2(6,4), Vector2(4,-3),
				Vector2(-4,-3), Vector2(-6,4)], STEEL)
			draw_circle(Vector2(0,6), 3, BLOOD, true, -1, true)
			_shape([Vector2(0,0), Vector2(-2,5), Vector2(2,5)], BLOOD)
		"ironskin":
			_shape([Vector2(-8,-4), Vector2(-5,-9), Vector2(5,-9), Vector2(8,-4),
				Vector2(7,6), Vector2(0,10), Vector2(-7,6)], STEEL)
			draw_line(Vector2(-7,-4), Vector2(7,-4), BRONZE, 2, true)
			draw_line(Vector2(-7,-1), Vector2(7,-1), INK, 2, true)
			for x in [-3, 0, 3]:
				draw_line(Vector2(x,2), Vector2(x,6), INK, 1.3, true)
		"thrifty":
			_shape([Vector2(-1,-10), Vector2(7,-10), Vector2(1,-2), Vector2(7,-2),
				Vector2(-6,11), Vector2(-2,1), Vector2(-8,1)], GOLD)
		"executioner":
			draw_line(Vector2(-7,9), Vector2(4,-10), BRONZE, 3.5, true)
			_shape([Vector2(-4,-10), Vector2(3,-7), Vector2(10,-4), Vector2(6,4),
				Vector2(1,-3), Vector2(-8,-3)], STEEL)
			draw_circle(Vector2(1,-5), 2, GOLD, true, -1, true)
		"sadist":
			_shape([Vector2(-11,0), Vector2(-4,-5), Vector2(4,-5), Vector2(11,0),
				Vector2(4,5), Vector2(-4,5)], GOLD)
			draw_circle(Vector2.ZERO, 4.5, BLOOD, true, -1, true)
			draw_line(Vector2(0,-3), Vector2(0,3), INK, 2, true)
		"parrier":
			_sword(-PI / 4)
			_sword(PI / 4)
		"heavyhand":
			draw_circle(Vector2(0,-6), 4, STEEL, false, 2, true)
			_shape([Vector2(-6,-3), Vector2(6,-3), Vector2(9,7), Vector2(-9,7)], STEEL)
			draw_line(Vector2(0,-2), Vector2(0,4), INK, 2, true)
			draw_polyline([Vector2(-3,1), Vector2(0,4), Vector2(3,1)], INK, 2, true)
		"drunk":
			_shape([Vector2(-8,-8), Vector2(8,-8), Vector2(6,-1), Vector2(0,4), Vector2(-6,-1)], GOLD)
			_shape([Vector2(-5,-5), Vector2(5,-5), Vector2(4,-2), Vector2(0,1), Vector2(-4,-2)], BLOOD)
			draw_line(Vector2(0,2), Vector2(0,8), GOLD, 2, true)
			draw_line(Vector2(-5,8), Vector2(5,8), GOLD, 2, true)
		"bloodcurse":
			draw_circle(Vector2(0,-2), 8.5, STEEL, true, -1, true)
			draw_rect(Rect2(-5,3,10,5), STEEL)
			for x in [-3.5, 3.5]:
				draw_circle(Vector2(x,-2), 2.6, INK, true, -1, true)
				draw_line(Vector2(x/2,5), Vector2(x/2,8), INK, 1.5, true)
		"stunned":
			for i in 3:
				var c := Vector2.UP.rotated(i * TAU / 3) * 6.5
				var points := PackedVector2Array()
				for j in 10:
					points.append(c + Vector2.UP.rotated(j * PI / 5) * (2 if j % 2 else 5))
				_shape(points, GOLD)
		"blood":
			draw_circle(Vector2(0,2), 7, BLOOD, true, -1, true)
			_shape([Vector2(0,-11), Vector2(-6,-1), Vector2(6,-1)], BLOOD)
			draw_arc(Vector2(0,2), 4.5, PI * 0.6, PI, 10, STEEL, 1.5, true)
		"defense":
			_shape([Vector2(-8,-7), Vector2(0,-10), Vector2(8,-7), Vector2(7,3),
				Vector2(0,10), Vector2(-7,3)], GOLD)
			_shape([Vector2(0,-7), Vector2(5,-5), Vector2(4,2), Vector2(0,6)], BRONZE)
		"parry_bonus":
			_sword(0)
