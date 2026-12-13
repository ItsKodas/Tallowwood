const MIN_IN_PREP := 4
const MIN_IN_DUSK := 6
const MOST_WAITING := {"prep": 0.6, "dusk": 0.5}
const LONGEST_WAIT := 45.0

# Targets this build misses, each with what test_nobody_is_spare or test_idle_targets measured. The targets haven't moved.
# A new miss fails, so does a worse one, and so does one that's been fixed: take it off the list.
const KNOWN_SPARE := {
	"evening 1 day 1 prep grower": 3, "evening 1 day 1 dusk cook": 5, "evening 1 day 2 prep grower": 3, "evening 1 day 3 dusk fire": 4,
	"evening 2 day 2 prep cook": 1, "evening 2 day 2 dusk cook": 2, "evening 2 day 2 prep yard_boss": 3,
}
const KNOWN_WAITING := {
	"prep grower": 69, "dusk grower": 62, "prep cook": 73, "dusk cook": 74, "prep fire": 66, "dusk fire": 61, "prep yard_boss": 72, "dusk yard_boss": 60,
}
const KNOWN_LONG_WAITS := {
	"prep grower": 120, "dusk grower": 93, "prep cook": 84, "dusk cook": 183, "prep fire": 82, "dusk fire": 104,
	"prep builder": 117, "dusk builder": 107, "prep yard_boss": 118, "dusk yard_boss": 75,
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

# What's wrong with the list of known misses, if anything.
func surprises(missed: Dictionary, known: Dictionary, less_is_worse := false) -> Array:
	var out := []
	for name in missed:
		if not known.has(name):
			out.append("new: %s at %s" % [name, missed[name]])
		elif missed[name] < known[name] if less_is_worse else missed[name] > known[name]:
			out.append("worse: %s at %s, was %s" % [name, missed[name], known[name]])
	for name in known:
		if not missed.has(name):
			out.append("fixed: " + name)
	return out

func test_known_misses_stay_honest(t):
	t.eq(surprises({"a": 70}, {"a": 70}), [], "as expected")
	t.eq(surprises({"a": 65}, {"a": 70}), [], "better, but still a miss")
	t.eq(surprises({"a": 71}, {"a": 70}), ["worse: a at 71, was 70"], "worse")
	t.eq(surprises({"a": 3}, {"a": 4}, true), ["worse: a at 3, was 4"], "fewer actions is worse")
	t.eq(surprises({"a": 70}, {}), ["new: a at 70"], "new")
	t.eq(surprises({}, {"a": 70}), ["fixed: a"], "fixed")

func test_nobody_is_spare(t):
	var spare := {}
	for day in BotEvening.play(1, 5) + BotEvening.play(2, 5):
		for who in day.crew.values():
			for part in [["prep", MIN_IN_PREP], ["dusk", MIN_IN_DUSK]]:
				var done: int = BotEvening.count(who[part[0]])
				if done < part[1]:
					spare["evening %d day %d %s %s" % [day.evening, day.day, part[0], who.badge]] = done
	t.eq(surprises(spare, KNOWN_SPARE, true), [], "actions")

# Waiting is a percentage of all the days together. Long waits are the longest of any day, in seconds.
func test_idle_targets(t):
	var days := BotEvening.uneven_days(5, 3)
	var waiting := {}
	var long_waits := {}
	for player in days[0].crew:
		for part in MOST_WAITING:
			var name := "%s %s" % [part, days[0].crew[player].badge]
			var share := BotEvening.waiting_share(days, player, part)
			var longest: float = days.map(func(d): return d.crew[player][part].longest_wait).max()
			if share > MOST_WAITING[part]:
				waiting[name] = ceili(100.0 * share)
			if longest > LONGEST_WAIT:
				long_waits[name] = ceili(longest)
	t.eq(surprises(waiting, KNOWN_WAITING), [], "idle or watching too much")
	t.eq(surprises(long_waits, KNOWN_LONG_WAITS), [], "waited too long")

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
func test_bots_cope_without_answers(t):
	var crew := {"Sam": "grower", "Alex": "cook", "Jo": "fire", "Kit": "builder", "Robin": "yard_boss"}
	var world := World.start(1, crew)
	var bots := {}
	for player in crew:
		bots[player] = Bot.new()
	var on_the_way := []
	var accepted := 0
	var refused := 0
	for look in int((Tuning.PREP_SECONDS + Tuning.DUSK_SECONDS + 10.0) * 4):
		if world.state.day > 1:
			break
		var view := world.view_for_players()
		var before := view.hash()
		for request in on_the_way:
			var answer := world.request(request[0], request[1], request[2])
			accepted += 1 if answer.ok else 0
			refused += 0 if answer.ok else 1
		on_the_way = []
		for player in crew:
			bots[player].act(view, player, crew[player], func(action, args): on_the_way.append([player, action, args]))
		if view.hash() != before:
			t.ok(false, "bots changed the view")
		world.tick(0.25)
	t.ok(world.state.last_night.takings > 0, "takings")
	t.ok(refused * 5 < accepted, "%d refused, %d accepted" % [refused, accepted])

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
	t.eq(BotMenu.plan({"smoky": 5, "hearty": 3, "mild": 4, "light": 2}, {}, false).beef_heat, "flame", "a plain fire can't smoke beef")

func test_unknown_orders_are_guessed_from_the_forecast(t):
	t.eq(BotMenu.dealt({"smoky": 1, "hearty": 2, "mild": 4, "light": 1}), ["mild", "hearty", "mild", "mild", "smoky", "hearty", "mild", "light"], "spread out, most likely first")

func test_uneven_runs_differ_but_repeat(t):
	var two := BotEvening.uneven_days(5, 2)
	var again := BotEvening.uneven_days(5, 2)
	t.eq(two, again, "the same every time")
	t.ok(two[0].crew != two[3].crew, "two runs of the same day aren't alike")
