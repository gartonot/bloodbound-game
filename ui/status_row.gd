extends HBoxContainer

const Icon = preload("res://ui/status_icon.gd")
const Perks = preload("res://perks/perks.gd")

func refresh(game, state: Dictionary, target: int) -> void:
	var entries := {}
	for source in [target, 1 - target]:
		var perk: Dictionary = game.perk(source, state.perks[source])
		if perk.is_empty() or perk.id == "void":
			continue
		var negative := Perks.is_debuff(perk.id)
		if negative == (source != target):
			entries[perk.id] = [negative, perk.name, perk.desc]
	if state.parryBonus[target] > 0:
		entries.parry_bonus = [false, "Парирование", "+%d к урону следующего удара" % state.parryBonus[target]]
	if state.pendingDefense[target]:
		entries.defense = [false, "Защита", "Можно заблокировать следующую атаку"]
	if state.stunned[target]:
		entries.stunned = [true, "Оглушение", "Следующий удар стоит на 1 энергии больше"]
	if state.bloodMode[target]:
		entries.blood = [true, "Кровавый режим", "Каждая недостающая единица энергии стоит 3 HP"]

	# Keep existing icons alive so an unrelated HUD refresh never restarts a tooltip.
	for child in get_children():
		if String(child.name) not in entries:
			remove_child(child)
			child.queue_free()
	var index := 0
	for id in entries:
		var data: Array = entries[id]
		var icon := get_node_or_null(NodePath(id)) as Control
		if not icon:
			icon = Icon.new()
			icon.name = id
			icon.setup(id, data[0])
			icon.mouse_filter = Control.MOUSE_FILTER_STOP
			icon.layout_direction = Control.LAYOUT_DIRECTION_LTR
			add_child(icon)
			icon.modulate.a = 0.0
			icon.create_tween().tween_property(icon, "modulate:a", 1.0, 0.18)
		move_child(icon, index)
		index += 1
		var kind := "Ослабление" if data[0] else "Усиление"
		icon.tooltip_text = "%s · %s\n%s" % [kind, data[1], data[2]]
