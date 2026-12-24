extends SceneTree
## Run from the project root with godot --headless --script res://tests/battle_test.gd
## Cases mirror server/rules.test.js in the original browser game.

const Battle = preload("res://core/battle.gd")
var battle = Battle.new()
var failures := 0
var current_test: String


func _initialize() -> void:
	var tests := [
		invalid_input, damage_and_reaction, defense, prayer, prayer_targets, heavy_cost,
		perk_effects, blood_cost, exhausted_defender, finisher, snapshots
	]
	var passed := 0
	for test in tests:
		current_test = test.get_method()
		var before := failures
		if test.call() == true and before == failures:
			passed += 1
		else:
			push_error("Failed: " + current_test)
	print("Battle tests passed: %d/%d" % [passed, tests.size()])
	quit(0 if passed == tests.size() else 1)


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(current_test + ": " + message)


func act(s: Dictionary, id: String, fields := {}) -> Dictionary:
	var result = battle.play(s, s.actor, fields.merged({"id": id}))
	check(result is Dictionary, "Rejected " + id + " in " + s.phase)
	return result if result is Dictionary else {}


func reject(s: Dictionary, action, seat = -1) -> void:
	var before := s.duplicate(true)
	var result = battle.play(s, s.actor if is_same(seat, -1) else seat, action)
	check(result == null, "Accepted " + str(action))
	check(s == before, "Rejected input modified state: " + str(action))


func attack(s: Dictionary, kind := "light", ms := 100) -> Dictionary:
	act(s, kind)
	act(s, "windup", {"pos": 0.5})
	return act(s, "qte", {"key": s.qteKey, "ms": ms})


func invalid_input():
	var s = battle.create()
	for bad in [null, 1, [], {}, {"id": "__proto__"}, {"id": "toString"}, {"id": ["light"]}]:
		reject(s, bad)
	for seat in [0, 2, "1", null, 3]:
		reject(s, {"id": "light"}, seat)
	act(s, "medium")
	reject(s, {"id": "heavy"})
	check(battle.choices(s).is_empty(), "Actions available mid-attack")
	reject(s, {"id": "windup"})
	for pos in [null, "0", NAN, -0.01, INF, 1.01]:
		reject(s, {"id": "windup", "pos": pos})
	act(s, "windup", {"pos": 0.5})
	reject(s, {"id": "windup", "pos": 0.5})
	for ms in [null, "1", -1, INF, NAN]:
		reject(s, {"id": "qte", "key": s.qteKey, "ms": ms})
	reject(s, {"id": "qte", "ms": 10})
	for key in ["KeyA", "a", "G", 1]:
		reject(s, {"id": "qte", "key": key, "ms": 10})
	var action := {"id": "qte", "key": s.qteKey, "ms": 12}
	reject(s, action, 2)
	check(battle.play(s, 1, action).success, "Valid QTE rejected")
	reject(s, action, 1)
	return true


func damage_and_reaction():
	for row in [[0, 0.3], [0.35, 0.6], [0.5, 1.0], [1, 0.3]]:
		var s = battle.create()
		act(s, "medium")
		var windup := act(s, "windup", {"pos": row[0]})
		check(is_equal_approx(windup.quality, row[1]), "Wrong quality at " + str(row[0]))
		check(s.qteKey in ["A", "S", "D", "F"], "Unknown key")
		var hit := act(s, "qte", {"key": s.qteKey, "ms": 849.9})
		var damage := roundi(22 * row[1])
		check(hit.success and hit.strike.damage == damage, "Medium damage")
		check(hit.strike.attacker == 1 and hit.strike.defender == 2, "Strike roles")
		check(hit.strike.type == "medium" and not hit.strike.dodge, "Strike details")
		check(s.hp == [100, 100 - damage] and s.stamina == [6, 10], "Medium cost")
		check(s.turn == 2 and s.actor == 2, "Turn did not change")
	for mode in ["timeout", "wrong", "missing"]:
		var s = battle.create()
		act(s, "heavy")
		act(s, "windup", {"pos": 0.5})
		var key = s.qteKey
		if mode == "wrong":
			key = "S" if key == "A" else "A"
		elif mode == "missing":
			key = null
		var hit := act(s, "qte", {"key": key, "ms": 650 if mode == "timeout" else 100})
		check(not hit.success and hit.strike.damage == 9, "Heavy QTE: " + mode)
		check(s.stamina[0] == 2, "Heavy QTE penalty")
	return true


func defense():
	for row in [
		["heavy", 0.96, "good", 4, 0], ["heavy", 0.74, "bad", -1, 30],
		["medium", 0.67, "mid", 1, 11], ["light", 0.7, "mid", 2, 7],
		["light", 0.2, "bad", -1, 13], ["light", 0.88, "good", 3, 0]
	]:
		var s = battle.create()
		s.stamina = [5, 8]
		act(s, "defend")
		check(s.stamina[1] == 9, "Waiting stamina")
		var ids = battle.choices(s).map(func(c): return c.id)
		check(ids == ["light", "medium", "heavy"], "Must attack defender")
		reject(s, {"id": "defend"})
		reject(s, {"id": "pray"})
		check(attack(s, row[0]) == {"success": true}, "Premature strike")
		check(s.phase == "defend_windup" and s.turn == 2 and s.actor == 1, "Block roles")
		reject(s, {"id": "block", "pos": row[1]}, 2)
		reject(s, {"id": "block", "pos": -1})
		var event := act(s, "block", {"pos": row[1]})
		check(event.block == row[2] and event.strike.damage == row[4], str(row))
		check(event.strike.dodge == (row[2] != "bad"), "Dodge animation")
		check(s.stamina[0] == 5 + row[3], "Block recovery")
		check(s.stunned[0] == (row[2] == "bad"), "Stun")
		check(not s.pendingDefense[0] and s.actor == 1, "After block")
		reject(s, {"id": "defend"})
	return true


func prayer():
	var s = battle.create()
	act(s, "pray")
	check(s.phase == "pray" and s.stamina[0] == 6, "Prayer cost")
	check(Battle.PERKS.any(func(p): return p.id == s.perks[0]), "Unknown perk")
	reject(s, {"id": "pray"})
	reject(s, {"id": "continue"}, 2)
	act(s, "continue")
	check(s.actor == 2 and s.phase == "choose", "Prayer confirmation")
	reject(s, {"id": "continue"})
	s.stamina[1] = 3
	reject(s, {"id": "pray"})
	return true


func prayer_targets():
	var s = battle.create()
	var left := battle.hero(0).perk_ids
	var right := battle.hero(1).perk_ids
	battle.hero(0).perk_ids = PackedStringArray(["heavyhand"])
	battle.hero(1).perk_ids = PackedStringArray(["thrifty"])
	act(s, "pray")
	check(s.perks == ["heavyhand", null] and "на игрока 2" in s.log[-1], "Debuff source and target")
	check(battle.arsenal(s, 0)[2].staminaPart == 6 and battle.arsenal(s, 1)[2].staminaPart == 7, "Debuff affects rival only")
	act(s, "continue")
	act(s, "pray")
	var combined = battle.arsenal(s, 1)
	check(combined[2].staminaPart == 6 and not combined[2].disabled and combined[0].staminaPart == 1, "Buff and debuff coexist")
	act(s, "continue")
	battle.hero(0).perk_ids = PackedStringArray(["void"])
	act(s, "pray")
	check(s.perks == ["void", "thrifty"] and battle.arsenal(s, 1)[2].staminaPart == 5, "Void removes previous curse only")
	act(s, "continue")
	battle.hero(1).perk_ids = PackedStringArray(["bloodcurse"])
	act(s, "pray")
	check(s.stamina == [3, 3] and "на игрока 1" in s.log[-1], "Reverse target")
	s.stamina[0] = 1
	act(s, "continue")
	check(s.stamina[0] == 2 and s.bloodMode == [true, false], "Blood curse at two stamina")
	battle.hero(0).perk_ids = left
	battle.hero(1).perk_ids = right
	return true


func heavy_cost():
	var s = battle.create()
	s.perks[1] = "heavyhand"
	s.stunned[0] = true
	s.stamina[0] = 7
	var heavy = battle.choices(s).filter(func(c): return c.id == "heavy")[0]
	check(heavy.staminaPart == 8 and heavy.disabled, "Heavy price")
	reject(s, {"id": "heavy"})
	s.stamina[0] = 9
	attack(s, "heavy")
	check(s.stamina[0] == 1 and not s.stunned[0], "Heavy debit and stun reset")
	return true


func perk_effects():
	var s = battle.create()
	s.perks = ["parrier", "thrifty"]
	act(s, "defend")
	attack(s)
	act(s, "block", {"pos": 1})
	check(s.stamina[1] == 9 and s.parryBonus[0] == 1, "Thrifty and parry")
	check(attack(s).strike.damage == 15 and s.parryBonus[0] == 0, "Parry bonus")
	s.perks = ["sadist", "ironskin"]
	s.stamina = [7, 5]
	act(s, "defend")
	attack(s)
	act(s, "block", {"pos": 0})
	check(s.stamina == [7, 6] and not s.stunned[1], "Sadist and ironskin")
	s = battle.create()
	s.perks[1] = "drunk"
	check(is_equal_approx(battle.windup_speed(s), 0.04 * 1.15), "Drunk attack speed")
	act(s, "defend")
	check(is_equal_approx(battle.windup_speed(s), 0.04), "Caster unaffected by drunk")
	attack(s)
	check(is_equal_approx(s.defendSpeed, 0.038 * 1.15), "Drunk block speed")
	act(s, "block", {"pos": 1})
	s = battle.create()
	s.perks[0] = "executioner"
	s.hp[1] = 40
	check(attack(s, "heavy").strike.damage == 38, "Executioner rounding")
	return true


func blood_cost():
	var s = battle.create()
	s.stamina[1] = 0
	s.hp[1] = 3
	act(s, "defend")
	check(s.bloodMode[1] and s.stamina[1] == 2, "Avoid lethal cost")
	check(not battle.choices(s)[0].disabled, "No affordable attack")
	s = battle.create()
	s.stamina[1] = 0
	s.hp[1] = 4
	act(s, "defend")
	var light = battle.choices(s)[0]
	check(light.staminaPart == 1 and light.hpPart == 3 and not light.disabled, "Blood cost")
	reject(s, {"id": "medium"})
	attack(s, "light", 1200)
	act(s, "block", {"pos": 1})
	check(s.phase == "over" and s.hp[1] == 0 and s.winner == 1, "Fatal QTE")
	return true


func exhausted_defender():
	var s = battle.create()
	s.stamina[0] = 3
	act(s, "defend")
	attack(s)
	act(s, "block", {"pos": 0})
	check(s.stamina[0] == 3, "Stun recovery")
	var available = battle.choices(s).filter(func(c): return not c.disabled)
	check(available.size() == 1 and available[0].id == "light", "Stun deadlock")
	attack(s)
	check(s.stamina[0] == 0, "Light debit")
	return true


func finisher():
	var s = battle.create()
	s.hp = [90, 21]
	s.perks[0] = "bloodsucker"
	check(attack(s).strike.damage == 21 and s.hp == [92, 0], "Finisher and heal")
	check(s.phase == "over" and s.winner == 1, "Winner")
	check(battle.choices(s).is_empty(), "Actions after victory")
	reject(s, {"id": "light"})
	return true


func snapshots():
	var s = battle.create()
	for i in 35:
		act(s, "defend")
		s.stamina[1] = 10
		attack(s)
		act(s, "block", {"pos": 1})
		act(s, "pray")
		s.perks[0] = null
		act(s, "continue")
		s.hp[0] = 100
		attack(s)
		s.stamina[0] = 10
	check(s.log.size() == 60, "Log limit")
	var restored = JSON.parse_string(JSON.stringify(s))
	check(same_json(s, restored), "JSON round trip")
	check(battle.create().log.is_empty(), "Log leaked into another match")
	return true


func same_json(original: Variant, restored: Variant) -> bool:
	# Godot parses all JSON numbers as floats, including integer HP and turn IDs.
	if original is int or original is float:
		return restored is float and float(original) == restored
	if typeof(original) != typeof(restored):
		return false
	if original is Dictionary or original is Array:
		if original.size() != restored.size():
			return false
		for key in (original.keys() if original is Dictionary else range(original.size())):
			if original is Dictionary and not restored.has(key):
				return false
			if not same_json(original[key], restored[key]):
				return false
		return true
	return original == restored
