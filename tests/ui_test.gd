extends SceneTree

const PANELS := ["LeftArsenal", "RightArsenal"]
const BUTTONS := ["Light", "Medium", "Heavy", "Defend", "Pray"]

func _initialize():
	run.call_deferred()

func run():
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if not press(main,"Играть вдвоём"):
		return
	var ui = main.get_node("Battle")
	if ui.get_node("PlayerTwo/Title").text != "Игрок 2" or ui.get_node("BattleLog/Latest").text != "":
		push_error("Incorrect scene preview reset")
		quit(1)
		return
	var light = ui.get_node("LeftArsenal/Light")
	light.position += Vector2(4, 3)
	var saved_position = light.position
	if not check_intro(ui):
		return
	var saved_global: Vector2 = light.global_position
	for turn in 24:
		if ui.s.phase == "over":
			break
		var actor: int = 1 + turn % 2
		if not check_panels(ui, actor):
			return
		var before: Dictionary = ui.s.duplicate(true)
		ui.get_node(PANELS[2 - actor] + "/Light").pressed.emit()
		if ui.s != before:
			push_error("The inactive player started an attack")
			quit(1)
			return
		if not press(ui,"Ударить"):
			return
		ui.trial.started = Time.get_ticks_msec() - 240
		var event := InputEventKey.new()
		event.pressed = true
		event.keycode = KEY_SPACE
		ui._input(event)
		if ui.s.phase != "qte":
			quit(1)
			return
		if not check_panels(ui, 0):
			return
		if turn == 0:
			# Let the newly visible QTE container finish arranging its children.
			await process_frame
			var panel: Rect2 = ui.trial.get_global_rect()
			var title: Rect2 = ui.trial.get_node("Instruction").get_global_rect()
			var timer := ui.trial.get_node("QTE/Timer") as Control
			var ring := timer.get_global_rect()
			if not timer.is_visible_in_tree() or not panel.encloses(ring) or ring.position.y < title.end.y \
					or absf(ring.get_center().x - panel.get_center().x) > 0.5:
				push_error("QTE timer %s must be centered inside %s below %s" % [ring, panel, title])
				quit(1)
				return
			ui.get_node("PauseButton").pressed.emit()
			if not paused or not ui.get_node("Pause").visible:
				quit(1)
				return
			var start: int = ui.trial.started
			if not check_pause_audio(ui):
				quit(1)
				return
			ui.get_node("Pause")._paused_at -= 3500
			if not press(ui,"Продолжить") or paused or ui.trial.started < start + 3500:
				quit(1)
				return
			ui.trial.started = start
		event.physical_keycode = OS.find_keycode_from_string(ui.s.qteKey)
		event.keycode = event.physical_keycode
		ui._input(event)
		if not check_panels(ui, 0, false):
			return
		ui.get_node("Arena").advance(1.2)
		await process_frame
	if ui.s.winner != 1 or not press(ui,"Реванш") or ui.s.hp != [100,100]:
		quit(1)
		return
	if not check_intro(ui):
		return
	if light.position != saved_position or not saved_global.is_equal_approx(light.global_position):
		push_error("Rematch moved the edited action card")
		quit(1)
		return
	if not check_panels(ui, 1) or not press(ui,"Защита"):
		return
	if not check_panels(ui, 2):
		return
	if not ui.get_node("RightArsenal/Defend").disabled or not ui.get_node("RightArsenal/Pray").disabled:
		push_error("A forced attack still allows defense or prayer")
		quit(1)
		return
	if not press(ui,"Ударить"):
		return
	ui.submit({"id":"windup","pos":0.5})
	ui.submit({"id":"qte","ms":200,"key":ui.s.qteKey})
	ui._process(.25)
	ui.submit({"id":"block","pos":1.0})
	if not check_panels(ui, 0, false):
		return
	ui.get_node("Arena").advance(1.2)
	if not check_panels(ui, 1):
		return
	if ui.s.hp != [100,100] or not press(ui,"Молитва") or not press(ui,"В бой"):
		quit(1)
		return
	if not check_panels(ui, 2):
		return
	ui.get_node("PauseButton").pressed.emit()
	if light.position != saved_position or not light.is_visible_in_tree() or not press(ui,"В меню") or paused:
		quit(1)
		return
	await process_frame
	if not main.get_node("Menu").visible or main.has_node("Battle"):
		quit(1)
		return
	print("Bloodbound UI passed: intro, both arsenals, duel, pause audio, rematch, defense, prayer, layout, return to menu")
	quit()

func check_pause_audio(ui) -> bool:
	var pause := ui.get_node("Pause") as Control
	var settings := pause.get_node("AudioSettings") as Control
	var mixer = root.get_node("GameAudio")
	var start: int = ui.trial.started
	for use_escape in [false, true]:
		var open := pause.get_node("Settings") as Button
		if not open.is_visible_in_tree() or open.disabled or not open.can_process():
			push_error("Audio settings unavailable during pause")
			return false
		open.pressed.emit()
		if not paused or not settings.is_visible_in_tree() or ui.trial.can_process():
			push_error("Opening audio settings should keep the QTE paused")
			return false
		for row in ["Music", "Sfx"]:
			var slider := settings.get_node("Panel/%s/Slider" % row) as HSlider
			if not slider.is_visible_in_tree() or not slider.can_process() or not slider.editable \
					or slider.value != mixer.level(row.to_lower()):
				push_error("Unavailable or stale audio slider: " + row)
				return false
		if use_escape:
			var escape := InputEventKey.new()
			escape.keycode = KEY_ESCAPE
			escape.pressed = true
			root.push_input(escape)
		else:
			if not press(settings, "Назад"):
				return false
		if settings.visible or not paused or not pause.visible or ui.s.phase != "qte" or ui.trial.started != start:
			push_error("Closing audio settings should return to pause without advancing the QTE")
			return false
	return true

func check_intro(ui) -> bool:
	var arena = ui.get_node("Arena")
	var heading = ui.get_node("Heading")
	var before: Dictionary = ui.s.duplicate(true)
	var header := ["PlayerOne", "PlayerTwo", "PauseButton"]
	var samples := {}
	var elapsed := 0.0
	for time in [0.0, 0.35, 0.77, 1.32, 1.80]:
		arena.advance(time - elapsed)
		elapsed = time
		samples[time] = {}
		for path in header + PANELS:
			var panel := ui.get_node(path) as Control
			var delay := 0.11 if path in header else 0.50
			if panel.is_visible_in_tree() != (time > delay):
				push_error("Unexpected visibility of %s at %s s" % [path, time])
				quit(1)
				return false
			samples[time][path] = panel.position.y
		if time < 1.80:
			ui.submit({"id":"light"})
			if ui.s != before or heading.is_visible_in_tree() != (time >= 1.32):
				push_error("Unexpected action or heading during intro at %s s" % time)
				quit(1)
				return false
		if time == 1.32 and not (heading.modulate.a > 0 and heading.modulate.a < 1):
			push_error("Turn heading should be fading in")
			quit(1)
			return false
	for path in header + PANELS:
		var top: bool = path in header
		var moving: float = samples[0.35 if top else 0.77][path]
		var settled: float = samples[0.77 if top else 1.32][path]
		if not (moving < settled if top else moving > settled) or not is_equal_approx(settled, samples[1.80][path]):
			push_error("Wrong slide direction or settling time for " + path)
			quit(1)
			return false
	if not heading.is_visible_in_tree() or not is_equal_approx(heading.modulate.a, 1.0):
		push_error("Turn heading did not finish fading in")
		quit(1)
		return false
	return true

func check_panels(ui, actor: int, require_visible := true) -> bool:
	var enabled := []
	if actor != 0:
		if ui.s.phase != "choose" or ui.s.actor != actor:
			push_error("Expected player %d to choose an action" % actor)
			quit(1)
			return false
		for option in ui.game.choices(ui.s):
			if not option.disabled:
				enabled.append(option.id)
	for i in PANELS.size():
		for button_name in BUTTONS:
			var path: String = PANELS[i] + "/" + button_name
			var button := ui.get_node_or_null(path) as Button
			var allowed: bool = actor == i + 1 and button_name.to_lower() in enabled
			if not button or (require_visible and not button.is_visible_in_tree()) or button.disabled == allowed:
				push_error("Unexpected visibility or availability: %s in %s" % [path, ui.s.phase])
				quit(1)
				return false
	return true

func press(ui, prefix):
	for node in ui.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and not node.disabled and node.text.begins_with(prefix):
			node.pressed.emit()
			return true
	push_error("Missing button " + prefix)
	quit(1)
	return false
