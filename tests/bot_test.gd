extends SceneTree

const Battle = preload("res://core/battle.gd")
const Bot = preload("res://ai/duel_bot.gd")

func _initialize() -> void:
	seed(41862)
	var game := Battle.new()
	var bot := Bot.new(2)
	bot.rng.seed = 7461
	var state := game.create()
	state.actor = 2
	state.turn = 2
	state.hp[0] = 20
	var before := state.duplicate(true)
	if bot.choose(game, state) != "light" or before != state:
		push_error("Expected a light finisher without mutating battle state")
		quit(1)
		return
	var previous := 0
	for level in 3:
		bot = Bot.new(level)
		bot.rng.seed = 1342
		var hits := 0
		var mistakes := 0
		var timeouts := 0
		for n in 600:
			var result := bot.reaction({"qteKey":"D", "qteDuration":650})
			if result.key == null and result.ms == 650:
				timeouts += 1
			elif result.key == "D" and result.ms < 650:
				hits += 1
			elif result.key in ["A", "S", "F"] and result.ms < 650:
				mistakes += 1
		if hits <= previous or mistakes == 0 or timeouts == 0 or hits + mistakes + timeouts != 600:
			push_error("Invalid QTE distribution for difficulty %d" % level)
			quit(1)
			return
		previous = hits
		var seen := {}
		for duel in 32:
			state = game.create()
			for step in 300:
				if state.phase == "over":
					break
				var action := _input_for(bot, state, game)
				seen[action.id] = true
				if game.play(state, state.actor, action) == null:
					push_error("Rejected bot input %s in %s" % [action, state.phase])
					quit(1)
					return
			if state.winner == null:
				push_error("Bot duel did not finish")
				quit(1)
				return
		for id in ["defend", "block", "pray", "continue", "light", "medium", "heavy"]:
			if not seen.has(id):
				push_error("Missing bot action %s at difficulty %d" % [id, level])
				quit(1)
				return
	print("Bot passed: 96 duels, three difficulties, legal moves, prayer, blocks and QTE mistakes")
	quit()

func _input_for(bot: Bot, state: Dictionary, game: Battle) -> Dictionary:
	match state.phase:
		"choose":
			return {"id":bot.choose(game, state)}
		"windup", "defend_windup":
			return {"id":"windup" if state.phase == "windup" else "block", "pos":bot.aim(state)}
		"qte":
			var action := bot.reaction(state)
			action.id = "qte"
			return action
		_:
			return {"id":"continue"}
