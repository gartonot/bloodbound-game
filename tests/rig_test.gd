extends SceneTree
## Check every animation on both sides, including reach and weapon attachment.
func _initialize():
	run.call_deferred()

func run():
	var stage = load("res://scenes/arena_3d.tscn").instantiate()
	root.add_child(stage)
	var camera := stage.get_node("View/World/Stage/Camera") as Camera3D
	var initial_zoom: int = stage.camera_zoom
	for zoom in [75, 100, initial_zoom]:
		stage.camera_zoom = zoom
		if not is_equal_approx(camera.size * zoom / 100.0, 7.6):
			push_error("Camera zoom drift")
			quit(1)
			return
	stage.start_intro()
	for zoom in [75.0, 82.5, 90.0]:
		if not is_equal_approx(camera.size * zoom / 100.0, 7.6):
			push_error("Unexpected intro zoom")
			quit(1)
			return
		stage.advance(0.9)
	var rest := Vector2(camera.h_offset, camera.v_offset)
	var worst := 0.0
	var start: Vector3 = stage.fighters[0].joints.foot_0.position
	for type in ["medium","light","heavy"]:
		for outcome in ["hurt","dodge","block"]:
			for a in 2:
				var peak := 0.0
				stage.strike({"type":type, "attacker":a+1, "defender":2-a,
					"dodge":outcome != "hurt", "damage":0 if outcome == "dodge" else 12})
				for frame in 70:
					stage.advance(1.0/60)
					var shift := rest.distance_to(Vector2(camera.h_offset, camera.v_offset))
					peak = maxf(peak, shift)
					var since_contact: float = (frame + 1) / 60.0 - stage.DURATION[type] * stage.CONTACT_PHASE
					if shift > 0.00001 and (outcome == "dodge" or since_contact < 0 or since_contact > 0.19):
						push_error("Unexpected camera movement")
						quit(1)
						return
					for knight in stage.fighters:
						var j: Dictionary = knight.joints
						for i in 2:
							var suffix := str(i)
							var hand: Vector3 = j["hand_"+suffix].position
							var elbow: Vector3 = j["forearm_"+suffix].position
							var shoulder: Vector3 = j["upper_arm_"+suffix].position
							var hip: Vector3 = j["thigh_"+suffix].position
							var knee: Vector3 = j["shin_"+suffix].position
							var ankle: Vector3 = j["foot_"+suffix].position
							var target: Vector3 = j.sword.transform * Vector3(.093 if i == 0 else -.093,0,0)
							if not hand.is_equal_approx(target) or ankle.y < .104 or not hand.is_finite():
								push_error("Grip or foot constraint broken")
								quit(1)
								return
							worst = maxf(worst, absf(hand.distance_to(elbow)-.32))
							worst = maxf(worst, absf(shoulder.distance_to(elbow)-.33))
							worst = maxf(worst, absf(hip.distance_to(knee)-.47))
							worst = maxf(worst, absf(knee.distance_to(ankle)-.47))
				if outcome != "dodge" and (peak < 0.014 or peak > 0.027):
					push_error("Camera shake outside expected range")
					quit(1)
					return
				if not stage.fighters[a].joints.foot_0.position.is_equal_approx(start):
					push_error("Foot failed to return")
					quit(1)
					return
	var last_shift := -1.0
	for damage in [0, 4, 14, 22, 30, 50]:
		stage.strike({"type":"medium", "attacker":1, "defender":2, "dodge":damage == 4, "damage":damage})
		stage.advance(stage.DURATION.medium * stage.CONTACT_PHASE + 0.02)
		var shift := rest.distance_to(Vector2(camera.h_offset, camera.v_offset))
		if shift <= last_shift or (damage == 0 and shift != 0.0):
			push_error("Camera shake must increase with resolved damage")
			quit(1)
			return
		last_shift = shift
		stage.advance(1.0)
	print("18 motion pairs checked. Peak limb length error in metres: ", worst)
	quit(0 if worst < .003 else 1)
