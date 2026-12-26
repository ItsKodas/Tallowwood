extends RefCounted

# The card each morning, with what sold yesterday.


func test_every_sold_thing_has_words(t):
	t.eq(MorningCard.sold_words("wood", 3), "3 firewood", "goods off the sign go by their sign")
	t.eq(MorningCard.sold_words("garden_salad", 5), "5 garden salads", "and dishes off the counter by their name")
	t.eq(["garden_salad", "lettuces", "radishes", "grass", "wood", "flowers"].map(func(item): return MorningCard.sold_words(item, 1)), ["1 garden salad", "1 lettuce", "1 radish", "1 cut grass", "1 firewood", "1 flower"], "one of them is for one")
	for item in Things.GOODS + Dishes.ALL:
		t.ok(not MorningCard.sold_words(item, 2).contains("null"), "words for %s" % item)


func test_the_two_lines_about_selling(t):
	var base := {"day": 2, "sold": {}, "stopped": 0, "no_space": 0, "no_way": 0, "drove_on": 0, "gathered": {}, "passed_out": []}
	t.ok("We're closed, so nobody will buy. Click CLOSED in Business." in MorningCard.notes(base.merged({"is_closed": true}, true)), "")
	t.ok("Nobody stopped. Drivers need a road sign, a till, and goods in a crate near it." in MorningCard.notes(base), "")


# Wal's fares and town buys are their own line, never in Orders. Bert's new finds, and the first morning there's a town, are
# notes.
func test_the_town_on_the_card(t):
	var base := {"day": 2, "sold": {}, "stopped": 0, "no_space": 0, "no_way": 0, "drove_on": 0, "gathered": {}, "passed_out": [], "profit": 0}
	var notes := MorningCard.notes(base.merged({"at_berts": ["find_bowser"], "town_news": true}, true))
	t.eq(notes.slice(1, 3), ["Wal's Cabs runs to Tallowwood now. Ring him from your phone.", "Bert's got a new thing in."], "after the stop's own state")
	t.ok(not MorningCard.notes(base).any(func(line): return "Bert's" in line or "Tallowwood" in line), "only when there's news")
	var tree: SceneTree = Engine.get_main_loop()
	var without := MorningCard.new(base.merged({"spent": 20}, true))
	var with := MorningCard.new(base.merged({"spent": 20, "town": 55}, true))
	for card in [without, with]:
		tree.root.add_child(card)
	await tree.process_frame
	t.eq(_words_in(with).filter(func(words): return words in ["Town", "-$55", "Orders", "-$20"]), ["Orders", "-$20", "Town", "-$55"], "")
	t.ok(not "Town" in _words_in(without), "no town line with nothing spent there")
	without.queue_free()
	with.queue_free()
	await tree.process_frame



# Today's profit, beside the money: what's come in since dawn, less what today's staff are owed for their hours so far.
func test_today_s_profit(t):
	var state := {"day": 3, "hour": 12.0, "money": 500, "money_at_dawn": 420, "staff": {}}
	t.eq(Homestead.profit_today(state), 80, "")
	# On 9 till 5: three hours on by noon. On 11 pm till 7 am, from the night before: one hour on, from dawn.
	state.staff = {"Bo": {"start": 9, "end": 17}, "Cy": {"start": 23, "end": 7}}
	t.eq(Staff.cost_so_far(state), (3 + 1) * Staff.WAGE, "")
	t.eq(Homestead.profit_today(state), 80 - 4 * Staff.WAGE, "")
	# Coins in an honesty box are today's: boxes are swept up every night.
	state.builds = {1: {"what": Tills.BOX, "coins": 30}, 2: {"what": "crate", "coins": 99}}
	t.eq(Homestead.profit_today(state), 80 + 30 - 4 * Staff.WAGE, "with the box")
	state.hour = 25.0
	t.eq(Staff.cost_so_far(state), (8 + 1 + 2) * Staff.WAGE, "past midnight, Cy's on again")
	state.hour = 26.5
	state.erase("builds")
	Homestead.apply(state, {"do": "morning", "report": {"day": 3}})
	t.eq([state.money_at_dawn, Homestead.profit_today(state)], [500, 0], "a new day starts at nothing")
	# An older save, opened at 3 pm with staff on since 9: today's profit starts at nothing.
	var old: Dictionary = Homestead.start(7).state
	old.erase("money_at_dawn")
	old.merge({"hour": 15.0, "money": 900, "staff": {"Bo": {"start": 9, "end": 17}}}, true)
	t.eq(Homestead.profit_today(Homestead.new(old, Homestead._blank_day()).state), 0, "an old save starts at nothing")
	t.eq(Hud._profit_part({"hour": 7.0, "money": 50, "money_at_dawn": 70}), {"words": "-$20", "tint": Hud.LOSS}, "")
	t.eq(Hud._profit_part({"hour": 7.0, "money": 90, "money_at_dawn": 70}), {"words": "+$20", "tint": Hud.PROFIT}, "")


# Every label's and line's words on a card, in order.
func _words_in(node: Node) -> Array:
	var out := []
	if node is PixelLabel:
		out.append(node.text)
	elif node is ChunkyLine:
		out.append_array(node.parts.filter(func(part): return part.has("words")).map(func(part): return part.words))
	for child in node.get_children():
		out.append_array(_words_in(child))
	return out


# A busy evening, with big numbers on each line, still fits on the smallest window it's played in, with a
# little room round the edge. The game's 1280x720 is shrunk to fit the window, and the letters are drawn on whole pixels at
# that size. A run with no screen has a tiny window, so it's shrunk by as much as the smallest window would shrink it.
func test_a_busy_evening_fits_the_smallest_window(t):
	var tree: SceneTree = Engine.get_main_loop()
	var smallest := Vector2(1090, 617)
	var shrinks := minf(smallest.x / 1280.0, smallest.y / 720.0)
	var was := tree.root.content_scale_factor
	for i in 3:
		tree.root.content_scale_factor *= shrinks / Brush.screen_scale()
		await tree.process_frame
	var room := smallest / shrinks - Vector2(40, 40)
	t.near(Brush.screen_scale(), shrinks, "drawn as on the smallest window")
	var big := 99999
	var report := {
		"day": 999, "sold": {}, "spent": big, "profit": -big, "stopped": big, "no_space": big, "no_way": 0,
		"drove_on": big, "gathered": {}, "passed_out": [], "town": big,
	}
	for item in ["wood", "lettuces", "garden_salad"]:
		report.sold[item] = {"many": big, "paid": big}
	# A day saved while cars could be turned away for a busy car park says nothing about it now.
	t.ok(not MorningCard.notes(report.merged({"car_park_busy": big}, true)).any(func(line): return "car park" in line), "nothing about a busy car park")
	# Money spent in town, and either the town's first news or Bert's new finds. Never both: the first morning there's a town,
	# Bert's shelves are days from changing.
	for town in [{"town_news": true}, {"at_berts": ["find_enamel_sign", "find_tractor_seat"]}]:
		var card := MorningCard.new(report.merged(town, true))
		tree.root.add_child(card)
		await tree.process_frame
		var size := card.get_combined_minimum_size()
		t.ok(size.x <= room.x and size.y <= room.y, "the card is %s, with %s to fit in" % [size, room])
		card.free()
	tree.root.content_scale_factor = was
	await tree.process_frame


# Which notes can go when the card is full, least useful first: never who's left, wages, the town's news or Bert's.
func test_which_notes_can_go(t):
	var report := {"day": 2, "sold": {}, "stopped": 3, "no_space": 1, "no_way": 0, "drove_on": 0, "gathered": {"wood": 2}, "passed_out": [],
		"wages": 40, "not_joined": ["sprinkler", "garden_tap"], "staff_left": ["Bazza left."], "town_news": true, "at_berts": ["find_bowser"], "news": ["Hello."], "dying": {"lettuces": 2}}
	var noted := MorningCard.noted(report)
	t.eq(noted.map(func(note): return note[1]), MorningCard.notes(report), "the same notes")
	var goes: Array = MorningCard.droppable(report).map(func(i): return noted[i][0])
	t.eq(goes, ["gathered", "no_space", "stopped", "news"], "least useful first")
	for kind in MorningCard.KEEPS:
		t.ok(noted.any(func(note): return note[0] == kind) and not kind in goes, "%s stays" % kind)


# Every row and every note at once, Town and an ambulance included, with long names and lots sold: it still fits. The notes
# that can go go first, then what sold folds into one line, then the rows close up, then all that sold is one line. The money,
# who's left, wages, the town's news, Bert's line, how sore my back is and the button always stay.
func test_everything_at_once_still_fits(t):
	var tree: SceneTree = Engine.get_main_loop()
	var smallest := Vector2(1090, 617)
	var shrinks := minf(smallest.x / 1280.0, smallest.y / 720.0)
	var was := tree.root.content_scale_factor
	for i in 3:
		tree.root.content_scale_factor *= shrinks / Brush.screen_scale()
		await tree.process_frame
	var room := smallest / shrinks - Vector2(40, 40)
	var big := 99999
	var long := ["WWWWWWWWWWWWWWWA", "WWWWWWWWWWWWWWWB", "WWWWWWWWWWWWWWWC", "WWWWWWWWWWWWWWWD", "WWWWWWWWWWWWWWWE"]
	var report := {
		"day": 999, "sold": {}, "spent": big, "profit": -big, "care": big, "town": big, "not_joined": ["sprinkler", "sprinkler", "garden_tap"], "wages": big,
		"stopped": big, "no_space": big, "no_way": big, "drove_on": big, "rotted": big, "burnt": big, "thrown_out": big,
		"news": ["%s renamed the place." % long[0]], "town_news": true, "at_berts": ["find_enamel_sign", "find_tractor_seat"],
		"ripe": {"lettuces": big, "radishes": big}, "is_closed": true, "staff_left": ["Bazza left: nobody paid him."],
		"praised": {long[0]: 1, long[1]: 1, long[2]: 1}, "gathered": {"wood": big, "stone": big, "flowers": big},
		"built": {long[3]: big, long[4]: big}, "passed_out": long.slice(0, 3), "stored_for": long.slice(3),
		"dying": {"lettuces": big, "radishes": big}, "ring": Pages.BY, "season": {"icon": Seasons.WINTER, "title": "Year 1, Winter 1", "lines": [MorningCard.SEASON[Seasons.WINTER]], "short": MorningCard.SEASON_SHORT[Seasons.WINTER]},
		"low": {"dishes": ["corn_salad", "pumpkin_wrap", "hot_chips"], "none": ["sweet_corn", "pumpkins"], "few": ["potatoes", "tomatoes"], "without": ["sweet_corn", "potatoes"],
			"off": ["corn_salad", "pumpkin_wrap"], "goods": {"pumpkins": 9}, "price": big, "makes": big, "can_pay": true},
	}
	for many_sold in [3, 20, Things.GOODS.size()]:
		report.sold = {}
		for item in Things.GOODS.slice(0, many_sold):
			report.sold[item] = {"many": big, "paid": big}
		var card := MorningCard.new(report, Day.SORE_ALL_DAY)
		tree.root.add_child(card)
		await tree.process_frame
		var size := card.get_combined_minimum_size()
		t.ok(size.x <= room.x and size.y <= room.y, "with %d sold the card is %s, with %s to fit in" % [many_sold, size, room])
		var words := _words_in(card)
		for kept in ["Orders", "Town", "Ambulance", "Profit", MorningCard.sore_words(Day.SORE_ALL_DAY), report.staff_left[0],
				"Wages came to $%d." % big, TownWords.town_news(), TownWords.at_berts(report.at_berts)]:
			t.ok(kept in words, "%s is still there with %d sold" % [kept, many_sold])
		t.ok(card.find_children("", "ChunkyButton", true, false).size() in [2, 4], "and the buttons to ring Merv and start the day, with two for what's low if there's room")
		if many_sold > 3:
			t.ok(words.any(func(line): return line.ends_with("more things") or line.ends_with("things sold")), "the rest of what sold, or all of it, is one line")
		# It leaves out no more than it must: trying each way in turn stops at the same one.
		if many_sold <= 20:
			var drops := MorningCard.droppable(report)
			var slow := MorningCard.new(report, Day.SORE_ALL_DAY)
			tree.root.add_child(slow)
			slow._is_short = card._is_short
			for way in MorningCard._ways_to_fit(drops.size(), many_sold):
				slow._show_way(drops, way)
				await tree.process_frame
				if slow.get_combined_minimum_size().y <= MorningCard.most_high(card.get_viewport_rect().size.y):
					break
			t.eq(words, _words_in(slow), "the fullest card that fits, with %d sold" % many_sold)
			slow.free()
		card.free()
	tree.root.content_scale_factor = was
	await tree.process_frame


# The smallest window at the biggest UI size has the fewest units of all: everything at once still fits, with EDGE above and
# below, the button included. A bigger window keeps the old most.
func test_fits_the_smallest_window_at_the_biggest_ui_size(t):
	t.eq(MorningCard.most_high(720.0), 680.0, "")
	t.eq(MorningCard.most_high(2000.0), MorningCard.MOST_HIGH, "")
	t.eq(MorningCard.most_high(UiSize.LEAST_ROOM.y), UiSize.LEAST_ROOM.y - MorningCard.EDGE * 2.0, "")
	var tree: SceneTree = Engine.get_main_loop()
	var window := tree.root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	window.content_scale_factor = UiSize.pixels(UiSize.LEAST_ROOM, 8)
	await tree.process_frame
	var units := window.get_visible_rect().size
	t.near(units.y, UiSize.LEAST_ROOM.y, "617 units high")
	var big := 99999
	var long := ["WWWWWWWWWWWWWWWA", "WWWWWWWWWWWWWWWB", "WWWWWWWWWWWWWWWC", "WWWWWWWWWWWWWWWD", "WWWWWWWWWWWWWWWE"]
	var report := {
		"day": 999, "sold": {}, "spent": big, "profit": -big, "care": big, "town": big, "wages": big,
		"stopped": big, "no_space": big, "no_way": big, "drove_on": big, "rotted": big, "burnt": big, "thrown_out": big,
		"news": ["%s renamed the place." % long[0]], "town_news": true, "at_berts": ["find_enamel_sign", "find_tractor_seat"],
		"ripe": {"lettuces": big, "radishes": big}, "is_closed": true, "staff_left": ["Bazza left: nobody paid him."],
		"praised": {long[0]: 1, long[1]: 1, long[2]: 1}, "gathered": {"wood": big, "stone": big, "flowers": big},
		"built": {long[3]: big, long[4]: big}, "passed_out": long.slice(0, 3), "stored_for": long.slice(3),
	}
	for item in Things.GOODS:
		report.sold[item] = {"many": big, "paid": big}
	var card := MorningCard.new(report, Day.SORE_ALL_DAY)
	tree.root.add_child(card)
	await tree.process_frame
	var size := card.get_combined_minimum_size()
	t.ok(size.y <= units.y - MorningCard.EDGE * 2.0, "the card is %s in %s" % [size, units])
	t.ok(size.x <= units.x, "")
	t.eq(card.find_children("", "ChunkyButton", true, false).size(), 1, "the button's there")
	card.free()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	await tree.process_frame
