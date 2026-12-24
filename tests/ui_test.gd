extends SceneTree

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
	var light = ui.get_node("Actions/Light")
	light.position += Vector2(4, 3)
	var saved_position = light.position
	for turn in 24:
		if ui.s.phase == "over":
			break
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
		event.physical_keycode = OS.find_keycode_from_string(ui.s.qteKey)
		event.keycode = event.physical_keycode
		ui._input(event)
		await process_frame
	if ui.s.winner != 1 or not press(ui,"Реванш") or ui.s.hp != [100,100]:
		quit(1)
		return
	if not press(ui,"Защищаться") or not press(ui,"Ударить"):
		return
	ui.submit({"id":"windup","pos":0.5})
	ui.submit({"id":"qte","ms":200,"key":ui.s.qteKey})
	ui.submit({"id":"block","pos":1.0})
	if ui.s.hp != [100,100] or not press(ui,"Молить богов") or not press(ui,"В бой"):
		quit(1)
		return
	if light.position != saved_position or not light.is_visible_in_tree() or not press(ui,"В меню"):
		quit(1)
		return
	await process_frame
	if not main.get_node("Menu").visible or main.has_node("Battle"):
		quit(1)
		return
	print("Bloodbound UI passed: duel, rematch, defense, prayer, layout, return to menu")
	quit()

func press(ui, prefix):
	for node in ui.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and not node.disabled and node.text.begins_with(prefix):
			node.pressed.emit()
			return true
	push_error("Missing button " + prefix)
	quit(1)
	return false
