extends RefCounted
## Coordinates phases. Resources describe the fighters, dictionaries hold match state.
const Hero = preload("res://heroes/hero.gd")
const Weapon = preload("res://weapons/weapon.gd")
const KNIGHT = preload("res://heroes/knight.tres")
const Attack = preload("res://actions/attack.gd")
const Defend = preload("res://actions/defend.gd")
const Pray = preload("res://actions/pray.gd")
const Perks = preload("res://perks/perks.gd")
const Energy = preload("res://effects/energy.gd")
const Turn = preload("res://core/turn.gd")
const Strike = preload("res://core/strike.gd")
const PERKS = Perks.ALL

var _heroes: Array[Hero]

func _init(first: Hero = KNIGHT, second: Hero = KNIGHT):
	_heroes = [first.duplicate_deep(Resource.DEEP_DUPLICATE_ALL), second.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)]

func hero(i: int) -> Hero:
	return _heroes[i]

func weapon(i: int) -> Weapon:
	return hero(i).weapon

func perk(i: int, id: Variant) -> Dictionary:
	if id == null or id not in hero(i).perk_ids:
		return {}
	return Perks.find(id)

func windup_speed(s: Dictionary) -> float:
	return 0.04 * Perks.speed_multiplier(s, s.turn - 1)

func create() -> Dictionary:
	return {
		"turn": 1, "actor": 1, "winner": null, "phase": "choose", "log": [],
		"hp": [hero(0).max_hp, hero(1).max_hp], "stamina": [hero(0).max_stamina, hero(1).max_stamina],
		"perks": [null, null], "pendingDefense": [false, false], "defendCooldown": [false, false],
		"bloodMode": [false, false], "bloodSeen": [false, false],
		"stunned": [false, false], "parryBonus": [0, 0],
		"attack": null, "windupZone": [0, 0], "qteKey": null, "qteDuration": 0,
		"defendSegments": null, "defendSpeed": 0.052,
		"pendingAttacker": null, "pendingDefender": null, "pendingDamage": 0
	}

func choices(s: Dictionary) -> Array:
	if s.phase != "choose":
		return []
	var i := int(s.turn) - 1
	var options := arsenal(s, i)
	if s.pendingDefense[1 - i]:
		return options.filter(func(c): return c.id in weapon(i).attacks)
	return options

## Preview either fighter's own costs without changing the current turn.
func arsenal(s: Dictionary, i: int) -> Array:
	var options := []
	for attack in weapon(i).attacks.values():
		var option := Energy.price(s, i, Energy.attack_cost(s, i, attack))
		option.id = attack.type
		option.disabled = s.hp[i] <= option.hpPart or s.stamina[i] < option.staminaPart
		options.append(option)
	var forced: bool = s.pendingDefense[1 - i]
	options.append({"id": "defend", "disabled": forced or s.defendCooldown[i], "staminaPart": 0, "hpPart": 0})
	if not Perks.pool(hero(i).perk_ids).is_empty():
		options.append({"id": "pray", "disabled": forced or s.stamina[i] < Pray.COST,
			"staminaPart": Pray.COST, "hpPart": 0})
	return options

func _next_turn(s: Dictionary, blocked := false) -> void:
	Turn.advance(s, blocked, hero(2 - s.turn))
	Turn.ensure_action(s, choices(s), weapon(s.turn - 1).attacks)

func _choose(s: Dictionary, id: String) -> Variant:
	if not choices(s).any(func(c): return c.id == id and not c.disabled):
		return null
	var i := int(s.turn) - 1
	s.defendCooldown[i] = false
	match id:
		"defend":
			Defend.begin(s, i)
			_next_turn(s)
		"pray":
			Pray.begin(s, i, hero(i).perk_ids)
		_:
			Attack.begin(s, i, weapon(i).attacks[id])
	return {}

func _resolve(s: Dictionary, effect: Dictionary) -> Dictionary:
	if effect.has("damage"):
		var blocked: bool = s.phase == "defend_windup"
		effect.strike = Strike.resolve(s, effect.damage, effect.get("dodge", false), hero(s.turn - 1).max_hp)
		effect.erase("damage")
		effect.erase("dodge")
		if s.phase != "over":
			_next_turn(s, blocked)
	return effect

func _number(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value))


## Returns null without changing state on invalid input. An empty dictionary is a valid effect.
func play(s: Dictionary, seat: Variant, action: Variant) -> Variant:
	if not _number(seat) or seat != s.actor or not action is Dictionary:
		return null
	var id: Variant = action.get("id")
	if not id is String:
		return null
	match s.phase:
		"choose":
			return _choose(s, id)
		"windup", "defend_windup":
			var pos: Variant = action.get("pos")
			if not _number(pos) or pos < 0 or pos > 1:
				return null
			if s.phase == "windup" and id == "windup":
				return Attack.windup(s, pos)
			if s.phase == "defend_windup" and id == "block":
				return _resolve(s, Defend.resolve(s, pos, hero(s.pendingAttacker).max_stamina, hero(s.pendingDefender).max_stamina))
		"qte":
			var ms: Variant = action.get("ms")
			if id != "qte" or not _number(ms) or ms < 0 or not action.has("key"):
				return null
			if action.key == null or (action.key is String and action.key in Attack.QTE_KEYS):
				return _resolve(s, Attack.react(s, action.key, ms))
		"pray":
			if id == "continue":
				_next_turn(s)
				return {}
	return null
