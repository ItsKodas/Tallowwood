const MIN_IN_PREP := 4
const MIN_IN_DUSK := 6
const MOST_LOOKS := 2000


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

func test_nobody_is_spare(t):
	for day in BotEvening.play(1, 5):
		for player in day.crew:
			for part in [["prep", MIN_IN_PREP], ["dusk", MIN_IN_DUSK]]:
				var done: int = BotEvening.count(day.crew[player][part[0]])
				t.ok(done >= part[1], "day %d %s, %s: %d actions" % [day.day, part[0], player, done])

func test_extra_parking_matters(t):
	var never_stretch := func(bot): bot.stretches_yard = false
	var busy_days := [BotEvening.play(1, 5, never_stretch)[1], BotEvening.play(2, 5, never_stretch)[0]]
	for day in busy_days:
		t.ok(day.drove_on.size() > 0, "someone can't fit with 8 squares, $%d" % day.takings)

func test_bots_can_end_the_prep_early(t):
	var days := BotEvening.play(1, 5, func(bot): bot.ready_early = true)
	for day in days:
		t.ok(day.prep_seconds < Tuning.PREP_SECONDS, "day %d prep took %d s" % [day.day, day.prep_seconds])
		t.ok(day.prep_seconds > Tuning.RADIO_FROM_SECONDS, "day %d still heard the radio" % day.day)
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
