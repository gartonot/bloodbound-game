extends SceneTree
## godot --headless --script res://tests/loadout_test.gd

const Battle = preload("res://core/battle.gd")
const Hero = preload("res://heroes/hero.gd")
const Weapon = preload("res://weapons/weapon.gd")

var failed := false


func _initialize() -> void:
	if test_loadout() == true and not failed:
		print("Custom hero and weapon test passed")
		quit(0)
	else:
		quit(1)


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func test_loadout():
	var hero = Hero.new()
	hero.max_hp = 85
	hero.max_stamina = 8
	hero.perk_ids = PackedStringArray(["thrifty"])
	hero.weapon = Weapon.new()
	hero.weapon.attacks = {
		"jab": {
			"type": "jab", "name": "выпад", "cost": 2, "dmg": 10,
			"zoneW": 0.25, "qteTime": 900,
			"block": {"mid": 0.6, "good": 0.9, "speed": 0.04}
		}
	}
	var original: Dictionary = hero.weapon.attacks.duplicate(true)
	var battle = Battle.new(hero)
	var s = battle.create()
	var initial: Dictionary = s.duplicate(true)
	check(s.hp == [85, 100] and s.stamina == [8, 10], "Hero stats leaked across seats")
	var choices = battle.choices(s)
	check(choices.map(func(c): return c.id) == ["jab", "defend", "pray"], "Custom actions")
	check(not choices[0].disabled and choices[0].staminaPart == 2, "Base jab cost")
	check(battle.play(s, 1, {"id": "light"}) == null and s == initial, "Foreign attack accepted")

	battle.play(s, 1, {"id": "pray"})
	check(s.phase == "pray" and s.perks == ["thrifty", null], "Restricted prayer pool")
	check(s.stamina == [4, 10], "Prayer cost")
	battle.play(s, 1, {"id": "continue"})
	var ids = battle.choices(s).map(func(c): return c.id)
	check("light" in ids and "jab" not in ids, "Knight weapon changed")
	check(battle.play(s, 2, {"id": "jab"}) == null, "Knight used another weapon")
	battle.play(s, 2, {"id": "defend"})
	choices = battle.choices(s)
	check(choices.size() == 1 and choices[0].id == "jab", "Forced custom attack")
	check(choices[0].staminaPart == 1 and s.stamina[0] == 5, "Thrifty jab cost")

	battle.play(s, 1, {"id": "jab"})
	check(s.windupZone == [0.375, 0.625], "Jab windup zone")
	battle.play(s, 1, {"id": "windup", "pos": 0.5})
	check(s.qteDuration == 900, "Jab reaction window")
	battle.play(s, 1, {"id": "qte", "key": s.qteKey, "ms": 899})
	check(s.phase == "defend_windup" and s.actor == 2, "Knight must block")
	check(s.defendSegments.mid == [0.6, 0.9], "Custom block thresholds")
	check(is_equal_approx(s.defendSpeed, 0.04), "Custom block speed")
	var result = battle.play(s, 2, {"id": "block", "pos": 0.61})
	check(result.block == "mid" and result.strike.damage == 5, "Jab block damage")
	check(s.hp == [85, 95] and s.stamina == [4, 10], "Damage and stamina after block")

	check(hero.weapon.attacks == original, "Attack mutated weapon resource")
	check(battle.create() == initial, "Battle state leaked into rematch")
	var standard = Battle.new()
	var normal = standard.create()
	check(normal.hp == [100, 100] and normal.stamina == [10, 10], "Default hero changed")
	check(standard.play(normal, 1, {"id": "jab"}) == null, "Custom attack leaked into default duel")
	return true
