extends "res://tests/build_main.gd"

# The Y screen: running the business one zone at a time. Its Counters tab has a card per till, with what it sells, its
# Open switch and Keep back. Closing it tells everyone else which tills were changed, once.

var _session := []
var _window := []
# What the panel asked for, as [action, why it was refused].
var asked := []
var counter_id := 0
var bell_id := 0
var box_id := 0


func small_window() -> void:
	var root: Window = Engine.get_main_loop().root
	_window = [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)


func restore_window() -> void:
	var root: Window = Engine.get_main_loop().root
	root.size = _window[0]
	root.content_scale_size = _window[1]


# A real window, the smallest there is, with a unit to each pixel, so words are as big as they would be.
func in_session() -> void:
	small_window()
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	_session = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	asked = []
	Session.answered.connect(_heard)


func leave_session() -> void:
	Session.answered.disconnect(_heard)
	Session.state = _session[0]
	Session.me = _session[1]
	Session.world = _session[2]
	restore_window()


func _heard(action: String, why: String) -> void:
	asked.append([action, why])


# Finished, as the host's own are, so zones grow round it by itself. Gives its id.
func put(what: String, cell: Vector2i, more := {}) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	if what == Tills.BOX:
		build.merge({"till": Tills.fresh(what), "coins": 0, "notes": []})
	land.change({"do": "build", "id": id, "build": build.merged(more, true)})
	return id


func zone_of(id: int) -> int:
	return Zones.zone_of(land.state, id)


func rename(zone: int, called: String) -> void:
	assert(land.request(SAM, "zone", {"do": "rename", "id": zone, "name": called}) == "")


# On screen for a few frames.
func shown(panel: ChunkyPanel) -> ChunkyPanel:
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(panel)
	for frame in 3:
		await tree.process_frame
	return panel


# A counter, a bell and an honesty box round a crate, in a zone called Cafe. Gives the zone.
func a_cafe() -> int:
	counter_id = put("counter", Vector2i(24, 6))
	bell_id = put("bell", Vector2i(24, 10))
	box_id = put("honesty_box", Vector2i(28, 10))
	put("crate", Vector2i(27, 6))
	var zone := zone_of(counter_id)
	rename(zone, "Cafe")
	return zone


func test_y_is_business_in_the_panels_group(t):
	var action: Dictionary = Keys.ACTIONS.filter(func(a): return a.id == "business")[0]
	t.eq([action.group, action.name, action.keys, action.heard], ["Panels", "Business", [{"key": KEY_Y}], [Keys.ON_FOOT]], "")
	t.ok(not "business" in Keys.tip("phone"), "")


func test_it_opens_on_the_zone_youre_in_or_the_nearest(t):
	in_session()
	t.eq(BusinessPanel.zone_for(land.state, Vector2(36.0, 6.5)), 0, "no zones")
	var none: BusinessPanel = await shown(BusinessPanel.new("", 0))
	t.eq(none.tab, BusinessPanel.SIGN, "no zones: the Sign tab")
	none.free()
	var first := zone_of(put("honesty_box", Vector2i(20, 6)))
	var second := zone_of(put("honesty_box", Vector2i(60, 30)))
	t.eq(BusinessPanel.zone_for(land.state, Vector2(60.5, 30.5)), second, "the one I'm in")
	t.eq(BusinessPanel.zone_for(land.state, Vector2(36.0, 6.5)), first, "else the nearest")
	leave_session()


func test_cards_are_named_by_kind(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	t.eq(panel.cards().map(func(card): return card.title.text), ["Counter 1", "Bell 1", "Honesty box 1"], "")
	panel.free()
	leave_session()


func test_an_empty_list_says_so(t):
	in_session()
	var zone := a_cafe()
	land.request(SAM, "till_sells", {"id": box_id, "what": Tills.EVERYTHING, "is_on": false})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	t.eq(panel.card_of(box_id).empty_words.text, Tills.SELLS_NOTHING, "")
	panel.free()
	leave_session()


func test_chips_set_rather_than_toggle(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	var card: TillCard = panel.card_of(counter_id)
	card.add_button.pressed.emit()
	card.grid_button("tomatoes").pressed.emit()
	card.grid_button("tomatoes").pressed.emit()
	t.eq(Tills.list_of(land.state, counter_id).items, ["tomatoes"], "twice is still on")
	panel.refresh_for({"do": "build", "id": counter_id})
	panel.card_of(counter_id).offs.tomatoes.pressed.emit()
	t.eq(Tills.list_of(land.state, counter_id).items, [], "the chip's x takes it off")
	var box_card: TillCard = panel.card_of(box_id)
	t.ok(box_card.grid_items().all(func(item): return not Dishes.is_dish(item)), "a box sells no dishes")
	t.ok(not box_card.chips.has(Tills.EVERY_DISH), "")
	panel.free()
	leave_session()


func test_keep_back_is_beside_the_item(t):
	in_session()
	var zone := a_cafe()
	land.request(SAM, "till_sells", {"id": counter_id, "what": "wood", "is_on": true})
	land.request(SAM, "till_sells", {"id": counter_id, "what": "fruit_cup", "is_on": true})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	var card: TillCard = panel.card_of(counter_id)
	card.chips.fruit_cup.pressed.emit()
	t.ok(not card.keep_box.is_visible_in_tree(), "no keep back for a dish")
	card.chips.wood.pressed.emit()
	t.ok(card.keep_box.is_visible_in_tree(), "")
	card.keep_box.changed.emit(10)
	t.eq(land.state.keeps.get("wood"), 10, "")
	panel.free()
	leave_session()


func test_a_card_says_when_goods_are_only_in_a_stockpile(t):
	in_session()
	var zone := a_cafe()
	land.request(SAM, "till_sells", {"id": box_id, "what": "wood", "is_on": true})
	var pile := put("wood_stockpile", Vector2i(30, 7))
	land.set_build(pile, {"slots": [{"item": "wood", "count": 40}]})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	t.eq(panel.note.text, "Wood is only in a stockpile. Stockpiles don't sell: put some in a crate", "")
	panel.free()
	leave_session()


func test_the_open_switch_sets_a_value(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	panel.card_of(counter_id).open_button.pressed.emit()
	t.eq(Tills.list_of(land.state, counter_id).is_open, false, "")
	t.eq(panel.card_of(box_id).open_button, null, "a box has no Open switch")
	panel.free()
	leave_session()


func test_one_line_per_person_per_till_on_closing(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	panel.card_of(counter_id).add_button.pressed.emit()
	panel.card_of(counter_id).grid_button("tomatoes").pressed.emit()
	panel.card_of(counter_id).grid_button("wood").pressed.emit()
	panel.card_of(box_id).add_button.pressed.emit()
	panel.card_of(box_id).grid_button("wood").pressed.emit()
	land.take_changes()
	asked = []
	panel.free()  # _exit_tree sends it, however Y closes
	t.eq(asked, [["till_news", ""]], "one ask")
	var lines: Array = land.take_changes().filter(func(c): return c.do == "till_changed")
	t.eq(lines.size(), 2, "one per till")
	var line: Dictionary = lines.filter(func(c): return c.id == counter_id)[0]
	t.eq([Main.till_line(line, JO), Main.till_line(line, SAM)], ["Sam changed the Cafe's counter", ""], "")
	leave_session()


func test_till_news_is_only_for_finished_tills(t):
	in_session()
	a_cafe()
	var crate := put("crate", Vector2i(26, 8))
	t.eq(land.request(SAM, "till_news", {"ids": "nope"}), Homestead.NONSENSE, "")
	t.eq(land.request(SAM, "till_news", {"ids": ["nope"]}), Homestead.NONSENSE, "")
	land.request(SAM, "till_sells", {"id": box_id, "what": "wood", "is_on": true})
	land.take_changes()
	t.eq(land.request(SAM, "till_news", {"ids": [box_id, crate, 999]}), "", "")
	t.eq(land.take_changes().map(func(c): return [c.do, c.id, c.name, c.what]), [["till_changed", box_id, "Cafe", Tills.BOX]], "")
	t.eq(land.request(SAM, "till_news", {"ids": [box_id]}), "", "")
	t.eq(land.take_changes(), [], "said once: the record starts again")
	leave_session()


func test_till_news_ignores_tills_never_touched(t):
	in_session()
	a_cafe()
	land.request(JO, "till_sells", {"id": counter_id, "what": "wood", "is_on": true})
	land.request(SAM, "till_sells", {"id": box_id, "what": "wood", "is_on": true})
	land.take_changes()
	t.eq(land.request(SAM, "till_news", {"ids": [counter_id, bell_id, box_id]}), "", "")
	t.eq(land.take_changes().map(func(c): return c.id), [box_id], "Jo's counter and the untouched bell make no news of Sam's")
	t.eq(land.request(JO, "till_news", {"ids": [counter_id]}), "", "")
	t.eq(land.take_changes().map(func(c): return [c.by, c.id]), [[JO, counter_id]], "")
	leave_session()


func test_an_undone_change_makes_no_news(t):
	in_session()
	a_cafe()
	land.request(SAM, "till_sells", {"id": box_id, "what": "wood", "is_on": true})
	land.request(SAM, "till_sells", {"id": box_id, "what": Tills.EVERYTHING, "is_on": true})
	land.request(SAM, "till_open", {"id": counter_id, "is_open": false})
	land.request(SAM, "till_open", {"id": counter_id, "is_open": true})
	land.take_changes()
	t.eq(land.request(SAM, "till_news", {"ids": [counter_id, box_id]}), "", "")
	t.eq(land.take_changes(), [], "back as they were")
	leave_session()


func test_a_friends_till_finishing_leaves_add_open(t):
	in_session()
	var zone := a_cafe()
	land.request(SAM, "till_sells", {"id": counter_id, "what": "wood", "is_on": true})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	panel.card_of(counter_id).add_button.pressed.emit()
	panel.card_of(counter_id).chips.wood.pressed.emit()
	land.take_changes()
	var other := put("honesty_box", Vector2i(26, 12))
	t.eq(zone_of(other), zone, "")
	for change in land.take_changes():
		panel.refresh_for(change)
	t.eq(panel.cards().size(), 4, "drawn again with the new box")
	var card: TillCard = panel.card_of(counter_id)
	t.ok(card.is_adding and card.grid_button("tomatoes") != null, "+ Add is still open")
	t.ok(card.picked == "wood" and card.keep_box.is_visible_in_tree(), "wood's still picked")
	panel.free()
	leave_session()


func test_deleting_the_last_zone_goes_to_sign(t):
	in_session()
	var zone := a_cafe()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	t.eq(land.request(SAM, "zone", {"do": "delete", "id": zone}), "", "")
	for change in land.take_changes():
		panel.refresh_for(change)
	t.eq([panel.zone, panel.tab, panel.cards()], [0, BusinessPanel.SIGN, []], "")
	panel.free()
	leave_session()


func test_it_fits_the_smallest_window(t):
	in_session()
	var zone := a_cafe()
	for id in [counter_id, bell_id]:
		for item in ["wood", "stone", "tomatoes", "lettuces", "radishes", "pumpkins"]:
			land.request(SAM, "till_sells", {"id": id, "what": item, "is_on": true})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	t.ok(Rect2(Vector2.ZERO, Vector2(UiSize.LEAST_ROOM)).encloses(panel.get_global_rect()), "its card list scrolls")
	panel.free()
	leave_session()


func test_arrows_go_through_the_zones(t):
	in_session()
	var first := zone_of(put("honesty_box", Vector2i(20, 6)))
	var second := zone_of(put("honesty_box", Vector2i(60, 30)))
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, first))
	panel.step_zone(1)
	t.eq(panel.zone, second, "")
	panel.step_zone(1)
	t.eq(panel.zone, first, "round again")
	panel.step_zone(-1)
	t.eq(panel.zone, second, "")
	panel.free()
	leave_session()


func test_waiting_counts_change_in_place(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	var card := panel.card_of(counter_id)
	var title := card.title
	land.set_build(counter_id, {"waiting": 2})
	for change in land.take_changes():
		panel.refresh_for(change)
	t.ok(panel.card_of(counter_id) == card and card.title == title, "nothing redrawn")
	t.eq(card.waiting.text, "2 waiting", "")
	panel.free()
	leave_session()


func test_y_opens_pauses_and_outlines(t):
	await open_main()
	# Behind me and out of reach, so it isn't what I'd use, which the line would be about instead.
	var box := put_build("honesty_box", Vector2i(main.folks.spot) + Vector2i(-3, 0))
	land.request(SAM, "zone", {"do": "rename", "id": Zones.zone_of(land.state, box), "name": "Cafe"})
	await frames()
	t.eq(main._what_now(), [Keys.part("business"), {"words": "Cafe"}], "the hint")
	land.request(SAM, "open_up", {"is_closed": true})
	t.eq(main._what_now().back(), {"words": "CLOSED"}, "")
	press(KEY_Y)
	await frames()
	t.ok(main.panel is BusinessPanel and Session.wants_pause, "open, and solo play waits")
	main.panel.card_of(box).mouse_entered.emit()
	t.eq(main.hands.outlined, [box], "hovering a card outlines its till")
	press(KEY_Y)
	await frames()
	t.ok(main.panel == null and not Session.wants_pause and main.hands.outlined.is_empty(), "")
	await close_main()


func test_placing_a_till_outlines_what_it_would_sell_from(t):
	await open_main()
	var at := Vector2i(main.folks.spot)
	var crate := put_build("crate", at + Vector2i(4, 0))
	land.set_build(crate, {"slots": Bag.empty(Things.BUILDS.crate.slots)})
	main.hands.ground_under = func(_pointer: Vector2) -> Vector2: return Vector2(at + Vector2i(2, 0)) + Vector2(0.5, 0.5)
	main.hands.start_placing(Tills.BOX)
	main.hands.step(0.05, main._pointer, true)
	t.eq(main.hands.outlined, [crate], "")
	main.hands.stop()
	main.hands.step(0.05, main._pointer, true)
	t.eq(main.hands.outlined, [], "gone once I stop")
	close_main()
