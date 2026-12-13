class_name BotEvening
extends SceneTree

# Bots play whole evenings without graphics:
#   godot_console --headless --path one-dusk -s tools/bot_evening.gd

const NAMES := ["Sam", "Alex", "Jo", "Kit", "Robin", "Lee"]
const PARTS := ["prep", "dusk"]
const RESULTS := ["hit", "miss", "flawed", "refused"]
const LOOKS_PER_SECOND := 4.0
# Room for the pause too, so a bot that never gets ready can't hold a run up forever.
const LONGEST_DAY_SECONDS := Tuning.PREP_SECONDS + Tuning.DUSK_SECONDS + 30.0


func _initialize() -> void:
	for evening in [1, 2]:
		for players in Tuning.BADGES_BY_CREW:
			print("\n=== Evening %d, %d players ===" % [evening, players])
			var days := play(evening, players)
			days.map(_print_day)
			_print_averages(days)
	quit()


# One page per day. A page lists, for each player, accepted actions by type, refusals, and seconds spent idle
# or watching the pot, in prep and at dusk.
static func play(evening: int, players: int, set_up_bot := Callable()) -> Array[Dictionary]:
	var crew := {}
	for i in players:
		crew[NAMES[i]] = Tuning.BADGES_BY_CREW[players][i]
	var world := World.start(evening, crew)
	var bots := {}
	for player in crew:
		bots[player] = Bot.new()
		if set_up_bot.is_valid():
			set_up_bot.call(bots[player])
	var pages: Array[Dictionary] = []
	for day in world.state.last_day:
		pages.append(_play_day(world, crew, bots))
	return pages


static func count(work: Dictionary) -> int:
	return work.actions.values().reduce(func(a, b): return a + b, 0)


static func _play_day(world: World, crew: Dictionary, bots: Dictionary) -> Dictionary:
	var day: int = world.state.day
	var page := {"day": day, "crew": {}, "prep_seconds": 0.0}
	for player in crew:
		page.crew[player] = {"badge": crew[player]}
		for part in PARTS:
			page.crew[player][part] = {"actions": {}, "refused": {}, "idle": 0.0, "watching": 0.0}
	for look in int(LONGEST_DAY_SECONDS * LOOKS_PER_SECOND):
		if world.state.day != day:
			break
		_one_look(world, crew, bots, page)
		if world.state.phase == "prep":
			page.prep_seconds += 1.0 / LOOKS_PER_SECOND
		world.tick(1.0 / LOOKS_PER_SECOND)
	page.merge(world.state.last_night)
	return page


static func _one_look(world: World, crew: Dictionary, bots: Dictionary, page: Dictionary) -> void:
	var view := world.view_for_players()
	for player in crew:
		var bot: Bot = bots[player]
		var work: Dictionary = page.crew[player].get(view.phase, {})
		bot.act(view, player, crew[player], func(action, args): return _ask(world, player, action, args, work))
		if not work.is_empty():
			work.idle += (1.0 / LOOKS_PER_SECOND) if bot.idle else 0.0
			work.watching += (1.0 / LOOKS_PER_SECOND) if bot.watching_pot else 0.0


static func _ask(world: World, player: String, action: String, args: Dictionary, work: Dictionary) -> Dictionary:
	var answer := world.request(player, action, args)
	if action != "ready" and not work.is_empty():
		var tally: Dictionary = work.actions if answer.ok else work.refused
		var name := action if answer.ok else "%s: %s" % [action, answer.why]
		tally[name] = tally.get(name, 0) + 1
	return answer


static func _print_day(day: Dictionary) -> void:
	var results := RESULTS.map(func(r): return "%s %d" % [r, day.plates.filter(func(p): return p.result == r).size()])
	var wasted: int = _total(day, "plate") - day.plates.size()
	print("Day %d: $%d, %s, hungry %d, drove on %d, plates wasted %d" % [
		day.day, day.takings, ", ".join(results), day.left_hungry.size(), day.drove_on.size(), wasted])
	for player in day.crew:
		for part in PARTS:
			var work: Dictionary = day.crew[player][part]
			print("  %-22s %s %3d actions, idle %3d s, watching %3d s  %s" % [
				day.crew[player].badge, part, count(work), work.idle, work.watching, _list(work.actions)])
			if not work.refused.is_empty():
				print("  %-22s      refused: %s" % ["", _list(work.refused)])


static func _total(day: Dictionary, action: String) -> int:
	return day.crew.values().reduce(func(sum, who): return sum + who.dusk.actions.get(action, 0), 0)


static func _print_averages(days: Array[Dictionary]) -> void:
	print("A day on average:")
	for player in days[0].crew:
		var line := "  %-22s" % days[0].crew[player].badge
		for part in PARTS:
			var work: Array = days.map(func(day): return day.crew[player][part])
			line += "  %s %4.1f actions, idle %3d s, watching %3d s" % [
				part, _average(work.map(count)), _average(work.map(func(w): return w.idle)), _average(work.map(func(w): return w.watching))]
		print(line)


static func _average(numbers: Array) -> float:
	return numbers.reduce(func(a, b): return a + b, 0.0) / numbers.size()


static func _list(tally: Dictionary) -> String:
	return ", ".join(tally.keys().map(func(name): return "%s %d" % [name, tally[name]]))
