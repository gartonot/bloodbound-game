extends ColorRect

const Perks = preload("res://perks/perks.gd")

func present(actor: int, perk: Dictionary, solo := false) -> void:
	var negative := Perks.is_debuff(perk.id)
	var empty: bool = perk.id == "void"
	var owner := "ИИ" if solo and actor == 2 else "игрока %d" % actor
	var target := 3 - actor if negative else actor
	var recipient := "ИИ" if solo and target == 2 else "игрока %d" % target
	$Panel/Source.text = "Молитва " + owner
	$Panel/Name.text = perk.name
	$Panel/Description.text = perk.desc
	$Panel/Icon.visible = not empty
	if empty:
		$Panel/Target.text = "Без нового эффекта"
		$Panel/Target.modulate = Color("d2c5d9")
		$Panel/Description.text = "У %s нет действующего дара молитвы." % owner
	else:
		$Panel/Icon.setup(perk.id, negative)
		$Panel/Target.text = ("Ослабление " if negative else "Усиление ") + recipient
		$Panel/Target.modulate = Color("ff8985") if negative else Color("75efba")
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)
