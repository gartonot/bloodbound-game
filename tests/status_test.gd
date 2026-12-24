extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var ui = preload("res://scenes/battle.tscn").instantiate()
	root.add_child(ui)
	ui.get_node("Arena").advance(2.0)
	var left := ui.get_node("PlayerOne/Effects") as HBoxContainer
	var right := ui.get_node("PlayerTwo/Effects") as HBoxContainer
	ui.game.hero(0).perk_ids = PackedStringArray(["thrifty"])
	ui.game.hero(1).perk_ids = PackedStringArray(["heavyhand"])
	ui.submit({"id":"pray"})
	ui.submit({"id":"continue"})
	ui.submit({"id":"pray"})
	await process_frame
	var ok := left.get_child_count() == 2 and right.get_child_count() == 0
	ok = ok and left.get_node("thrifty").tooltip_text.contains("Усиление")
	ok = ok and left.get_node("heavyhand").tooltip_text.contains("Ослабление")
	ok = ok and ui.get_node("Prayer/Panel/Target").text.contains("игрока 1")
	ok = ok and ui.get_node("Prayer/Panel/Continue").is_visible_in_tree()
	for side in ["LeftArsenal", "RightArsenal"]:
		var card = ui.get_node(side + "/Light")
		ok = ok and card.is_visible_in_tree() and card.disabled
		card.pressed.emit()
		ok = ok and ui.s.phase == "pray"
	ui.submit({"id":"continue"})
	ok = ok and not ui.get_node("Prayer").visible and not ui.get_node("LeftArsenal/Light").disabled
	ui.game.hero(0).perk_ids = PackedStringArray(["drunk"])
	ui.submit({"id":"pray"})
	ok = ok and not left.has_node("thrifty") and left.has_node("heavyhand") and right.has_node("drunk")
	ui.submit({"id":"continue"})
	ui.game.hero(1).perk_ids = PackedStringArray(["void"])
	ui.submit({"id":"pray"})
	ok = ok and left.get_child_count() == 0 and right.get_child_count() == 1
	ui.start()
	ok = ok and left.get_child_count() == 0 and right.get_child_count() == 0
	if ok:
		print("Statuses passed: targets, combined effects, replacement, void and rematch")
	else:
		push_error("Prayer status display mismatch")
	quit(0 if ok else 1)
