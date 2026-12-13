class_name BotEvening
extends SceneTree

# Bots play whole evenings without graphics. One tidy run of every crew size:
#   godot_console --headless --path one-dusk -s tools/bot_evening.gd
# Five players, 20 uneven runs of each evening, against the targets. Takes a few minutes:
#   godot_console --headless --path one-dusk -s tools/bot_evening.gd -- measure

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


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("measure"):
		_measure()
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
	var page := {"evening": world.state.evening, "day": day, "crew": {}, "prep_seconds": 0.0, "dusk_seconds": 0.0}
	for player in crew:
		page.crew[player] = {"badge": crew[player]}
		for part in PARTS:
			page.crew[player][part] = {"actions": {}, "refused": {}, "idle": 0.0, "watching": 0.0, "waiting_now": 0.0, "longest_wait": 0.0}
	for look in int(LONGEST_DAY_SECONDS * LOOKS_PER_SECOND):
		if world.state.day != day:
			break
		_one_look(world, crew, bots, page)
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
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(play_one, evenings.size()))
	var days: Array[Dictionary] = []
	for evening in played:
		days.append_array(evening)
	return days


static func _uneven_evening(evening: int, run: int, players: int, settings: Dictionary) -> Array[Dictionary]:
	var seats := []
	return play(evening, players, func(bot):
		bot.ready_early = true
		bot.rng = RandomNumberGenerator.new()
		bot.rng.seed = hash([SEED, evening, run, seats.size()])
		seats.append(bot)
		for name in settings:
			bot.set(name, settings[name]))


# Share of the time spent idle or watching, over all these days together.
static func waiting_share(days: Array, player: String, part: String) -> float:
	return _sum(days, func(d): return d.crew[player][part].idle + d.crew[player][part].watching) / _sum(days, func(d): return d[part + "_seconds"])


static func _sum(days: Array, number: Callable) -> float:
	return days.reduce(func(sum, day): return sum + number.call(day), 0.0)


static func _measure() -> void:
	var normal := uneven_days(5, RUNS)
	print("%d runs of each evening, five players" % RUNS)
	_print_waiting(normal)
	_print_takings("as designed", normal, normal)
	var slow := uneven_days(5, RUNS, {"slowness": 2.0})
	_print_takings("half speed", slow, normal)
	_print_waiting(slow)
	var plain := {}
	for job in JOBS:
		plain[job] = uneven_days(5, RUNS, {"plain": job})
		_print_takings("plain " + job, plain[job], normal)
	var deaf := uneven_days(5, RUNS, {"ignores_radio": true})
	_print_takings("ignores the radio", deaf, normal)
	var cuts := {"by plan": normal}
	for cut in CUTS:
		cuts[cut] = uneven_days(5, RUNS, {"always_cuts": cut})
		_print_takings("all sauce " + cut, cuts[cut], normal)
	_print_targets(normal, slow, plain, deaf)
	_print_cuts(cuts)


# One cut winning every day would mean there's nothing to choose.
static func _print_cuts(cuts: Dictionary) -> void:
	print("\nTakings (and diners left hungry) by how the sauce is cut")
	for evening in EVENINGS:
		for day in [1, 2, 3]:
			var line := "  E%d day %d:" % [evening, day]
			for cut in cuts:
				var mine: Array = cuts[cut].filter(func(d): return d.evening == evening and d.day == day)
				line += "  %s $%.0f (%.1f)" % [cut, _average(mine.map(func(d): return d.takings)), _average(mine.map(func(d): return d.left_hungry.size()))]
			print(line)
	for cut in cuts:
		print("  %s: $%.0f a day" % [cut, _average(cuts[cut].map(func(d): return d.takings))])


static func _print_targets(normal: Array, slow: Array, plain: Dictionary, deaf: Array) -> void:
	print("\nTargets, both evenings together")
	for part in PARTS:
		var shares := {}
		var longest := {}
		for player in normal[0].crew:
			var badge: String = normal[0].crew[player].badge
			shares[badge] = "%d%%" % roundi(100.0 * waiting_share(normal, player, part))
			longest[badge] = _spread(normal.map(func(d): return d.crew[player][part].longest_wait))
		print("  %s, idle or watching: %s" % [part, _list(shares)])
		print("  %s, longest wait in seconds: %s" % [part, _list(longest)])
	var cook: String = slow[0].crew.keys()[JOBS.find("cook")]
	var left_hungry := slow.map(func(d): return d.left_hungry.size())
	print("  half speed: %s hungry a day, over 3 on %d of %d days" % [_spread(left_hungry), left_hungry.filter(func(n): return n > 3).size(), slow.size()])
	print("  half speed, Cook busy: prep %d%%, dusk %d%%" % PARTS.map(func(part): return roundi(100.0 * (1.0 - waiting_share(slow, cook, part)))))
	for job in plain:
		print("  plain %s: takings %s" % [job, _change(plain[job], normal)])
	var changes_plan := func(d):
		var heard := Balance.best(d.evening, d.day)
		var guessed := Balance.best(d.evening, d.day, true)
		return heard.board != guessed.board or heard.fire != guessed.fire
	print("  ignoring the radio on days it changes the best plan: takings %s" % _change(deaf.filter(changes_plan), normal.filter(changes_plan)))
	for evening in EVENINGS:
		print("  evening %d, best fixed menu: %d%% of the best total" % [evening, roundi(100.0 * Balance.fixed_menu_total(evening) / Balance.best_total(evening))])


static func _change(days: Array, normal: Array) -> String:
	var takings := func(d): return d.takings
	return "%+.1f%%" % (100.0 * (_sum(days, takings) / _sum(normal, takings) - 1.0))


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


static func _print_takings(name: String, days: Array, normal: Array) -> void:
	print("%s:" % name)
	for evening in EVENINGS:
		for day in [0, 1, 2, 3]:
			var is_it := func(d): return d.evening == evening and (day == 0 or d.day == day)
			var mine := days.filter(is_it)
			var usual := normal.filter(is_it)
			var evenings := mine.size() / (3.0 if day == 0 else 1.0)
			var takings := _sum(mine, func(d): return d.takings) / evenings
			var results := RESULTS.map(func(r): return "%s %.1f" % [r, _sum(mine, func(d): return d.plates.filter(func(p): return p.result == r).size()) / mine.size()])
			print("  E%d %s: $%d (%s), hungry %s, drove on %s, %s" % [evening, "all  " if day == 0 else "day %d" % day, takings, _change(mine, usual),
				_spread(mine.map(func(d): return d.left_hungry.size())), _spread(mine.map(func(d): return d.drove_on.size())), ", ".join(results)])


static func _spread(numbers: Array) -> String:
	return "%.1f (%s)" % [_average(numbers), _range(numbers)]


static func _range(numbers: Array) -> String:
	return "%d to %d" % [roundi(numbers.min()), roundi(numbers.max())]
