extends RefCounted

const Perks = preload("res://perks/perks.gd")
const HP_PER_STAMINA_BLOOD = 3

static func attack_cost(s: Dictionary, i: int, attack: Dictionary) -> int:
	return Perks.attack_cost(s, i, attack) + int(s.stunned[i])

static func price(s: Dictionary, i: int, total: int) -> Dictionary:
	var stamina := mini(s.stamina[i], total) if s.bloodMode[i] else total
	return {"staminaPart": stamina, "hpPart": (total - stamina) * HP_PER_STAMINA_BLOOD}



static func update_blood_mode(s: Dictionary, i: int) -> void:
	if s.stamina[i] <= Perks.blood_threshold(s, i):
		s.bloodMode[i] = true
		s.bloodSeen[i] = true
