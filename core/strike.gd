extends RefCounted

const Log = preload("res://core/battle_log.gd")
const Perks = preload("res://perks/perks.gd")
const Energy = preload("res://effects/energy.gd")

static func resolve(s: Dictionary, damage: int, dodge: bool, max_hp: int) -> Dictionary:
	var a := int(s.turn) - 1
	var d := 1 - a
	var type: String = s.attack.type
	damage = Perks.on_strike(s, a, damage, max_hp)
	var cost := Energy.price(s, a, s.attack.totalCost)
	s.stamina[a] = maxi(0, s.stamina[a] - cost.staminaPart)
	s.hp[a] = maxi(0, s.hp[a] - cost.hpPart)
	if s.bloodMode[a]:
		var parts := PackedStringArray()
		if cost.staminaPart:
			parts.append("%d⚡" % cost.staminaPart)
		if cost.hpPart:
			parts.append("%d🩸" % cost.hpPart)
		Log.add(s, "🩸 Игрок %d платит за удар: %s" % [a + 1, " ".join(parts)])
	else:
		Log.add(s, "🔥 Игрок %d тратит %d⚡ на удар" % [a + 1, cost.staminaPart])
	s.hp[d] = maxi(0, s.hp[d] - damage)
	Log.add(s, "💥 Игрок %d наносит %d🩸 урона Игроку %d" % [a + 1, damage, d + 1])
	s.attack = null
	s.pendingDamage = 0
	s.pendingAttacker = null
	s.pendingDefender = null
	s.defendSegments = null
	if s.hp[a] == 0 or s.hp[d] == 0:
		s.phase = "over"
		s.winner = d + 1 if s.hp[a] == 0 else a + 1
		s.actor = s.winner
		if s.hp[a] == 0:
			Log.add(s, "💀 Игрок %d погибает от собственной жажды крови!" % (a + 1))
		Log.add(s, "🏆 Игрок %d побеждает!" % s.winner)
	return {"attacker": a + 1, "defender": d + 1, "type": type, "damage": damage, "dodge": dodge}
