extends "res://tests/build_main.gd"

# The Y screen: running the business one zone at a time. Its Counters tab has a card per till, with its Open switch and a
# tile for each thing it sells, a good's with its Keep back. Closing it tells everyone else which tills were changed, once.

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
	t.eq(panel.card_of(box_id).sells_words.text, Tills.SELLS_NOTHING, "")
	panel.free()
	leave_session()


func test_chips_set_rather_than_toggle(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	var asks := []
	panel.edit_till.connect(func(till): asks.append(till))
	panel.card_of(counter_id).edit_button.pressed.emit()
	t.eq(asks, [counter_id], "Edit asks for this till's window")
	var edit: SellPanel = await shown(SellPanel.new(counter_id, true))
	edit.picker.show_filter(ShopPicker.ALL)
	edit.picker.picks.tomatoes.pressed.emit()
	t.eq(Tills.list_of(land.state, counter_id).items, ["tomatoes"], "a click puts it on")
	edit.free()
	panel.refresh_for({"do": "build", "id": counter_id, "build": land.state.builds[counter_id]})
	panel.card_of(counter_id).offs.tomatoes.pressed.emit()
	t.eq(Tills.list_of(land.state, counter_id).items, [], "the chip's x takes it off")
	var box_card: TillCard = panel.card_of(box_id)
	t.ok(ShopPicker.known(land.state, Tills.BOX).all(func(item): return not Dishes.is_dish(item)), "a box sells no dishes")
	t.ok(not box_card.tiles.has(Tills.EVERY_DISH), "")
	panel.free()
	leave_session()


# The - and + of a good's Keep back.
func ways(box: KeepBox) -> Array:
	return box.get_children().filter(func(part): return part is ChunkyButton)


# Every good on the list shows its Keep back on its own tile, with nothing to click first. A dish, or anything else that
# isn't a good, has only its icon and x; the two word chips have their words and x.
func test_every_good_shows_its_keep_back(t):
	in_session()
	var zone := a_cafe()
	for thing in ["wood", "stone", Tills.EVERY_DISH]:
		land.request(SAM, "till_sells", {"id": counter_id, "what": thing, "is_on": true})
	for thing in ["fruit_cup", Tills.EVERYTHING]:
		land.request(SAM, "till_sells", {"id": bell_id, "what": thing, "is_on": true})
	land.request(SAM, "keep", {"item": "wood", "many": 5})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	var card: TillCard = panel.card_of(counter_id)
	var bell: TillCard = panel.card_of(bell_id)
	t.eq([card.tiles.keys(), bell.tiles.keys()], [[Tills.EVERY_DISH, "wood", "stone"], [Tills.EVERYTHING, "fruit_cup"]], "in the list's order")
	t.eq(bell.keep_boxes, {}, "")
	t.eq(card.keep_boxes.keys(), ["wood", "stone"], "goods only")
	t.eq([card.keep_boxes.wood.many, card.keep_boxes.stone.many], [5, 0], "")
	for good in card.keep_boxes:
		var box: KeepBox = card.keep_boxes[good]
		t.ok(box.is_visible_in_tree() and card.tiles[good].is_ancestor_of(box), "%s's is on its tile" % good)
		var number: PixelLabel = box.find_children("*", "PixelLabel", false, false)[0]
		t.eq(number.text, str(box.many) if box.many > 0 else KeepBox.NONE, "")
		t.ok(number.tooltip_text.begins_with(TillCard.KEEP_BACK) and number.tooltip_text.contains(Things.ITEMS[good].name), number.tooltip_text)
		for way in ways(box):
			t.ok(way.tooltip_text.begins_with(TillCard.KEEP_BACK), way.tooltip_text)
	for pair in [[bell, "fruit_cup"], [bell, Tills.EVERYTHING], [card, Tills.EVERY_DISH]]:
		var buttons: Array = pair[0].tiles[pair[1]].find_children("*", "ChunkyButton", true, false)
		t.eq(buttons, [pair[0].offs[pair[1]]], "%s has only its x" % pair[1])
	# x is well off from +, and isn't a button like it.
	var plus: ChunkyButton = ways(card.keep_boxes.wood)[1]
	var off: ChunkyButton = card.offs.wood
	t.ok(off.get_global_rect().position.x - plus.get_global_rect().end.x >= TillCard.BEFORE_X, "%s from + to x" % (off.get_global_rect().position.x - plus.get_global_rect().end.x))
	t.ok(off is TillCard.Off and not plus is TillCard.Off, "")
	t.eq(off.tooltip_text, TillCard.STOP_SELLING % Things.ITEMS.wood.name, "")
	t.eq([card.tiles.wood.tooltip_text, bell.tiles.fruit_cup.tooltip_text], [TillCard.SELLS_FOR % [Things.ITEMS.wood.name, Things.ITEMS.wood.price], TillCard.SELLS_FOR % [Things.ITEMS.fruit_cup.name, Things.ITEMS.fruit_cup.price]], "named and priced on hover")
	t.ok(card.tiles[Tills.EVERY_DISH].find_children("*", "PixelLabel", true, false).any(func(label): return label.text == "Every dish"), "")
	panel.free()
	leave_session()


# + on one tile asks for that good only, once it's settled.
func test_plus_on_a_tile_keeps_back_that_good(t):
	in_session()
	var zone := a_cafe()
	for thing in ["wood", "stone"]:
		land.request(SAM, "till_sells", {"id": counter_id, "what": thing, "is_on": true})
	land.request(SAM, "keep", {"item": "wood", "many": 5})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	var box: KeepBox = panel.card_of(counter_id).keep_boxes.stone
	asked = []
	var more: ChunkyButton = ways(box)[1]
	more.button_down.emit()
	more.button_up.emit()
	box._process(KeepBox.SETTLE_SECONDS + 0.01)
	t.eq(asked, [["keep", ""]], "")
	t.eq(land.state.keeps, {"wood": 5, "stone": 1}, "")
	panel.free()
	leave_session()


# x on a tile takes that thing off, whatever it is.
func test_x_on_a_tile_takes_it_off(t):
	in_session()
	var zone := a_cafe()
	land.request(SAM, "till_sells", {"id": counter_id, "what": "wood", "is_on": true})
	land.request(SAM, "till_sells", {"id": bell_id, "what": "fruit_cup", "is_on": true})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	for pair in [[bell_id, "fruit_cup"], [bell_id, Tills.EVERYTHING], [counter_id, Tills.EVERY_DISH], [counter_id, "wood"]]:
		asked = []
		panel.card_of(pair[0]).offs[pair[1]].pressed.emit()
		t.eq(asked, [["till_sells", ""]], pair[1])
		t.ok(not pair[1] in TillCard.listed_of(Tills.list_of(land.state, pair[0])), pair[1])
		for change in land.take_changes():
			panel.refresh_for(change)
	t.eq([panel.card_of(counter_id).tiles, panel.card_of(bell_id).tiles], [{}, {}], "")
	panel.free()
	leave_session()


# A friend's Keep back shows on every card's tile for it, but never over a number I'm still pressing.
func test_a_friends_keep_back_shows(t):
	in_session()
	var zone := a_cafe()
	for id in [counter_id, box_id]:
		for thing in ["wood", "stone"]:
			land.request(SAM, "till_sells", {"id": id, "what": thing, "is_on": true})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	land.take_changes()
	land.request(JO, "keep", {"item": "wood", "many": 7})
	for change in land.take_changes():
		panel.refresh_for(change)
	t.eq([panel.card_of(counter_id).keep_boxes.wood.many, panel.card_of(box_id).keep_boxes.wood.many], [7, 7], "")
	var mine: KeepBox = panel.card_of(counter_id).keep_boxes.stone
	ways(mine)[1].button_down.emit()
	land.request(JO, "keep", {"item": "stone", "many": 9})
	for change in land.take_changes():
		panel.refresh_for(change)
	t.eq(mine.many, 1, "mine, while I'm pressing it")
	ways(mine)[1].button_up.emit()
	mine._process(KeepBox.SETTLE_SECONDS + 0.01)
	t.eq(land.state.keeps.stone, 1, "and mine is sent")
	panel.free()
	leave_session()


# A friend changing the list redraws the card, and a number I've just sent isn't put back while the host hears it.
func test_a_redraw_keeps_a_number_not_yet_heard(t):
	in_session()
	var zone := a_cafe()
	land.request(SAM, "till_sells", {"id": counter_id, "what": "wood", "is_on": true})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	var card: TillCard = panel.card_of(counter_id)
	# As a friend's game, which hears back from the host later.
	var sent := []
	card.keep_boxes.wood.changed.disconnect(card.keep_boxes.wood.changed.get_connections()[0].callable)
	card.keep_boxes.wood.changed.connect(func(many): sent.append(many))
	card.keep_boxes.wood._add(3)
	card.keep_boxes.wood._send()
	land.request(JO, "till_sells", {"id": counter_id, "what": "stone", "is_on": true})
	for change in land.take_changes():
		panel.refresh_for(change)
	t.ok(card.keep_boxes.has("stone"), "redrawn")
	t.eq([card.keep_boxes.wood.many, sent], [3, [3]], "not put back")
	panel.free()
	leave_session()


# The same through the whole list drawn again: a friend's new till in the zone.
func test_a_new_till_keeps_a_number_not_yet_heard(t):
	in_session()
	var zone := a_cafe()
	land.request(SAM, "till_sells", {"id": counter_id, "what": "wood", "is_on": true})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	var box: KeepBox = panel.card_of(counter_id).keep_boxes.wood
	box.changed.disconnect(box.changed.get_connections()[0].callable)
	box._add(3)
	box._send()
	land.take_changes()
	var other := put("honesty_box", Vector2i(26, 12))
	t.eq(zone_of(other), zone, "")
	for change in land.take_changes():
		panel.refresh_for(change)
	var card: TillCard = panel.card_of(counter_id)
	t.ok(panel.cards().size() == 4 and card.keep_boxes.wood != box, "redrawn")
	t.eq(card.keep_boxes.wood.many, 3, "not put back")
	panel.free()
	leave_session()


# Every good and two dishes on one counter, in the smallest window: the tiles wrap inside the card, and the list scrolls.
func test_a_long_list_fits_its_card(t):
	in_session()
	var zone := a_cafe()
	for thing in Things.GOODS + ["fruit_cup", "garden_salad"]:
		land.request(SAM, "till_sells", {"id": counter_id, "what": thing, "is_on": true})
	for good in Things.GOODS:
		land.request(SAM, "keep", {"item": good, "many": Homestead.MOST_KEPT})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	var card: TillCard = panel.card_of(counter_id)
	t.eq(card.tiles.size(), Things.GOODS.size() + 2, "")
	t.ok(card.size.x <= TillCard.WIDTH + 0.5, "as wide as ever: %s" % card.size.x)
	for part: Control in card.tiles.values() + [card.edit_button]:
		t.ok(card.get_global_rect().encloses(part.get_global_rect()), "%s is whole in its card" % part)
	var rows := {}
	for tile: Control in card.tiles.values():
		rows[tile.global_position.y] = true
	t.ok(rows.size() > 1, "wrapped")
	t.ok(Rect2(Vector2.ZERO, Vector2(UiSize.LEAST_ROOM)).encloses(panel.get_global_rect()), "the card list scrolls")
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


func test_the_take_orders_switch_sets_a_value(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	var card: TillCard = panel.card_of(counter_id)
	t.eq(card.order_buttons.map(func(b): return b.parts[0].words), ["Take and serve", "Take orders only"], "")
	t.eq([card.order_buttons.map(func(b): return b.is_main), card.pays_later.visible], [[true, false], false], "")
	card.order_buttons[1].pressed.emit()
	t.eq(Tills.takes_orders(land.state, counter_id), true, "")
	for change in land.take_changes():
		panel.refresh_for(change)
	await frames()
	card = panel.card_of(counter_id)
	t.eq([card.order_buttons.map(func(b): return b.is_main), card.pays_later.visible], [[false, true], true], "redrawn")
	t.eq(card.pays_later.text, "Pay when the food arrives.", "")
	t.eq(panel.card_of(box_id).order_buttons, [], "a box takes no orders")
	panel.free()
	leave_session()


func test_one_line_per_person_per_till_on_closing(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	for each in [[counter_id, "tomatoes"], [counter_id, "wood"], [box_id, "wood"]]:
		panel.card_of(each[0])._ask("till_sells", {"id": each[0], "what": each[1], "is_on": true})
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


func test_a_friends_till_finishing_keeps_the_rest(t):
	in_session()
	var zone := a_cafe()
	land.request(SAM, "till_sells", {"id": counter_id, "what": "wood", "is_on": true})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	land.take_changes()
	var other := put("honesty_box", Vector2i(26, 12))
	t.eq(zone_of(other), zone, "")
	for change in land.take_changes():
		panel.refresh_for(change)
	t.eq(panel.cards().size(), 4, "drawn again with the new box")
	var card: TillCard = panel.card_of(counter_id)
	t.ok(card.keep_boxes.wood.is_visible_in_tree(), "wood's Keep back is still there")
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


# Staff, Sign and Today, with two staff on long hours, a long name and big sums, in the smallest window.
func test_every_tab_fits_the_smallest_window(t):
	in_session()
	var zone := a_cafe()
	land.state.place_name = "Glass House Mountains Truck Stop"
	land.state.hour = 12.0
	# Four on eight-hour shifts: two Counter hands at one till (so one card says it's taken), a Whatever's needed hand
	# moved to another zone (so one card says so), and a Stocker. Seven more zones, the most there are.
	for each in 7:
		assert(land.request(SAM, "zone", {"do": "make"}) == "")
	var moved: int = land.state.zones.keys().max()
	rename(moved, "WWWWWWWWWWWW")
	var hand := func(job: String, look: int, post := 0) -> Dictionary: return {"look": look, "job": job, "post": post, "start": 9, "end": 17, "worked": 0.0}
	land.state.staff = {"Narelle": hand.call("counter", 7, counter_id), "Stavros": hand.call("counter", 8, counter_id), "Beryl": hand.call("needed", 9), "Cy": hand.call("stocker", 10)}
	land.state.staff.Beryl.moved_to = moved
	land.state.money = 1234567
	# More days than it keeps, with one far bigger than the rest each way.
	land.state.books.days = range(1, Books.KEEPS + 1).map(func(day): return Books.blank(day).merged({"sold": {"tomatoes": [40, 200 + day * 10, 1234]}, "spent": {"supplies": 98765 if day == 5 else 90}}, true))
	land.state.day = Books.KEEPS + 1
	land.state.books.today = Books.blank(land.state.day).merged({"sold": {"tomatoes": [900, 98765, 0]}}, true)
	land.request(SAM, "till_orders", {"id": counter_id, "takes_orders": true})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	var card: TillCard = panel.card_of(counter_id)
	for part: Control in card.order_buttons + [card.pays_later]:
		t.ok(part.size.x > 0.0 and part.size.y > 0.0 and card.get_global_rect().encloses(part.get_global_rect()), "%s is whole in its card" % part)
	for name in [BusinessPanel.STAFF, BusinessPanel.SIGN, BusinessPanel.MONEY]:
		panel.show_tab(name)
		for frame in 3:
			await Engine.get_main_loop().process_frame
		t.ok(Rect2(Vector2.ZERO, Vector2(UiSize.LEAST_ROOM)).encloses(panel.get_global_rect()), "%s fits: %s" % [name, panel.get_global_rect()])
	t.ok(panel._scroll.size.y >= BusinessPanel.LEAST_LIST, "there's room for the list under the graph: %s" % panel._scroll.size.y)
	panel.show_tab(BusinessPanel.STAFF)
	var lines: Array = panel.staff_tab.find_children("*", "PixelLabel", true, false).filter(func(l): return l.text in [StaffTab.MOVED % "WWWWWWWWWWWW", StaffTab.TAKEN % ["Narelle", "counter"]])
	t.eq(lines.size(), 2, "the MOVED and TAKEN lines are there")
	for line: Control in lines:
		t.ok(panel.staff_tab.get_global_rect().encloses(line.get_global_rect()), "%s fits the tab" % line.text)
	panel.free()
	leave_session()


func test_the_staff_tab_follows_zone_changes(t):
	in_session()
	var zone := a_cafe()
	land.state.staff = {"Mo": {"look": 7, "job": "needed", "post": 0, "start": 9, "end": 17, "worked": 0.0}}
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.STAFF, zone))
	panel.staff_tab.edit("Mo")
	t.eq(panel.staff_tab.zone_button("Mo", zone).parts[0].words, "Cafe", "")
	rename(zone, "Diner")
	for change in land.take_changes():
		panel.refresh_for(change)
	t.eq(panel.staff_tab.zone_button("Mo", zone).parts[0].words, "Diner", "")
	rename(zone, "Bistro")
	panel.refresh_for({"do": "zone_name"})
	t.eq(panel.staff_tab.zone_button("Mo", zone).parts[0].words, "Bistro", "")
	panel.free()
	leave_session()


# A post that gains a zone under it (zone cells growing) lights that zone's chip with no staff change.
func test_the_staff_tab_follows_a_post_gaining_a_zone(t):
	in_session()
	var zone := a_cafe()
	land.state.staff = {"Mo": {"look": 7, "job": "counter", "post": counter_id, "start": 9, "end": 17, "worked": 0.0}}
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.STAFF, zone))
	panel.staff_tab.edit("Mo")
	var anywhere: Callable = func() -> bool: return panel.staff_tab.zone_button("Mo", Staff.ANYWHERE).is_main
	t.ok(not anywhere.call(), "the counter's zone is lit")
	# The cells leave the zone with no change to the staff.
	var cells: Dictionary = land.state.zones[zone].cells.duplicate()
	land.state.zones[zone].cells = {}
	Zones.changed()
	panel.refresh_for({"do": "zone_cells"})
	t.ok(anywhere.call(), "Anywhere, with the post in no zone")
	land.state.zones[zone].cells = cells
	Zones.changed()
	panel.refresh_for({"do": "zone_cells"})
	t.ok(not anywhere.call(), "and the zone it came back to")
	panel.free()
	leave_session()


# A hand whose car found nowhere to park says so on their card while they're on shift, and it goes once they've parked.
func test_the_staff_tab_says_when_a_hand_cant_park(t):
	in_session()
	var zone := a_cafe()
	land.state.hour = 10.0
	land.state.staff = {"Mo": {"look": 7, "job": "needed", "post": 0, "start": 9, "end": 17, "worked": 0.0}}
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.STAFF, zone))
	var says := func() -> Array: return panel.staff_tab.find_children("*", "PixelLabel", true, false).filter(func(l): return l.text == StaffTab.NO_PARK)
	t.eq(says.call().size(), 0, "no line while they park")
	land.state.staff.Mo.no_park = true
	panel.refresh_for({"do": "staff"})
	t.eq(says.call().size(), 1, "the line when nothing is free")
	t.ok(not StaffTab.NO_PARK.contains("they"), "and no \"they\"")
	land.state.staff.Mo.erase("no_park")
	panel.refresh_for({"do": "staff"})
	t.eq(says.call().size(), 0, "gone once they've parked")
	panel.free()
	leave_session()


# Who works a till follows the hour, so the TAKEN line comes and goes as shifts start and end.
func test_the_staff_tab_follows_the_hour(t):
	in_session()
	var zone := a_cafe()
	land.state.hour = 8.0
	land.state.staff = {"Jo": {"look": 7, "job": "counter", "post": counter_id, "start": 9, "end": 17, "worked": 0.0}, "Kim": {"look": 8, "job": "counter", "post": counter_id, "start": 12, "end": 20, "worked": 0.0}}
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.STAFF, zone))
	var taken := func() -> Array: return panel.staff_tab.find_children("*", "PixelLabel", true, false).filter(func(l): return l.text.ends_with("Helping out instead."))
	t.eq(taken.call().size(), 0, "nobody's on")
	land.state.hour = 13.0
	panel.refresh_for({"do": "clock"})
	t.eq(taken.call().map(func(l): return l.text), [StaffTab.TAKEN % ["Jo", "counter"]], "Kim's card, once both are on")
	land.state.hour = 18.0
	panel.refresh_for({"do": "clock"})
	t.eq(taken.call().size(), 0, "Jo's gone home")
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


func test_day_cost(t):
	t.eq(Staff.day_cost({"staff": {"A": {"start": 9.0, "end": 17.0}, "B": {"start": 9.0, "end": 13.0}}}), 72, "12 hours at $6")


func test_the_sign_tab(t):
	in_session()
	land.state.place_name = "Glasshouse Stop"
	land.state.rest_open = false
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.SIGN, 0))
	var tab: SignTab = panel.sign_tab
	t.eq([tab.name_words.text, tab.rest_words.text], ["Glasshouse Stop", SignTab.NO_SEAT], "")
	land.state.rest_open = true
	tab.refresh()
	t.eq(tab.rest_words.text, "REST AREA", "")
	panel.open_button.pressed.emit()
	t.eq([asked, land.state.is_closed], [[["open_up", ""]], true], "")
	panel.free()
	leave_session()


# With no place name, the sign shows only OPEN or CLOSED, and so does the tab. The button at the top says it too.
func test_the_sign_tab_with_no_name(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.SIGN, 0))
	var tab: SignTab = panel.sign_tab
	t.eq([tab.name_words.text, panel.open_button.parts, tab.open_words.text], ["OPEN", [{"words": "OPEN"}], SignTab.TO_CLOSE], "")
	land.request(SAM, "open_up", {"is_closed": true})
	for change in land.take_changes():
		panel.refresh_for(change)
	t.eq([tab.name_words.text, panel.open_button.parts, tab.open_words.text], ["CLOSED", [{"words": "CLOSED"}], SignTab.TO_OPEN], "")
	panel.free()
	leave_session()


# Every word the Money tab shows, the pinned part first.
func money_words(panel: BusinessPanel) -> Array:
	return (panel.money_tab.pinned.find_children("*", "PixelLabel", true, false) + panel.money_tab.find_children("*", "PixelLabel", true, false)) \
		.map(func(label: PixelLabel) -> String: return label.text)


func test_the_money_tab(t):
	in_session()
	land.state.hour = 10.0
	land.state.staff = {"Mick": {"look": 901, "job": "stocker", "post": 0, "start": 9, "end": 17, "worked": 0.0}}
	land.state.books.today.merge({"sold": {"tomatoes": [4, 20, 500]}, "spent": {"stock": 12}}, true)
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.MONEY, 0))
	var words := money_words(panel)
	for each: String in [MoneyTab.TODAY, "$20 in, $18 out", "Profit on sales: $15. Everything else: -$13.", "Tomatoes", Books.NOT_USED, "Bought $12, used $5", MoneyTab.WAGES_SO_FAR, "About $48 by tonight"]:
		t.ok(each in words, "%s is in %s" % [each, words])
	panel.free()
	leave_session()


func test_f_opens_y_on_the_right_tab(t):
	await open_main()
	var sign := put_build("sign", Vector2i(20, 1))
	var help := put_build("help_wanted", Vector2i(30, 10))
	var counter_here := put_build("counter", Vector2i(40, 10))
	var board := put_build("menu_board", Vector2i(42, 9))
	for pair in [[sign, BusinessPanel.SIGN], [help, BusinessPanel.STAFF], [board, BusinessPanel.COUNTERS]]:
		main.open_build(pair[0])
		await frames()
		t.eq([main.panel is BusinessPanel, main.panel.tab], [true, pair[1]], "")
		main.close_panel()
	main.open_build(board)
	t.eq(main.panel.zone, Zones.zone_of(land.state, counter_here), "the board's zone")
	await close_main()


func test_the_phone_has_no_business_app(t):
	t.ok(not (PhonePanel as Script).get_script_constant_map().has("BUSINESS"), "")


func test_the_old_requests_are_gone(t):
	start()
	t.eq([land.request(SAM, "menu", {"id": 1, "menu": [], "is_open": true}), land.request(SAM, "rest_board", {"id": 1, "is_up": true})],
			[Homestead.NONSENSE, Homestead.NONSENSE], "")


# A bell, or something else that rides on a table, as the place's put it.
func put_rider(what: String, top: Dictionary) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": Tops.riding(what, top, 0).merged({"left": 0, "by": SAM})})
	return id


# The Staff tab's Show me where (or Move) buttons, with someone's controls open.
func where_buttons(panel: BusinessPanel) -> Array:
	return panel.staff_tab.find_children("*", "ChunkyButton", true, false).filter(func(button: ChunkyButton) -> bool: return button.parts[0].get("words", "") in ["Show me where", "Move"])


# A real click on Show me where, through the window, is Y asking to pick that person's post.
func test_show_me_where_is_a_real_button(t):
	in_session()
	land.state.staff = {"Mick": {"look": 901, "job": "counter", "post": 0, "start": 9, "end": 17, "worked": 0.0}}
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.STAFF, 0))
	var picked := []
	panel.pick.connect(func(name: String): picked.append(name))
	panel.staff_tab.edit("Mick")
	await frames()
	var wheres := where_buttons(panel)
	t.eq(wheres.size(), 1, "")
	click_on(wheres[0], wheres[0].size / 2.0)
	await frames()
	t.eq(picked, ["Mick"], "")
	panel.free()
	leave_session()


# Show me where on the Staff tab, then a click on what's drawn: a counter, a bell on a counter (which is the counter), a
# bell on a plain table and a bell on its own. A bell's drawn up on what it stands on, so the click goes by what's drawn
# under the pointer.
func test_show_me_where_then_a_click_on_a_counter_or_bell(t):
	await open_main()
	var at := Vector2i(main.folks.spot)
	var counter := put_build("counter", at + Vector2i(1, -1))
	var on_counter := put_rider("bell", {"on": counter, "at": Vector2(at + Vector2i(1, -1)) + Vector2(0.5, 0.5)})
	var other := put_build("counter", at + Vector2i(-1, -1))
	var table := put_build("picnic_table", at + Vector2i(1, 1))
	var on_table := put_rider("bell", {"on": table, "at": Vector2(at + Vector2i(1, 1)) + Vector2(1.0, 1.0)})
	var alone := Plot.anywhere("bell", Vector2(at + Vector2i(-1, 1)) + Vector2(0.5, 0.5), 0).merged({"left": 0, "by": SAM})
	var bell: int = land.state.next_id
	land.change({"do": "build", "id": bell, "build": alone})
	land.state.staff = {"Mick": {"look": 901, "job": "counter", "post": 0, "start": 9, "end": 17, "worked": 0.0}}
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames()
	for pair in [[on_counter, counter, "a bell on a counter is the counter"], [on_table, on_table, "a bell on a table"], [bell, bell, "a bell on its own"], [other, other, "a counter"]]:
		main.open_business(BusinessPanel.STAFF)
		main.panel.staff_tab.edit("Mick")
		await frames()
		# The tab's own button. Main's window is too small headless to click it there: test_show_me_where_is_a_real_button
		# clicks it through the window.
		var wheres := where_buttons(main.panel)
		t.eq(wheres.size(), 1, "")
		wheres[0].pressed.emit()
		t.eq([main.panel, main._picking_post], [null, "Mick"], "closed, and picking Mick's post")
		main._pointer = main.screen.on_screen((main._builds._drawn[pair[0]].shape.global_transform * main._builds._drawn[pair[0]].shape.get_aabb()).get_center())
		main.hands.step(0.016, main._pointer, true)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		main._hear_mouse(click)
		t.eq([land.state.staff.Mick.post, main._picking_post], [pair[1], ""], pair[2])
		click.pressed = false
		main._hear_mouse(click)
	await close_main()


# Mick on the counter, working in an empty zone: picking the bell on its own moves Works in to the bell's zone. Al on
# Whatever's needed has no Show me where, and a click picks nothing for Al.
func test_show_me_where_under_works_in(t):
	await open_main()
	var at := Vector2i(main.folks.spot)
	var alone := Plot.anywhere("bell", Vector2(at + Vector2i(-1, 1)) + Vector2(0.5, 0.5), 0).merged({"left": 0, "by": SAM})
	var bell: int = land.state.next_id
	land.change({"do": "build", "id": bell, "build": alone})
	t.ok(Zones.zone_of(land.state, bell) != 0, "the lone bell has a zone of its own, or this proves nothing")
	var stall: int = land.state.next_zone
	land.request(SAM, "zone", {"do": "make"})
	land.state.staff = {"Mick": {"look": 901, "job": "counter", "post": 0, "works_in": stall, "start": 9, "end": 17, "worked": 0.0},
		"Al": {"look": 902, "job": "needed", "post": 0, "start": 9, "end": 17, "worked": 0.0}}
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames()
	main.open_business(BusinessPanel.STAFF)
	main.panel.staff_tab.edit("Al")
	await frames()
	t.eq(where_buttons(main.panel).filter(func(b): return b.is_visible_in_tree()).size(), 0, "none for Al")
	main.panel.staff_tab.edit("Mick")
	await frames()
	var wheres := where_buttons(main.panel).filter(func(b): return b.is_visible_in_tree())
	t.eq(wheres.size(), 1, "Mick's")
	wheres[0].pressed.emit()
	main._pointer = main.screen.on_screen((main._builds._drawn[bell].shape.global_transform * main._builds._drawn[bell].shape.get_aabb()).get_center())
	main.hands.step(0.016, main._pointer, true)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	main._hear_mouse(click)
	t.eq([land.state.staff.Mick.post, land.state.staff.Mick.works_in], [bell, Zones.zone_of(land.state, bell)], "picked, and Works in followed")
	click.pressed = false
	main._hear_mouse(click)
	main._picking_post = "Al"
	click.pressed = true
	main._hear_mouse(click)
	t.eq([land.state.staff.Al.post, main._picking_post], [0, ""], "nothing to pick for Al")
	await close_main()


# Scrolling Y's list past its end lets the wheel through: over Y it mustn't change what's picked on the hotbar. Off Y it
# still does.
func test_the_wheel_over_y_leaves_the_hotbar(t):
	await open_main()
	main.hands.pick_slot(0)
	main.open_business(BusinessPanel.STAFF)
	await frames()
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	main._pointer = main.panel.get_global_rect().get_center()
	main._hear_mouse(wheel)
	main._hear_mouse(wheel)
	t.eq(main.hands.slot, 0, "over Y")
	main._pointer = main.panel.get_global_rect().position - Vector2(10.0, 10.0)
	t.ok(not main.panel.get_global_rect().has_point(main._pointer), "off Y: %s" % main._pointer)
	main._hear_mouse(wheel)
	t.eq(main.hands.slot, 1, "off Y")
	await close_main()


# A new day starts a new bar, if Y's still open, and yesterday can be picked.
func test_the_money_tab_follows_the_morning(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.MONEY, 0))
	t.eq(panel.money_tab.graph._days.size(), 1, "no yesterday yet")
	land.change({"do": "sale", "item": "tomatoes", "many": 11, "paid": 55, "at": Vector2.ZERO})
	land.change({"do": "morning", "report": {"day": 1, "profit": 55}})
	for change in land.take_changes():
		panel.refresh_for(change)
	t.eq(panel.money_tab.graph._days.size(), 2, "yesterday and today")
	t.ok(not "$55" in money_words(panel), "it's on today")
	panel.money_tab.graph.picked.emit(1)
	var shown_words := money_words(panel)
	t.ok(Seasons.words(1) in shown_words and "$55" in shown_words, "%s" % [shown_words])
	panel.free()
	leave_session()


# Me beside it, so it's what I'd use.
func beside(id: int) -> void:
	var spot := Plot.middle_of(land.state.builds[id]) + Vector2(-1.0, 0.0)
	land.stand(SAM, spot)
	main.folks.spot = spot
	main.folks.facing = 0.0


# A till outside every zone sells nothing and isn't in Y, so its hint says so first: a counter past the zone cap, and an
# honesty box whose tiles were rubbed out.
func test_a_till_in_no_shop_says_so(t):
	await open_main()
	var at := Vector2i(main.folks.spot)
	var box := put_build(Tills.BOX, at + Vector2i(1, 0))
	land.set_build(box, {"till": Tills.fresh(Tills.BOX), "coins": 0, "notes": []})
	var zone := Zones.zone_of(land.state, box)
	t.ok(zone != 0, "")
	beside(box)
	await frames()
	t.eq([main.hands.usable(), main._what_now()], [box, [{"words": "Nothing in it yet"}]], "in a shop")
	var own := Zones.cell_of(land.state, land.state.builds[box])
	t.eq(land.request(SAM, "zone_paint", {"id": zone, "from": own, "to": own, "is_on": false}), "", "")
	t.eq(Zones.zone_of(land.state, box), 0, "rubbed out")
	t.eq(main._what_now(), [{"words": Zones.NOT_IN_A_SHOP}, {"words": "Nothing in it yet"}], "")
	land.change({"do": "build", "id": box, "build": null})
	while land.state.get("zones", {}).size() < Zones.MOST:
		assert(land.request(SAM, "zone", {"do": "make"}) == "")
	var counter := put_build("counter", at + Vector2i(1, 6))
	t.eq(Zones.zone_of(land.state, counter), 0, "eight zones already")
	beside(counter)
	await frames()
	t.eq(main.hands.usable(), counter, "")
	t.eq(main._what_now()[0], {"words": Zones.MAKE_ROOM}, "")
	await close_main()


# Through Main's own key handling: Y opens the Business screen and closes it, Tab swaps it for the phone and back, Backspace
# on the phone only goes back a screen on the phone, and from the character screen Y opens it.
func test_y_through_the_keyboard(t):
	await open_main()
	press(KEY_Y)
	await frames()
	t.ok(main.panel is BusinessPanel, "Y opens Business")
	press(KEY_TAB)
	await frames()
	t.ok(main.panel is PhonePanel, "Tab swaps to the phone")
	press(KEY_BACKSPACE)
	await frames()
	t.ok(main.panel is PhonePanel, "Backspace on the phone leaves it open")
	press(KEY_TAB)
	await frames()
	t.eq(main.panel, null, "Tab closes the phone")
	press(KEY_Y)
	await frames()
	press(KEY_Y)
	await frames()
	t.eq(main.panel, null, "Y twice closes Business")
	press(KEY_I)
	await frames()
	t.ok(main.panel is CharacterPanel, "I opens the character screen")
	press(KEY_Y)
	await frames()
	t.ok(main.panel is BusinessPanel, "Y from the character screen opens Business")
	main.close_panel()
	await close_main()
