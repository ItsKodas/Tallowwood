func has_number(words: String) -> bool:
	return range(10).any(func(digit): return words.contains(str(digit)))

func crate(kind: String, changes := {}) -> Dictionary:
	return Food.make(kind, "hill" if kind == "tomato" else "", 2).merged(changes, true)


func test_names(t):
	t.eq(FoodWords.name_of(crate("tomato")), "hill tomatoes", "raw")
	t.eq(FoodWords.name_of(crate("tomato", {"cooked": true})), "hill tomato sauce", "cooked")
	t.eq(FoodWords.name_of(crate("beef")), "raw beef", "raw beef")
	t.eq(FoodWords.name_of(crate("beef", {"cooked": true})), "cooked beef", "cooked beef")
	for kind in Tuning.STOCK_KG:
		t.ok(FoodWords.name_of(crate(kind)) != "", kind)

func test_what_can_be_seen(t):
	t.eq(FoodWords.looks(crate("tomato"), 0.0), "hill tomatoes", "plain")
	t.eq(FoodWords.looks(crate("tomato", {"cut": "fine"}), 0.0), "hill tomatoes, chopped fine", "chopped")
	t.eq(FoodWords.looks(crate("tomato", {"cut": "chunky", "cooked": true, "hot_until": 5.0}), 1.0), "hill tomato sauce, chunky, hot", "hot sauce")
	t.eq(FoodWords.looks(crate("beef", {"cooked": true, "hot_until": 5.0}), 6.0), "cooked beef, cold", "cold")

func test_tasting_gives_words_and_never_numbers(t):
	for ripeness in range(Tuning.RIPENESS_MIN, Tuning.RIPENESS_MAX + 1):
		for bed in Tuning.TOMATO_KG:
			var tomato := Food.make("tomato", bed, ripeness)
			for seconds in [0.0, 30.0, 90.0]:
				var words := FoodWords.taste(Food.cook(tomato, "flame", seconds, false, false) if seconds > 0.0 else tomato)
				t.ok(words.length() > 3 and words.ends_with("."), words)
				t.ok(not has_number(words), words)
	t.eq(FoodWords.taste(crate("pickle")), FoodWords.sentence(Food.words(crate("pickle"))), "the same words as the rules")
	var water := crate("pickle", {"sweet": 0.0, "sharp": 0.0})
	t.eq(FoodWords.taste(water), "Doesn't taste of much.", "nothing to taste")

func test_how_far_it_has_cooked(t):
	var seen := []
	for kg in [4.0, 3.0, 2.0]:
		seen.append(FoodWords.cooked_so_far(crate("beef", {"cooked": true, "kg": kg})))
	seen.append(FoodWords.cooked_so_far(crate("beef")))
	for words in seen:
		t.ok(words != "" and not has_number(words), words)
		t.eq(seen.count(words), 1, "'%s' isn't used twice" % words)

func test_what_i_am_holding(t):
	var world := World.start(1, {"Sam": "cook"})
	var view := world.view_for_players()
	t.eq(FoodWords.holding(view, "Sam"), "", "nothing")
	t.eq(FoodWords.holding(view, "Nobody"), "", "not in the crew")
	view.crates[90] = crate("tomato", {"id": 90, "cut": "fine"})
	view.players.Sam.holding = {"what": "crate", "id": 90}
	t.eq(FoodWords.holding(view, "Sam"), "Hill tomatoes, chopped fine", "a crate")
	view.plates[91] = {"id": 91, "dish": "parmy", "parts": [crate("tomato", {"cooked": true, "hot_until": 9.0})], "splash": null, "where": "held:Sam"}
	view.players.Sam.holding = {"what": "plate", "id": 91}
	t.eq(FoodWords.holding(view, "Sam"), "A parmy, hot", "a plate")
	view.plates[91].splash = crate("pickle")
	view.now = 20.0
	t.eq(FoodWords.holding(view, "Sam"), "A parmy with pickle, cold", "a cold one")
	view.players.Sam.holding = {"what": "plate", "id": 99}
	t.eq(FoodWords.holding(view, "Sam"), "", "already gone")
