extends Control

signal play_requested
signal bot_requested(difficulty: int)

func _ready() -> void:
	$Play.pressed.connect(play_requested.emit)
	$PlayBot.pressed.connect(_open_difficulty)
	var levels := [$Difficulty/Easy, $Difficulty/Medium, $Difficulty/Hard]
	for i in levels.size():
		levels[i].pressed.connect(_start_bot.bind(i))
	$Difficulty/Back.pressed.connect(_close_difficulty)
	$Settings.pressed.connect(_open_settings)
	$AudioSettings.hidden.connect(_return_to_menu)

func _show_choices(enabled: bool) -> void:
	for item in [$Play, $PlayBot, $Settings, $Controls, $Subtitle]:
		item.visible = enabled

func _open_difficulty() -> void:
	_show_choices(false)
	$Difficulty.show()
	$Difficulty/Medium.grab_focus()

func _close_difficulty() -> void:
	$Difficulty.hide()
	_show_choices(true)
	$PlayBot.grab_focus()

func _start_bot(difficulty: int) -> void:
	$Difficulty.hide()
	_show_choices(true)
	bot_requested.emit(difficulty)

func _unhandled_input(event: InputEvent) -> void:
	if $Difficulty.is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		_close_difficulty()
		get_viewport().set_input_as_handled()

func _open_settings() -> void:
	_show_choices(false)
	$AudioSettings.open()

func _return_to_menu() -> void:
	_show_choices(true)
	$Settings.grab_focus()
