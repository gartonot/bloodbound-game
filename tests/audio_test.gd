extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var mixer = root.get_node("GameAudio")
	# Use a separate settings file so a test never changes player preferences.
	mixer.settings_path = "user://audio-test-%s.cfg" % OS.get_process_id()
	var menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	menu.get_node("Settings").pressed.emit()
	var panel = menu.get_node("AudioSettings/Panel")
	var music = panel.get_node("Music")
	var sfx = panel.get_node("Sfx")
	var ok: bool = panel.is_visible_in_tree() and not menu.get_node("Play").visible
	music.mute.button_pressed = false
	sfx.mute.button_pressed = false
	music.slider.value = 32
	sfx.slider.value = 78
	ok = ok and mixer.level("music") == 32 and mixer.level("sfx") == 78
	ok = ok and mixer._music.stream.loop and mixer._music.stream.get_length() > 50
	music.mute.button_pressed = true
	ok = ok and mixer.muted("music") and mixer._music.volume_linear < 0.0001
	for id in ["windup", "swing", "hit", "guard", "block", "dodge", "blessing"]:
		mixer.play_effect(id, 0.9)
		var player = mixer._effects[id]
		ok = ok and player.stream.get_length() > 0 and is_equal_approx(player.volume_linear, 0.78)
		ok = ok and is_equal_approx(player.pitch_scale, 0.9)
	sfx.mute.button_pressed = true
	music.mute.button_pressed = false
	ok = ok and mixer._effects.hit.volume_linear < 0.0001 and mixer._music.volume_linear > 0
	mixer._save_timer.stop()
	mixer._save()
	mixer._levels["music"] = 11
	mixer._muted["sfx"] = false
	mixer._load_settings()
	ok = ok and mixer.level("music") == 32 and mixer.muted("sfx") and mixer.level("sfx") == 78
	panel.get_node("Back").pressed.emit()
	ok = ok and menu.get_node("Play").visible and not panel.is_visible_in_tree()
	var battle = load("res://scenes/battle.tscn").instantiate()
	root.add_child(battle)
	battle.get_node("Arena").advance(2.0)
	battle.get_node("PauseButton").pressed.emit()
	battle.get_node("Pause/Settings").pressed.emit()
	var controls = battle.get_node("Pause/AudioSettings/Panel")
	ok = ok and paused and controls.get_node("Music/Slider").value == 32
	controls.get_node("Music/Slider").value = 51
	controls.get_node("Sfx/Mute").button_pressed = false
	ok = ok and paused and mixer.level("music") == 51 and not mixer.muted("sfx")
	controls.get_node("Back").pressed.emit()
	battle.get_node("Pause/Resume").pressed.emit()
	battle.submit({"id":"pray"})
	ok = ok and not paused and battle.s.phase == "pray" and is_equal_approx(mixer._effects.blessing.pitch_scale, 1.0)
	mixer._save_timer.stop()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(mixer.settings_path))
	if not ok:
		push_error("Audio controls or persistence failed")
	else:
		print("Audio passed: loop, seven cues, levels, mute, persistence, pause and prayer")
	quit(0 if ok else 1)
