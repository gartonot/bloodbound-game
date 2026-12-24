extends Node
## One persistent score across the menu, battle and rematches.

const EFFECTS := ["windup", "swing", "hit", "guard", "block", "dodge", "blessing"]
var settings_path := "user://audio.cfg"
var _levels := {"music": 35, "sfx": 85}
var _muted := {"music": false, "sfx": false}
var _music := AudioStreamPlayer.new()
var _effects: Dictionary[String, AudioStreamPlayer] = {}
var _save_timer := Timer.new()
var _playback := DisplayServer.get_name() != "headless" or OS.has_feature("movie")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.25
	_save_timer.timeout.connect(_save)
	add_child(_save_timer)
	# Autoload scripts are parsed before the first asset import on a fresh checkout.
	_music.stream = load("res://audio/duel.ogg")
	add_child(_music)
	for id in EFFECTS:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://audio/%s.wav" % id)
		add_child(player)
		_effects[id] = player
	_load_settings()
	if _playback:
		_music.play()

func level(channel: String) -> int:
	return _levels[channel]

func muted(channel: String) -> bool:
	return _muted[channel]

func set_level(channel: String, value: int) -> void:
	_levels[channel] = clampi(value, 0, 100)
	_apply(channel)
	_save_timer.start()

func set_muted(channel: String, off: bool) -> void:
	_muted[channel] = off
	_apply(channel)
	_save_timer.start()

func _apply(channel: String) -> void:
	var gain := 0.0 if muted(channel) else level(channel) / 100.0
	if channel == "music":
		_music.volume_linear = gain * 0.65
	else:
		for player in _effects.values():
			player.volume_linear = gain
			if gain == 0.0:
				player.stop()

func play_effect(id: String, pitch := 1.0) -> void:
	if muted("sfx") or level("sfx") == 0:
		return
	var player := _effects[id]
	player.pitch_scale = pitch
	if _playback:
		player.play()

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(settings_path)
	for channel in _levels:
		var value = cfg.get_value(channel, "level", _levels[channel])
		var off = cfg.get_value(channel, "muted", false)
		if value is int:
			_levels[channel] = clampi(value, 0, 100)
		_muted[channel] = off is bool and off
		_apply(channel)

func _save() -> void:
	var cfg := ConfigFile.new()
	for channel in _levels:
		cfg.set_value(channel, "level", level(channel))
		cfg.set_value(channel, "muted", muted(channel))
	if cfg.save(settings_path) != OK:
		push_warning("Не удалось сохранить настройки звука")

func _exit_tree() -> void:
	if not _save_timer.is_stopped():
		_save()
