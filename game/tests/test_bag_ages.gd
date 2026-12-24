extends RefCounted

# Slots of food keep the day they were made or picked, and when they go off.


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


func _row() -> Array:
	return Bag.empty(6)


func test_days_stack_oldest_on_top(t):
	Ages.today = 2
	var row := _row()
	row[0] = {"item": "tomatoes", "count": 5, "day": 1, "off": 120.0, "at": "shelf"}
	t.eq(Bag.put(row, "tomatoes", 3), 0, "all fit")
	t.eq(row[0], {"item": "tomatoes", "count": 8, "day": 1, "off": 120.0, "at": "shelf", "more": [{"count": 3}]}, "one stack, showing the old ones")
	t.ok(row[1] == null, "no second stack")
	_reset()


func test_about_as_old_keeps_the_older(t):
	Ages.today = 1
	var row := _row()
	row[0] = {"item": "tomatoes", "count": 5, "day": 1, "off": 120.0, "at": "shelf"}
	t.eq(Bag.put(row, "tomatoes", 2, {"day": 1, "off": 119.0, "at": "shelf"}), 0, "fits")
	t.eq(row[0], {"item": "tomatoes", "count": 7, "day": 1, "off": 119.0, "at": "shelf"}, "all as old as the older")
	t.ok(row[1] == null, "no second stack")
	_reset()


func test_empty_like_is_never_older(t):
	Ages.today = 3
	var fresh := _row()
	fresh[0] = {"item": "tomatoes", "count": 2}
	Bag.put(fresh, "tomatoes", 1)
	t.eq(fresh[0], {"item": "tomatoes", "count": 3}, "unstamped stays unstamped")
	_reset()


func test_take_oldest_first(t):
	Ages.today = 2
	var row := _row()
	row[0] = {"item": "tomatoes", "count": 3}
	row[3] = {"item": "tomatoes", "count": 3, "day": 1, "off": 100.0, "at": "shelf"}
	var took := []
	t.eq(Bag.take(row, "tomatoes", 4, took), 4, "got four")
	t.ok(row[3] == null, "the day 1 stack went first")
	t.eq(row[0].count, 2, "one from the fresh stack")
	t.eq(took.size(), 2, "two records")
	t.eq(took[0].day, 1, "oldest record first")
	t.eq(took[0].count, 3, "its count")
	t.eq(took[1], {"count": 1}, "unstamped has only a count")
	t.eq(Bag.oldest(took).day, 1, "oldest of them")
	t.eq(Bag.oldest([]), {}, "none")
	_reset()


func test_take_non_food_keeps_order(t):
	var row := _row()
	row[0] = {"item": "planks", "count": 5}
	row[4] = {"item": "planks", "count": 5}
	Bag.take(row, "planks", 3)
	t.eq(row[4].count, 2, "last slot first")
	t.eq(row[0].count, 5, "first untouched")


func test_take_from_keeps_the_stamp(t):
	var row := _row()
	row[0] = {"item": "tomatoes", "count": 5, "day": 1, "off": 120.0, "at": "shelf"}
	Bag.take_from(row, 0, 1)
	t.eq(row[0], {"item": "tomatoes", "count": 4, "day": 1, "off": 120.0, "at": "shelf"}, "what's left")
	t.eq(Bag.stamp_of(row[0]), {"day": 1, "off": 120.0, "at": "shelf"}, "stamp_of")


func test_shift_and_pour_carry_the_stamp(t):
	Ages.today = 2
	var row := _row()
	row[0] = {"item": "tomatoes", "count": 5, "day": 1, "off": 120.0, "at": "shelf"}
	Bag.shift(row, 0, 2)
	t.ok(row[0] == null, "moved")
	t.eq(row[2].day, 1, "keeps its day")
	t.eq(row[2].off, 120.0, "and its off")
	var other := _row()
	t.eq(Bag.pour(row, 2, other, 3), 3, "poured three")
	t.eq(other[0].day, 1, "day across")
	t.eq(other[0].off, 120.0, "off across")
	t.eq(row[2].count, 2, "the rest stays stamped")
	t.eq(row[2].day, 1, "still day 1")
	var more := _row()
	Bag.pour_like(row, 2, more, 2)
	t.eq(more[0].day, 1, "pour_like carries it too")
	row[0] = {"item": "tomatoes", "count": 4, "day": 1, "off": 120.0, "at": "shelf"}
	row[1] = {"item": "tomatoes", "count": 4, "day": 2, "off": 200.0, "at": "shelf"}
	Bag.shift(row, 0, 1)
	t.ok(row[0] == null, "a different day tops it up")
	t.eq([row[1].count, row[1].day, row[1].more], [8, 1, [{"count": 4, "day": 2, "off": 200.0, "at": "shelf"}]], "the older on top")
	_reset()


func test_room_counts_every_day(t):
	Ages.today = 2
	var row := _row()
	for i in 6:
		row[i] = {"item": "planks", "count": 1}
	row[3] = {"item": "tomatoes", "count": 19, "day": 1, "off": 100.0, "at": "shelf"}
	t.eq(Bag.room_for(row, "tomatoes"), Bag.stack_of("tomatoes") - 19, "fresh ones join yesterday's")
	t.eq(Bag.room_for(row, "tomatoes", {"day": 1, Ages.HOME: true}), 0, "our own can't")
	_reset()


func test_non_food_is_unchanged(t):
	var row := _row()
	Bag.put(row, "planks", 4, {"day": 1, "off": 9.0, "at": "shelf"})
	t.eq(row[0], {"item": "planks", "count": 4}, "no stamp on planks")
	Bag.take_from(row, 0, 1)
	t.eq(row[0], {"item": "planks", "count": 3}, "or after")


func test_carry_keeps_ages(t):
	Ages.today = 2
	var store := _row()
	store[0] = {"item": "tomatoes", "count": 6, "day": 1, "off": 120.0, "at": "fridge"}
	var person := {"bar": Bag.empty(Things.BAR), "pack": [], "back": Things.STARTING_PACK}
	Carry.fill_in(person)
	t.eq(Carry.pour_in(store, 0, person, 4), 4, "four went")
	var got: Dictionary = person.bar[0] if person.bar[0] != null else person.pack[0]
	t.eq(got.day, 1, "the stack has its day")
	t.eq(got.off, 120.0, "and off")
	t.eq(store[0].day, 1, "storage keeps its day")
	var took := []
	t.eq(Carry.take(person, "tomatoes", 2, took), 2, "took two")
	t.eq(took[0].day, 1, "and knows their day")
	_reset()
