extends RefCounted
## Only proposes player inputs. Battle.play remains the authority for every turn.

const Attack = preload("res://actions/attack.gd")
const WINDUP_ACCURACY := [0.52, 0.75, 0.91]
const BLOCK_ACCURACY := [0.18, 0.40, 0.64]
const KEY_ACCURACY := [0.65, 0.83, 0.95]

var difficulty: int
var rng := RandomNumberGenerator.new()

func _init(level: int = 1) -> void:
	difficulty = clampi(level, 0, 2)

func choose(game, state: Dictionary) -> String:
	var i: int = state.actor - 1
	var attacks: Dictionary = game.weapon(i).attacks
	var best := ""
	var best_score := -INF
	var finishing := false
	var can_defend := false
	var can_pray := false
	for option in game.choices(state):
		if option.disabled:
			continue
		if option.id == "defend":
			can_defend = true
			continue
		if option.id == "pray":
			can_pray = true
			continue

		var attack: Dictionary = attacks[option.id]
		var damage: int = attack.dmg
		var target_hp: int = state.hp[1-i]
		if not state.pendingDefense[1-i]:
			if attack.type == "light" and target_hp <= Attack.LOW_HP_THRESHOLD:
				damage = roundi(damage * 1.5)
			if attack.type == "heavy" and state.perks[i] == "executioner" and target_hp <= 40:
				damage = roundi(damage * 1.25)
		damage += state.parryBonus[i]
		# Prefer a reliable inexpensive finisher over a costly overkill.
		var score := float(mini(damage, target_hp))
		var lethal := damage >= target_hp
		var reserve: int = state.stamina[i] - option.staminaPart
		score -= option.staminaPart * 1.6 + option.hpPart * 1.8
		score -= maxf(0, 2 - reserve) * 3.0
		score += attack.zoneW * 18.0
		if attack.type == "light" and state.perks[i] == "bloodsucker":
			score += 2.0
		score += rng.randf() * [18.0, 10.0, 6.0][difficulty]
		if (lethal and not finishing) or (lethal == finishing and score > best_score):
			finishing = lethal
			best_score = score
			best = option.id

	if best.is_empty():
		return "defend" if can_defend else "pray"
	if finishing:
		return best
	var low_hp: bool = state.hp[i] <= game.hero(i).max_hp * 0.3
	if can_defend:
		var chance := 0.06
		if state.stamina[i] <= 2 or best_score < 0.0:
			chance = [0.45, 0.72, 0.90][difficulty]
		elif low_hp or state.perks[i] == "parrier":
			chance = 0.25
		if rng.randf() < chance:
			return "defend"
	if can_pray and not low_hp and state.stamina[i] >= 6 and state.perks[i] in [null, "void"]:
		if rng.randf() < [0.23, 0.17, 0.12][difficulty]:
			return "pray"
	return best

func aim(state: Dictionary) -> float:
	var roll := rng.randf()
	if state.phase == "defend_windup":
		var zones: Dictionary = state.defendSegments
		var zone: Array = zones.good
		if roll >= BLOCK_ACCURACY[difficulty]:
			zone = zones.mid if roll < [0.56, 0.79, 0.94][difficulty] else zones.bad
		return lerpf(zone[0], zone[1], rng.randf_range(0.3, 0.75))

	var zone: Array = state.windupZone
	if roll < WINDUP_ACCURACY[difficulty]:
		return lerpf(zone[0], zone[1], rng.randf_range(0.25, 0.75))
	var miss := rng.randf_range(0.03, [0.24, 0.19, 0.13][difficulty])
	return clampf(zone[0] - miss if rng.randf() < 0.5 else zone[1] + miss, 0.0, 1.0)

func reaction(state: Dictionary) -> Dictionary:
	var duration: int = state.qteDuration
	var key: String = state.qteKey
	if rng.randf() >= KEY_ACCURACY[difficulty]:
		if rng.randf() < 0.4:
			return {"key": null, "ms": duration}
		var index := Attack.QTE_KEYS.find(key)
		key = Attack.QTE_KEYS[(index + rng.randi_range(1, 3)) % 4]
	var fraction := rng.randf_range(0.58, 0.90) - difficulty * 0.13
	return {"key": key, "ms": mini(duration - 1, roundi(duration * fraction))}
