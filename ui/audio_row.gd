@tool
extends Control

@export_enum("music", "sfx") var channel := "music"
@onready var slider: HSlider = $Slider
@onready var mute: Button = $Mute

const GOLD := Color("f7bd66")
const CREAM := Color("ffedc0")
const DIM := Color("95869a")

func _ready() -> void:
	$Title.text = "Музыка" if channel == "music" else "Звуки"
	slider.draw.connect(_draw_slider)
	mute.draw.connect(_draw_icon)
	slider.queue_redraw()
	mute.queue_redraw()
	if not Engine.is_editor_hint():
		slider.value_changed.connect(_change_level)
		slider.drag_ended.connect(_preview)
		mute.toggled.connect(_toggle)

func refresh() -> void:
	var mixer = get_node("/root/GameAudio")
	slider.set_value_no_signal(mixer.level(channel))
	mute.set_pressed_no_signal(mixer.muted(channel))
	$Percent.text = "%d%%" % slider.value
	$Percent.modulate = DIM if mute.button_pressed else Color.WHITE
	var action := "Включить" if mute.button_pressed else "Отключить"
	mute.tooltip_text = action + (" музыку" if channel == "music" else " звуки")
	slider.queue_redraw()
	mute.queue_redraw()

func _change_level(value: float) -> void:
	get_node("/root/GameAudio").set_level(channel, int(value))
	refresh()

func _toggle(off: bool) -> void:
	get_node("/root/GameAudio").set_muted(channel, off)
	refresh()
	_preview(not off)

func _preview(changed: bool) -> void:
	if changed and channel == "sfx" and not mute.button_pressed and slider.value > 0:
		get_node("/root/GameAudio").play_effect("block")

func _draw_slider() -> void:
	var a := Vector2(12, slider.size.y / 2)
	var b := Vector2(slider.size.x - 12, a.y)
	var handle := a.lerp(b, slider.ratio)
	var color := DIM if mute.button_pressed else GOLD
	slider.draw_line(a, b, Color("504050"), 8, true)
	slider.draw_line(a, handle, color, 6, true)
	slider.draw_set_transform(handle, PI / 4)
	slider.draw_rect(Rect2(-9,-9,18,18), Color("180f18"))
	slider.draw_rect(Rect2(-8,-8,16,16), color)
	slider.draw_rect(Rect2(-5,-5,10,10), Color("4d2d31"))
	slider.draw_rect(Rect2(-3,-3,6,6), CREAM)
	if slider.has_focus() or slider.get_rect().has_point(get_local_mouse_position()):
		slider.draw_rect(Rect2(-10,-10,20,20), CREAM, false, 1, true)

func _draw_icon() -> void:
	var center := mute.size / 2
	var color := DIM if mute.button_pressed else GOLD
	var hover := mute.is_hovered() or mute.has_focus()
	mute.draw_circle(center, 25, Color("44303a") if hover else Color("302231"), true, -1, true)
	mute.draw_circle(center, 25, CREAM if hover else color, false, 1.5, true)
	mute.draw_set_transform(center)
	if channel == "music":
		for point in [Vector2(-7, 9), Vector2(7, 6)]:
			mute.draw_circle(point, 4.5, color, true, -1, true)
			mute.draw_line(point + Vector2(3,0), point + Vector2(3,-18), color, 3, true)
		mute.draw_line(Vector2(-5,-8), Vector2(11,-11), color, 5, true)
	else:
		mute.draw_colored_polygon(PackedVector2Array([Vector2(-13,-5),Vector2(-8,-5),
			Vector2(0,-12),Vector2(0,12),Vector2(-8,5),Vector2(-13,5)]), color)
		for r in [8,14]:
			mute.draw_arc(Vector2.ZERO, r, -0.8, 0.8, 16, color, 2.5, true)
	if mute.button_pressed:
		mute.draw_line(Vector2(-14,14), Vector2(14,-14), Color("180f18"), 6, true)
		mute.draw_line(Vector2(-14,14), Vector2(14,-14), Color("ff7060"), 3, true)
