extends ColorRect

var _paused_at := 0

func _ready() -> void:
	$Resume.pressed.connect(toggle)
	$Settings.pressed.connect(_open_settings)
	$AudioSettings.hidden.connect(_return_to_pause)
	$BackToMenu.pressed.connect(_menu)
	$"../PauseButton".pressed.connect(toggle)

func _open_settings() -> void:
	for item in [$Label, $Resume, $Settings, $BackToMenu]:
		item.hide()
	$AudioSettings.open()

func _return_to_pause() -> void:
	for item in [$Label, $Resume, $Settings, $BackToMenu]:
		item.show()
	$Settings.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if not $AudioSettings.visible and event.is_action_pressed("ui_cancel"):
		toggle()
		get_viewport().set_input_as_handled()

func toggle() -> void:
	if visible:
		$"../Trial".started += Time.get_ticks_msec() - _paused_at
	else:
		_paused_at = Time.get_ticks_msec()
	visible = not visible
	get_tree().paused = visible

func _menu() -> void:
	toggle()
	get_parent()._exit_battle()

func _exit_tree() -> void:
	if visible:
		get_tree().paused = false
