# Who does what, worked out in the lobby before anyone starts.

const ALL := ["Sam", "Alex", "Jo", "Kit", "Robin", "Lee"]


func crew(size: int) -> Array:
	return ALL.slice(0, size)

# Everyone clicks in turn, and whoever can't have what they clicked goes without.
func pick_all(players: Array, clicks: Dictionary) -> Dictionary:
	var wanted := {}
	for player in clicks:
		if CrewJobs.can_take(CrewJobs.shared_out(wanted, players), players, player, clicks[player]):
			wanted = CrewJobs.want(wanted, player, clicks[player])
	return CrewJobs.shared_out(wanted, players)

func jobs_covered(badges: Dictionary) -> Array:
	var out := {}
	for badge in badges.values():
		for job in badge.split("+"):
			out[job] = true
	return out.keys()


func test_one_click_gives_everyone_a_job_and_covers_them_all(t):
	for size in range(1, 7):
		var badges := CrewJobs.shared_out(CrewJobs.fill_in({}, crew(size)), crew(size))
		t.eq(badges.keys(), crew(size), "%d: everyone" % size)
		t.eq(jobs_covered(badges).size(), 5, "%d: every job" % size)
		t.eq(CrewJobs.still_picking(badges, crew(size)), [], "%d: nobody left" % size)
		if size > 1:
			var given := badges.values()
			var wanted: Array = Tuning.BADGES_BY_CREW[size].duplicate()
			given.sort()
			wanted.sort()
			t.eq(given, wanted, "%d: as the rules say" % size)

func test_the_click_keeps_what_people_picked(t):
	for size in range(2, 7):
		for badge in CrewJobs.cards(size):
			var wanted := CrewJobs.fill_in(CrewJobs.want({}, "Alex", badge), crew(size))
			var badges := CrewJobs.shared_out(wanted, crew(size))
			t.eq(badges.Alex, badge, "%d: Alex keeps %s" % [size, badge])
			t.eq([badges.size(), jobs_covered(badges).size()], [size, 5], "%d: and the rest are covered" % size)

func test_one_card_for_each_different_badge(t):
	t.eq(CrewJobs.cards(5), ["grower", "cook", "fire", "builder", "yard_boss"], "five")
	t.eq(CrewJobs.cards(6), CrewJobs.cards(5), "the sixth shares")
	t.eq(CrewJobs.cards(2), ["grower+fire+builder", "cook+yard_boss"], "two")
	t.eq(CrewJobs.cards(1).size(), 1, "alone")

func test_alone_i_do_everything_without_picking(t):
	var badges := CrewJobs.shared_out({}, ["Sam"])
	t.eq(jobs_covered(badges).size(), 5, "all five")
	t.eq(CrewJobs.still_picking(badges, ["Sam"]), [], "nothing to wait for")

func test_whoever_picked_first_keeps_it(t):
	t.eq(pick_all(crew(5), {"Jo": "cook", "Sam": "cook"}), {"Jo": "cook"}, "Sam goes without")
	var badges := {"Jo": "cook"}
	t.ok(not CrewJobs.can_take(badges, crew(5), "Sam", "cook"), "taken")
	t.ok(CrewJobs.can_take(badges, crew(5), "Jo", "cook"), "it's mine anyway")
	t.ok(CrewJobs.can_take(badges, crew(5), "Sam", "fire"), "free")
	t.ok(not CrewJobs.can_take(badges, crew(5), "Sam", "baker"), "no such job")
	t.ok(not CrewJobs.can_take(badges, crew(3), "Sam", "fire"), "not a card for three")

# So with six, all five jobs are always done.
func test_only_one_job_is_shared_by_six(t):
	var badges := pick_all(ALL, {"Sam": "cook", "Alex": "cook", "Jo": "cook", "Kit": "fire", "Robin": "fire"})
	t.eq(badges, {"Sam": "cook", "Alex": "cook", "Kit": "fire"}, "two cooks and no more sharing")
	t.eq(CrewJobs.still_picking(badges, ALL), ["Jo", "Robin", "Lee"], "who's left")
	t.ok(CrewJobs.can_take(badges, ALL, "Alex", "fire"), "a cook can go and share the fires instead")

func test_giving_a_job_up(t):
	var wanted := CrewJobs.want(CrewJobs.want({}, "Sam", "cook"), "Sam", "")
	t.eq(CrewJobs.shared_out(wanted, crew(5)), {}, "free again")

# Someone coming or going changes the cards, and people keep what they asked for if they can.
func test_jobs_follow_the_size_of_the_crew(t):
	var wanted := {}
	for pick in [["Sam", "grower"], ["Alex", "cook"], ["Jo", "builder"], ["Kit", "fire"], ["Robin", "yard_boss"]]:
		wanted = CrewJobs.want(wanted, pick[0], pick[1])
	var without_robin := CrewJobs.shared_out(wanted, crew(4))
	t.eq(without_robin, {"Sam": "grower", "Alex": "cook", "Jo": "fire+builder"}, "Jo picked before Kit")
	t.eq(CrewJobs.still_picking(without_robin, crew(4)), ["Kit"], "Kit picks again")
	t.eq(CrewJobs.shared_out(wanted, crew(5)).Kit, "fire", "and has the fires back when Robin is")
	t.eq(CrewJobs.shared_out({"Alex": "cook"}, crew(3)), {"Alex": "cook+fire+builder"}, "a bigger job")

func test_nobody_starts_until_everyone_has_picked(t):
	for size in range(2, 7):
		var wanted := {}
		for i in size:
			var badges := CrewJobs.shared_out(wanted, crew(size))
			t.eq(CrewJobs.still_picking(badges, crew(size)), crew(size).slice(i), "%d, %d picked" % [size, i])
			wanted = CrewJobs.want(wanted, ALL[i], Tuning.BADGES_BY_CREW[size][i])
		t.eq(CrewJobs.still_picking(CrewJobs.shared_out(wanted, crew(size)), crew(size)), [], "%d: ready" % size)
