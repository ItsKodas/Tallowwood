extends RefCounted

# Food gets older. Ages holds the rules; these set its clock directly and put it back after.


func _clock(day: int, now: float) -> void:
	Ages.today = day
	Ages.now = now


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


func test_lives_match_the_spec(t):
	t.eq(Ages.LIVES.tomatoes, {"shelf": 96.0, "fridge": 192.0}, "tomatoes")
	t.eq(Ages.LIVES.lettuces, {"shelf": 72.0, "fridge": 144.0}, "lettuces")
	t.eq(Ages.LIVES.pumpkins, {"shelf": 240.0, "fridge": 240.0}, "pumpkins")
	t.eq(Ages.LIVES.loaves, {"shelf": 96.0, "fridge": 192.0}, "loaves")
	t.ok(Things.ITEMS.has(Ages.ROTTEN), "rotten food is an item")
	t.ok(Ages.ROTTEN in Things.STORABLE, "and can be stored")
	t.ok(not Ages.ROTTEN in Things.GOODS, "but isn't for the sign")


func test_stamp_now(t):
	_clock(1, 30.0)
	t.eq(Ages.stamp("tomatoes", "shelf"), {"day": 1, "off": 126.0, "at": "shelf"}, "food")
	t.eq(Ages.stamp("garden_salad", "fridge"), {"day": 1}, "a dish has only its day")
	t.eq(Ages.stamp("planks", "shelf"), {}, "not food")
	_reset()


func test_fridge_halves_the_rate(t):
	_clock(1, 30.0)
	var slot: Dictionary = Ages.stamp("tomatoes", "shelf")
	slot["item"] = "tomatoes"
	_clock(2, 54.0)
	var in_fridge: Dictionary = Ages.moved(slot, "fridge")
	t.eq(in_fridge.off, 54.0 + 0.75 * 192.0, "three quarters left, spread over the fridge's life")
	t.eq(in_fridge.at, "fridge", "now in a fridge")
	t.eq(in_fridge.day, 1, "still from day 1")
	_reset()


func test_older_keeps_the_worse(t):
	var got: Dictionary = Ages.older({"day": 2, "off": 100.0, "at": "shelf"}, {"day": 1, "off": 140.0, "at": "fridge"})
	t.eq(got, {"day": 1, "off": 100.0, "at": "shelf"}, "earlier day, earlier off, first's place")


func test_stages_and_words(t):
	_clock(0, 0.0)
	var cases := [[50.0, 0, "Good for about 2 more days."], [30.0, 0, "Good for about a day."], [20.0, 1, "Use it today."], [5.0, 2, "On the turn. Use it soon."]]
	for c in cases:
		var slot := {"item": "tomatoes", "day": 0, "off": c[0], "at": "shelf"}
		t.eq(Ages.stage(slot), c[1], "stage at %s hours" % c[0])
		t.eq(Ages.words(slot), c[2], "words at %s hours" % c[0])
	t.eq(Ages.stage({"item": "rotten_food"}), 3, "rotten")
	t.eq(Ages.words({"item": "rotten_food"}), "Rotten. Throw it in a bin.", "rotten words")
	t.eq(Ages.stage({"item": "planks"}), 0, "not food")
	t.eq(Ages.words({"item": "planks"}), "", "no words for it")
	_reset()


func test_unstamped_is_fresh_today(t):
	_clock(3, 80.0)
	var slot := {"item": "tomatoes", "count": 2}
	t.eq(Ages.day_of(slot), 3, "today")
	t.eq(Ages.stage(slot), 0, "fresh")
	_reset()


func test_dish_stages(t):
	_clock(4, 100.0)
	var today := {"item": "garden_salad", "day": 4}
	var old := {"item": "garden_salad", "day": 3}
	t.eq(Ages.stage(today, true), 0, "made today in a fridge")
	t.eq(Ages.words(today, "fridge"), "Keep it in a fridge. Good till tomorrow night.", "fridge words")
	t.eq(Ages.stage(old, true), 1, "made yesterday in a fridge")
	t.eq(Ages.stage(today, false), 1, "out of a fridge")
	t.eq(Ages.words(today, "shelf"), "Goes off tonight unless it's in a fridge.", "outside words")
	_reset()


func test_place_of(t):
	t.eq(Ages.place_of("fridge"), "fridge", "fridge")
	t.eq(Ages.place_of("freezer"), "freezer", "freezer")
	t.eq(Ages.place_of("bag"), "shelf", "anything else")


func test_a_place_with_no_row_lasts_as_long_as_a_fridge(t):
	_clock(1, 30.0)
	t.eq(Ages.stamp("tomatoes", "freezer").off, 30.0 + 192.0, "a freezer, for now")
	t.eq(Ages.life("tomatoes", "shelf"), 96.0, "a known place")
	_reset()
