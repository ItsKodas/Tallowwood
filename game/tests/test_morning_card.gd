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
	t.ok("The store's closed, so nobody will stop. Open up in Business." in MorningCard.notes(base.merged({"is_closed": true}, true)), "")
	t.ok("Nobody stopped. Drivers need a road sign, a till, and goods in a crate near it." in MorningCard.notes(base), "")


# Wal's fares and town buys are their own line, never in Orders. Bert's new finds, and the first morning there's a town, are
# notes.
func test_the_town_on_the_card(t):
	var base := {"day": 2, "sold": {}, "stopped": 0, "no_space": 0, "no_way": 0, "drove_on": 0, "gathered": {}, "passed_out": [], "profit": 0}
	var notes := MorningCard.notes(base.merged({"at_berts": ["find_bowser"], "town_news": true}, true))
	t.eq(notes.slice(0, 2), ["Wal's Cabs runs to Tallowwood now. Ring him from your phone.", "Something new at Bert's: an old bowser."], "")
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
