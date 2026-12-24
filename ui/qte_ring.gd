@tool
extends Control
## Same 95:10 radius/stroke ratio and twelve o'clock origin as the web SVG.
@export_range(0.0, 1.0) var remaining := 1.0:
	set(value):
		remaining = clampf(value, 0.0, 1.0)
		queue_redraw()
@export var track_color := Color("333333")
@export var countdown_color := Color("99ccff")
var _result := Color.TRANSPARENT

func reset() -> void:
	_result = Color.TRANSPARENT
	remaining = 1.0
	$Key.add_theme_color_override("font_color", Color.WHITE)

func show_result(success: bool) -> void:
	_result = Color("4caf50") if success else Color("e53935")
	$Key.add_theme_color_override("font_color", _result)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var unit := minf(size.x, size.y) / 220.0
	var radius := 95.0 * unit
	var width := 10.0 * unit
	var start := -PI * .5
	var finish := start + TAU * remaining
	var tint := countdown_color if _result.a == 0.0 else _result
	draw_arc(center, radius, 0, TAU, 128, track_color, width, true)
	if remaining > 0:
		draw_arc(center, radius, start, finish, 128, tint, width, true)
		for angle in [start, finish]:
			draw_circle(center + Vector2.from_angle(angle)*radius, width*.5, tint, true, -1, true)
