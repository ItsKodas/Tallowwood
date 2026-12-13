const MIN_IN_PREP := 4
const MIN_IN_DUSK := 6
const MOST_LOOKS := 2000
const MOST_WAITING := {"prep": 0.6, "dusk": 0.5}
const LONGEST_WAIT := 45.0

# Targets this build misses, each with what test_nobody_is_spare or test_idle_targets measured. The targets haven't moved.
# The slower ones are in targets/test_targets.gd.
const KNOWN_SPARE := {
	"evening 1 day 1 prep grower": 3, "evening 1 day 1 dusk cook": 2, "evening 1 day 2 prep grower": 3, "evening 1 day 3 dusk fire": 4,
	"evening 2 day 2 prep cook": 1, "evening 2 day 2 dusk cook": 4, "evening 2 day 2 prep yard_boss": 3,
}
const KNOWN_WAITING := {
	"prep grower": 68, "dusk grower": 57, "prep cook": 74, "dusk cook": 70, "prep fire": 66, "dusk fire": 58, "prep yard_boss": 72, "dusk yard_boss": 57,
}
const KNOWN_LONG_WAITS := {
	"prep grower": 119, "dusk grower": 96, "prep cook": 84, "dusk cook": 101, "prep fire": 82, "dusk fire": 92,
	"prep builder": 119, "dusk builder": 76, "prep yard_boss": 119, "dusk yard_boss": 75,
}
# The same waits averaged over the days, so one odd day can't hide the rest getting worse.
const KNOWN_USUAL_LONG_WAITS := {
	"prep grower": 89, "dusk grower": 54, "prep cook": 47, "dusk cook": 72, "prep fire": 56, "dusk fire": 48,
	"prep builder": 69, "dusk builder": 43, "prep yard_boss": 94, "dusk yard_boss": 51,
}


func evening_finishes(t, players: int) -> void:
	var days := BotEvening.play(1, players)
	t.eq(days.map(func(d): return d.day), [1, 2, 3], "every day was played")
	for day in days:
		t.ok(day.takings > 0, "%d players, day %d takings" % [players, day.day])

func test_evening_finishes_2(t):
	evening_finishes(t, 2)

func test_evening_finishes_3(t):
	evening_finishes(t, 3)

func test_evening_finishes_4(t):
	evening_finishes(t, 4)

func test_evening_finishes_5(t):
	evening_finishes(t, 5)

func test_evening_finishes_6(t):
	evening_finishes(t, 6)

func test_known_misses_stay_honest(t):
	t.eq(KnownMisses.surprises({"a": 70}, {"a": 70}), [], "as expected")
	t.eq(KnownMisses.surprises({"a": 65}, {"a": 70}), [], "better, but still a miss")
	t.eq(KnownMisses.surprises({"a": 71}, {"a": 70}), ["worse: a at 71, was 70"], "worse")
	t.eq(KnownMisses.surprises({"a": 3}, {"a": 4}, true), ["worse: a at 3, was 4"], "fewer actions is worse")
	t.eq(KnownMisses.surprises({"a": 70}, {}), ["new: a at 70"], "new")
	t.eq(KnownMisses.surprises({}, {"a": 70}), ["fixed: a"], "fixed")

func test_nobody_is_spare(t):
	var spare := {}
	for day in BotEvening.play(1, 5) + BotEvening.play(2, 5):
		for who in day.crew.values():
			for part in [["prep", MIN_IN_PREP], ["dusk", MIN_IN_DUSK]]:
				var done: int = BotEvening.count(who[part[0]])
				if done < part[1]:
					spare["evening %d day %d %s %s" % [day.evening, day.day, part[0], who.badge]] = done
	t.eq(KnownMisses.surprises(spare, KNOWN_SPARE, true), [], "actions")

# Waiting is a percentage of all the days together. Long waits are the longest of any day, in seconds.
func test_idle_targets(t):
	var days := BotEvening.uneven_days(5, 3)
	var waiting := {}
	var long_waits := {}
	var usual_long_waits := {}
	for player in days[0].crew:
		for part in MOST_WAITING:
			var name := "%s %s" % [part, days[0].crew[player].badge]
			var share := BotEvening.waiting_share(days, player, part)
			var longest_each_day := days.map(func(d): return d.crew[player][part].longest_wait)
			var longest: float = longest_each_day.max()
			if share > MOST_WAITING[part]:
				waiting[name] = ceili(100.0 * share)
			if longest > LONGEST_WAIT:
				long_waits[name] = ceili(longest)
				usual_long_waits[name] = ceili(longest_each_day.reduce(func(a, b): return a + b) / days.size())
	t.eq(KnownMisses.surprises(waiting, KNOWN_WAITING), [], "idle or watching too much")
	t.eq(KnownMisses.surprises(long_waits, KNOWN_LONG_WAITS), [], "waited too long")
	t.eq(KnownMisses.surprises(usual_long_waits, KNOWN_USUAL_LONG_WAITS), [], "waited too long on an average day")

func test_extra_parking_matters(t):
	var never_stretch := func(bot): bot.stretches_yard = false
	var busy_days := [BotEvening.play(1, 5, never_stretch)[1], BotEvening.play(2, 5, never_stretch)[0]]
	for day in busy_days:
		t.ok(day.drove_on.size() > 0, "someone can't fit with 8 squares, $%d" % day.takings)

func test_bots_can_end_the_prep_early(t):
	var days := BotEvening.play(1, 5, func(bot): bot.ready_early = true)
	for day in days:
		t.ok(day.prep_seconds < Tuning.PREP_SECONDS, "day %d prep took %d s" % [day.day, day.prep_seconds])
		t.ok(day.takings > 0, "day %d takings" % day.day)

# Over the network, requests arrive late, answers don't come back, and views are a little old.
func play_day_one_with_late_requests(t, looks_late: int) -> Dictionary:
	var crew := {"Sam": "grower", "Alex": "cook", "Jo": "fire", "Kit": "builder", "Robin": "yard_boss"}
	var world := World.start(1, crew)
	var bots := {}
	for player in crew:
		bots[player] = Bot.new()
	var on_the_way := []
	for i in looks_late:
		on_the_way.append([])
	var tally := {"accepted": 0, "refused": 0}
	for look in MOST_LOOKS:
		if world.state.day > 1:
			break
		var view := world.view_for_players()
		var before := view.hash()
		for request in on_the_way.pop_front():
			var answer := world.request(request[0], request[1], request[2])
			tally["accepted" if answer.ok else "refused"] += 1
		var asked := []
		for player in crew:
			bots[player].act(view, player, crew[player], func(action, args): asked.append([player, action, args]))
		on_the_way.append(asked)
		if view.hash() != before:
			t.ok(false, "bots changed the view")
		world.tick(0.25)
	t.ok(world.state.last_night.get("takings", 0) > 0, "takings")
	return tally

func test_bots_cope_without_answers(t):
	var tally := play_day_one_with_late_requests(t, 1)
	t.ok(tally.refused * 5 < tally.accepted, "%s" % tally)

func test_bots_cope_with_a_slow_connection(t):
	for looks_late in [3, 8]:
		play_day_one_with_late_requests(t, looks_late)

# Over the network, everyone sees that Robin caught the news before Robin hears what it was.
func test_bots_act_on_news_that_arrives_late(t):
	var crew := {"Sam": "grower", "Alex": "cook", "Jo": "fire", "Kit": "builder", "Robin": "yard_boss"}
	for looks_late in [2, 8, 40, MOST_LOOKS]:
		var world := World.start(1, crew)
		var bots := {}
		for player in crew:
			bots[player] = Bot.new()
		var news := {"says": "", "looks_left": looks_late}
		for look in MOST_LOOKS:
			if world.state.phase == "dusk":
				break
			var view := world.view_for_players()
			for player in crew:
				bots[player].act(view, player, crew[player], func(action, args):
					var answer := world.request(player, action, args)
					if action == "answer_radio" and answer.ok:
						news.says = answer.why)
			if news.says != "":
				news.looks_left -= 1
				if news.looks_left == 0:
					bots.Robin.hear(news.says)
			world.tick(0.25)
		t.ok(news.says != "", "Robin caught it")
		var is_smoked: bool = bots.Jo._beef_note.heat == "smoke"
		t.eq(is_smoked, looks_late == MOST_LOOKS, "%d looks late: the beef is smoked only if the news never came" % looks_late)

func test_bots_only_know_which_way_the_news_points(t):
	var guess := {"smoky": 4, "hearty": 3, "mild": 4, "light": 1}
	var news: String = Evenings.day(1, 1, 5).radio
	t.eq(BotMenu.plan(guess).beef_heat, "smoke", "before the news")
	t.eq(BotMenu.changes_in(news), {"smoky": -1, "hearty": 1, "mild": 0, "light": 0}, "directions, not numbers")
	t.eq(BotMenu.plan(guess, BotMenu.changes_in(news)).beef_heat, "flame", "after the news")
	t.eq(BotMenu.changes_in("Just static."), {}, "no news")

func test_every_order_line_is_understood(t):
	for want in Lines.ORDERS:
		for says in Lines.ORDERS[want]:
			t.eq(BotMenu.want_behind(says), want, says)
	t.eq(BotMenu.want_behind(""), "", "not ordered yet")

func test_badges_cover_every_job(t):
	for players in Tuning.BADGES_BY_CREW:
		var badges: Array = Tuning.BADGES_BY_CREW[players]
		t.eq(badges.size(), players, "%d badges" % players)
		for job in ["grower", "cook", "fire", "builder", "yard_boss"]:
			t.ok(badges.any(func(badge): return badge.split("+").has(job)), "%d players: %s" % [players, job])

func total(days: Array, badge: String, action: String) -> int:
	var sum := 0
	for day in days:
		for who in day.crew.values():
			if badge in ["", who.badge]:
				sum += who.prep.actions.get(action, 0) + who.dusk.actions.get(action, 0)
	return sum

func test_the_cut_follows_the_plan(t):
	t.eq(BotMenu.cut_for(2, true, true), "fine", "two lots to boil, so the pot is what we're waiting on")
	t.eq(BotMenu.cut_for(1, false, true), "fine", "it wouldn't be ready by dusk")
	t.eq(BotMenu.cut_for(1, true, true), "chunky", "one lot that has to stay hot through the orders")
	t.eq(BotMenu.cut_for(1, true, false), "fine", "rolls don't need hot sauce, so there's nothing to keep hot")

func test_bots_chop_for_sauce_and_leave_salads_whole(t):
	var days := BotEvening.play(1, 5) + BotEvening.play(2, 5)
	t.ok(total(days, "grower", "chop") >= 6, "the Grower chops most days: %d" % total(days, "grower", "chop"))
	for badge in ["cook", "fire", "builder"]:
		t.eq(total(days, badge, "chop"), 0, badge)
	var salads: int = days.reduce(func(sum, d): return sum + d.plates.filter(func(p): return p.dish == "salad").size(), 0)
	t.ok(salads >= 8, "%d salads" % salads)

func test_bots_can_be_told_one_cut(t):
	t.eq(total(BotEvening.play(1, 5, func(bot): bot.always_cuts = "whole"), "", "chop"), 0, "whole")
	t.ok(total(BotEvening.play(1, 5, func(bot): bot.always_cuts = "chunky"), "", "chop") > 0, "chunky")

func test_plain_jobs_make_no_choices(t):
	var builder := BotEvening.play(1, 5, func(bot): bot.plain = "builder")
	t.eq([total(builder, "", "patch"), total(builder, "", "build")], [0, 1], "no patches, one bench")
	var boss := BotEvening.play(1, 5, func(bot): bot.plain = "yard_boss")
	t.eq(total(boss, "", "answer_radio"), 0, "no radio"); t.eq(total(boss, "", "take_order") > 30, true, "still takes orders")
	var grower := BotEvening.play(1, 5, func(bot): bot.plain = "grower")
	t.eq(grower.map(func(d): return total([d], "", "pick")), [2, 2, 1], "one from each bed until the hill runs out")
	t.eq(total(grower, "", "chop"), 0, "nothing chopped")
	t.eq(BotMenu.plan({"smoky": 5, "hearty": 3, "mild": 4, "light": 2}, {}, false).beef_heat, "coals", "a plain fire can't smoke beef")

# Plays three days and hands the world over after every look.
func watch(evening: int, settings: Dictionary, look: Callable) -> void:
	BotEvening.play(evening, 5, func(bot):
		for name in settings:
			bot.set(name, settings[name]), look)

func test_a_plain_fire_is_always_coals(t):
	for evening in [1, 2]:
		var seen := {}
		watch(evening, {"plain": "fire"}, func(world):
			for pot in world.state.pots.values():
				seen[pot.fire.heat] = true
			for bundle in world.state.rack:
				seen[bundle.heat] = true)
		t.ok(seen.has("coals"), "evening %d has fires" % evening)
		t.eq([seen.has("flame"), seen.has("smoke")], [false, false], "evening %d, flame and smoke" % evening)

func test_a_plain_cook_still_gets_an_honest_sign(t):
	for evening in [1, 2]:
		var unlit := []
		watch(evening, {"plain": "cook"}, func(world):
			if world.state.phase == "dusk" and not world.state.yard.sign.lit and not unlit.has(world.state.day):
				unlit.append(world.state.day))
		t.eq(unlit, [], "evening %d, days the Sign offered something that wasn't on" % evening)

func test_everyone_who_came_is_counted(t):
	var sizes := []
	var days := BotEvening.play(1, 5, func(bot): bot.slowness = 2.0, func(world):
		if world.state.phase == "dusk":
			sizes.resize(world.state.day)
			if sizes[-1] == null:
				sizes[-1] = world.state.forecast.crowd.values().reduce(func(a, b): return a + b) + (Tuning.SIGN_DINERS if world.state.yard.sign.lit else 0))
	t.eq(days.map(BotEvening.came), sizes, "fed, hungry and drove on")
	t.eq(BotEvening.unfed({"left_hungry": [{}, {}], "drove_on": [{"diners": 2}, {"diners": 1}]}), 5, "people, not vehicles")

func test_changes_have_a_margin_of_error(t):
	var normal := []
	var other := []
	for evening in [1, 2]:
		for run in 20:
			for day in 3:
				normal.append({"evening": evening, "run": run, "takings": 100})
				other.append({"evening": evening, "run": run, "takings": 90 - 10 * (run % 2)})
	# Half the runs are down $30 of $300 and half $60. The standard error of the mean is $3.44, or 1.147%.
	var one := BotEvening.change(other.slice(0, 60), normal.slice(0, 60))
	t.near(one.percent, -15.0, "percent"); t.near(one.margin, 1.147 * 2.093, "20 runs of one evening")
	var both := BotEvening.change(other, normal)
	t.near(both.percent, -15.0, "percent"); t.near(both.margin, 0.811 * 2.024, "20 runs of each evening")

# The Sign is set before anyone hears the radio, so only the board and the beef can change.
func test_days_when_the_news_changes_what_bots_do(t):
	var days := []
	for evening in [1, 2]:
		for day in [1, 2, 3]:
			if BotEvening.bots_replan({"evening": evening, "day": day}):
				days.append([evening, day])
	t.eq(days, [[1, 1], [2, 3]], "from flame to smoke or back")

func test_unknown_orders_are_guessed_from_the_forecast(t):
	t.eq(BotMenu.dealt({"smoky": 1, "hearty": 2, "mild": 4, "light": 1}), ["mild", "hearty", "mild", "mild", "smoky", "hearty", "mild", "light"], "spread out, most likely first")

func test_uneven_runs_differ_but_repeat(t):
	var two := BotEvening.uneven_days(5, 2)
	BotEvening.one_thread = true
	var again := BotEvening.uneven_days(5, 1)
	BotEvening.one_thread = false
	t.eq(again, two.filter(func(d): return d.run == 0), "the same every time, on one thread or several")
	t.ok(two[0].crew != two[3].crew, "two runs of the same day aren't alike")
