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
		"drove_on": big, "gathered": {}, "passed_out": [],
	}
	for item in ["wood", "lettuces", "garden_salad"]:
		report.sold[item] = {"many": big, "paid": big}
	# A day saved while cars could be turned away for a busy car park says nothing about it now.
	t.ok(not MorningCard.notes(report.merged({"car_park_busy": big}, true)).any(func(line): return "car park" in line), "nothing about a busy car park")
	var card := MorningCard.new(report)
	tree.root.add_child(card)
	await tree.process_frame
	var size := card.get_combined_minimum_size()
	t.ok(size.x <= room.x and size.y <= room.y, "the card is %s, with %s to fit in" % [size, room])
	card.queue_free()
	tree.root.content_scale_factor = was
	await tree.process_frame
