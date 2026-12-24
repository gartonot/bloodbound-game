@tool
extends Button

@export_range(1, 3) var rank := 1:
	set(value):
		rank = value
		queue_redraw()

func _draw() -> void:
	var tint: Color = [Color("7ce2b2"), Color("ffd085"), Color("ff7967")][rank - 1]
	for sign_x in [-1, 1]:
		var end: float = size.x * 0.5 + sign_x * 62
		draw_line(Vector2(end, 64), Vector2(end - sign_x * 27, 64), Color("86613f"), 1, true)
	for i in 3:
		draw_set_transform(Vector2(size.x * 0.5 + (i - 1) * 18, 64), PI / 4)
		var diamond := Rect2(-4.5, -4.5, 9, 9)
		draw_rect(diamond, tint if i < rank else Color("14121e"), true, -1, true)
		draw_rect(diamond, Color("ffecb9") if i < rank else Color("896443"), false, 1, true)
