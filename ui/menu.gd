extends Control

signal play_requested

func _ready() -> void:
	$Play.pressed.connect(play_requested.emit)
	$Settings.pressed.connect(_open_settings)
	$AudioSettings.hidden.connect(_return_to_menu)

func _open_settings() -> void:
	$Play.hide()
	$Settings.hide()
	$Controls.hide()
	$Subtitle.hide()
	$AudioSettings.open()

func _return_to_menu() -> void:
	$Play.show()
	$Settings.show()
	$Controls.show()
	$Subtitle.show()
	$Settings.grab_focus()
