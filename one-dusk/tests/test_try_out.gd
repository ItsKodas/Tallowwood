const TryOut := preload("res://tools/try_out.gd")


func test_reads_options_either_way(t):
	var options := TryOut.read(PackedStringArray(["--join=26.1.2.3", "--shot", "C:/a b.png", "--alone", "--name", "Jo"]))
	t.eq(options.get("join"), "26.1.2.3", "with =")
	t.eq(options.get("shot"), "C:/a b.png", "with a space")
	t.eq(options.get("alone"), "", "nothing after it")
	t.eq(options.get("name"), "Jo", "the last one")
	t.eq(TryOut.read(PackedStringArray()), {}, "none")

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
