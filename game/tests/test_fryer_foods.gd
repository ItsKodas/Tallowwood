extends "res://tests/stocking_land.gd"

# The fryer and the hotbox, step one: the new foods, dishes and builds as plain data, and nothing breaking when they're about.


func _clock() -> void:
	Ages.today = 5
	Ages.now = 5 * 24.0 + 12.0


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


func test_new_items_are_whole(t):
	var want := {
		"potatoes": ["Potatoes", ["Produce", "Food"]],
		"seed_potatoes": ["Seed potatoes", ["Farming"]],
		"cut_chips": ["Cut chips", ["Food"]],
		"wings": ["Raw chicken wings", ["Food"]],
		"hot_chips": ["Hot chips", ["Meal"]],
		"chicken_wings": ["Chicken wings", ["Meal"]],
		"burnt_food": ["Burnt food", ["Waste"]],
		"fryer": ["Deep fryer", ["Gear"]],
		"hotbox": ["Hotbox", ["Gear"]],
	}
	for item in want:
		t.ok(Things.ITEMS.has(item), "%s is an item" % item)
		t.eq([Things.ITEMS[item].name, Things.ITEMS[item].tags], want[item], item)
	t.eq([Things.ITEMS.potatoes.one, Things.ITEMS.potatoes.on_sign], ["potato", "Potatoes"], "potatoes")
	t.eq(Things.ITEMS.seed_potatoes.one, "seed potato", "seed potatoes")
	t.eq([Things.ITEMS.cut_chips.one, Things.ITEMS.cut_chips.many], ["portion of cut chips", "portions of cut chips"], "cut chips")
	t.eq([Things.ITEMS.wings.one, Things.ITEMS.wings.many], ["serve of raw wings", "serves of raw wings"], "wings")
	t.eq([Things.ITEMS.hot_chips.one, Things.ITEMS.hot_chips.many], ["bag of hot chips", "bags of hot chips"], "hot chips")
	t.eq([Things.ITEMS.chicken_wings.one, Things.ITEMS.chicken_wings.many], ["box of chicken wings", "boxes of chicken wings"], "chicken wings")
	t.eq([Things.ITEMS.fryer.stack, Things.ITEMS.hotbox.stack], [1, 1], "one to a stack")
	t.ok("potatoes" in Things.PRODUCE and "seed_potatoes" in Things.SEEDS, "grown")
	for item in ["cut_chips", "wings", "burnt_food", "fryer", "hotbox", "potatoes", "seed_potatoes"]:
		t.ok(item in Things.STORABLE, "%s can be stored" % item)
	t.ok(not "hot_chips" in Things.STORABLE and not "chicken_wings" in Things.STORABLE, "hot dishes are plates, not storage")


func test_dish_lists(t):
	t.eq(Dishes.COLD, ["garden_salad", "salad_sandwich", "pumpkin_wrap", "fruit_cup"], "the cold four")
	t.eq(Dishes.HOT, ["hot_chips", "chicken_wings"], "the hot two")
	t.eq(Dishes.ALL, Dishes.COLD + Dishes.HOT, "cold first")
	t.eq(Dishes.ALL.slice(0, 4), ["garden_salad", "salad_sandwich", "pumpkin_wrap", "fruit_cup"], "the four are where they were")
	t.ok(not Dishes.is_dish("cut_chips"), "cut chips aren't a dish")
	t.ok(Dishes.is_dish("hot_chips") and Dishes.is_dish("garden_salad"), "plates are")
	t.ok(Dishes.is_hot("hot_chips") and Dishes.is_hot("chicken_wings"), "hot")
	t.ok(not Dishes.is_hot("garden_salad") and not Dishes.is_hot("cut_chips"), "not hot")
	t.eq(Dishes.RECIPES.cut_chips, {"takes": {"potatoes": 4}, "gives": 4}, "a lot of cut chips")
	var made := {}
	for dish in Dishes.ALL + Dishes.RECIPES.keys():
		made[dish] = true
	t.eq(Dishes.MADE.keys().filter(func(k): return not made.has(k)), [], "nothing extra made")
	t.eq(made.keys().filter(func(k): return not Dishes.MADE.has(k)), [], "nothing missing")


func test_plates_in_and_made_at(t):
	for dish in Dishes.COLD:
		t.eq(Dishes.plates_in(dish), ["fridge"], "%s's plates" % dish)
		t.eq(Dishes.made_at(dish), "prep_table", "%s's table" % dish)
		t.eq(Dishes.fried_from(dish), "", "%s isn't fried" % dish)
	for dish in Dishes.HOT:
		t.eq(Dishes.plates_in(dish), ["hotbox"], "%s's plates" % dish)
		t.eq(Dishes.made_at(dish), "fryer", "%s's fryer" % dish)
	t.eq(Dishes.fried_from("hot_chips"), "cut_chips", "chips from cut chips")
	t.eq(Dishes.fried_from("chicken_wings"), "wings", "wings from raw wings")
	t.eq(Dishes.plates_in("cut_chips"), [], "not a plate")


func test_takes(t):
	t.eq(Dishes.takes("hot_chips"), {"potatoes": 4}, "through cut chips")
	t.eq(Dishes.takes("chicken_wings"), {"wings": 4}, "raw wings")
	t.eq(Dishes.takes("garden_salad"), Dishes.RECIPES.garden_salad.takes, "a recipe's own")
	t.eq(Dishes.takes("cut_chips"), {"potatoes": 4}, "a lot")


func test_prices_and_crop(t):
	t.eq([Dishes.price("hot_chips"), Dishes.price("chicken_wings"), Things.ITEMS.potatoes.price], [6, 8, 3], "")
	t.eq(Things.CROPS.potatoes, {"seed": "seed_potatoes", "days": 5, "gives": 4}, "")


func test_lives_and_best_places(t):
	_clock()
	t.eq(Ages.LIVES.potatoes, {"shelf": 240.0, "fridge": 240.0}, "")
	t.eq(Ages.LIVES.wings, {"shelf": 24.0, "fridge": 72.0}, "")
	t.eq(Ages.best_place("wings"), "fridge", "")
	t.eq(Ages.best_place("hot_chips"), "hotbox", "")
	t.eq(Ages.best_place("chicken_wings"), "hotbox", "")
	t.eq(Ages.best_place("cut_chips"), "fridge", "")
	t.eq(Ages.best_place("potatoes"), "", "no better place")
	t.ok(Ages.is_food("cut_chips") and Ages.is_food("wings") and Ages.is_food("hot_chips") and Ages.is_food("potatoes"), "all food")
	t.ok(not Ages.is_food("burnt_food") and not Ages.is_food("fryer"), "not these")
	t.ok(Ages.by_nights("cut_chips") and Ages.by_nights("garden_salad") and not Ages.by_nights("wings"), "by nights")
	var raw := Ages.stamp("wings", "shelf")
	t.ok(Ages.words(raw.merged({"item": "wings"}), "shelf").begins_with("Keep it in a fridge."), "wings on a shelf start with where to keep them")
	t.eq(Ages.words({"item": "hot_chips"}, "shelf"), Hot.slot_words({"item": "hot_chips"}), "a hot dish gets its hot words")
	t.ok(not Ages.words({"item": "hot_chips"}, "shelf").contains("fridge"), "and no fridge words")
	t.eq(Ages.stamp("cut_chips", "shelf"), {"day": Ages.today}, "cut chips carry only the day")
	t.eq(Ages.place_of("hotbox"), "hotbox", "")
	t.eq(Ages.life("wings", "hotbox"), 72.0, "a place with no row lasts as long as a fridge")
	t.eq(Ages.goes_off_soon([{"item": "cut_chips", "count": 4, "day": 5}], "hotbox"), 4, "off tonight outside a fridge")
	t.eq(Ages.goes_off_soon([{"item": "cut_chips", "count": 4, "day": 5}], "fridge"), 0, "kept in a fridge")
	t.eq(Ages.stage({"item": "cut_chips", "count": 4, "day": 5}, true), 0, "fresh in a fridge")
	t.eq(Ages.stage({"item": "cut_chips", "count": 4, "day": 5}, false), 1, "use it today out of one")
	_reset()


func test_fridge_takes_cold_food_only(t):
	kitchen()
	var have := {}
	for item in Things.BUILDS.fridge.only:
		have[item] = true
	var want := {}
	for item in Dishes.COLD:
		want[item] = true
	for item in Things.STORABLE:
		if Ages.is_food(item):
			want[item] = true
	t.eq(have.keys().filter(func(i): return not want.has(i)), [], "nothing extra")
	t.eq(want.keys().filter(func(i): return not have.has(i)), [], "nothing missing")
	t.eq(Things.BUILDS.fridge.only.size(), have.size(), "none twice")
	t.ok(not have.has("hot_chips") and not have.has("chicken_wings"), "no hot food")
	land.set_person(SAM, {"bar": Bag.starting_bar()})
	give(SAM, {"hot_chips": 2})
	var bar: Array = land.state.people[SAM].bar
	var slot := bar.find_custom(func(s): return s != null and s.item == "hot_chips")
	t.ok(slot >= 0, "carried")
	t.eq(land.request(SAM, "store", {"id": fridge, "slot": slot, "many": 2}), Homestead.WONT_TAKE, "a fridge won't take it")
	t.eq(Things.BUILDS.hotbox.only, Dishes.HOT, "a hotbox takes hot dishes")


func test_ordered_builds(t):
	start()
	clear_land()
	t.ok(Things.is_ordered("fryer") and Things.is_ordered("hotbox") and not Things.is_ordered("fridge"), "")
	var fryer: Dictionary = Things.BUILDS.fryer
	t.eq([fryer.in, fryer.cost, fryer.hits, fryer.size, fryer.foot, fryer.item], ["Kitchen", {}, 1, Vector2i(1, 1), Vector2(0.7, 0.6), "fryer"], "the fryer")
	var hotbox: Dictionary = Things.BUILDS.hotbox
	t.eq([hotbox.in, hotbox.cost, hotbox.hits, hotbox.size, hotbox.foot, hotbox.item, hotbox.slots], ["Kitchen", {}, 1, Vector2i(1, 1), Vector2(0.8, 0.6), "hotbox", 8], "the hotbox")
	t.ok("fryer" in Things.builds_in("Kitchen") and "hotbox" in Things.builds_in("Kitchen"), "the tray lists them")
	t.ok(Things.has_front("fryer") and Things.has_front("hotbox"), "they have fronts")
	for what in ["fryer", "hotbox"]:
		var cell := Vector2i(30, 12)
		t.eq(land.request(SAM, "place", {"what": what, "cell": cell, "turn": 0}), Homestead.NONSENSE, "%s can't be built" % what)
		var build := Homestead.where(what, {"cell": cell, "turn": 0})
		t.eq(land.carpentry.want(SAM, build), Homestead.NONSENSE, "%s can't be planned" % what)
	t.eq(land.state.wanted.size(), 0, "no plans")
	t.ok(Zones.is_kitchen({"what": "fryer"}) and Zones.is_kitchen({"what": "hotbox"}), "both are kitchen")
	t.ok(not Zones.is_kitchen({"what": "crate"}), "a crate isn't")


func test_tray_greys_ordered(t):
	var tree: SceneTree = Engine.get_main_loop()
	var window := tree.root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.content_scale_factor = 1.0
	window.size = Vector2i(1280, 720)
	var holder := Node.new()
	var tray := BuildTray.new(holder, func(_item: String) -> int: return 999)
	tray.add_child(holder)
	(Engine.get_main_loop() as SceneTree).root.add_child(tray)
	tray.open_category("Kitchen")
	await tree.process_frame
	await tree.process_frame
	var seen := 0
	var picked := []
	tray.picked.connect(func(what: String): picked.append(what))
	for tile in tray.tiles():
		if tile.what in ["fryer", "hotbox"]:
			seen += 1
			t.ok(tile.disabled, "%s is dim" % tile.what)
			t.eq(tile.tooltip_text, "Order it from Hillcrest", "%s's hover" % tile.what)
			await _click(tray, tile)
	t.eq(picked, [], "a click on a greyed tile picks nothing")
	for tile in tray.tiles():
		if tile.what == "bin":
			await _click(tray, tile)
	t.eq(picked, ["bin"], "the same click on the bin does pick it")
	for build in [true, false]:
		tray.set_side(build)
		for tile in tray.tiles():
			if tile.what in ["fryer", "hotbox"]:
				t.ok(tile.disabled, "%s dim in either mode" % tile.what)
			elif tile.what == "bin":
				t.ok(not tile.disabled, "the bin can still be picked")
	t.eq(seen, 2, "both are shown")
	t.eq(Things.BUILDS.fryer.about, "One basket of hot chips or wings, 1 to 4 at a time. Click it to put food in, lower, shake and lift.", "")
	tray.free()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]


# A real left press and release at the middle of a tile, through the viewport.
func _click(tray: BuildTray, tile: Control) -> void:
	tray._scroll.ensure_control_visible(tile)
	await (Engine.get_main_loop() as SceneTree).process_frame
	var at := tile.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	tray.get_viewport().push_input(move)
	await (Engine.get_main_loop() as SceneTree).process_frame
	for pressed in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = pressed
		press.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		press.position = at
		press.global_position = at
		tray.get_viewport().push_input(press)
		await (Engine.get_main_loop() as SceneTree).process_frame


func test_hot_dishes_on_a_menu(t):
	shop()
	# Set straight on the till: a hot dish can't be listed by name until Dishes.OFFERED takes it in.
	sell(counter, ["hot_chips", "garden_salad"])
	fill(back, {"potatoes": 20, "wings": 12, "lettuces": 20, "tomatoes": 20})
	fill(crate_in, {"cut_chips": 8, "radishes": 20})
	var needs := Stocking.needs(land.state)
	t.ok(needs.any(func(n): return n.item == "lettuces"), "the salad's lettuces are wanted")
	var uses := Stocking.uses(land.state, zone)
	t.ok(uses.has("potatoes") and uses.has("lettuces"), "uses name potatoes: %s" % [uses])
	t.ok(not uses.has("cut_chips") and not uses.has("hot_chips"), "never the middle step")
	var trip := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	for list in ["pickups", "drops"]:
		for stop in trip.get(list, []):
			t.ok(not Dishes.MADE.has(stop.item), "no %s %s" % [stop.item, list])
	var tidy := Stocking.tidy(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	for list in ["pickups", "drops"]:
		for stop in tidy.get(list, []):
			t.ok(not Dishes.MADE.has(stop.item), "no %s %s in a tidy" % [stop.item, list])
	var survey := Stocking.survey(land.state, Stocking.no_holds())
	t.ok(not survey.sources.has("cut_chips"), "cut chips aren't carried")
	t.ok(survey.sources.has("potatoes"), "but potatoes are")
	t.ok(not trip.is_empty(), "a trip is planned: %s" % [trip])
	# A fridge with no hot dishes in it; a table's cook never picks a dish it can't make there.
	land.set_build(fridge, {"slots": Bag.empty(Things.BUILDS.fridge.slots)})
	var asked := Staff.wanted_dish(land, "Kim", land.state.builds[table])
	t.ok(asked != "hot_chips", "never hot chips at a prep table: %s" % asked)
	sell(counter, ["hot_chips"])
	t.eq(Staff.wanted_dish(land, "Kim", land.state.builds[table]), "", "nothing to make for hot chips alone")
	var wings := Stocking.needs(land.state)
	t.ok(wings.any(func(n): return n.item == "potatoes"), "potatoes are needed for hot chips")
	sell(counter, ["chicken_wings"])
	t.ok(Stocking.needs(land.state).any(func(n): return n.item == "wings") or Stocking.uses(land.state, zone).has("wings"), "wings are named")


func test_prep_cut_chips_by_hand(t):
	kitchen()
	give(SAM, {"potatoes": 4})
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "cut_chips"}), "", "a lot of cut chips can be started")
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "hot_chips"}), Homestead.NONSENSE, "hot chips aren't made at a prep table")


func test_prep_strip_lists_lots(t):
	var tree: SceneTree = Engine.get_main_loop()
	kitchen()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var strip := PrepStrip.new(table)
	tree.root.add_child(strip)
	await tree.process_frame
	var listed: Array = strip._buttons.keys()
	t.eq(listed, Dishes.COLD + ["cut_chips"], "the four cold dishes and cut chips")
	t.ok(not strip._buttons.has("hot_chips"), "no hot dish")
	t.ok(not strip._buttons.cut_chips.tooltip_text.contains("$"), "no price on cut chips: %s" % strip._buttons.cut_chips.tooltip_text)
	t.ok(strip._buttons.garden_salad.tooltip_text.contains("$8"), "a dish still has one")
	for dish in listed:
		t.ok(PrepSteps.NEEDS.has(dish), "%s has steps" % dish)
	strip.free()
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


# Cut chips lying about out the back, in a crate and in a pile, are left where they are.
func test_cut_chips_are_never_carried(t):
	shop()
	sell(counter, ["garden_salad"])
	# Hot plates can't be stored, but one dropped out the back must still be left alone.
	fill(back, {"cut_chips": 8, "hot_chips": 3, "lettuces": 20})
	pile_of("cut_chips", 6, Vector2i(62, 40))
	pile_of("chicken_wings", 2, Vector2i(64, 40))
	var survey := Stocking.survey(land.state, Stocking.no_holds(), true)
	t.ok(not survey.sources.has("cut_chips") and not survey.sources.has("hot_chips") and not survey.sources.has("chicken_wings"), "not a source: %s" % [survey.sources.keys()])
	t.ok(survey.sources.has("lettuces"), "lettuces are")
	var trip := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	t.ok(not trip.is_empty(), "something is carried")
	for list in ["pickups", "drops"]:
		for stop in trip.get(list, []):
			t.ok(not Dishes.MADE.has(stop.item), "no %s in %s" % [stop.item, list])
	var tidy := Stocking.tidy(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	for stop in tidy.get("pickups", []):
		t.ok(not Dishes.MADE.has(stop.item), "a tidy never picks up %s" % stop.item)


# Until the hotbox serves, nobody can put a hot dish on a till by name, and no driver wants one.
func test_hot_dishes_are_not_offered_yet(t):
	kitchen()
	t.eq(Dishes.OFFERED, Dishes.COLD, "")
	t.eq(land.request(SAM, "till_sells", {"id": counter, "what": "hot_chips", "is_on": true}), Tills.NOT_SOLD_THERE, "can't be put on a till")
	t.eq(Tills.list_of(land.state, counter).items, ["garden_salad"], "the list is as it was")
	t.eq(land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true}), "", "a cold one can")
	t.eq(Tills.list_of(land.state, counter).items, ["garden_salad", "fruit_cup"], "")
	for i in 40:
		var wants: Array = land.traffic.add_hungry().hungry
		for dish in wants:
			t.ok(dish in Dishes.COLD, "a driver wants %s" % dish)
