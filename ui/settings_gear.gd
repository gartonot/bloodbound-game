@tool
extends Button

func _draw() -> void:
	var center := size * 0.5
	var active := is_hovered() or has_focus()
	var gold := Color("ffe2a5") if active else Color("f0bd71")
	var face := Color("47303b") if active else Color("282331")
	draw_circle(center, 29, face, true, -1, true)
	draw_circle(center, 29, gold if active else Color("ae8052"), false, 1.5, true)
	if has_focus():
		draw_circle(center, 32, gold, false, 1.0, true)
	var gear := PackedVector2Array()
	var radius := 17.0 if is_pressed() else 19.0
	for tooth in 8:
		var angle := tooth * TAU / 8.0
		for point in [Vector2(-0.24, 0.76), Vector2(-0.15, 1), Vector2(0.15, 1), Vector2(0.24, 0.76)]:
			gear.append(center + Vector2.from_angle(angle + point.x) * radius * point.y)
	draw_colored_polygon(gear, gold)
	gear.append(gear[0])
	draw_polyline(gear, gold, 0.9, true)
	draw_circle(center, radius * 0.37, face, true, -1, true)
