extends Control

## Each instance can override the Title label's text and color in the scene.
@onready var player_name: String = $Title.text


func update_stats(game, s, i: int) -> void:
	$Title.text = "◆   %s   ◆" % player_name if s.actor == i + 1 else player_name
	var hero = game.hero(i)
	_update_bar($Health, "Здоровье", s.hp[i], hero.max_hp)
	_update_bar($Stamina, "Выносливость", s.stamina[i], hero.max_stamina)

	var effects := PackedStringArray()
	var active_perk: Dictionary = game.perk(i, s.perks[i])
	if not active_perk.is_empty():
		effects.append(active_perk.name)
	if s.stunned[i]:
		effects.append("Оглушение")
	if s.bloodMode[i]:
		effects.append("Кровь")
	if s.pendingDefense[i]:
		effects.append("Защита")
	$Effects.text = "  ·  ".join(effects)


func _update_bar(bar: ProgressBar, caption: String, amount: int, maximum: int) -> void:
	bar.max_value = maximum
	bar.value = amount
	bar.get_node("Amount").text = "%s   %d / %d" % [caption, amount, maximum]
