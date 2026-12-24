extends RefCounted
## Perk catalogue and combat hooks. State stores only perk IDs and earned bonuses.

const Log = preload("res://core/battle_log.gd")

const ALL = [
	{ "id": "bloodsucker", "emoji": "🩸", "name": "Кровопийца", "desc": "Лёгкий удар лечит 2🩸 при попадании", "weight": 12 },
	{ "id": "ironskin", "emoji": "🛡", "name": "Каменная кожа", "desc": "🔴-защита даёт +1⚡ и не оглушает", "weight": 12 },
	{ "id": "thrifty", "emoji": "⚡", "name": "Эконом", "desc": "Все удары дешевле на 1⚡ (мин. 1)", "weight": 11 },
	{ "id": "executioner", "emoji": "🗡", "name": "Палач", "desc": "Тяжёлый удар +25% урона, если у цели ≤40🩸", "weight": 11 },
	{ "id": "sadist", "emoji": "💫", "name": "Садист", "desc": "Когда противник в 🔴-защите, ты получаешь +1⚡", "weight": 11 },
	{ "id": "parrier", "emoji": "🛡🗡", "name": "Парировщик", "desc": "🟢-защита копит +1 к урону след. удара (до +3)", "weight": 9 },
	{ "id": "heavyhand", "emoji": "🐌", "name": "Тяжёлая рука", "desc": "Тяжёлый удар стоит +1⚡", "weight": 9 },
	{ "id": "drunk", "emoji": "🥴", "name": "Хмель", "desc": "Замах и защита быстрее на 15%", "weight": 9 },
	{ "id": "bloodcurse", "emoji": "💀", "name": "Проклятие крови", "desc": "Кровавый режим включается при ⚡ ≤ 2", "weight": 7 },
	{ "id": "void", "emoji": "🕳", "name": "Пустота", "desc": "Ничего не происходит", "weight": 10 }
]


## s.perks stores each player's latest prayer. Debuffs affect the other fighter.
static func is_debuff(id: Variant) -> bool:
	return id in ["heavyhand", "drunk", "bloodcurse"]


static func find(id: Variant) -> Dictionary:
	if id is String or id is StringName:
		for perk in ALL:
			if perk.id == id:
				return perk
	return {}


## A hero without eligible perks cannot pray. Repeated IDs never increase weight.
static func pool(ids: PackedStringArray) -> Array:
	var available := []
	for perk in ALL:
		if perk.id in ids:
			available.append(perk)
	return available


static func roll(ids: PackedStringArray) -> Dictionary:
	var available := pool(ids)
	var total := 0
	for perk in available:
		total += perk.weight
	if total <= 0:
		return {}
	var ticket := randi_range(1, total)
	for perk in available:
		ticket -= perk.weight
		if ticket <= 0:
			return perk
	return {}


static func attack_cost(s: Dictionary, i: int, attack: Dictionary) -> int:
	var cost: int = attack.cost
	if s.perks[i] == "thrifty":
		cost = maxi(1, cost - 1)
	if s.perks[1 - i] == "heavyhand" and attack.type == "heavy":
		cost += 1
	return cost


static func blood_threshold(s: Dictionary, i: int) -> int:
	return 2 if s.perks[1 - i] == "bloodcurse" else 1


static func speed_multiplier(s: Dictionary, i: int) -> float:
	return 1.15 if s.perks[1 - i] == "drunk" else 1.0


static func unblocked_damage(s: Dictionary, a: int, d: int, damage: int) -> int:
	if s.perks[a] == "executioner" and s.attack.type == "heavy" and s.hp[d] <= 40:
		damage = roundi(damage * 1.25)
		Log.add(s, "🗡 Палач: +25% к тяжёлому удару")
	return damage


static func good_block(s: Dictionary, d: int) -> void:
	if s.perks[d] == "parrier":
		s.parryBonus[d] = mini(3, s.parryBonus[d] + 1)
		Log.add(s, "🛡🗡 Парировщик: бонус к след. удару +%d" % s.parryBonus[d])


## The caller applies the return value to the defender. The attacker gains stamina immediately.
static func bad_block(s: Dictionary, a: int, d: int, max_stamina: int) -> int:
	var gain := -1
	if s.perks[d] == "ironskin":
		gain = 1
		Log.add(s, "🛡 Каменная кожа: 🔴 даёт +1⚡")
	else:
		s.stunned[d] = true
		Log.add(s, "💫 Игрок %d оглушён: следующий удар будет стоить на 1⚡ дороже" % (d + 1))
	if s.perks[a] == "sadist":
		s.stamina[a] = mini(max_stamina, s.stamina[a] + 1)
		Log.add(s, "💫 Садист: Игрок %d получает +1⚡ за чужую ошибку" % (a + 1))
	return gain


## Apply after blocking, even when the block reduced base damage to zero.
static func on_strike(s: Dictionary, a: int, damage: int, max_hp: int) -> int:
	if s.parryBonus[a] > 0:
		damage += s.parryBonus[a]
		Log.add(s, "🛡🗡 Парировщик: +%d к урону" % s.parryBonus[a])
		s.parryBonus[a] = 0
	if s.attack.type == "light" and s.perks[a] == "bloodsucker":
		s.hp[a] = mini(max_hp, s.hp[a] + 2)
		Log.add(s, "🩸 Кровопийца: Игрок %d лечится на 2🩸" % (a + 1))
	return damage
