extends RefCounted

const Log = preload("res://core/battle_log.gd")

const Energy = preload("res://effects/energy.gd")

const Hero = preload("res://heroes/hero.gd")

static func advance(s: Dictionary, already_blocked: bool, next_hero: Hero) -> void:
	s.turn = 3 - s.turn
	s.actor = s.turn
	s.phase = "choose"
	var i := int(s.turn) - 1
	if not already_blocked and s.stamina[i] < next_hero.max_stamina:
		s.stamina[i] += 1
		Log.add(s, "♻ Игрок %d восстановил 1⚡ за время ожидания" % s.turn)
	Energy.update_blood_mode(s, i)

static func ensure_action(s: Dictionary, options: Array, attacks: Dictionary) -> void:
	if options.any(func(c): return not c.disabled):
		return
	var i := int(s.turn) - 1
	var payable := floori((s.hp[i] - 1.0) / Energy.HP_PER_STAMINA_BLOOD) if s.bloodMode[i] else 0
	var cheapest := Energy.attack_cost(s, i, attacks.values().front())
	for attack in attacks.values():
		cheapest = mini(cheapest, Energy.attack_cost(s, i, attack))
	var gain := cheapest - int(s.stamina[i]) - payable
	s.stamina[i] += gain
	Log.add(s, "♻ Нет доступных действий. Игрок %d получает %d⚡ для удара" % [s.turn, gain])
