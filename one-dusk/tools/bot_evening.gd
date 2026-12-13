class_name BotEvening
extends SceneTree

# Bots play whole evenings without graphics. One tidy run of every crew size:
#   godot_console --headless --path one-dusk -s tools/bot_evening.gd
# Five players, 20 uneven runs of each evening, and what each job's choices are worth. Takes a few minutes:
#   godot_console --headless --path one-dusk -s tools/bot_evening.gd -- measure
# The same at another speed, or just how another crew size gets on ("slowness" is how many times longer everything takes):
#   godot_console --headless --path one-dusk -s tools/bot_evening.gd -- measure slowness=2 players=3
# Each run is named on stderr as it starts and finishes. If one crashes, add one_thread to play them in order. It's much slower.

const NAMES := ["Sam", "Alex", "Jo", "Kit", "Robin", "Lee"]
const PARTS := ["prep", "dusk"]
const RESULTS := ["hit", "miss", "flawed", "refused"]
const LOOKS_PER_SECOND := 4.0
const SEED := 20261214
const RUNS := 20
const EVENINGS := [1, 2]
const JOBS := ["grower", "cook", "fire", "builder", "yard_boss"]
const CUTS := ["whole", "fine", "chunky"]
# Room for the pause too, so a bot that never gets ready can't hold a run up forever.
const LONGEST_DAY_SECONDS := Tuning.PREP_SECONDS + Tuning.DUSK_SECONDS + 30.0

static var one_thread := false
static var _names_runs := false


func _initialize() -> void:
	var options := OS.get_cmdline_user_args()
	if options.has("measure"):
		var chosen := {"slowness": "1", "players": "5"}
		for option in options:
			if option.contains("="):
				chosen[option.get_slice("=", 0)] = option.get_slice("=", 1)
		one_thread = options.has("one_thread")
		_names_runs = true
		_measure(int(chosen.players), float(chosen.slowness))
		quit()
		return
	for evening in [1, 2]:
		for players in Tuning.BADGES_BY_CREW:
			print("\n=== Evening %d, %d players ===" % [evening, players])
			var days := play(evening, players)
			days.map(_print_day)
			_print_averages(days)
	quit()


# One page per day. A page lists, for each player, accepted actions by type, refusals, and seconds spent idle
# or watching the pot, in prep and at dusk. If there's an on_look, it gets the world after every look.
static func play(evening: int, players: int, set_up_bot := Callable(), on_look := Callable()) -> Array[Dictionary]:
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
		pages.append(_play_day(world, crew, bots, on_look))
	return pages


static func count(work: Dictionary) -> int:
	return work.actions.values().reduce(func(a, b): return a + b, 0)


# Everyone who went without: they gave up waiting, or their vehicle never got a spot.
static func unfed(day: Dictionary) -> int:
	return day.left_hungry.size() + day.drove_on.reduce(func(sum, vehicle): return sum + vehicle.diners, 0)


# Everyone who turned up, including anyone the Sign brought.
static func came(day: Dictionary) -> int:
	return day.plates.size() + unfed(day)


static func _play_day(world: World, crew: Dictionary, bots: Dictionary, on_look: Callable) -> Dictionary:
	var day: int = world.state.day
	var page := {"evening": world.state.evening, "day": day, "crew": {}, "prep_seconds": 0.0, "dusk_seconds": 0.0}
	for player in crew:
		page.crew[player] = {"badge": crew[player]}
		for part in PARTS:
			page.crew[player][part] = {"actions": {}, "refused": {}, "idle": 0.0, "watching": 0.0, "waiting_now": 0.0, "longest_wait": 0.0}
	for look in int(LONGEST_DAY_SECONDS * LOOKS_PER_SECOND):
		if world.state.day != day:
			break
		_one_look(world, crew, bots, page)
		if on_look.is_valid():
			on_look.call(world)
		if world.state.phase in PARTS:
			page[world.state.phase + "_seconds"] += 1.0 / LOOKS_PER_SECOND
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
			work.waiting_now = work.waiting_now + 1.0 / LOOKS_PER_SECOND if bot.idle or bot.watching_pot else 0.0
			work.longest_wait = maxf(work.longest_wait, work.waiting_now)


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
	print("Day %d: $%d, %d came, %s, hungry %d, drove on %d, plates wasted %d" % [
		day.day, day.takings, came(day), ", ".join(results), day.left_hungry.size(), unfed(day) - day.left_hungry.size(), wasted])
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
	return ", ".join(tally.keys().map(func(name): return "%s %s" % [name, tally[name]]))


# Measuring. Uneven runs: walks vary, everyone hesitates, and prep ends once they're all ready.

# Days from several runs of each evening, the same every time for the same settings.
static func uneven_days(players: int, runs: int, settings := {}) -> Array[Dictionary]:
	var evenings := []
	for evening in EVENINGS:
		for run in runs:
			evenings.append([evening, run])
	var played := []
	played.resize(evenings.size())
	var play_one := func(i: int) -> void: played[i] = _uneven_evening(evenings[i][0], evenings[i][1], players, settings)
	if one_thread:
		for i in evenings.size():
			play_one.call(i)
	else:
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(play_one, evenings.size()))
	var days: Array[Dictionary] = []
	for evening in played:
		days.append_array(evening)
	return days


static func _uneven_evening(evening: int, run: int, players: int, settings: Dictionary) -> Array[Dictionary]:
	var label := "evening %d, run %d, %d players, %s" % [evening, run, players, settings]
	if _names_runs:
		printerr("playing " + label)
	var seats := []
	var days := play(evening, players, func(bot):
		bot.ready_early = true
		bot.rng = RandomNumberGenerator.new()
		bot.rng.seed = hash([SEED, evening, run, seats.size()])
		seats.append(bot)
		for name in settings:
			bot.set(name, settings[name]))
	for day in days:
		day.run = run
	if _names_runs:
		printerr("finished " + label)
	return days


# Share of the time spent idle or watching, over all these days together.
static func waiting_share(days: Array, player: String, part: String) -> float:
	return _sum(days, func(d): return d.crew[player][part].idle + d.crew[player][part].watching) / _sum(days, func(d): return d[part + "_seconds"])


static func _sum(days: Array, number: Callable) -> float:
	return days.reduce(func(sum, day): return sum + number.call(day), 0.0)


# Only on days when the news changes the board or how the beef's cooked. The Sign doesn't count: it's set before the radio.
static func change_from_ignoring_the_radio(deaf: Array, normal: Array) -> Dictionary:
	return change(deaf.filter(bots_replan), normal.filter(bots_replan))


static func bots_replan(day: Dictionary) -> bool:
	var tonight := Evenings.day(day.evening, day.day, 5)
	var before := BotMenu.plan(tonight.guess)
	var after := BotMenu.plan(tonight.guess, BotMenu.changes_in(tonight.radio))
	return ["board", "beef_heat"].any(func(choice): return before[choice] != after[choice])


static func _best_plan_changes(day: Dictionary) -> bool:
	var heard := Balance.best(day.evening, day.day)
	var guessed := Balance.best(day.evening, day.day, true)
	return heard.board != guessed.board or heard.fire != guessed.fire


# How much the takings changed, as a percentage, with a 95% margin of error. Each run is compared with the same run
# as normal, a whole evening at a time, because one day's leftovers help the next.
static func change(days: Array, normal: Array) -> Dictionary:
	var gains := {}
	for i in days.size():
		var runs: Dictionary = gains.get_or_add(days[i].evening, {})
		runs[days[i].run] = runs.get(days[i].run, 0) + days[i].takings - normal[i].takings
	var gained := 0.0
	var variance := 0.0
	var freedom := 0
	for evening in gains:
		var each: Array = gains[evening].values()
		var mean := _average(each)
		gained += mean * each.size()
		variance += each.size() * _sum(each, func(gain): return (gain - mean) ** 2) / (each.size() - 1)
		freedom += each.size() - 1
	var usual := _sum(normal, func(d): return d.takings)
	return {"percent": 100.0 * gained / usual, "margin": 100.0 * _errors_either_side(freedom) * sqrt(variance) / usual}


# Standard errors either side for 95% (Student's t): 2.09 for 20 runs of one evening, 2.02 for 20 of each, 1.96 for endless runs.
# An approximation that's good to 0.03 from 3 degrees of freedom up.
static func _errors_either_side(freedom: int) -> float:
	return 1.96 + 2.372 / freedom + 2.823 / freedom ** 2 + 2.556 / freedom ** 3


static func _measure(players: int, slowness: float) -> void:
	var normal := uneven_days(players, RUNS, {"slowness": slowness})
	print("%d players, %d runs of each evening, everything takes %.2f times as long" % [players, RUNS, slowness])
	_print_waiting(normal)
	_print_outcomes(normal)
	if players == 5:
		_print_choices(normal, slowness)


# What each job's choices, the radio and the cuts are worth, against the bots choosing for themselves.
static func _print_choices(normal: Array, slowness: float) -> void:
	print("\nTakings against the bots' own plan, with a 95% margin of error")
	for job in JOBS:
		_print_change("plain " + job, uneven_days(5, RUNS, {"slowness": slowness, "plain": job}), normal)
	var deaf := uneven_days(5, RUNS, {"slowness": slowness, "ignores_radio": true})
	_print_change("ignores the radio", deaf, normal)
	print("  %-30s %s" % ["on days the bots' plan changes", _with_margin(change_from_ignoring_the_radio(deaf, normal))])
	print("  %-30s %s" % ["on days the best one does", _with_margin(change(deaf.filter(_best_plan_changes), normal.filter(_best_plan_changes)))])
	for cut in CUTS:
		_print_change("all sauce " + cut, uneven_days(5, RUNS, {"slowness": slowness, "always_cuts": cut}), normal)
	for evening in EVENINGS:
		print("  evening %d, best fixed menu: %d%% of the best total" % [evening, roundi(100.0 * Balance.fixed_menu_total(evening) / Balance.best_total(evening))])


static func _print_change(name: String, days: Array, normal: Array) -> void:
	var line := "  %-30s %s" % [name, _with_margin(change(days, normal))]
	for evening in EVENINGS:
		var is_it := func(d): return d.evening == evening
		var mine := days.filter(is_it)
		line += "   E%d $%d, %s, unfed %.1f" % [evening, 3.0 * _average(mine.map(func(d): return d.takings)), _with_margin(change(mine, normal.filter(is_it))), _average(mine.map(unfed))]
	print(line)


static func _with_margin(result: Dictionary) -> String:
	return "%+.1f%% ±%.1f" % [result.percent, result.margin]


static func _print_outcomes(days: Array) -> void:
	print("\nA day on average")
	_print_outcome("every day", days)
	for evening in EVENINGS:
		for day in [1, 2, 3]:
			_print_outcome("E%d day %d" % [evening, day], days.filter(func(d): return d.evening == evening and d.day == day))


static func _print_outcome(name: String, days: Array) -> void:
	var results := RESULTS.map(func(r): return "%s %.1f" % [r, _average(days.map(func(d): return d.plates.filter(func(p): return p.result == r).size()))])
	var share := 100.0 * _sum(days, unfed) / _sum(days, came)
	print("  %-9s $%3d  came %.1f, unfed %s = %.0f%% (hungry %.1f, drove on %.1f), %s" % [
		name, _average(days.map(func(d): return d.takings)), _average(days.map(came)), _spread(days.map(unfed)), share,
		_average(days.map(func(d): return d.left_hungry.size())), _average(days.map(func(d): return unfed(d) - d.left_hungry.size())), ", ".join(results)])


static func _print_waiting(days: Array) -> void:
	for evening in EVENINGS:
		var mine := days.filter(func(d): return d.evening == evening)
		print("Evening %d: prep lasts %s s, dusk %s s" % [evening, _spread(mine.map(func(d): return d.prep_seconds)), _spread(mine.map(func(d): return d.dusk_seconds))])
		for player in mine[0].crew:
			var line := "  %-10s" % mine[0].crew[player].badge
			for part in PARTS:
				var shares := mine.map(func(d): return 100.0 * waiting_share([d], player, part))
				line += "  %s: waiting %3d%% (%s), longest %s s, actions %s" % [part, roundi(100.0 * waiting_share(mine, player, part)), _range(shares),
					_spread(mine.map(func(d): return d.crew[player][part].longest_wait)), _spread(mine.map(func(d): return count(d.crew[player][part])))]
			print(line)


static func _spread(numbers: Array) -> String:
	return "%.1f (%s)" % [_average(numbers), _range(numbers)]


static func _range(numbers: Array) -> String:
	return "%d to %d" % [roundi(numbers.min()), roundi(numbers.max())]
