extends SceneTree

const Battle = preload("res://core/battle.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var panel = preload("res://scenes/fighter_stats.tscn").instantiate()
	root.add_child(panel)
	var game = Battle.new()
	var s = game.create()
	panel.update_stats(game, s, 0)
	s.hp[0] = 80
	s.stamina[0] = 6
	panel.update_stats(game, s, 0)
	var ok: bool = panel._falling.size() == 4 and panel._shown_hp == 100.0
	for slot in [9, 8, 7, 6]:
		ok = ok and is_zero_approx(panel._falling[slot])
		panel._process(panel.STAGGER)
		if slot == 9:
			ok = ok and panel._shown_hp > 80 and panel._shown_hp < 100
			panel.update_stats(game, s, 0)
	ok = ok and panel._shown_hp == 80 and panel._falling.size() == 4
	panel._process(panel.FALL_DURATION)
	ok = ok and panel._falling.is_empty() and not panel.is_processing()
	s.stamina[0] = 10
	panel.update_stats(game, s, 0)
	ok = ok and panel._falling.is_empty()
	s.stamina[0] = 3
	s.hp[0] = 0
	panel.update_stats(game, s, 0)
	var rematch = Battle.new()
	panel.update_stats(rematch, rematch.create(), 0)
	ok = ok and panel._shown_hp == 100 and panel._falling.is_empty()
	if not ok:
		push_error("HUD animation timing or reset failed")
	else:
		print("HUD passed: crystal order, HP interpolation, recovery and rematch")
	quit(0 if ok else 1)
