func sauce(bed: String, ripeness: int) -> Dictionary:
	var raw := Food.make("tomato", bed, ripeness)
	var c := Food.cook(raw, "flame", (raw.kg - 2.0) * 15.0)
	c.hot_until = 100.0
	return c

func test_boiling_hill_sauce(t):
	var s := Food.strength(sauce("hill", 2))
	t.near(s.sweet, 4.5, "sweet"); t.near(s.sharp, 5.0, "sharp"); t.near(s.savoury, 2.0, "savoury")

func test_creek_sauce_goes_heavy_when_picked_late(t):
	var sides := [Food.make("chicken"), Food.make("cheese")]
	t.eq(Food.judge("parmy", sides + [sauce("creek", 2)], null, "mild", 0.0).result, "hit", "ripeness 2")
	t.eq(Food.judge("parmy", sides + [sauce("creek", 3)], null, "mild", 0.0).flaw, "heavy", "ripeness 3")

func test_pickle_saves_a_heavy_plate(t):
	var parts := [Food.make("chicken"), Food.make("cheese"), sauce("creek", 3)]
	t.eq(Food.judge("parmy", parts, Food.make("pickle"), "mild", 0.0).pay, 16, "saved")

func test_fire_changes_who_wants_the_roll(t):
	for fire in {"smoke": 80.0, "flame": 30.0}:
		var beef := Food.cook(Food.make("beef"), fire, {"smoke": 80.0, "flame": 30.0}[fire])
		beef.hot_until = 100.0
		var parts := [beef, Food.make("bread"), sauce("hill", 2)]
		t.eq(Food.judge("roll", parts, null, "smoky", 0.0).result, "hit" if fire == "smoke" else "miss", fire)
		t.eq(Food.judge("roll", parts, null, "hearty", 0.0).result, "miss" if fire == "smoke" else "hit", fire)

func test_salad_needs_creek_and_pickle(t):
	var parts := [Food.make("tomato", "creek", 1), Food.make("pickle"), Food.make("bread")]
	t.eq(Food.judge("salad", parts, null, "light", 999.0).pay, 16, "never cold")
	parts[0] = Food.make("tomato", "hill", 1)
	t.eq(Food.judge("salad", parts, null, "light", 0.0).result, "refused", "hill isn't juicy")

func test_salad_needs_whole_tomatoes(t):
	for cut in ["fine", "chunky"]:
		var tomato := Food.make("tomato", "creek", 1)
		tomato["cut"] = cut
		t.eq(Food.plate_matches("salad", [tomato, Food.make("pickle"), Food.make("bread")], null), false, cut)

func test_chopping_never_changes_the_final_taste(t):
	var whole := Food.cook(Food.make("tomato", "creek", 2), "flame", 90.0)
	var fine := Food.make("tomato", "creek", 2)
	fine["cut"] = "fine"
	same_crate(t, Food.cook(fine, "flame", 45.0), whole, "half the time")

func test_lid_burning_and_cold(t):
	var raw := Food.make("tomato", "hill", 1)
	t.near(Food.cook(Food.make("beef"), "smoke", 60.0, true).bitter, 0.0, "lid blocks smoke")
	t.near(Food.cook(raw, "flame", 30.0, false, false).bitter, 1.5, "unstirred burns")
	var parts := [Food.make("chicken"), Food.make("cheese"), sauce("hill", 2)]
	t.eq(Food.judge("parmy", parts, null, "mild", 101.0).flaw, "cold", "past hot_until")

func test_make_follows_the_crate_table(t):
	var creek := Food.make("tomato", "creek", 5)
	t.near(creek.kg, 8.0, "creek kg"); t.near(creek.sweet, 14.0, "sweet"); t.near(creek.sharp, 6.0, "sharp")
	t.eq(creek.portions, 8, "portions"); t.eq(creek.cooked, false, "raw")
	var beef := Food.make("beef")
	t.near(beef.savoury, 8.0, "beef savoury"); t.near(beef.rich, 8.0, "beef rich")

func test_cooking_keeps_the_original_and_never_goes_under_two_kg(t):
	var raw := Food.make("tomato", "hill", 3)
	var cooked := Food.cook(raw, "flame", 600.0)
	t.near(raw.kg, 4.0, "original untouched"); t.eq(raw.cooked, false, "original raw")
	t.near(cooked.kg, 2.0, "floor"); t.eq(cooked.cooked, true, "cooked")
	t.near(cooked.hot_until, 0.0, "cooking leaves hot_until alone")

# Seconds on each fire in turn. Everything boils off 2 kg and the Sharp that goes with it.
func test_tomatoes_never_take_on_smoke(t):
	for fires in [[["smoke", 80.0]], [["smoke", 80.0], ["flame", 30.0]], [["flame", 30.0], ["smoke", 80.0]],
			[["smoke", 40.0], ["flame", 15.0]], [["flame", 15.0], ["smoke", 40.0]], [["smoke", 400.0]]]:
		for cut in ["", "fine", "chunky"]:
			var tomato := Food.make("tomato", "hill", 2)
			tomato.cut = cut
			for fire in fires:
				tomato = Food.cook(tomato, fire[0], fire[1])
			var note := "%s %s" % [fires, cut]
			t.near(tomato.bitter, 0.0, note + " bitter"); t.near(tomato.smoke_bitter, 0.0, note + " smoke")
			t.near(tomato.kg, 2.0, note + " kg"); t.near(tomato.sharp, 10.0, note + " sharp"); t.near(tomato.sweet, 9.0, note + " sweet")
	var part := Food.cook(Food.make("tomato", "hill", 2), "smoke", 40.0)
	t.near(part.kg, 3.0, "still 40 s a kg"); t.near(part.sharp, 11.0, "and 1 Sharp a kg")

func test_smoke_bitter_is_tracked_separately(t):
	var burnt := Food.cook(Food.make("beef"), "smoke", 80.0)
	t.near(burnt.bitter, 4.0, "bitter"); t.near(burnt.smoke_bitter, 4.0, "from smoke")
	var scorched := Food.cook(Food.make("tomato", "hill", 1), "flame", 30.0, false, false)
	t.near(scorched.smoke_bitter, 0.0, "burning is not smoke")

func test_wrong_parts_are_refused(t):
	var parts := [Food.make("chicken"), Food.make("cheese"), Food.make("tomato", "hill", 2)]
	t.eq(Food.judge("parmy", parts, null, "mild", 0.0).result, "refused", "raw tomato isn't a sauce")
	t.eq(Food.judge("parmy", parts.slice(0, 2), null, "mild", 0.0).pay, 0, "missing part")

func test_a_bitter_plate_is_refused_by_mild_eaters(t):
	var burnt := Food.cook(Food.make("tomato", "hill", 2), "flame", 30.0, false, false)
	burnt.hot_until = 100.0
	var parts := [Food.make("chicken"), Food.make("cheese"), burnt]
	t.eq(Food.judge("parmy", parts, null, "mild", 0.0).result, "refused", "bitter")

func test_words_use_strength_not_points(t):
	t.eq(Food.words(sauce("hill", 2)), "very sharp, very sweet, a bit savoury", "sauce")
	t.eq(Food.words(Food.make("tomato", "creek", 1)), "a bit sharp", "weak creek")
	t.eq(Food.words(Food.make("bread")), "a bit sweet, a bit savoury", "bread")

func cook_in_steps(crate: Dictionary, fire: String, seconds: float, stirred: bool) -> Dictionary:
	var out := crate
	for i in int(round(seconds / 0.1)):
		out = Food.cook(out, fire, 0.1, false, stirred)
	return out

func same_crate(t, a: Dictionary, b: Dictionary, note: String) -> void:
	for key in ["kg", "sweet", "sharp", "savoury", "rich", "bitter", "smoke_bitter"]:
		t.near(a[key], b[key], note + " " + key)

func test_small_steps_match_one_long_cook(t):
	var hill := Food.make("tomato", "hill", 1)
	same_crate(t, cook_in_steps(hill, "flame", 30.0, false), Food.cook(hill, "flame", 30.0, false, false), "burn")
	var beef := Food.make("beef")
	same_crate(t, cook_in_steps(beef, "smoke", 80.0, true), Food.cook(beef, "smoke", 80.0), "smoke")

func test_smoked_roll_cooked_in_small_steps_still_hits_smoky(t):
	var beef := cook_in_steps(Food.make("beef"), "smoke", 80.0, true)
	beef.hot_until = 100.0
	var parts := [beef, Food.make("bread"), sauce("hill", 2)]
	t.eq(Food.judge("roll", parts, null, "smoky", 0.0).pay, 16, "smoky")

func test_a_few_seconds_of_burning_is_not_nothing(t):
	t.near(Food.cook(Food.make("tomato", "hill", 1), "flame", 10.0, false, false).bitter, 0.5, "half a point")

func hot_beef(fire: String, seconds: float) -> Dictionary:
	var beef := Food.cook(Food.make("beef"), fire, seconds)
	beef.hot_until = 100.0
	return beef

func parmy_sides() -> Array:
	return [Food.make("chicken"), Food.make("cheese")]

func test_a_little_less_sweet_still_balances_smoke(t):
	var beef := hot_beef("smoke", 80.0)
	for case in [[7.0, ""], [6.9, "harsh"]]:
		var tomato := sauce("hill", 2)
		tomato.sweet = case[0]
		t.eq(Food.judge("roll", [beef, Food.make("bread"), tomato], null, "smoky", 0.0).flaw, case[1], "%s sweet points in 2 kg, against 2 bitter" % case[0])

func test_harsh_when_smoke_has_no_sweet_to_balance_it(t):
	var parts := [hot_beef("smoke", 80.0), Food.make("bread"), Food.make("pickle")]
	var verdict := Food.judge("roll", parts, null, "smoky", 0.0)
	t.eq(verdict.result, "flawed", "result"); t.eq(verdict.flaw, "harsh", "flaw"); t.eq(verdict.pay, 4, "pay")

func test_watery_when_no_taste_reaches_three(t):
	var parts := parmy_sides() + [sauce("hill", 2)]
	for part in parts:
		for taste in Tuning.TASTES:
			part[taste] = 0.0 if taste == "bitter" else 1.0
	var verdict := Food.judge("parmy", parts, null, "mild", 0.0)
	t.eq(verdict.flaw, "watery", "flaw"); t.eq(verdict.result, "flawed", "result")

func test_light_refuses_bitter_and_rich(t):
	var parts := [Food.make("tomato", "creek", 1), Food.make("pickle"), Food.make("bread")]
	t.eq(Food.judge("salad", parts, null, "light", 0.0).result, "hit", "plain salad")
	parts[0].bitter = 8.0
	t.eq(Food.judge("salad", parts, null, "light", 0.0).result, "refused", "bitter")
	parts[0].bitter = 0.0
	parts[2].rich = 6.0
	t.eq(Food.judge("salad", parts, null, "light", 0.0).result, "refused", "rich 3 or more")

func test_mild_misses_at_savoury_four(t):
	var parts := parmy_sides() + [sauce("hill", 2)]
	t.eq(Food.judge("parmy", parts, null, "mild", 0.0).result, "hit", "savoury under 4")
	parts[0].savoury = 12.0
	t.eq(Food.judge("parmy", parts, null, "mild", 0.0).result, "miss", "savoury 4")

func test_only_pickle_can_be_a_splash(t):
	var parts := parmy_sides() + [sauce("hill", 2)]
	t.eq(Food.judge("parmy", parts, Food.make("bread"), "mild", 0.0).result, "refused", "bread splash")

func test_roll_can_use_pickle_instead_of_tomato(t):
	var parts := [hot_beef("flame", 30.0), Food.make("bread"), Food.make("pickle")]
	t.eq(Food.judge("roll", parts, null, "hearty", 0.0).pay, 16, "pickle roll")

func test_raw_beef_is_refused(t):
	var parts := [Food.make("beef"), Food.make("bread"), sauce("hill", 2)]
	t.eq(Food.judge("roll", parts, null, "hearty", 0.0).result, "refused", "raw beef")

func test_words_leave_out_weak_tastes_and_break_ties_by_taste_order(t):
	t.eq(Food.words(Food.make("beef")), "a bit savoury, a bit rich", "tie")
	t.eq(Food.words(Food.make("chicken")), "quite savoury", "one taste")
	var empty := Food.make("bread")
	for taste in Tuning.TASTES:
		empty[taste] = 1.0
	t.eq(Food.words(empty), "a hint of bitter", "only bitter counts under 1")

func test_a_trace_of_bitter_has_a_word(t):
	for case in [[0.9, "quite savoury"], [1.0, "quite savoury, a hint of bitter"], [1.9, "quite savoury, a hint of bitter"], [2.0, "quite savoury, a bit bitter"]]:
		var crate := Food.make("beef")
		crate.merge({"kg": 2.0, "savoury": 6.0, "rich": 0.0, "bitter": case[0]}, true)
		t.eq(Food.words(crate), case[1], "bitter %s in 2 kg" % case[0])

func test_steps_match_one_cook_past_the_floor_and_when_sweet_runs_out(t):
	var hill := Food.make("tomato", "hill", 1)
	same_crate(t, cook_in_steps(hill, "flame", 130.0, false), Food.cook(hill, "flame", 130.0, false, false), "burn out")
	t.near(Food.cook(hill, "flame", 130.0, false, false).sweet, 0.0, "sweet gone")
	var beef := Food.make("beef")
	same_crate(t, cook_in_steps(beef, "smoke", 200.0, true), Food.cook(beef, "smoke", 200.0), "smoke past floor")
