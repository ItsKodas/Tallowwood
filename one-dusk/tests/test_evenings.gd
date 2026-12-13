const SIZES := {2: 6, 3: 8, 4: 10, 5: 12, 6: 14}
const FIRST_DAY_SIZES := {2: 4, 3: 6, 4: 6, 5: 8, 6: 10}
const WANTS := ["smoky", "hearty", "mild", "light"]
const DAYS := [[1, 1], [1, 2], [1, 3], [1, 4], [2, 1], [2, 2], [2, 3], [2, 4]]
const ABSOLUTES := ["nobody", "no one", "everyone", "everybody", "all", "none", "never", "every"]
const MOTIFS := {
	"smoky": ["smok", "campfire", "bonfire"],
	"hearty": ["hungry", "starving", "ravenous", "big eaters", "crews", "gang"],
	"mild": ["famil", "kids", "nans", "gentle"],
	"light": ["fresh"],
}
# Smoky, hearty, mild, light: direction of the real crowd against the guess.
const MOVES := {
	[1, 1]: [-1, 1, 0, 0], [1, 2]: [1, -1, 1, -1], [1, 3]: [0, -1, 1, 0], [1, 4]: [-1, 1, 0, 0],
	[2, 1]: [1, -1, 0, 0], [2, 2]: [0, 1, -1, 0], [2, 3]: [-1, 1, 1, 0], [2, 4]: [1, -1, 1, -1],
}


func total(counts: Dictionary) -> int:
	return counts.values().reduce(func(a, b): return a + b, 0)

func size_of(players: int, ed: Array) -> int:
	return (FIRST_DAY_SIZES if ed == [1, 1] else SIZES)[players]

func counts(d: Dictionary) -> Array:
	return WANTS.map(func(w): return d[w])

func seat_counts(vehicles: Array) -> Dictionary:
	var out := {"smoky": 0, "hearty": 0, "mild": 0, "light": 0}
	for v in vehicles:
		for want in v.wants:
			out[want] += 1
	return out

func kind_counts(vehicles: Array) -> Dictionary:
	var out := {}
	for v in vehicles:
		var key: String = v.kind + str(v.wants.size() if v.kind == "ute" else "")
		out[key] = out.get(key, 0) + 1
	return out

func test_crowd_sizes(t):
	for p in SIZES:
		for ed in DAYS:
			var d := Evenings.day(ed[0], ed[1], p)
			t.eq(total(d.crowd), size_of(p, ed), "crowd %s %d players" % [str(ed), p])
			t.eq(total(d.guess), size_of(p, ed), "guess %s %d players" % [str(ed), p])

# Day 1 of evening 1 is scaled down by hand. The rest is the table in the design.
func test_five_players_use_the_table(t):
	var table := {
		[1, 1]: ["clear", [3, 2, 3, 0], [1, 4, 3, 0]], [1, 2]: ["storm", [5, 3, 2, 2], [6, 2, 3, 1]],
		[1, 3]: ["hot", [1, 3, 3, 5], [1, 2, 4, 5]], [1, 4]: ["clear", [2, 3, 2, 5], [1, 4, 2, 5]],
		[2, 1]: ["clear", [4, 2, 4, 2], [5, 1, 4, 2]], [2, 2]: ["hot", [1, 4, 2, 5], [1, 5, 1, 5]],
		[2, 3]: ["storm", [4, 3, 4, 1], [2, 4, 5, 1]], [2, 4]: ["clear", [3, 3, 3, 3], [4, 2, 4, 2]],
	}
	for ed in table:
		var d := Evenings.day(ed[0], ed[1], 5)
		t.eq(d.weather, table[ed][0], "weather %s" % str(ed))
		t.eq(counts(d.guess), table[ed][1], "guess %s" % str(ed))
		t.eq(counts(d.crowd), table[ed][2], "crowd %s" % str(ed))
		t.eq(d.guess.keys().size(), 4, "guess keys")

func test_largest_remainder_breaks_ties_smoky_hearty_mild_light(t):
	var two := Evenings.day(2, 1, 2)
	t.eq(counts(two.crowd), [3, 0, 2, 1], "tie goes to smoky")
	t.eq(counts(Evenings.day(2, 1, 3).crowd), [3, 1, 3, 1], "tie between hearty and mild goes to both")
	t.eq(counts(Evenings.day(1, 1, 3).guess), [2, 2, 2, 0], "hearty beats light on a tie")

func test_vehicles_are_dealt_exactly_the_crowd(t):
	for p in SIZES:
		for ed in DAYS:
			var d := Evenings.day(ed[0], ed[1], p)
			t.eq(seat_counts(d.vehicles), d.crowd, "seats %s %d players" % [str(ed), p])

func test_vehicle_fleet_follows_the_table(t):
	var normal := {
		2: {"semi": 1, "ute2": 1, "ute1": 1, "caravan": 1}, 3: {"semi": 2, "ute2": 1, "caravan": 2},
		4: {"semi": 2, "ute2": 2, "caravan": 2}, 5: {"semi": 3, "ute2": 2, "ute1": 1, "caravan": 2},
		6: {"semi": 3, "ute2": 3, "ute1": 1, "caravan": 2},
	}
	for p in normal:
		t.eq(kind_counts(Evenings.day(1, 3, p).vehicles), normal[p], "normal %d" % p)
		var many: Dictionary = normal[p].duplicate()
		many.semi += 2
		many.ute2 -= 1
		if many.ute2 == 0:
			many.erase("ute2")
		t.eq(kind_counts(Evenings.day(1, 2, p).vehicles), many, "many %d" % p)
		t.eq(kind_counts(Evenings.day(2, 1, p).vehicles), many, "many e2 %d" % p)

func test_the_first_day_is_gentler(t):
	for p in SIZES:
		var first := Evenings.day(1, 1, p)
		var usual := Evenings.day(1, 3, p)
		t.ok(first.vehicles.size() < usual.vehicles.size(), "%d players, fewer vehicles" % p)
		t.eq([first.vehicles[0].kind, first.vehicles[0].wants], ["semi", ["hearty"]], "%d players, Col is first and hearty" % p)
		t.eq(kind_counts(first.vehicles).keys().map(func(k): return k.left(3)).has("car"), true, "%d players, still mixed" % p)
		t.eq(total(Evenings.day(2, 1, p).crowd), SIZES[p], "%d players, evening 2 starts full" % p)
	t.eq(counts(Evenings.day(1, 1, 2).crowd), [1, 2, 1, 0], "four diners")

func test_vehicle_shape_and_arrivals(t):
	var squares := {"semi": 3, "ute": 1, "caravan": 2}
	for p in SIZES:
		for ed in DAYS:
			var vs: Array = Evenings.day(ed[0], ed[1], p).vehicles
			t.eq(vs[0].kind, "semi", "Col's semi comes first")
			t.near(vs[0].arrives, 0.0, "first arrives at once")
			t.near(vs[-1].arrives, 170.0, "last arrives at 170")
			for i in vs.size():
				t.eq(vs[i].squares, squares[vs[i].kind], "squares")
				t.near(vs[i].arrives, i * 170.0 / (vs.size() - 1), "even spacing")
				if vs[i].kind != "ute":
					t.eq(vs[i].wants.size(), 1 if vs[i].kind == "semi" else 2, "diners")
				else:
					t.ok(vs[i].wants.size() in [1, 2], "ute diners")

func test_kinds_are_mixed_through_the_evening(t):
	for p in SIZES:
		for ed in DAYS:
			var vs: Array = Evenings.day(ed[0], ed[1], p).vehicles
			for i in range(2, vs.size()):
				t.ok(not (vs[i].kind == vs[i - 1].kind and vs[i].kind == vs[i - 2].kind), "no three alike in a row %s %d" % [str(ed), p])

func test_col_wants_hearty_on_day_one(t):
	for ed in [[1, 1], [2, 1]]:
		for p in SIZES:
			var d := Evenings.day(ed[0], ed[1], p)
			if d.crowd.hearty > 0:
				t.eq(d.vehicles[0].wants, ["hearty"], "Col %s %d players" % [str(ed), p])
	t.eq(Evenings.day(1, 1, 2).vehicles[0].wants, ["hearty"], "two players, evening 1")

func test_days_are_the_same_every_time(t):
	for ed in DAYS:
		t.eq(Evenings.day(ed[0], ed[1], 5), Evenings.day(ed[0], ed[1], 5), "repeatable %s" % str(ed))

func test_wants_are_not_dealt_in_sorted_blocks(t):
	var seats: Array = []
	for v in Evenings.day(1, 2, 5).vehicles:
		seats.append_array(v.wants)
	var changes := 0
	for i in range(1, seats.size()):
		changes += 1 if seats[i] != seats[i - 1] else 0
	t.ok(changes >= seats.size() / 2, "wants are shuffled across seats")

func test_the_radio_names_what_changed_and_only_that(t):
	for ed in DAYS:
		var d := Evenings.day(ed[0], ed[1], 5)
		var text: String = d.radio.to_lower()
		t.ok(text.length() > 20, "radio has text %s" % str(ed))
		t.ok(d.radio.split("\n").size() <= 2, "one or two lines %s" % str(ed))
		t.ok(not text.contains("parmy") and not text.contains("roll") and not text.contains("salad"), "no dish names")
		for c in text:
			t.ok(not c.is_valid_int(), "no numbers %s" % str(ed))
		for i in WANTS.size():
			var mentioned: bool = MOTIFS[WANTS[i]].any(func(m): return text.contains(m))
			t.eq(mentioned, MOVES[ed][i] != 0, "%s mentioned only if it moved %s" % [WANTS[i], str(ed)])
		for i in WANTS.size():
			t.eq(signi(d.crowd[WANTS[i]] - d.guess[WANTS[i]]), MOVES[ed][i], "%s moves the way the radio says %s" % [WANTS[i], str(ed)])

func test_nobody_turns_up_unannounced(t):
	for p in SIZES:
		for ed in DAYS:
			var d := Evenings.day(ed[0], ed[1], p)
			for i in WANTS.size():
				if d.guess[WANTS[i]] == 0 and MOVES[ed][i] == 0:
					t.eq(d.crowd[WANTS[i]], 0, "%s on %s, %d players" % [WANTS[i], str(ed), p])
	t.eq(counts(Evenings.day(2, 3, 3).crowd), [1, 4, 3, 0], "three players get one more hearty on evening 2 day 3 instead")
	t.eq(counts(Evenings.day(1, 1, 6).crowd), [2, 4, 3, 1], "six were told about their light diner")

func test_radio_never_says_a_want_is_gone(t):
	var words := RegEx.new()
	words.compile("(?i)\\b(" + "|".join(ABSOLUTES) + ")\\b")
	for ed in DAYS:
		var found := words.search(Evenings.day(ed[0], ed[1], 5).radio)
		t.ok(found == null, "absolute word %s in %s" % [found.get_string() if found else "", str(ed)])

func test_radio_does_not_depend_on_crew_size(t):
	for ed in DAYS:
		t.eq(Evenings.day(ed[0], ed[1], 2).radio, Evenings.day(ed[0], ed[1], 6).radio, "same radio %s" % str(ed))

func test_no_menu_wins_every_day(t):
	for evening in [1, 2]:
		var seen := {}
		for d in [1, 2, 3]:
			var b := Balance.best(evening, d)
			seen[str(b.board) + b.fire] = true
		t.ok(seen.size() >= 2, "evening %d needs at least two different menus" % evening)

func test_one_fixed_menu_costs_real_money(t):
	for evening in [1, 2]:
		var share := Balance.fixed_menu_total(evening) / float(Balance.best_total(evening))
		t.ok(share <= 0.8, "evening %d at %.3f" % [evening, share])

func test_the_radio_can_change_the_plan(t):
	for evening in [1, 2]:
		var changed := false
		for d in [1, 2, 3]:
			var a := Balance.best(evening, d, true)
			var b := Balance.best(evening, d)
			changed = changed or a.board != b.board or a.fire != b.fire
		t.ok(changed, "evening %d" % evening)

# Golden totals from a separate hand calculation; if they move, the crowds or the cooking rules changed.
func test_balance_matches_the_separate_calculation(t):
	t.eq(Balance.best_total(1), 424, "best 1"); t.eq(Balance.best_total(2), 468, "best 2")
	t.eq(Balance.fixed_menu_total(1), 320, "fixed 1"); t.eq(Balance.fixed_menu_total(2), 360, "fixed 2")

func test_balance_picks_boards_and_fires(t):
	var b := Balance.best(1, 1)
	t.eq(b.board, ["parmy", "roll"], "board"); t.eq(b.fire, "flame", "fire"); t.eq(b.takings, 116, "takings")
	var smoke := Balance.best(1, 2)
	t.eq([smoke.board, smoke.fire, smoke.takings], [["parmy", "roll"], "smoke", 152], "storm night")
	var salad := Balance.best(1, 3)
	t.eq(salad.board, ["parmy", "salad"], "hot night"); t.eq(salad.fire, "", "no roll, no fire")
	t.eq(Balance.best(2, 1, true).takings, 136, "guess crowd is paid on the guess")
