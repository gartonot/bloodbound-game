extends SceneTree
## Run the AI clock and arena synchronously, independent of rendering speed.

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var menu = main.get_node("Menu")
	menu.get_node("PlayBot").pressed.emit()
	menu.get_node("Difficulty/Back").pressed.emit()
	for difficulty in 3:
		if not menu.get_node("PlayBot").is_visible_in_tree():
			push_error("Bot menu was not restored")
			quit(1)
			return
		menu.get_node("PlayBot").pressed.emit()
		var level = menu.get_node("Difficulty/" + ["Easy", "Medium", "Hard"][difficulty])
		if not level.is_visible_in_tree() or level.disabled:
			push_error("Difficulty unavailable")
			quit(1)
			return
		level.pressed.emit()
		var ui = main.get_node("Battle")
		ui.get_node("Arena").advance(2.0)
		if ui.bot_difficulty != difficulty or not exercise_duel(ui, difficulty):
			push_error("Bot duel failed at difficulty %d, phase %s, actor %d" % [difficulty, ui.s.phase, ui.s.actor])
			quit(1)
			return
		if difficulty == 0:
			ui.get_node("PauseButton").pressed.emit()
			ui.get_node("Pause/BackToMenu").pressed.emit()
		else:
			if not finish_duel(ui):
				push_error("Victory actions unavailable after rematch")
				quit(1)
				return
			ui.get_node("Victory/BackToMenu").pressed.emit()
		await process_frame
		if paused or main.has_node("Battle") or not main.get_node("Menu").visible:
			push_error("Bot duel failed to return to the menu")
			quit(1)
			return
	print("Bot UI passed: all difficulties, control ownership, attack, defense, pause, rematch and menu")
	quit()


func exercise_duel(ui, difficulty: int) -> bool:
	# Defending forces the bot to attack, whatever strategy it picked.
	ui.submit({"id":"defend"})
	if ui.s.actor != 2 or ui.s.phase != "choose":
		return false
	for button in ui.get_node("RightArsenal").get_children():
		if button is Button and not button.disabled:
			push_error("A human can click the bot's cards")
			return false
	var before: Dictionary = ui.s.duplicate(true)
	ui.submit({"id":"light"})
	if ui.s != before or not wait_for_phase(ui, "windup"):
		return false
	ui.get_node("PauseButton").pressed.emit()
	ui._process(3.0)
	if not paused or ui.can_process() or ui.get_node("Arena").can_process() or ui.s.phase != "windup":
		push_error("Bot or arena still running in pause")
		return false
	ui.get_node("Pause/Resume").pressed.emit()
	if paused or not rejects_input(ui, KEY_SPACE, {"id":"windup","pos":0.5}):
		return false
	if not wait_for_phase(ui, "qte"):
		return false
	var key := OS.find_keycode_from_string(ui.s.qteKey)
	if not rejects_input(ui, key, {"id":"qte","key":ui.s.qteKey,"ms":100}):
		return false
	if not wait_for_phase(ui, "defend_windup") or ui.s.actor != 1:
		return false
	# The human defender still controls their block during the bot's turn.
	ui._process(3.0)
	if ui.s.phase != "defend_windup" or not ui.trial.is_processing():
		return false
	ui.submit({"id":"block","pos":1.0})
	ui.get_node("Arena").advance(1.2)
	if ui.s.hp[0] != 100 or ui.s.actor != 1 or ui.get_node("LeftArsenal/Light").disabled:
		return false

	# Finish the match, then verify both ownership and difficulty survive a rematch.
	if not finish_duel(ui):
		return false
	ui.get_node("Victory/Rematch").pressed.emit()
	ui.get_node("Arena").advance(2.0)
	if ui.bot_difficulty != difficulty or ui.s.hp != [100,100]:
		return false
	# Prepare a defending bot without relying on the probability of its strategy.
	ui.submit({"id":"pray"})
	ui._process(3.0)
	if ui.s.phase != "pray":
		return false
	ui.submit({"id":"continue"})
	if ui.game.play(ui.s, 2, {"id":"defend"}) == null:
		return false
	ui.render()
	attack(ui)
	if ui.s.phase != "defend_windup" or ui.s.actor != 2:
		return false
	ui._process(0.22)
	if not rejects_input(ui, KEY_SPACE, {"id":"block","pos":1.0}):
		return false
	if not wait_for_phase(ui, "choose") or ui.s.pendingDefense[1]:
		return false
	ui.get_node("Arena").advance(1.2)
	if ui.game.play(ui.s, 2, {"id":"pray"}) == null:
		return false
	ui.render()
	ui._process(1.0)
	if not ui.get_node("Prayer").visible or ui.s.phase != "pray":
		return false
	ui._process(1.6)
	return ui.s.phase == "choose" and ui.s.actor == 1 and not ui.get_node("Prayer").visible


func finish_duel(ui) -> bool:
	ui.s.hp[1] = 1
	attack(ui)
	ui.get_node("Arena").advance(1.2)
	for name in ["Rematch", "BackToMenu"]:
		var button: Button = ui.get_node_or_null("Victory/" + name)
		if not button or not button.is_visible_in_tree() or button.disabled:
			push_error("Missing or inactive victory button: " + name)
			return false
	return ui.s.winner == 1


func attack(ui) -> void:
	ui.submit({"id":"light"})
	ui.submit({"id":"windup","pos":0.5})
	ui.submit({"id":"qte","key":ui.s.qteKey,"ms":200})


func rejects_input(ui, key: Key, action: Dictionary) -> bool:
	var before: Dictionary = ui.s.duplicate(true)
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = key
	event.physical_keycode = key
	ui._input(event)
	ui.submit(action)
	if before != ui.s:
		push_error("Human input changed bot state during " + before.phase)
		return false
	return true


func wait_for_phase(ui, phase: String) -> bool:
	for frame in 300:
		if ui.s.phase == phase:
			return true
		ui._process(1.0 / 60)
		ui.get_node("Arena").advance(1.0 / 60)
	push_error("Bot timed out waiting for " + phase)
	return false
