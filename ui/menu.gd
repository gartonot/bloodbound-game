extends Control

signal play_requested

func _ready() -> void:
	$Play.pressed.connect(play_requested.emit)
