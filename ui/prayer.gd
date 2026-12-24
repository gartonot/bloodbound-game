extends ColorRect

const Perks = preload("res://perks/perks.gd")

func present(actor: int, perk: Dictionary) -> void:
	var negative := Perks.is_debuff(perk.id)
	var empty: bool = perk.id == "void"
	$Panel/Source.text = "Молитва игрока %d" % actor
	$Panel/Name.text = perk.name
	$Panel/Description.text = perk.desc
	$Panel/Icon.visible = not empty
	if empty:
		$Panel/Target.text = "Без нового эффекта"
		$Panel/Target.modulate = Color("d2c5d9")
		$Panel/Description.text = "У игрока %d нет действующего дара молитвы." % actor
	else:
		$Panel/Icon.setup(perk.id, negative)
		$Panel/Target.text = "Ослабление игрока %d" % (3 - actor) if negative else "Усиление игрока %d" % actor
		$Panel/Target.modulate = Color("ff8985") if negative else Color("75efba")
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)
