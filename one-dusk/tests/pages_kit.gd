extends RefCounted

# Views and shortcuts for testing panels. Not a test file itself.


func view_in(phase := "prep", day := 1) -> Dictionary:
	var view := World.start(1, {"Sam": "cook", "Alex": "grower"}).view_for_players()
	view.merge({"phase": phase, "day": day, "crates": {}}, true)
	view.wood.merge({"dry_gum": 12, "dry_pine": 8, "green_gum": 4, "planks": 8}, true)
	return view

func add(view: Dictionary, id: int, kind: String, where: String, changes := {}) -> void:
	view.crates[id] = Food.make(kind, "hill" if kind == "tomato" else "").merged({"id": id, "where": where, "good_until_day": view.day}, true).merged(changes, true)
	if where.begins_with("held:"):
		view.players[where.trim_prefix("held:")].holding = {"what": "crate", "id": id}

func in_pot(view: Dictionary, id: int, pot: String, changes := {}) -> void:
	add(view, id, "tomato" if pot == "sauce" else "beef", "pot", changes)
	view.pots[pot].crate = id

# As much as there could be of everything, with the longest words.
func full_view(phase := "prep", day := 1) -> Dictionary:
	var view := view_in(phase, day)
	var id := 100
	for where in ["shelf", "road"]:
		for kind in Tuning.STOCK_KG.keys() + ["tomato", "tomato"]:
			for changes in [{}, {"cut": "chunky", "cooked": true, "hot_until": 0.0} if kind == "tomato" else {"hot_until": 50.0}]:
				add(view, id, kind, where, changes)
				id += 1
	add(view, 90, "tomato", "held:Sam", {"bed": "creek"})
	in_pot(view, 91, "sauce", {"cut": "chunky", "cooked": true, "hot_until": 50.0, "kg": 3.0})
	in_pot(view, 92, "meat", {"cooked": true, "kg": 2.0})
	view.pots.sauce.merge({"says": Lines.CATCHING, "fire": {"heat": "flame", "seconds_left": 5.0}}, true)
	view.pots.meat.merge({"says": Lines.SMOKY_ENOUGH, "lid": true, "fire": {"heat": "smoke", "seconds_left": 100.0}}, true)
	for i in 6:
		view.rack.append({"id": 60 + i, "heat": ["coals", "flame", "smoke"][i % 3], "label": "W".repeat(Tuning.LABEL_LETTERS) if i % 2 == 0 else ""})
	return view

func every_page(view: Dictionary, me := "Sam") -> Array:
	var pages := []
	for make in every_panel():
		pages.append(make.call(view, me))
	return pages.filter(func(page): return not page.is_empty())

func every_panel() -> Array[Callable]:
	return [
		CratesPage.shelves, CratesPage.deliveries, ChopPage.page, PotPage.page.bind("sauce"), PotPage.page.bind("meat"),
		FirePage.fire.bind("sauce"), FirePage.fire.bind("meat"), FirePage.rack, WoodPage.page,
	]

func row(page: Dictionary, key: String) -> Dictionary:
	var found: Array = page.rows.filter(func(one): return one.key == key)
	return {} if found.is_empty() else found[0]

func offers(page: Dictionary) -> Dictionary:
	var out := {}
	for one in page.rows:
		out[one.key] = one.buttons.map(func(button): return button.text)
	return out

func deed(page: Dictionary, key: String, text: String) -> Dictionary:
	var found: Array = row(page, key).get("buttons", []).filter(func(button): return button.text == text)
	return {} if found.is_empty() else found[0].do

func all_words(page: Dictionary) -> String:
	var out := PackedStringArray([page.title] + page.lines)
	for one in page.rows:
		out.append_array([one.name, one.detail])
		for button in one.buttons:
			out.append(button.text)
	return "\n".join(out)
