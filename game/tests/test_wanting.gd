extends RefCounted

# Who wants what: which dishes a hungry driver would be happy with, by the hour.

const ELEVEN := Dishes.ALL + ["ham_sandwich", "toastie", "steak_and_chips", "lasagne", "meat_pie"]
const COLD := Dishes.COLD


func test_how_many(t) -> void:
	t.eq(Wanting.how_many(6), 3, "half of six")
	t.eq(Wanting.how_many(11), 6, "half of eleven, rounded up")
	t.eq(Wanting.how_many(1), 1, "never none")


func test_meals(t) -> void:
	t.eq(Wanting.meal_at(8.0), "breakfast", "8 is breakfast")
	t.eq(Wanting.meal_at(13.0), "lunch", "13 is lunch")
	t.eq(Wanting.meal_at(18.0), "tea", "18 is tea")
	t.eq(Wanting.meal_at(10.0), "", "10 is between")
	t.eq(Wanting.meal_at(25.0), Wanting.meal_at(1.0), "25 wraps to 1")


func _near(t, got: float, want: float, what: String) -> void:
	t.ok(absf(got - want) <= 0.005, "%s: %s, wanted about %s" % [what, got, want])


func test_spec_numbers(t) -> void:
	_near(t, Wanting.catches(COLD.slice(0, 1), Dishes.ALL, 10.0), 0.545, "one dish between meals")
	_near(t, Wanting.catches(COLD.slice(0, 2), Dishes.ALL, 10.0), 0.818, "two dishes between meals")
	_near(t, Wanting.catches(COLD.slice(0, 4), Dishes.ALL, 10.0), 0.985, "four dishes between meals")
	for h in [8.0, 10.0, 13.0, 18.0]:
		_near(t, Wanting.catches(COLD, Dishes.ALL, h), 1.0, "every cold dish at %s" % h)


func test_draw_is_a_set(t) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	for i in 200:
		var got := Wanting.draw(ELEVEN, float(i % 24), luck)
		t.eq(got.size(), Wanting.how_many(ELEVEN.size()), "half of them")
		var seen := {}
		for dish in got:
			t.ok(dish in ELEVEN, "%s is a dish" % dish)
			seen[dish] = true
		t.eq(seen.size(), got.size(), "no repeats")


func test_tea_leans_hot(t) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 11
	var counts := {"hot_chips": 0, "garden_salad": 0}
	for i in 4000:
		for dish in Wanting.draw(Dishes.ALL, 18.0, luck):
			if counts.has(dish):
				counts[dish] += 1
	t.ok(counts.hot_chips >= 1.5 * counts.garden_salad, "hot chips %s vs salad %s" % [counts.hot_chips, counts.garden_salad])
