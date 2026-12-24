extends RefCounted

const Log = preload("res://core/battle_log.gd")
const Perks = preload("res://perks/perks.gd")

static func begin(s: Dictionary, i: int) -> void:
	s.pendingDefense[i] = true
	s.defendCooldown[i] = true
	Log.add(s, "🛡 Игрок %d объявляет защиту и пропускает ход." % s.turn)

static func resolve(s: Dictionary, pos: float, attacker_max: int, defender_max: int) -> Dictionary:
	var a: int = s.pendingAttacker
	var d: int = s.pendingDefender
	var type: String = s.attack.type
	var result: String
	var gain: int
	var multiplier: float
	var label: String
	if pos >= s.defendSegments.good[0]:
		result = "good"
		label = "🟢 Идеальная защита"
		gain = 4 if type == "heavy" else 3
		multiplier = 0.0
		Perks.good_block(s, d)
	elif pos >= s.defendSegments.mid[0]:
		result = "mid"
		label = "🟡 Средняя защита"
		gain = 1 if type == "medium" else 2
		multiplier = 0.5
	else:
		result = "bad"
		label = "🔴 Неудачная защита"
		multiplier = 1.0 if type == "heavy" else 0.9
		gain = Perks.bad_block(s, a, d, attacker_max)
	Log.add(s, "%s! %+d⚡, урон ×%d%%" % [label, gain, roundi(multiplier * 100)])
	s.stamina[d] = clampi(s.stamina[d] + gain, 0, defender_max)
	s.pendingDefense[d] = false
	if s.stamina[d] > 1:
		s.bloodMode[d] = false
	return {"block": result, "damage": roundi(s.pendingDamage * multiplier), "dodge": result != "bad"}
