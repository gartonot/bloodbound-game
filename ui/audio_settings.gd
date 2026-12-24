extends ColorRect

func _ready() -> void:
	$Panel/Back.pressed.connect(hide)

func open() -> void:
	$Panel/Music.refresh()
	$Panel/Sfx.refresh()
	show()
	$Panel/Music/Slider.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()
