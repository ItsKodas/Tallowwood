const TryOut := preload("res://tools/try_out.gd")


# Whoever starts the game takes a job the bots can manage without.
func test_everyone_gets_a_job(t):
	for size in range(2, 7):
		var names := BotEvening.NAMES.slice(0, size)
		var badges := TryOut.share_jobs(names)
		t.eq(badges.keys(), names, "%d players" % size)
		var given: Array = badges.values()
		var wanted: Array = Tuning.BADGES_BY_CREW[size].duplicate()
		given.sort()
		wanted.sort()
		t.eq(given, wanted, "the right jobs for %d" % size)
		t.ok(badges[names[0]].contains("builder"), "the host builds")
	var cooking := TryOut.share_jobs(BotEvening.NAMES.slice(0, 5), "cook")
	t.eq(cooking[BotEvening.NAMES[0]], "cook", "a job by name")
	t.ok(cooking.values().has("builder"), "then someone else builds")
	t.eq(TryOut.share_jobs(BotEvening.NAMES.slice(0, 5), "chef").size(), 5, "no such job, but everyone still gets one")
	t.eq(TryOut.share_jobs(["Sam"]), {"Sam": "grower+cook+fire+builder+yard_boss"}, "alone")

# Bots answer everything, so nothing waits on them, and the vote is up to whoever is testing.
func test_the_bots_leave_the_vote_to_you(t):
	for bots in range(1, 6):
		for mine in [true, false]:
			var yes := range(bots).filter(func(number): return BotPlayer.votes_yes(number)).size() + int(mine)
			t.eq(yes * 2 > bots + 1, mine, "%d bots and I say %s" % [bots, mine])
	t.ok(not PrivateAnswers.clean(BotPlayer.ANSWERS, "Alex", ["Alex", "Sam"]).is_empty(), "and the host takes their answers")
