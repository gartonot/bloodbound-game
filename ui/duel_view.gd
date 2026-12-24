extends Control
## The five editor buttons are persistent. Only weapons with extra attacks need more slots.
signal chosen(action: Dictionary)

@onready var slots: Array[Button] = [$Light, $Medium, $Heavy]
var _extras: Array[Button] = []

func _ready() -> void:
	for button in slots + [$Defend, $Pray]:
		button.pressed.connect(_choose.bind(button))

func _choose(button: Button) -> void:
	if not button.disabled and button.is_visible_in_tree():
		chosen.emit({"id":button.get_meta("action")})

func refresh(options: Array, attacks: Dictionary, active: bool, automatic := false) -> void:
	modulate.a = 1.0 if active else .41
	for button in slots + [$Defend, $Pray] + _extras:
		button.hide()
		button.disabled = true
	var slot := 0
	for option in options:
		var button: Button
		if option.id == "defend":
			button = $Defend
		elif option.id == "pray":
			button = $Pray
			button.text = "Молитва\nПерк\n%d эн." % option.staminaPart
		else:
			button = _attack_slot(slot, attacks.size())
			slot += 1
			var attack: Dictionary = attacks[option.id]
			var price := "%d эн." % option.staminaPart
			if option.hpPart:
				price = "%d⚡ + %d HP" % [option.staminaPart, option.hpPart] if option.staminaPart else "%d HP" % option.hpPart
			button.text = "%s\n%d урона\n%s" % [attack.name.capitalize(), attack.dmg, price]
		button.set_meta("action", option.id)
		button.disabled = automatic or not active or option.disabled
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE if button.disabled else Control.MOUSE_FILTER_STOP
		button.modulate.a = .5 if active and option.disabled else 1.0
		button.show()

func _attack_slot(index: int, count: int) -> Button:
	if count <= slots.size():
		return slots[index]
	# Use a separate row for larger move sets so swapping heroes preserves edited positions.
	if index >= _extras.size():
		var extra: Button = $Light.duplicate(0)
		add_child(extra)
		extra.pressed.connect(_choose.bind(extra))
		_extras.append(extra)
	var button := _extras[index]
	var step: float = ($Defend.position.x - $Light.position.x) / count
	button.clip_text = true
	button.size.x = step - 8
	button.position.x = $Light.position.x + step * index
	return button
