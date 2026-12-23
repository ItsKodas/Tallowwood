extends "res://tests/kitchen_land.gd"

# Hot plates in your hands: taken from a hotbox, they stay hot for a minute on the cook clock, and never past when their stack
# would have dried out. Put back, they're never hotter than they were. Only a hot one is served, and a cold one goes in a bin.

const TEST_FOLDER := "user://hot_plates_tests/"


func _clocks(hour: float, cook: float) -> void:
	land.state.hour = hour
	land.state.cook_clock = cook
	Ages.set_clock(land.state)


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0
	Ages.cook_now = 0.0


func me() -> Dictionary:
	return land.state.people[SAM]


func chips(count: int, hot: float) -> Dictionary:
	return {"item": "hot_chips", "count": count, "day": Ages.today, "hot": hot}


# A hotbox in reach of the kitchen's spot, holding these slots, the rest empty.
func hotbox_of(given: Array, cell := Vector2i(22, 10)) -> int:
	var id := put("hotbox", cell)
	var slots: Array = Bag.empty(Things.BUILDS.hotbox.slots)
	for i in given.size():
		slots[i] = given[i]
	land.set_build(id, {"slots": slots})
	return id


func plate(cold_at: float, dries := -1.0, dish := "hot_chips") -> Dictionary:
	var out := {"dish": dish, "cold_at": cold_at}
	if dries >= 0.0:
		out["dries"] = dries
	return out


func test_take_from_hotbox(t):
	kitchen()
	_clocks(12.0, 100.0)
	var now := Ages.now
	var box := hotbox_of([chips(3, now + 8.0)])
	land.set_person(SAM, {"off_hand": {"item": "flashlight", "count": 1}, "light_on": true})
	# What's read may lag the host's clock: the host stamps by state.cook_clock.
	Ages.cook_now = 99.0
	t.eq(land.request(SAM, "take_plate", {"id": box, "dish": "hot_chips"}), "", "")
	t.eq(me().plates, ["hot_chips"], "in my hands")
	t.eq(me().warm, [{"dish": "hot_chips", "cold_at": 160.0, "dries": now + 8.0}], "hot for a minute by the host's cook clock, and no longer than its stack")
	t.eq([me().off_hand, me().light_on], [null, false], "the plate goes in the Off hand")
	t.eq(Carry.count(me(), "flashlight"), 1, "and the flashlight in the bag")
	t.eq(Bag.count(land.state.builds[box].slots, "hot_chips"), 2, "")
	# Clicking its slot does the same.
	t.eq(land.request(SAM, "fetch", {"id": box, "slot": 0, "many": 1}), "", "")
	t.eq(me().plates, ["hot_chips", "hot_chips"], "")
	t.eq(me().warm.size(), 2, "")
	t.eq(Carry.count(me(), "hot_chips"), 0, "never in the bag")
	_reset()


func test_take_skips_dried_stacks(t):
	kitchen()
	_clocks(12.0, 100.0)
	var box := hotbox_of([chips(2, Ages.now - 0.5)])
	t.eq(land.request(SAM, "take_plate", {"id": box, "dish": "hot_chips"}), Kitchen.DRIED, "only dried ones")
	t.eq(land.request(SAM, "fetch", {"id": box, "slot": 0, "many": 1}), Kitchen.DRIED, "")
	t.eq(me().get("plates", []), [], "")
	t.eq(land.request(SAM, "take_plate", {"id": hotbox_of([], Vector2i(22, 11)), "dish": "hot_chips"}), Homestead.GONE, "none at all")
	_reset()


func test_near_dry_is_cold_at_dries(t):
	kitchen()
	_clocks(12.0, 100.0)
	var box := hotbox_of([chips(1, Ages.now + 0.5)])
	t.eq(land.request(SAM, "take_plate", {"id": box, "dish": "hot_chips"}), "", "")
	var warm: Dictionary = me().warm[0]
	t.ok(Hot.plate_is_hot(warm), "hot now")
	_clocks(12.5, 130.0)
	t.ok(not Hot.plate_is_hot(warm), "half an hour on, though only 30 s on the cook clock, it's dried")
	t.ok(not Hot.can_go_back(warm), "and can't go back")
	t.eq(Hot.plate_words(warm), "Gone cold. It can't be served. Throw it in a bin.", "")
	_reset()


func test_put_back_is_never_hotter(t):
	kitchen()
	_clocks(12.0, 100.0)
	var hot := Ages.now + 8.0
	var box := hotbox_of([chips(1, hot)])
	var other := hotbox_of([], Vector2i(22, 11))
	t.eq(land.request(SAM, "take_plate", {"id": box, "dish": "hot_chips"}), "", "")
	_clocks(12.5, 190.0)
	t.ok(not Hot.plate_is_hot(me().warm[0]), "cold in my hands")
	t.eq(Hot.plate_words(me().warm[0]), "Gone cold. A hotbox will take it back.", "")
	t.eq(land.request(SAM, "put_plates", {"id": box}), "", "")
	t.eq([me().plates, me().warm], [[], []], "")
	t.eq(land.state.builds[box].slots[0], chips(1, hot), "as hot as it was, and no hotter")
	t.ok(Hot.slot_is_hot(land.state.builds[box].slots[0]), "hot again in there")
	# Out again and into another hotbox: still the same.
	t.eq(land.request(SAM, "take_plate", {"id": box, "dish": "hot_chips"}), "", "")
	_clocks(12.75, 300.0)
	t.eq(land.request(SAM, "put_plates", {"id": other}), "", "")
	t.eq(land.state.builds[other].slots[0], chips(1, hot), "another hotbox doesn't make it hotter")
	# Out once more, and back after it would have dried out.
	t.eq(land.request(SAM, "take_plate", {"id": other, "dish": "hot_chips"}), "", "")
	_clocks(12.0 + 8.0, 310.0)
	t.eq(land.request(SAM, "put_plates", {"id": other}), Kitchen.DRIED, "")
	t.eq(me().plates, ["hot_chips"], "still in my hands")
	t.eq(Bag.count(land.state.builds[other].slots, "hot_chips"), 0, "")
	_reset()


func test_a_plate_never_in_a_hotbox_scales(t):
	kitchen()
	_clocks(12.0, 100.0)
	var now := Ages.now
	var box := hotbox_of([])
	land.set_person(SAM, {"plates": ["hot_chips"], "warm": [plate(130.0)]})
	t.eq(Hot.into_hotbox(me().warm[0]), now + 5.0, "half its minute left is half of ten hours")
	t.ok(Hot.can_go_back(me().warm[0]), "")
	t.eq(land.request(SAM, "put_plates", {"id": box}), "", "")
	t.eq(land.state.builds[box].slots[0], chips(1, now + 5.0), "")
	land.set_person(SAM, {"plates": ["hot_chips"], "warm": [plate(130.0)]})
	_clocks(12.0, 130.0)
	t.eq(Hot.into_hotbox(me().warm[0]), now, "cold: no time left")
	t.ok(not Hot.can_go_back(me().warm[0]), "")
	t.eq(land.request(SAM, "put_plates", {"id": box}), Kitchen.DRIED, "once cold it can't go back")
	t.eq(me().plates, ["hot_chips"], "")
	_reset()


func test_serve_hot_only(t):
	kitchen()
	_clocks(12.0, 100.0)
	land.set_build(counter, {"ticket": {"id": 5, "dish": "hot_chips"}})
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	land.set_person(SAM, {"plates": ["hot_chips"], "warm": [plate(99.0)]})
	t.eq(land.request(SAM, "serve", {"id": counter}), Kitchen.COLD_PLATE, "")
	t.eq(me().plates, ["hot_chips"], "kept")
	land.set_person(SAM, {"plates": ["hot_chips"], "warm": [plate(130.0, Ages.now + 0.2)]})
	_clocks(12.25, 110.0)
	t.eq(land.request(SAM, "serve", {"id": counter}), Kitchen.COLD_PLATE, "dried out with time on the cook clock left")
	var money: int = land.state.money
	land.set_person(SAM, {"plates": ["hot_chips"], "warm": [plate(130.0)]})
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "")
	t.eq(land.state.money, money + 6, "$6 a serve")
	t.eq([me().plates, me().warm], [[], []], "")
	land.set_build(counter, {"ticket": {"id": 5, "dish": "hot_chips"}})
	land.set_person(SAM, {"plates": ["hot_chips", "hot_chips"], "warm": [plate(150.0), plate(99.0), plate(120.0)]})
	t.eq(Kitchen.soonest_cold(me().warm, "hot_chips"), 2, "the hot one going cold first")
	t.eq(Kitchen.soonest_cold(me().warm, "chicken_wings"), -1, "")
	land.set_person(SAM, {"plates": ["hot_chips", "hot_chips"], "warm": [plate(150.0), plate(120.0)]})
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "")
	t.eq([me().plates, me().warm], [["hot_chips"], [plate(150.0)]], "the one going cold first went")
	land.set_build(counter, {"ticket": {"id": 5, "dish": "chicken_wings"}})
	t.eq(land.request(SAM, "serve", {"id": counter}), Dishes.NO_PLATE, "")
	_reset()


func test_fridge_refuses_hot_plates(t):
	kitchen()
	_clocks(12.0, 100.0)
	land.set_person(SAM, {"plates": ["hot_chips"], "warm": [plate(130.0, Ages.now + 5.0)]})
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), Homestead.WONT_TAKE, "")
	t.eq([me().plates, me().warm.size()], [["hot_chips"], 1], "still in my hands")
	# And a hotbox never takes a cold dish.
	land.set_person(SAM, {"plates": ["garden_salad"], "warm": []})
	t.eq(land.request(SAM, "put_plates", {"id": hotbox_of([])}), Homestead.WONT_TAKE, "")
	_reset()


func test_mixed_hands_at_a_hotbox(t):
	kitchen()
	_clocks(12.0, 100.0)
	var box := hotbox_of([])
	land.set_person(SAM, {"plates": ["garden_salad", "hot_chips"], "warm": [plate(130.0, Ages.now + 5.0)]})
	t.eq(land.request(SAM, "put_plates", {"id": box}), "", "")
	t.eq([me().plates, me().warm], [["garden_salad"], []], "only the hot plate goes in")
	t.eq(Bag.count(land.state.builds[box].slots, "hot_chips"), 1, "")
	_reset()


func test_the_bin_takes_cold_plates(t):
	kitchen()
	_clocks(12.0, 100.0)
	var bin := put("bin", Vector2i(30, 12))
	land._spots[SAM] = Vector2(30.5, 13.5)
	land.set_person(SAM, {"plates": ["hot_chips", "hot_chips"], "warm": [plate(99.0), plate(130.0)]})
	var thrown: int = land.today.thrown_out
	t.eq(land.request(SAM, "bin", {"id": bin}), "", "")
	t.eq([me().plates, me().warm], [["hot_chips"], [plate(130.0)]], "only the cold one")
	t.eq(land.today.thrown_out, thrown + 1, "")
	t.eq(land.request(SAM, "bin", {"id": bin}), Homestead.NOTHING_ROTTEN, "")
	t.eq(Homestead.NOTHING_ROTTEN, "Nothing rotten, burnt or cold on you.", "")
	# A cold dish is never cold food.
	land.set_person(SAM, {"plates": ["garden_salad"], "warm": []})
	t.eq(land.request(SAM, "bin", {"id": bin}), Homestead.NOTHING_ROTTEN, "")
	t.eq(me().plates, ["garden_salad"], "")
	_reset()


func test_hot_plates_rot_overnight_once(t):
	kitchen()
	_clocks(12.0, 100.0)
	land.set_person(SAM, {"plates": ["hot_chips", "chicken_wings"], "warm": [plate(130.0, Ages.now + 5.0), plate(130.0, -1.0, "chicken_wings")]})
	var rotted: int = land.today.get("rotted", 0)
	land.take_changes()
	land.end_day()
	var report: Dictionary = land.take_changes().filter(func(one): return one.do == "morning").back().report
	t.eq(report.rotted - rotted, 2, "")
	t.eq(Carry.count(me(), Ages.ROTTEN), 2, "rotten food in my bag")
	t.eq([me().plates, me().warm], [[], []], "")
	land.end_day()
	t.eq(Carry.count(me(), Ages.ROTTEN), 2, "only once")
	_reset()


func test_old_person_without_warm(t):
	kitchen()
	_clocks(12.0, 100.0)
	land.state.people[SAM].erase("warm")
	land.set_person(SAM, {"plates": ["garden_salad"]})
	land.state.people[SAM].erase("warm")
	land.set_build(counter, {"ticket": {"id": 5, "dish": "garden_salad"}})
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	var money: int = land.state.money
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "")
	t.eq(land.state.money, money + Dishes.price("garden_salad"), "")
	t.eq(me().plates, [], "")
	# And a hot plate with no warm is cold.
	land.set_build(counter, {"ticket": {"id": 5, "dish": "hot_chips"}})
	land.set_person(SAM, {"plates": ["hot_chips"]})
	land.state.people[SAM].erase("warm")
	t.eq(land.request(SAM, "serve", {"id": counter}), Kitchen.COLD_PLATE, "")
	_reset()


func test_hud_words(t):
	_reset()
	Ages.now = 100.0
	Ages.cook_now = 50.0
	var hud := Hud.new()
	var row := hud.off_hand
	# One plate, as it goes cold.
	var person := {"plates": ["hot_chips"], "warm": [plate(80.0, 103.0)], "off_hand": null}
	hud._show_off_hand(person, false)
	t.eq(row.slots, [{"item": "hot_chips", "count": 1}], "")
	t.eq(row.warm, plate(80.0, 103.0), "")
	t.eq(row._tip_of(row.slots[0]), "Hot chips\nHot for a little while yet.", "")
	t.eq(row.stage_of(row.slots[0]), 0, "")
	t.ok(row.is_hot_at(0), "it steams")
	row._under = 0
	row._process(0.0)
	Ages.cook_now = 85.0
	row._process(0.0)
	t.eq(row.tooltip_text, "Hot chips\nGone cold. A hotbox will take it back.", "the row follows the cook clock")
	t.eq(row.stage_of(row.slots[0]), 1, "")
	t.ok(not row.is_hot_at(0), "no wisp")
	Ages.now = 104.0
	row._process(0.0)
	t.eq(row.tooltip_text, "Hot chips\nGone cold. It can't be served. Throw it in a bin.", "")
	# Two hot: the one going cold soonest, which a serve would take.
	Ages.now = 100.0
	Ages.cook_now = 50.0
	person = {"plates": ["hot_chips", "hot_chips"], "warm": [plate(110.0, 103.0), plate(80.0, 103.0)], "off_hand": null}
	hud._show_off_hand(person, false)
	t.eq(row.slots, [{"item": "hot_chips", "count": 2}], "")
	t.eq(row.warm, plate(80.0, 103.0), "the plate going cold soonest")
	t.eq(Kitchen.soonest_cold(person.warm, "hot_chips"), 1, "the one served")
	# One hot, one cold: the hot one, steaming, though the cold one went cold sooner.
	Ages.cook_now = 85.0
	hud._show_off_hand(person, false)
	t.eq(row.warm, plate(110.0, 103.0), "the hot one")
	t.eq(row._tip_of(row.slots[0]), "Hot chips\nHot for a little while yet.", "")
	t.ok(row.is_hot_at(0), "")
	t.eq(row.warm, person.warm[Kitchen.soonest_cold(person.warm, "hot_chips")], "the one a serve would take")
	# Both cold: the one that went cold first.
	Ages.cook_now = 115.0
	hud._show_off_hand(person, false)
	t.eq(row.warm, plate(80.0, 103.0), "")
	t.eq(row._tip_of(row.slots[0]), "Hot chips\nGone cold. A hotbox will take it back.", "")
	# A hot plate in mixed hands is the one shown.
	hud._show_off_hand({"plates": ["garden_salad", "hot_chips"], "warm": [plate(130.0)], "off_hand": null}, false)
	t.eq(row.slots, [{"item": "hot_chips", "count": 2}], "")
	# No hot plates: nothing warm.
	hud._show_off_hand({"plates": ["garden_salad"], "off_hand": null}, false)
	t.eq(row.warm, {}, "")
	hud._show_off_hand({"plates": ["hot_chips"], "off_hand": null}, false)
	t.eq(row.warm, {}, "an old plate with no warm")
	t.eq(row._tip_of(row.slots[0]), "Hot chips", "a hot dish with no hot and no warm has no words")
	hud.free()
	_reset()


func test_wisp_while_hot(t):
	_reset()
	Ages.now = 100.0
	Ages.cook_now = 50.0
	var row := SlotRow.new(1)
	row.slots = [{"item": "hot_chips", "count": 1}]
	t.ok(not row.is_hot_at(0), "no hot, no warm")
	row.warm = plate(80.0, 103.0)
	t.ok(row.is_hot_at(0), "")
	Ages.cook_now = 81.0
	t.ok(not row.is_hot_at(0), "")
	row.free()
	_reset()


func test_steam_over_hot_hands(t):
	_reset()
	Ages.now = 100.0
	Ages.cook_now = 50.0
	t.ok(Hot.steams({"plates": ["hot_chips"], "warm": [plate(60.0)]}), "")
	t.ok(not Hot.steams({"plates": ["hot_chips"], "warm": [plate(40.0)]}), "")
	t.ok(not Hot.steams({"plates": ["garden_salad"]}), "")
	t.ok(Hot.steams({"plates": ["hot_chips", "hot_chips"], "warm": [plate(40.0), plate(60.0)]}), "either one")
	var person := Person.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(person)
	person.steam(true)
	t.ok(person.is_steaming(), "")
	person.steam(false)
	t.ok(not person.is_steaming(), "")
	person.free()
	_reset()


func test_hints(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[0]
	var was: Array = started[1]
	_clocks(12.0, 100.0)
	var box := _in_front("hotbox", {"slots": [chips(2, Ages.now + 5.0)] + Bag.empty(7)})
	main.folks.facing = 0.0
	await tree.process_frame
	t.eq(main.hands.usable(), box, "facing it")
	t.eq(main._what_now(), [{"words": "Click to take a plate"}], "")
	land.set_person(SAM, {"plates": ["hot_chips"], "warm": [plate(130.0, Ages.now + 5.0)]})
	t.eq(main._what_now(), [{"words": "Click to take a plate"}, {"key": "F"}, {"words": "Put the plates back"}], "")
	main.open_build(box, Things.STACK)
	_tell()
	t.eq([me().plates, Bag.count(land.state.builds[box].slots, "hot_chips")], [[], 3], "F puts them back")
	# A salad in hand at a hotbox: nothing to put back, so it opens.
	land.set_person(SAM, {"plates": ["garden_salad"], "warm": []})
	t.eq(main._what_now(), [{"words": "Click to take a plate"}], "no putting back")
	main.open_build(box, Things.STACK)
	_tell()
	t.ok(main.panel is StoragePanel and main.panel.id == box, "it opens")
	t.eq(me().plates, ["garden_salad"], "")
	main.close_panel()
	# Only dried food: it reads like storage.
	land.set_build(box, {"slots": [chips(2, Ages.now - 1.0)] + Bag.empty(7)})
	t.eq(main._what_now().slice(0, 2), [{"key": "F"}, {"words": "Open"}], "")
	land.change({"do": "build", "id": box, "build": null})
	# Hot chips in hand at a fridge with a salad in: the same.
	var fridge_id := _in_front("fridge", {"slots": [{"item": "garden_salad", "count": 2, "day": Ages.today}] + Bag.empty(7)})
	land.set_person(SAM, {"plates": ["hot_chips"], "warm": [plate(130.0, Ages.now + 5.0)]})
	await tree.process_frame
	t.eq(main.hands.usable(), fridge_id, "")
	t.eq(main._what_now(), [{"words": "Click to take a plate"}], "no putting back")
	main.open_build(fridge_id, Things.STACK)
	_tell()
	t.ok(main.panel is StoragePanel and main.panel.id == fridge_id, "it opens")
	t.eq(me().plates, ["hot_chips"], "")
	main.close_panel()
	land.set_person(SAM, {"plates": ["garden_salad", "hot_chips"]})
	t.eq(main._what_now(), [{"words": "Click to take a plate"}, {"key": "F"}, {"words": "Put the plates back"}], "the salad goes back")
	land.set_person(SAM, {"plates": [], "warm": []})
	land.change({"do": "build", "id": fridge_id, "build": null})
	var bin := _in_front("bin")
	await tree.process_frame
	t.eq(main.hands.usable(), bin, "")
	t.eq(main._what_now(), [{"key": "F"}, {"words": "Look in the bin"}], "")
	land.set_person(SAM, {"plates": ["hot_chips"], "warm": []})
	t.eq(main._what_now(), [{"words": "Click to throw out rotten, burnt or cold food you carry"}], "with something for it")
	land.set_person(SAM, {"plates": []})
	land.change({"do": "build", "id": bin, "build": null})
	t.eq(Main.wants_words(land.state, SAM, "hot_chips"), [{"words": "Wants a bag of hot chips. It's in the hotbox"}], "")
	t.eq(Main.wants_words(land.state, SAM, "garden_salad"), [{"words": "Wants a garden salad. It's in the fridge"}], "")
	land.set_person(SAM, {"plates": ["hot_chips"], "warm": [plate(130.0)]})
	t.eq(Main.wants_words(land.state, SAM, "hot_chips"), [{"key": "F"}, {"words": "Serve the bag of hot chips"}], "")
	land.set_person(SAM, {"plates": ["hot_chips"], "warm": [plate(99.0)]})
	t.eq(Main.wants_words(land.state, SAM, "hot_chips"), [{"words": Kitchen.COLD_PLATE}], "")
	await _end(tree, main, was)
	_reset()


func _in_front(what: String, extra := {}) -> int:
	var id: int = land.state.next_id
	var cell := Vector2i(Plot.START.floor()) + Vector2i(1, 0)
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM}.merged(extra)})
	_tell()
	return id


func _tell() -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func _begin(tree: SceneTree) -> Array:
	land = Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(Plot.START) < 8.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	land.take_changes()
	var was := [Session.state, Session.me, Session.world, Session.folder]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	Session.folder = TEST_FOLDER
	DirAccess.make_dir_recursive_absolute(TEST_FOLDER)
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	await tree.process_frame
	await tree.process_frame
	return [main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	DirAccess.remove_absolute("user://test_view.cfg")
	for file in DirAccess.get_files_at(TEST_FOLDER):
		DirAccess.remove_absolute(TEST_FOLDER.path_join(file))
	DirAccess.remove_absolute(TEST_FOLDER)
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
	Session.folder = was[3]
