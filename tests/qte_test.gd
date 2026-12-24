extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var trial = preload("res://scenes/trial.tscn").instantiate()
	root.add_child(trial)
	var timer = trial.get_node("QTE/Timer")
	var results: Array[Dictionary] = []
	trial.completed.connect(func(action): results.append(action))
	for duration in [1100, 850, 650]:
		results.clear()
		var state := {"actor": 1, "phase": "qte", "qteKey": "A", "qteDuration": duration}
		trial.begin(state, 0.04)
		var ok: bool = timer.remaining == 1.0 and trial.is_processing()
		trial.started = Time.get_ticks_msec() - (duration >> 1)
		trial._process(0.0)
		ok = ok and absf(timer.remaining - 0.5) < 0.03 and results.is_empty()
		trial.started = Time.get_ticks_msec() - duration
		trial._process(0.0)
		ok = ok and timer.remaining == 0.0 and not trial.is_processing()
		var late_key := InputEventKey.new()
		late_key.physical_keycode = KEY_A
		late_key.pressed = true
		trial.handle_input(late_key)
		ok = ok and results.size() == 1 and results[0].id == "qte"
		ok = ok and results[0].key == null and results[0].ms >= duration
		trial.begin(state, 0.04)
		if not ok or timer.remaining != 1.0 or results.size() != 1:
			push_error("QTE timer failed at %d ms" % duration)
			quit(1)
			return
		trial.stop()
	print("QTE timer passed: 1100, 850, 650 ms")
	quit(0)
