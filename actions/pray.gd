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
	if Perks.is_debuff(perk.id):
		Log.add(s, "%s Игрок %d накладывает «%s» на игрока %d — %s" % [perk.emoji, i + 1, perk.name, 2 - i, perk.desc])
	elif perk.id == "void":
		Log.add(s, "🕳 Пустота — молитва игрока %d не дала эффекта" % (i + 1))
	else:
		Log.add(s, "🎖 Игрок %d получает перк: %s %s — %s" % [s.turn, perk.emoji, perk.name, perk.desc])
