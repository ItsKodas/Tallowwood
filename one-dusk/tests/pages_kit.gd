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
	if phase == "dusk":
		var words: Array = Lines.ORDERS.values().map(func(lines): return lines.reduce(func(a, b): return a if a.length() > b.length() else b))
		view.yard.squares = 14
		for i in 7:
			var number: int = [8, 2, 4, 6, 10, 12, 14][i]
			view.yard.vehicles.append(vehicle(number, "caravan", i * 2 + 1, {"loose": true}))
			for seat in 2:
				view.yard.diners.append(diner(20 + i * 2 + seat, number, words[i % 4], {"bench": i < 4, "patience": 10.0}))
				view.yard.orders.append(20 + i * 2 + seat)
		for i in 3:
			give_plate(view, 80 + i, "pass")
		view.yard.bell.merge({"hold_left": 30.0, "held": [view.yard.orders.pop_back()]}, true)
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
		PassPage.page.bind(21), PassPage.page.bind(0), PlatePage.make.bind("parmy", 21), PlatePage.make.bind("roll", 0),
		ServePage.page.bind(8), BoardPage.page, SignPage.page, BuildPage.page,
		RadioPage.page.bind(Evenings.DAYS[[2, 4]].radio),
	]

func vehicle(id: int, kind: String, square: int, changes := {}) -> Dictionary:
	var squares: int = {"semi": 3, "caravan": 2, "ute": 1}[kind]
	return {"id": id, "kind": kind, "squares": squares, "col": false, "loose": false, "square": square, "seconds_left": 30.0}.merged(changes, true)

func diner(id: int, vehicle_id: int, says := "", changes := {}) -> Dictionary:
	return {"id": id, "vehicle": vehicle_id, "says": says, "bench": false, "patience": 60.0, "served": false}.merged(changes, true)

# Dusk with a semi (7), a ute with two people (8) and a caravan still on the road (9).
# The semi's driver (20) hasn't ordered. The ute's driver (21) and passenger (22) have.
func busy_yard() -> Dictionary:
	var view := view_in("dusk")
	view.yard.vehicles = [vehicle(7, "semi", 1), vehicle(8, "ute", 4), vehicle(9, "caravan", 0)]
	view.yard.diners = [diner(20, 7), diner(21, 8, Lines.ORDERS.mild[0]), diner(22, 8, Lines.ORDERS.hearty[0], {"bench": true})]
	view.yard.orders = [21, 22]
	return view

# Everything on the shelves for all three dishes. The sauce is hot.
func stock(view: Dictionary) -> void:
	for crate in [[40, "chicken"], [41, "cheese"], [42, "bread"], [43, "pickle"]]:
		add(view, crate[0], crate[1], "shelf")
	add(view, 44, "tomato", "shelf", {"cooked": true, "cut": "fine", "kg": 2.0, "hot_until": 50.0})
	add(view, 45, "beef", "shelf", {"cooked": true, "kg": 2.0})

func give_plate(view: Dictionary, id: int, where := "held:Sam") -> void:
	view.plates[id] = {"id": id, "dish": "parmy", "parts": [], "splash": null, "where": where}
	if where.begins_with("held:"):
		view.players[where.trim_prefix("held:")].holding = {"what": "plate", "id": id}

# Everything that E, a button or the mouse would do right now, following each panel that opens another.
func every_deed(view: Dictionary, me := "Sam", mine := {}) -> Array:
	var to_look_at: Array = (Stations.places(view).keys() + [Stations.BUILD_AREA]).map(func(station): return StationUse.at(station, view, me, mine))
	to_look_at.append(ReadyNote.deed(view, me))
	return follow(to_look_at, view, me)

# deepest is how many panels to go through, one from another.
func follow(to_look_at: Array, view: Dictionary, me := "Sam", deepest := 3) -> Array:
	var found := []
	var seen := {}
	for depth in deepest + 1:
		var next := []
		for deed: Dictionary in to_look_at:
			if deed.is_empty():
				continue
			found.append(deed)
			if deed.has("open") and depth < deepest:
				var page: Dictionary = deed.open.call(view, me)
				if page.is_empty() or seen.has(all_words(page)):
					continue
				seen[all_words(page)] = true
				for one in page.rows:
					for button in one.buttons:
						next.append(button.do)
			if deed.has("place"):
				for x in Tuning.GRID_WIDTH:
					for y in range(Layout.BENCH_AREA.position.y, Tuning.GRID_HEIGHT):
						next.append(deed.place.call(view, me, Vector2(x + 0.5, y + 0.5)).get("do", {}))
		to_look_at = next
	return found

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
