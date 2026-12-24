extends RefCounted

const Log = preload("res://core/battle_log.gd")
const Perks = preload("res://perks/perks.gd")
const Energy = preload("res://effects/energy.gd")
const LOW_HP_THRESHOLD = 25
const QTE_KEYS = ["A","S","D","F"]

static func begin(s: Dictionary, i: int, definition: Dictionary) -> void:
	# Freeze the cost before clearing stun. Debit occurs only after QTE and block.
	var attack: Dictionary = definition.duplicate(true)
	attack.totalCost = Energy.attack_cost(s, i, attack)
	attack.quality = 1.0
	attack.qteSuccess = false
	s.attack = attack
	if s.stunned[i]:
		s.stunned[i] = false
		Log.add(s, "💫 Оглушение Игрока %d проходит" % s.turn)
	s.phase = "windup"
	s.windupZone = [0.5 - attack.zoneW / 2, 0.5 + attack.zoneW / 2]

static func windup(s: Dictionary, pos: float) -> Dictionary:
	var distance := absf(pos - clampf(pos, s.windupZone[0], s.windupZone[1]))
	var quality := 1.0 if distance == 0.0 else (0.6 if distance < 0.15 else 0.3)
	s.attack.quality = quality
	s.phase = "qte"
	s.qteKey = QTE_KEYS.pick_random()
	s.qteDuration = s.attack.qteTime
	return {"quality": quality}

static func react(s: Dictionary, key: Variant, ms: float) -> Dictionary:
	var a := int(s.turn) - 1
	var d := 1 - a
	var attack: Dictionary = s.attack
	var success: bool = key == s.qteKey and ms < attack.qteTime
	attack.qteSuccess = success
	s.qteKey = null
	Log.add(s, "⚡ QTE пройден!" if success else "💥 QTE провален")
	if not success and s.stamina[a] > 0:
		var lost := mini(s.stamina[a], 2 if attack.type == "heavy" else 1)
		s.stamina[a] -= lost
		Log.add(s, "💢 Штраф за провал QTE: -%d⚡" % lost)
	attack.rawDmg = roundi(attack.dmg * (1.0 if success else 0.3) * attack.quality)
	if s.pendingDefense[d]:
		s.phase = "defend_windup"
		s.actor = d + 1
		s.pendingAttacker = a
		s.pendingDefender = d
		s.pendingDamage = attack.rawDmg
		var b: Dictionary = attack.block
		s.defendSegments = {"bad": [0, b.mid], "mid": [b.mid, b.good], "good": [b.good, 1]}
		s.defendSpeed = b.speed * Perks.speed_multiplier(s, d)
		return {"success": success}
	var damage := Perks.unblocked_damage(s, a, d, attack.rawDmg)
	if attack.type == "light" and s.hp[d] <= LOW_HP_THRESHOLD:
		damage = roundi(damage * 1.5)
		Log.add(s, "💀 Добивание! Урон лёгкого удара +50%")
	return {"success": success, "damage": damage}
