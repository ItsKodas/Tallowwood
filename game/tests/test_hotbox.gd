extends "res://tests/stocking_land.gd"

# The hotbox: eight stacks of hot snacks, kept hot for ten game hours. Hot food stacks with what went in the same game hour,
# is taken from the stack that dries soonest, and turns rotten once it's dried out or the night comes.

const FROM := Vector2(30.5, 5.5)


class Spy extends SlotRow:
	var bests := []
	var wisps := 0

	func _draw_mark(rect: Rect2, each: float, level: int, best: String) -> void:
		bests.append([level, best])
		super(rect, each, level, best)

	func _draw_wisp(rect: Rect2, each: float) -> void:
		wisps += 1
		super(rect, each)


func _at(day: int, hour: float) -> void:
	land.state.day = day
	land.state.hour = hour
	Ages.set_clock(land.state)


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0
	Ages.cook_now = 0.0


func chips(count: int, hot: float, day := 0) -> Dictionary:
	return {"item": "hot_chips", "count": count, "day": day, "hot": hot}


# A hotbox holding these slots, the rest empty.
func hotbox_of(given: Array, cell := Vector2i(30, 12)) -> int:
	var id := put("hotbox", cell)
	var slots: Array = Bag.empty(Things.BUILDS.hotbox.slots)
	for i in given.size():
		slots[i] = given[i]
	land.set_build(id, {"slots": slots})
	return id


func test_hotbox_holds_hot_snacks_only(t):
	t.eq(Things.BUILDS.hotbox.slots, 8, "")
	t.eq(Things.BUILDS.hotbox.only, Dishes.HOT, "")
	t.ok(not Storing.can_set("hotbox"), "no setting it up")
	t.eq(Hot.HANDS_SECONDS, 60.0, "")
	t.eq(Hot.HOTBOX_HOURS, 10.0, "")


func test_hot_until(t):
	Ages.now = 100.0
	Ages.cook_now = 30.0
	t.eq(Hot.in_hotbox(), 110.0, "ten game hours on")
	t.eq(Hot.in_hands(), 90.0, "sixty seconds on the cook clock")
	t.ok(Hot.slot_is_hot(chips(1, 100.5)), "")
	t.ok(not Hot.slot_is_hot(chips(1, 100.0)), "dry at its hour")
	t.ok(not Hot.slot_is_hot({"item": "hot_chips", "count": 1}), "none is cold")
	_reset()


func test_hot_stacks_by_hour(t):
	Ages.today = 5
	Ages.now = 125.0
	var row := Bag.empty(8)
	t.eq(Bag.put(row, "hot_chips", 2, {"day": 5, "hot": 130.9}), 0, "")
	t.eq(Bag.put(row, "hot_chips", 1, {"day": 5, "hot": 130.2}), 0, "")
	t.eq(row[0], chips(3, 130.2, 5), "one stack, as hot as the colder")
	t.ok(row[1] == null, "")
	t.eq(Bag.put(row, "hot_chips", 2, {"day": 5, "hot": 131.1}), 0, "")
	t.eq(row[1], chips(2, 131.1, 5), "the next hour's is a stack of its own")
	t.eq(Bag.stamp_of(row[1]), {"day": 5, "hot": 131.1}, "the stamp keeps hot")
	t.eq(Ages.older({"day": 5, "hot": 131.1}, {"day": 5, "hot": 130.2}).hot, 130.2, "older takes the earlier hot")
	t.ok(not Bag.same_stack(row[0], "hot_chips", {"day": 5}), "no hot is no hour")
	t.eq(Ages.older({"day": 5, "hot": 131.1}, {"day": 5}).hot, 0.0, "no hot is cold, so the worse")
	_reset()


func test_never_onto_a_dried_stack_in_the_same_hour(t):
	Ages.today = 5
	Ages.now = 130.5
	var row := Bag.empty(8)
	row[0] = chips(2, 130.3, 5)
	t.ok(not Bag.same_stack(row[0], "hot_chips", {"day": 5, "hot": 130.8}), "dried and hot don't stack")
	t.eq(Bag.put(row, "hot_chips", 1, {"day": 5, "hot": 130.8}), 0, "")
	t.eq([row[0], row[1]], [chips(2, 130.3, 5), chips(1, 130.8, 5)], "a stack of its own, still hot")
	t.ok(Bag.same_stack(row[0], "hot_chips", {"day": 5, "hot": 130.1}), "two dried stacks of the hour still stack")
	_reset()


func test_hot_count_skips_dried_stacks(t):
	Ages.today = 5
	Ages.now = 125.0
	var row := [chips(2, 124.0, 5), null, chips(3, 131.0, 5), {"item": "chicken_wings", "count": 4, "day": 5, "hot": 130.0}, chips(1, 125.5, 5)]
	t.eq(Hot.hot_count(row, "hot_chips"), 4, "the two hot stacks")
	t.eq(Bag.count(row, "hot_chips"), 6, "where Bag.count counts the dried one too")
	t.eq(Hot.hot_count(row, "chicken_wings"), 4, "")
	t.eq(Hot.hot_count([], "hot_chips"), 0, "")
	Ages.now = 125.5
	t.eq(Hot.hot_count(row, "hot_chips"), 3, "dry at its hour")
	_reset()


func test_take_skips_cold_stacks(t):
	Ages.today = 5
	Ages.now = 125.0
	var row := Bag.empty(8)
	row[0] = chips(2, 124.0, 5)
	row[3] = chips(2, 131.0, 5)
	var took := []
	t.eq(Bag.take(row, "hot_chips", 1, took), 1, "")
	t.eq(row[0].count, 2, "the cold one's left alone")
	t.eq(row[3].count, 1, "from the hot one")
	t.eq(took, [{"day": 5, "hot": 131.0, "count": 1}], "")
	t.eq(Bag.take(row, "hot_chips", 5), 1, "never the cold one, however many are asked for")
	t.eq(row[0].count, 2, "")
	# The one that dries sooner is at the lower index, so the ordinary food order (last slots first) would miss it.
	row[1] = chips(3, 130.5, 5)
	row[2] = chips(3, 133.0, 5)
	t.eq(Bag.take(row, "hot_chips", 1), 1, "")
	t.eq([row[1].count, row[2].count], [2, 3], "from the one that dries sooner")
	_reset()


func test_dries_out_to_rotten(t):
	kitchen()
	_at(2, 10.0)
	var box := hotbox_of([chips(3, 15.0 + 48.0, 2), {"item": "chicken_wings", "count": 2, "day": 2, "hot": 20.0 + 48.0}])
	land.ageing.run()
	t.eq(land.state.builds[box].slots[0].item, "hot_chips", "still hot")
	_at(2, 15.0)
	t.eq(land.ageing.run(), 3, "dried out at its hour")
	t.eq(land.state.builds[box].slots[0], {"item": "rotten_food", "count": 3}, "rotten, the same count")
	t.eq(land.state.builds[box].slots[1].item, "chicken_wings", "the hotter one keeps")
	t.eq(land.today.rotted, 3, "counted for today")
	land.ageing.run()
	t.eq(land.today.rotted, 3, "once")
	_reset()


func test_hot_words_and_stage(t):
	Ages.today = 2
	Ages.now = 60.0
	var hot := chips(2, 66.4, 2)
	t.eq(Hot.slot_words(hot), "Keeps hot here for about 6 more hours.", "")
	t.eq(Ages.words(hot, "hotbox"), "Keeps hot here for about 6 more hours.", "")
	t.eq(Ages.stage(hot), 0, "")
	t.eq(Hot.slot_words(chips(2, 61.5, 2)), "Keeps hot here for about 1 more hour.", "one hour")
	t.eq(Hot.slot_words(chips(2, 62.5, 2)), "Keeps hot here for about 2 more hours.", "two hours")
	var drying := chips(2, 60.5, 2)
	t.eq(Ages.words(drying, "hotbox"), "Dries out within the hour.", "")
	t.eq(Ages.stage(drying), 0, "still hot")
	var dry := chips(2, 59.0, 2)
	t.eq(Ages.words(dry, "hotbox"), "Gone cold. It can't be served. Throw it in a bin.", "")
	t.eq(Ages.stage(dry), 1, "")
	_reset()


func test_storage_row_reads_the_hotbox(t):
	kitchen()
	_at(2, 10.0)
	var box := hotbox_of([chips(2, 16.4 + 48.0, 2)], Vector2i(21, 10))
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var panel := StoragePanel.new(box)
	panel.refresh()
	var row: SlotRow = panel._slots
	t.eq(row.place, "hotbox", "")
	row._look_at(0)
	t.eq(row.tooltip_text, "Hot chips\nKeeps hot here for about 6 more hours.", "")
	t.eq(SlotRow.mark_of(row.slots[0], row.place, row.in_shop), 1, "a faint flame, where it should be")
	t.eq(row.stage_of(row.slots[0]), 0, "")
	panel.free()
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
	_reset()


func test_hotbox_goes_off_overnight(t):
	kitchen()
	_at(2, 21.0)
	var box := hotbox_of([chips(3, 23.5 + 48.0, 2), {"item": "chicken_wings", "count": 2, "day": 2, "hot": 22.0 + 48.0}])
	land.today.rotted = 0
	land.end_day()
	var slots: Array = land.state.builds[box].slots
	t.eq(Bag.count(slots, "rotten_food"), 5, "all of it rotten")
	t.eq(Bag.count(slots, "hot_chips") + Bag.count(slots, "chicken_wings"), 0, "")
	t.eq(land.state.report.rotted, 5, "counted once: %s" % [land.state.report])
	_reset()


func test_stocker_never_touches_hot_food(t):
	shop()
	land.set_build(crate_in, {"takes": {"tags": ["Meal", "Food"], "items": []}})
	fill(back, {"lettuces": 10, "tomatoes": 10, "radishes": 10, "wings": 4})
	var cell := Vector2i(64, 40)
	var box := hotbox_of([chips(3, Pages.now(land.state) + 8.0, land.state.day), null, {"item": "chicken_wings", "count": 2, "day": land.state.day, "hot": Pages.now(land.state) + 8.0}], cell)
	t.eq(Zones.zone_of(land.state, box), 0, "out the back")
	Ages.set_clock(land.state)
	var trips := [Stocking.plan(land.state, FROM, Stocking.no_holds()), Stocking.tidy(land.state, FROM, Stocking.no_holds())]
	for trip in trips:
		for list in ["pickups", "drops"]:
			for stop in trip.get(list, []):
				t.ok(stop.id != box, "nothing to or from the hotbox: %s" % [stop])
				t.ok(not Dishes.is_hot(stop.item), "no hot food: %s" % [stop])
	t.ok(not trips[0].is_empty(), "the Stocker has other things to carry")
	_reset()


func test_flame_and_wisp(t):
	Ages.today = 2
	Ages.now = 60.0
	var tree: SceneTree = Engine.get_main_loop()
	var view := SubViewport.new()
	view.size = Vector2i(200, 100)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var row := Spy.new(4)
	row.place = "hotbox"
	row.slots = [chips(2, 66.0, 2), null, null, null]
	view.add_child(row)
	tree.root.add_child(view)
	for i in 3:
		await tree.process_frame
	row.bests.clear()
	row.wisps = 0
	row.queue_redraw()
	await tree.process_frame
	await tree.process_frame
	t.ok(not row.bests.is_empty(), "it drew")
	t.eq(row.bests[0], [1, "hotbox"], "a faint flame")
	t.ok(row.wisps > 0, "and a wisp")
	row.slots = [chips(2, 59.0, 2), null, null, null]
	row.bests.clear()
	row.wisps = 0
	row.queue_redraw()
	await tree.process_frame
	await tree.process_frame
	t.eq(row.bests[0], [1, "hotbox"], "gone cold, still the flame")
	t.eq(row.wisps, 0, "but no wisp")
	view.queue_free()
	await tree.process_frame
	_reset()


func test_trays_show_every_stack(t):
	var rooms := BuildLook.spaces("hotbox")
	t.eq(rooms.size(), Things.BUILDS.hotbox.slots, "a tray for each stack")
	for i in rooms.size():
		for j in range(i + 1, rooms.size()):
			t.ok(not rooms[i].intersects(rooms[j]), "trays %d and %d don't overlap" % [i, j])
	t.ok(rooms[0].position.y > rooms[4].position.y, "the top shelf first, as the panel's rows are")
	var inside := AABB(Vector3(-0.38, BuildLook.HOTBOX_FROM, -0.28), Vector3(0.76, BuildLook.HOTBOX_TO - BuildLook.HOTBOX_FROM, 0.56))
	for dish in Dishes.HOT:
		var blocks := Blocks.new()
		GoodsLook.pile(blocks, dish, Bag.stack_of(dish), rooms[0])
		var drawn := blocks.mesh(Blocks.vivid()).get_aabb()
		t.ok(rooms[0].grow(0.02).encloses(drawn), "%s on its tray: %s" % [dish, drawn])
		t.ok(inside.encloses(drawn), "%s behind the glass" % dish)
	var slots := Bag.empty(Things.BUILDS.hotbox.slots)
	slots[3] = chips(4, 50.0)
	t.ok(BuildLook.contents("hotbox", slots).get_surface_count() > 0, "")
	t.eq(BuildLook.mesh("hotbox").get_surface_count(), 2, "steel, and glass to see the food through")


func test_steams_while_food_is_hot(t):
	Ages.today = 2
	Ages.now = 60.0
	var box := {"what": "hotbox", "left": 0, "slots": [null, chips(2, 59.0, 2), null]}
	t.ok(not Builds.steams(box), "cold food doesn't steam")
	box.slots[2] = chips(1, 66.0, 2)
	t.ok(Builds.steams(box), "hot food does")
	box.left = 1
	t.ok(not Builds.steams(box), "nor an unfinished one")
	t.ok(not Builds.steams({"what": "hotbox", "left": 0, "slots": Bag.empty(8)}), "nor an empty one")
	var steam := Sparks.steam(0.25)
	t.ok(not steam.emitting, "off until a hotbox has hot food")
	steam.free()
	_reset()


func test_a_row_follows_food_drying_mid_hour(t):
	Ages.today = 2
	Ages.now = 60.2
	var row := Spy.new(4)
	row.place = "hotbox"
	row.slots = [chips(2, 60.6, 2), chips(1, 66.0, 2), null, null]
	row._process(0.0)
	row._look_at(0)
	t.eq(row.tooltip_text, "Hot chips\nDries out within the hour.", "")
	Ages.now = 60.5
	row._process(0.0)
	t.eq(row.tooltip_text, "Hot chips\nDries out within the hour.", "not yet")
	Ages.now = 60.7
	row._process(0.0)
	t.eq(row.tooltip_text, "Hot chips\nGone cold. It can't be served. Throw it in a bin.", "dried, in the same game hour")
	t.eq(row.stage_of(row.slots[0]), 1, "")
	t.eq(row._next_hot, 66.0, "the next one to dry")
	row.free()
	_reset()


func test_faint_flame_is_grey_like_the_fridge(t):
	t.eq(SlotRow.flame_colours(1), [SlotRow.faint_mark(), SlotRow.faint_mark()], "faint is the fridge's grey")
	t.eq(SlotRow.faint_mark(), Color(PlainLook.FAINT, SlotRow.FAINT_ALPHA), "")
	t.eq(SlotRow.flame_colours(2), [SlotRow.FLAME, SlotRow.FLAME_CORE], "bright is orange round yellow")


func test_dried_food_can_be_thrown_out(t):
	kitchen()
	_at(2, 10.0)
	var cell := Vector2i(30, 12)
	var box := hotbox_of([chips(3, 9.5 + 48.0, 2), chips(2, 16.0 + 48.0, 2), {"item": "rotten_food", "count": 1}, {"item": "chicken_wings", "count": 2, "day": 2, "hot": 9.0 + 48.0}], cell)
	put("bin", Vector2i(33, 12))
	land._spots[SAM] = Vector2(cell) + Vector2(0.5, 1.5)
	land.today.thrown_out = 0
	t.eq(Hot.dried_in(land.state.builds[box]), 5, "the dried stacks")
	t.eq(land.request(SAM, "throw_out", {"id": box}), "", "")
	var slots: Array = land.state.builds[box].slots
	t.eq(slots, [null, chips(2, 64.0, 2), null, null, null, null, null, null], "only the hot stack stays")
	t.eq(land.today.thrown_out, 6, "dried and rotten, into the bin")
	t.eq(Hot.dried_in({"what": "crate", "slots": [chips(1, 1.0, 2)]}), 0, "only a hotbox's")
	_reset()
