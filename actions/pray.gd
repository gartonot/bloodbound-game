extends RefCounted

const Log = preload("res://core/battle_log.gd")
const Perks = preload("res://perks/perks.gd")
const COST = 4

static func begin(s: Dictionary, i: int, ids: PackedStringArray) -> void:
	var perk := Perks.roll(ids)
	s.phase = "pray"
	s.stamina[i] -= COST
	Log.add(s, "🙏 Игрок %d молит богов: %d⚡" % [s.turn, COST])
	s.perks[i] = perk.id
	Log.add(s, "🎖 Игрок %d получает перк: %s %s — %s" % [s.turn, perk.emoji, perk.name, perk.desc])
