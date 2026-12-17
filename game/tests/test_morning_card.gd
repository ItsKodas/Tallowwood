extends RefCounted

# The card each morning, with what sold yesterday.


func test_every_sold_thing_has_words(t):
	t.eq(MorningCard.sold_words("wood", 3), "3 firewood", "goods off the sign go by their sign")
	t.eq(MorningCard.sold_words("garden_salad", 5), "5 garden salads", "and dishes off the counter by their name")
	t.eq(["garden_salad", "lettuces", "radishes", "grass", "wood", "flowers"].map(func(item): return MorningCard.sold_words(item, 1)), ["1 garden salad", "1 lettuce", "1 radish", "1 cut grass", "1 firewood", "1 flower"], "one of them is for one")
	for item in Things.GOODS + Dishes.ALL:
		t.ok(not MorningCard.sold_words(item, 2).contains("null"), "words for %s" % item)


# A busy evening at the car park, with big numbers on each line, still fits on the smallest window it's played in, with a
# little room round the edge. The game's 1280x720 is shrunk to fit the window, and the letters are drawn on whole pixels at
# that size. A run with no screen has a tiny window, so it's shrunk by as much as the smallest window would shrink it.
func test_a_busy_car_park_fits_the_smallest_window(t):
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
		"day": 999, "sold": {}, "spent": big, "profit": -big, "stopped": big, "no_space": big, "car_park_busy": big, "no_way": 0,
		"drove_on": big, "gathered": {}, "passed_out": [],
	}
	for item in ["wood", "lettuces", "garden_salad"]:
		report.sold[item] = {"many": big, "paid": big}
	var says := "%d drove on while a car was coming or going in the car park." % big
	t.ok(MorningCard.notes(report).has(says), "says the car park was busy")
	t.ok(not MorningCard.notes(report.merged({"car_park_busy": 0}, true)).any(func(line): return "car park" in line), "and only when it was")
	var older := report.duplicate()
	older.erase("car_park_busy")
	t.ok(not MorningCard.notes(older).any(func(line): return "car park" in line), "nor from a day before it was counted")
	var tall := Brush.words_size(says, MorningCard.WIDTH, Brush.WORDS - 1)
	var full := Brush.words_size("%d wanted to, but there was nowhere left to park." % big, MorningCard.WIDTH, Brush.WORDS - 1)
	t.ok(tall.x <= MorningCard.WIDTH and tall.y <= full.y, "no wider than the card and no taller than the line about no room: %s" % tall)
	var card := MorningCard.new(report)
	tree.root.add_child(card)
	await tree.process_frame
	var size := card.get_combined_minimum_size()
	t.ok(size.x <= room.x and size.y <= room.y, "the card is %s, with %s to fit in" % [size, room])
	card.queue_free()
	tree.root.content_scale_factor = was
	await tree.process_frame
