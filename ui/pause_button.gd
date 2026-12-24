@tool
extends Button

func _ready() -> void:
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)

func _draw() -> void:
	var c := size * .5
	var gold := Color("ffe299") if is_hovered() else Color("d6a55f")
	for layer in [[28, Color("422334")], [26, gold], [24, Color("211722")], [21, Color("392530") if is_hovered() else Color("2b2027")]]:
		var r: int = layer[0]
		draw_colored_polygon(PackedVector2Array([c+Vector2.UP*r, c+Vector2.RIGHT*r, c+Vector2.DOWN*r, c+Vector2.LEFT*r]), layer[1])
	for x in [-6, 2]:
		draw_rect(Rect2(c+Vector2(x,-9),Vector2(4,18)),Color("ffe1a2"))
