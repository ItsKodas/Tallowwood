extends RefCounted

# Who wants what: which dishes a hungry driver would be happy with, by the hour.

const ELEVEN := Dishes.ALL + ["ham_sandwich", "toastie", "steak_and_chips", "lasagne", "meat_pie"]
const COLD := Dishes.COLD


func test_how_many(t) -> void:
	t.eq(Wanting.how_many(6), 3, "half of six")
	t.eq(Wanting.how_many(11), 5, "half of eleven, rounded down")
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
	_near(t, Wanting.catches(COLD.slice(0, 1), ELEVEN, 10.0), 0.455, "one dish between meals")
	_near(t, Wanting.catches(COLD.slice(0, 2), ELEVEN, 10.0), 0.727, "two dishes between meals")
	_near(t, Wanting.catches(COLD.slice(0, 4), ELEVEN, 10.0), 0.955, "four dishes between meals")
	_near(t, Wanting.catches(COLD, ELEVEN, 18.0), 0.849, "four cold at tea")
	_near(t, Wanting.catches(COLD, ELEVEN, 8.0), 0.886, "four cold at breakfast")


func test_step_three_numbers(t) -> void:
	for h in [8.0, 10.0, 13.0, 18.0]:
		_near(t, Wanting.catches(COLD, Dishes.ALL, h), 1.0, "four cold of six at %s" % h)
	_near(t, Wanting.catches(COLD.slice(0, 1), Dishes.ALL, 10.0), 0.5, "one cold of six")
	_near(t, Wanting.catches(COLD.slice(0, 2), Dishes.ALL, 10.0), 0.8, "two cold of six")


func test_draw_is_a_set(t) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	for i in 200:
		var got := Wanting.draw(ELEVEN, float(i % 24), luck)
		t.eq(got.size(), Wanting.how_many(ELEVEN.size()), "five dishes")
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
