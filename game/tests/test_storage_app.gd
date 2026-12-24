extends "res://tests/helper.gd"

# The Storage app's side panel: what's in the storage picked, the chips for what it takes, single items, copy and paste.

const ROOM := UiSize.LEAST_ROOM - Vector2.ONE * Hud.MARGIN * 2.0
const AT := Vector2i(10, 10)

var _was := []
var _window := []
# What the app asked for, as [action, args].
var asked := []


# A real window, the smallest there is, with a unit to each pixel, so words are as big as they would be.
func in_session() -> void:
	var root: Window = Engine.get_main_loop().root
	_window = [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	start([SAM, JO])
	clear_land()
	_was = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	asked = []
	StorageApp.copied = null
	StorageApp.has_copied = false


func leave_session() -> void:
	var root: Window = Engine.get_main_loop().root
	root.size = _window[0]
	root.content_scale_size = _window[1]
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]
	StorageApp.copied = null
	StorageApp.has_copied = false


func put(what: String, cell: Vector2i, takes: Variant = null) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	if takes != null:
		build.takes = takes
	land.change({"do": "build", "id": id, "build": build})
	return id


# Sized and placed as Main does it, once it's finished turning, with what it asks written down as well as asked.
func opened() -> PhonePanel:
	var tree: SceneTree = Engine.get_main_loop()
	var phone := PhonePanel.new(PhonePanel.STORAGE)
	tree.root.add_child(phone)
	await tree.create_timer(PhonePanel.TURN_SECONDS + 0.1).timeout
	for frame in 3:
		laid(phone)
		await tree.process_frame
	laid(phone)
	phone.storage().ask = func(action: String, args: Dictionary) -> void:
		asked.append([action, args.duplicate(true)])
		Session.ask(action, args)
	return phone


func laid(phone: PhonePanel) -> void:
	phone.room = ROOM
	phone.fit(ROOM)
	phone.reset_size()
	phone.position = ((ROOM - phone.size) / 2.0).round().max(Vector2.ZERO)


# Picked, and laid out again.
func picks(phone: PhonePanel, ids: Array) -> StorageApp:
	var app := phone.storage()
	app.pick(ids)
	for frame in 3:
		app.refresh()
		laid(phone)
		await Engine.get_main_loop().process_frame
	return app


func test_chip_states(t):
	in_session()
	var food := put("crate", AT, {"tags": ["Food"], "items": [], "by": SAM})
	var open := put("crate", AT + Vector2i(2, 0))
	var state := land.state
	t.eq(StorageApp.chip_state(state, [food, open], "Food"), "half", "one of two takes Food")
	t.eq(StorageApp.chip_state(state, [food, open], "Wood"), "off", "neither takes Wood")
	t.eq(StorageApp.chip_state(state, [food, open], StorageApp.ANYTHING), "half", "one of two takes Anything")
	t.eq(StorageApp.chip_state(state, [food], "Food"), "on", "")
	t.eq(StorageApp.chip_state(state, [open], StorageApp.ANYTHING), "on", "")
	t.eq(StorageApp.chip_state(state, [food], StorageApp.ANYTHING), "off", "")
	var bay := put("bay", AT + Vector2i(4, 0))
	t.eq(StorageApp.chip_state(state, [food, bay], "Food"), "on", "the bay can't hold Food, so it doesn't make it half")
	var fridge := put("fridge", AT + Vector2i(8, 0))
	t.eq(StorageApp.chip_state(state, [food, fridge], "Food"), "half", "a fridge holds Food, so it's still half")
	leave_session()


func test_chip_click_asks_once_per_chunk(t):
	var ids := range(1000, 1130)
	var bodies := StorageApp.requests_for(ids, {"tag": "Food", "item": "", "is_on": true})
	var chunks := [30, 30, 30, 30, 10]
	t.eq(bodies.map(func(body): return body.ids.size()), chunks, "five requests, none with more than fits")
	t.eq(bodies.reduce(func(all, body): return all + body.ids, []), ids, "every id once, in order")
	for body in bodies:
		t.eq([body.tag, body.item, body.is_on], ["Food", "", true], "")
	in_session()
	var crates := []
	for i in 130:
		crates.append(put("crate", AT + Vector2i(i % 13 * 2, i / 13 * 2)))
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, crates)
	t.eq(app.title.text, "130 picked", "")
	app.chip("Food").pressed.emit()
	t.eq(asked.map(func(one): return [one[0], one[1].ids.size(), one[1].tag, one[1].is_on]), chunks.map(func(many): return ["takes", many, "Food", true]), "a chip off asks to turn it on, once a chunk")
	t.ok(crates.all(func(id): return land.state.builds[id].get("takes", {}).get("tags") == ["Food"]), "all 130 take Food")
	await picks(phone, crates)
	asked = []
	app.chip(StorageApp.ANYTHING).pressed.emit()
	t.eq(asked.map(func(one): return [one[0], one[1].ids.size(), one[1].takes]), chunks.map(func(many): return ["paste_takes", many, null]), "Anything clears them")
	t.ok(crates.all(func(id): return not land.state.builds[id].has("takes")), "")
	await picks(phone, crates)
	asked = []
	app.chip(StorageApp.ANYTHING).pressed.emit()
	t.eq(asked, [], "Anything that's already on asks nothing")
	land.request(SAM, "takes", {"ids": crates.slice(0, 30), "tag": "Food", "item": "", "is_on": true})
	await picks(phone, crates)
	t.eq(app.chip("Food").state, "half", "")
	app.chip("Food").pressed.emit()
	t.eq(asked.map(func(one): return [one[1].ids.size(), one[1].is_on]), chunks.map(func(many): return [many, true]), "a half chip turns it on for all")
	await picks(phone, crates)
	asked = []
	t.eq(app.chip("Food").state, "on", "")
	app.chip("Food").pressed.emit()
	t.eq(asked.map(func(one): return [one[1].ids.size(), one[1].is_on]), chunks.map(func(many): return [many, false]), "a chip that's on asks to turn it off")
	t.ok(crates.all(func(id): return not land.state.builds[id].has("takes")), "and they're all Anything again")
	phone.free()
	leave_session()


func test_strays_line(t):
	in_session()
	var id := put("crate", AT, {"tags": ["Food"], "items": [], "by": SAM})
	Bag.put(land.state.builds[id].slots, "wood", 5)
	Bag.put(land.state.builds[id].slots, "tomatoes", 3)
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [id])
	t.eq(app.title.text, "Crate (Back store)", "one picked shows its name, and that it's in no shop")
	t.ok("Doesn't belong: Wood" in app.words_shown(), "the strays line: %s" % [app.words_shown()])
	t.eq(app.stacks.slots, [{"item": "wood", "count": 5}, {"item": "tomatoes", "count": 3}], "what's in it")
	var open := put("crate", AT + Vector2i(2, 0))
	Bag.put(land.state.builds[open].slots, "wood", 4)
	await picks(phone, [open])
	t.ok(not app.words_shown().any(func(words): return words.begins_with("Doesn't belong")), "an Anything crate has no strays")
	await picks(phone, [id, open])
	t.eq(app.stacks.slots, [{"item": "wood", "count": 9}, {"item": "tomatoes", "count": 3}], "summed over what's picked")
	t.ok("Doesn't belong: Wood" in app.words_shown(), "")
	phone.free()
	leave_session()


# One picked says which shop it's in. A fridge goes by the zone it cooks for, so one on an honesty box's room is in the
# back store until there's a counter in the zone.
func test_title_says_which_shop(t):
	in_session()
	put(Tills.BOX, AT + Vector2i(1, 10))
	t.eq(land.state.zones.size(), 1, "a zone grew round the honesty box")
	var zone: int = land.state.zones.keys()[0]
	var name: String = land.state.zones[zone].name
	var crate := put("crate", AT + Vector2i(3, 10))
	var far := put("crate", AT + Vector2i(20, 10))
	var fridge := put("fridge", AT + Vector2i(0, 12))
	t.eq([Zones.zone_of(land.state, crate), Zones.zone_of(land.state, far), Zones.zone_of(land.state, fridge)], [zone, 0, zone], "the crate and fridge are in it")
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [crate])
	t.eq(app.title.text, "Crate (%s)" % name, "")
	await picks(phone, [far])
	t.eq(app.title.text, "Crate (Back store)", "")
	await picks(phone, [fridge])
	t.eq(app.title.text, "Fridge (Back store)", "a fridge in a zone with nowhere to serve from")
	await picks(phone, [crate, far])
	t.eq(app.title.text, "2 picked", "more than one says how many")
	await picks(phone, [fridge])
	put("counter", AT + Vector2i(3, 12))
	t.eq(Zones.kitchen_zone(land.state, land.state.builds[fridge]), zone, "")
	app.refresh()
	t.eq(app.title.text, "Fridge (%s)" % name, "with a counter in the zone, it's in the shop")
	phone.free()
	leave_session()


func test_title_follows_a_friends_paint(t):
	in_session()
	var crate := put("crate", AT)
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [crate])
	t.eq(app.title.text, "Crate (Back store)", "")
	t.eq(land.request(JO, "zone", {"do": "make"}), "", "Jo makes a zone")
	var zone: int = land.state.zones.keys().max()
	t.eq(land.request(JO, "zone_paint", {"id": zone, "from": AT, "to": AT, "is_on": true}), "", "and paints the crate in")
	app.refresh()
	t.eq(app.title.text, "Crate (%s)" % land.state.zones[zone].name, "on the next refresh")
	t.eq(land.request(JO, "zone", {"do": "rename", "id": zone, "name": "Cafe"}), "", "")
	app.refresh()
	t.eq(app.title.text, "Crate (Cafe)", "and a new name")
	t.eq(land.request(JO, "zone_paint", {"id": zone, "from": AT, "to": AT, "is_on": false}), "", "and rubs it out")
	app.refresh()
	t.eq(app.title.text, "Crate (Back store)", "")
	phone.free()
	leave_session()


func test_the_title_fits_the_widest_name(t):
	in_session()
	var shelves := put("shelves", AT)
	t.eq(land.request(SAM, "zone", {"do": "make"}), "", "")
	var zone: int = land.state.zones.keys().max()
	t.eq(land.request(SAM, "zone", {"do": "rename", "id": zone, "name": "WWWWWWWWWWWW"}), "", "")
	t.eq(land.request(SAM, "zone_paint", {"id": zone, "from": AT, "to": AT + Vector2i(1, 0), "is_on": true}), "", "")
	# The widest name of any storage, for one that's trimmed.
	var kinds := Things.BUILDS.keys().filter(func(what): return Things.BUILDS[what].has("slots") and not Things.is_loose(what))
	kinds.sort_custom(func(a, b): return Brush.words_size(Things.BUILDS[a].name, -1.0).x > Brush.words_size(Things.BUILDS[b].name, -1.0).x)
	var pile := put(kinds[0], AT + Vector2i(0, 4))
	t.eq(land.request(SAM, "zone_paint", {"id": zone, "from": AT + Vector2i(0, 4), "to": AT + Vector2i(2, 5), "is_on": true}), "", "")
	var phone: PhonePanel = await opened()
	for id in [shelves, pile]:
		var app: StorageApp = await picks(phone, [id])
		var named := "%s (WWWWWWWWWWWW)" % Things.BUILDS[land.state.builds[id].what].name
		t.eq(app.title.text, named, "")
		var panel := app.panel.get_global_rect()
		var title := app.title.get_global_rect()
		t.ok(panel.size.x <= StorageApp.WIDE + 0.5, "the panel's no wider: %s" % panel.size.x)
		t.ok(title.position.x >= panel.position.x - 0.5 and title.end.x <= panel.end.x + 0.5, "the title's inside it: %s in %s" % [title, panel])
		var drawn := Brush.trimmed(app.title.text, app.title.size.x, app.title.font_size)
		t.ok(Brush.words_size(drawn, -1.0, app.title.font_size).x <= app.title.size.x + 0.5, "what's drawn fits: %s" % drawn)
		t.ok(drawn == named or drawn.ends_with("…"), "whole, or trimmed: %s" % drawn)
		t.ok(id == shelves or drawn.ends_with("…"), "the longest is trimmed: %s" % drawn)
	phone.free()
	leave_session()


func test_copy_and_paste(t):
	in_session()
	var wood := put("crate", AT, {"tags": ["Wood"], "items": [], "by": JO})
	var b := put("crate", AT + Vector2i(2, 0))
	var c := put("crate", AT + Vector2i(4, 0), {"tags": ["Food"], "items": ["glass"], "by": JO})
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [])
	t.ok(app.copy_button.disabled, "nothing to copy with none picked")
	t.ok(app.paste_button.disabled, "nor to paste")
	await picks(phone, [wood])
	t.ok(not app.copy_button.disabled, "one picked can be copied")
	t.ok(app.paste_button.disabled, "nothing's copied yet")
	app.copy_button.pressed.emit()
	t.eq(StorageApp.copied, {"tags": ["Wood"], "items": []}, "copied, without who set it")
	t.eq(asked, [], "copying asks nothing")
	await picks(phone, [b, c])
	t.ok(app.copy_button.disabled, "Copy is greyed with two picked")
	t.ok(not app.paste_button.disabled, "")
	app.paste_button.pressed.emit()
	t.eq(asked, [["paste_takes", {"ids": [b, c], "takes": {"tags": ["Wood"], "items": []}}]], "one paste")
	for id in [b, c]:
		t.eq(land.state.builds[id].takes, {"tags": ["Wood"], "items": [], "by": SAM}, "pasted onto %d" % id)
	await picks(phone, [b])
	app.copy_button.pressed.emit()
	await picks(phone, [c])
	t.eq(StorageApp.copied, {"tags": ["Wood"], "items": []}, "")
	var open := put("crate", AT + Vector2i(6, 0))
	await picks(phone, [open])
	app.copy_button.pressed.emit()
	t.eq([StorageApp.has_copied, StorageApp.copied], [true, null], "copying Anything")
	await picks(phone, [c])
	asked = []
	app.paste_button.pressed.emit()
	t.eq(asked, [["paste_takes", {"ids": [c], "takes": null}]], "pastes Anything")
	t.ok(not land.state.builds[c].has("takes"), "")
	phone.free()
	leave_session()


func test_cant_take_says_how_many(t):
	in_session()
	var crate := put("crate", AT)
	var fridge := put("fridge", AT + Vector2i(2, 0))
	var pile := put("wood_stockpile", AT + Vector2i(5, 0))
	t.eq(StorageApp.cant_take(land.state, [crate, fridge], "Wood"), 1, "the fridge can't")
	t.eq(StorageApp.cant_take(land.state, [crate, fridge, pile], "Wood"), 2, "nor can a stockpile: it has no setup")
	t.eq(StorageApp.cant_take(land.state, [crate], "Wood"), 0, "")
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [crate, fridge])
	t.eq(app.title.text, "2 picked", "")
	t.ok(app.chip("Wood") != null and app.chip("Meal") != null, "chips for what either can hold")
	app.chip("Wood").pressed.emit()
	await picks(phone, [crate, fridge])
	t.eq(app.note.text, "1 can't take Wood", "")
	t.ok(app.note_shows(), "it shows")
	var buttons := app.copy_button.get_parent()
	t.ok(app.note.get_parent() == buttons.get_parent() and app.note.get_index() == buttons.get_index() - 1, "just above Copy and Paste, out of the scroll")
	t.eq(asked.map(func(one): return one[1].ids), [[crate]], "the fridge is left out")
	t.eq(land.state.builds[crate].takes.tags, ["Wood"], "")
	t.ok(not land.state.builds[fridge].has("takes"), "")
	await picks(phone, [pile])
	t.eq(app.chip("Wood"), null, "a stockpile has no chips")
	phone.free()
	leave_session()


func test_items_beside_the_chips(t):
	in_session()
	var crate := put("crate", AT, {"tags": [], "items": ["glass"], "by": SAM})
	Bag.put(land.state.builds[crate].slots, "glass", 2)
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [crate])
	t.ok(app.wanted_button("glass") != null, "glass shows beside the chips")
	t.ok(not app.is_adding(), "the grid's shut")
	app.add_item_button.pressed.emit()
	await picks(phone, [crate])
	t.ok(app.is_adding(), "+ Item opens it")
	t.eq(app.grid_items(), Storing.nameable("crate"), "every item a crate can hold but town things, in order")
	app.grid_button("bricks").pressed.emit()
	t.eq(asked.back(), ["takes", {"ids": [crate], "tag": "", "item": "bricks", "is_on": true}], "clicking one adds it")
	await picks(phone, [crate])
	t.eq(land.state.builds[crate].takes.items, ["glass", "bricks"], "")
	t.ok(app.wanted_button("bricks") != null, "")
	app.wanted_button("glass").pressed.emit()
	t.eq(asked.back(), ["takes", {"ids": [crate], "tag": "", "item": "glass", "is_on": false}], "clicking one beside the chips takes it off")
	await picks(phone, [crate])
	t.eq(land.state.builds[crate].takes.items, ["bricks"], "")
	t.eq(app.only_button, null, "no Only this until a stack is clicked")
	app.stacks.clicked.emit(0, false)
	await picks(phone, [crate])
	t.ok(app.only_button != null, "Only this, for the glass")
	app.only_button.pressed.emit()
	t.eq(asked.back(), ["paste_takes", {"ids": [crate], "takes": {"tags": [], "items": ["glass"]}}], "")
	phone.free()
	leave_session()


func test_panel_follows_a_friends_change(t):
	in_session()
	var crate := put("crate", AT)
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [crate])
	t.eq(app.chip("Food").state, "off", "")
	t.eq(app.chip(StorageApp.ANYTHING).state, "on", "")
	t.eq(land.request(JO, "takes", {"ids": [crate], "tag": "Food", "item": "", "is_on": true}), "", "Jo sets Food")
	app.refresh()
	t.eq(app.chip("Food").state, "on", "on the next refresh")
	t.eq(app.chip(StorageApp.ANYTHING).state, "off", "")
	phone.free()
	leave_session()


# Controller ruling: storage a friend takes down while it's picked drops out, so it's never counted or sent.
func test_storage_taken_down_drops_out(t):
	in_session()
	var a := put("crate", AT)
	var b := put("crate", AT + Vector2i(2, 0))
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [a, b])
	t.eq(app.title.text, "2 picked", "")
	land.change({"do": "build", "id": b, "build": null})
	app.chip("Wood").pressed.emit()
	t.eq(asked.map(func(one): return one[1].ids), [[a]], "taken down between a refresh and a click: only a is sent")
	asked = []
	app.refresh()
	t.eq(app.picked_ids, [a], "b dropped out")
	t.eq(app.map.picked_ids, [a], "and off the map")
	t.eq(app.title.text, "Crate (Back store)", "")
	app.chip("Wood").pressed.emit()
	t.eq(asked.map(func(one): return one[1].ids), [[a]], "only a is sent")
	app.pick([b, a])
	t.eq(app.picked_ids, [a], "a dead id isn't picked")
	land.change({"do": "build", "id": a, "build": null})
	app.refresh()
	t.eq(app.picked_ids, [], "")
	t.eq(app.chip("Wood"), null, "no chips with nothing picked")
	phone.free()
	leave_session()


func test_panel_fits_at_1090x617(t):
	in_session()
	var tags := Storing.tags_for("crate")
	t.eq(tags.size(), 11, "a crate has 11 tags")
	var items := ["glass", "bricks", "wireless", "flashlight", "hiking_pack", "pineapple_tops"]
	var crate := put("crate", AT, {"tags": tags, "items": items, "by": SAM})
	var other := put("shelves", AT + Vector2i(2, 0), {"tags": ["Food"], "items": [], "by": SAM})
	for item in ["wood", "stone", "garden_salad", "planks"]:
		Bag.put(land.state.builds[other].slots, item, 2)
	Bag.put(land.state.builds[crate].slots, "glass", 99)
	var phone: PhonePanel = await opened()
	for ids in [[crate], [crate, other]]:
		var app: StorageApp = await picks(phone, ids)
		app.add_item_button.pressed.emit()
		app.stacks.clicked.emit(0, false)
		await picks(phone, ids)
		var panel := app.panel.get_global_rect()
		t.ok(panel.size.x >= 250.0 and panel.size.x <= 320.0, "about 300 wide: %s" % panel.size.x)
		t.ok(phone.get_global_rect().grow(0.5).encloses(panel), "the panel's inside the phone")
		t.ok(Rect2(Vector2.ZERO, UiSize.LEAST_ROOM).encloses(phone.get_global_rect()), "the phone's inside the window: %s" % phone.get_global_rect())
		var wide := []
		var cut := []
		var shown := 0
		for part: Control in app.panel.find_children("*", "Control", true, false):
			if not part.is_visible_in_tree() or part is ScrollBar:
				continue
			shown += 1
			var rect := part.get_global_rect()
			if rect.position.x < panel.position.x - 0.5 or rect.end.x > panel.end.x + 0.5:
				wide.append("%s %s" % [part.get_class(), rect])
			if part is PixelLabel and part.wraps_at <= 0.0 and Brush.words_size(part.text, -1.0, part.font_size).x > part.size.x + 0.5:
				cut.append(part.text)
		t.ok(shown > 40, "chips, icons and the grid are there: %d" % shown)
		t.eq(wide, [], "nothing wider than the panel with %d picked" % ids.size())
		t.eq(cut, [], "no words cut")
		t.ok(app.chip("Building") != null and app.wanted_button("pineapple_tops") != null, "")
		app.add_item_button.pressed.emit()
	phone.free()
	leave_session()


# The panel in the world says what the storage takes, and has a way to set it up.
func _says(panel: StoragePanel) -> Array:
	var lines := []
	for label in panel.find_children("*", "PixelLabel", true, false):
		if label.text.begins_with("Takes: "):
			lines.append(label)
	return lines


func test_world_panel_says_what_it_takes(t):
	in_session()
	var tree: SceneTree = Engine.get_main_loop()
	var food := put("crate", AT, {"tags": ["Food"], "items": [], "by": SAM})
	var bare := put("crate", AT + Vector2i(2, 0))
	var pallet := put("pallet", AT + Vector2i(4, 0))
	var wood := put("crate", AT + Vector2i(6, 0), {"tags": ["Wood"], "items": ["glass"], "by": SAM})
	var said := {}
	for id in [food, bare, pallet, wood]:
		var panel := StoragePanel.new(id)
		tree.root.add_child(panel)
		await tree.process_frame
		said[id] = _says(panel).map(func(label): return label.text)
		panel.free()
	t.eq(said[food], ["Takes: Food"], "a Food crate")
	t.eq(said[bare], ["Takes: Anything"], "a bare crate")
	t.eq(said[pallet], [], "nothing on a pallet")
	t.eq(said[wood], ["Takes: Wood, Glass"], "tags, then items")
	var tags := Storing.tags_for("crate")
	var items := ["glass", "bricks", "wireless", "flashlight", "hiking_pack", "pineapple_tops"]
	var many := put("crate", AT + Vector2i(8, 0), {"tags": tags, "items": items, "by": SAM})
	var panel := StoragePanel.new(many)
	tree.root.add_child(panel)
	for frame in 3:
		await tree.process_frame
	var lines := _says(panel)
	t.eq(lines.size(), 1, "one line")
	var rect: Rect2 = panel.get_global_rect()
	for label: PixelLabel in lines:
		t.ok(label.wraps_at > 0.0 and label.wraps_at <= 300.0, "it wraps inside 300: %s" % label.wraps_at)
		t.ok(label.get_global_rect().position.x >= rect.position.x - 0.5 and label.get_global_rect().end.x <= rect.end.x + 0.5, "and inside the panel")
	for part: Control in panel.find_children("*", "Control", true, false):
		if part.is_visible_in_tree() and not part is ScrollBar:
			var at := part.get_global_rect()
			t.ok(at.position.x >= rect.position.x - 0.5 and at.end.x <= rect.end.x + 0.5, "%s inside the panel" % part.get_class())
	panel.free()
	leave_session()


# Shelves set to take every tag and every item would list dozens of names, which pushed Close off the bottom of the
# smallest window. It stops at two lines, and Set up shows the rest.
func test_world_panel_takes_at_most_two_lines(t):
	in_session()
	var tree: SceneTree = Engine.get_main_loop()
	var items := Storing.items_for("shelves")
	var shelves := put("shelves", AT, {"tags": Storing.tags_for("shelves"), "items": items, "by": SAM})
	var panel := StoragePanel.new(shelves)
	tree.root.add_child(panel)
	for frame in 3:
		await tree.process_frame
	var label: PixelLabel = _says(panel)[0]
	var two := Brush.words_size("A\nA", -1.0, label.font_size).y
	t.ok(label.size.y <= two + 0.5, "two lines at most: %s, not %s" % [two, label.size.y])
	t.ok(label.text.begins_with("Takes: Raw, Wood") and label.text.ends_with("…"), "it starts as it did, and ends in dots: %s" % label.text)
	t.ok(not label.text.contains(", …"), "the dots follow a name")
	var short := put("shelves", AT + Vector2i(4, 0), {"tags": ["Food"], "items": ["glass"], "by": SAM})
	var other := StoragePanel.new(short)
	tree.root.add_child(other)
	await tree.process_frame
	t.eq(_says(other).map(func(one): return one.text), ["Takes: Food, Glass"], "a short one is all there")
	# The panel's wider than the line first wraps at, so what fits in two lines at its real width is all there.
	# Every tag but Town and Pastry, as before town things and pastries came.
	var some := {"tags": Storing.tags_for("shelves").filter(func(tag): return not tag in ["Town", "Pastry"]), "items": ["glass", "loaves", "bricks"], "by": SAM}
	var middling := put("shelves", AT + Vector2i(8, 0), some)
	var third := StoragePanel.new(middling)
	tree.root.add_child(third)
	for frame in 3:
		await tree.process_frame
	var line: PixelLabel = _says(third)[0]
	var whole := "Takes: %s" % StoragePanel.takes_words(some)
	t.ok(line.size.x > line.wraps_at, "wider than it wraps at: %s" % line.size.x)
	t.ok(Brush.words_size(whole, line.size.x, line.font_size).y <= two + 0.5, "the whole list fits in two lines here")
	t.eq(line.text, whole, "so it's all there")
	# What doesn't belong has one line, so the panel still fits above the hotbar.
	var strays := ["strawberry_runners", "loaves", "wraps", "small_pack", "pineapple_tops", "pumpkin_seeds", "lettuce_seeds", "watering_can"]
	var odd := put("shelves", AT + Vector2i(12, 0), {"tags": [], "items": ["glass"], "by": SAM})
	for item in strays:
		Bag.put(land.state.builds[odd].slots, item, 1)
	var fourth := StoragePanel.new(odd)
	tree.root.add_child(fourth)
	for frame in 3:
		await tree.process_frame
	var one := Brush.words_size("A", -1.0, label.font_size).y
	var odd_line: PixelLabel = _strays_lines(fourth)[0]
	t.ok(odd_line.size.y <= one + 0.5, "what doesn't belong, one line: %s" % odd_line.size.y)
	t.ok(odd_line.text.begins_with("Doesn't belong: Strawberry runners") and odd_line.text.ends_with("…"), odd_line.text)
	t.ok(not odd_line.text.contains(", …"), "the dots follow a name")
	land.state.builds[odd].takes.items = Storing.items_for("shelves").filter(func(item): return not item in strays)
	fourth.refresh()
	await tree.process_frame
	var odd_takes: PixelLabel = _says(fourth)[0]
	t.ok(odd_takes.size.y > one + 0.5 and odd_takes.size.y <= two + 0.5 and odd_takes.text.ends_with("…"), "a long Takes still has two lines: %s" % odd_takes.text)
	panel.free()
	other.free()
	third.free()
	fourth.free()
	leave_session()


# The visible lines saying what doesn't belong.
func _strays_lines(panel: StoragePanel) -> Array:
	return panel.find_children("*", "PixelLabel", true, false).filter(func(label: PixelLabel) -> bool:
		return label.is_visible_in_tree() and label.text.begins_with("Doesn't belong: "))


func test_world_panel_says_what_doesnt_belong(t):
	in_session()
	var tree: SceneTree = Engine.get_main_loop()
	var food := put("crate", AT, {"tags": ["Food"], "items": [], "by": SAM})
	Bag.put(land.state.builds[food].slots, "wood", 3)
	Bag.put(land.state.builds[food].slots, "tomatoes", 2)
	var bare := put("crate", AT + Vector2i(2, 0))
	Bag.put(land.state.builds[bare].slots, "wood", 3)
	var panel := StoragePanel.new(food)
	tree.root.add_child(panel)
	await tree.process_frame
	var lines := _strays_lines(panel)
	t.eq(lines.map(func(label): return label.text), ["Doesn't belong: Wood"], "the Food crate's wood")
	var takes: PixelLabel = _says(panel)[0]
	t.ok(lines[0].get_parent() == takes.get_parent() and lines[0].get_index() == takes.get_index() + 1, "right under Takes")
	t.eq(lines[0].color, StorageMap.STRAY, "in the strays' colour")
	land.request(SAM, "paste_takes", {"ids": [food], "takes": null})
	panel.refresh()
	t.eq(_strays_lines(panel), [], "it goes when a friend sets it to Anything")
	land.request(SAM, "paste_takes", {"ids": [food], "takes": {"tags": ["Food"], "items": []}})
	panel.refresh()
	t.eq(_strays_lines(panel).map(func(label): return label.text), ["Doesn't belong: Wood"], "and comes back")
	var other := StoragePanel.new(bare)
	tree.root.add_child(other)
	await tree.process_frame
	t.eq(_strays_lines(other), [], "an Anything crate has none")
	panel.free()
	other.free()
	leave_session()


# A tag and an item of the same name are listed once.
func test_world_panel_names_each_once(t):
	t.eq(StoragePanel.takes_words({"tags": ["Wood", "Stone"], "items": ["wood", "glass", "stone"]}), "Wood, Stone, Glass", "the wood and stone items are under their tags")
	t.eq(StoragePanel.takes_words({"tags": ["Raw"], "items": ["wood"]}), "Raw, Wood", "")
	t.eq(StoragePanel.takes_words({"tags": [], "items": ["wood"]}), "Wood", "")


# With many picked and two rows of stacks, the note's still in sight: it's out of the scroll, above Copy and Paste.
func test_note_in_sight_with_many_picked(t):
	in_session()
	var ids := []
	var items := ["wood", "stone", "planks", "bricks", "glass", "sticks", "gravel", "tomatoes", "flowers", "loaves", "lettuces", "wireless"]
	for i in 3:
		var crate := put("crate", AT + Vector2i(i * 2, 0), {"tags": ["Food"], "items": [], "by": SAM})
		for item in items.slice(i * 4, i * 4 + 4):
			Bag.put(land.state.builds[crate].slots, item, 3)
		ids.append(crate)
	ids.append(put("wood_rack", AT + Vector2i(8, 0)))
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, ids)
	t.eq(app.title.text, "4 picked", "")
	t.ok(app.stacks.size.y > (SlotRow.CELL + SlotRow.GAP) * Pixels.of(app) + 0.5, "two rows of stacks: %s" % app.stacks.size)
	app.add_item_button.pressed.emit()
	await picks(phone, ids)
	var scroll: ChunkyScroll = app.panel.find_children("*", "ChunkyScroll", true, false)[0]
	t.ok(not app.note_shows(), "no note yet")
	var tall := scroll.get_global_rect()
	app.chip("Food").pressed.emit()
	await picks(phone, ids)
	t.eq(app.note.text, "1 can't take Food", "")
	t.ok(app.note_shows(), "it shows")
	# Its line is always kept, so the scroll never changes height and what's at its bottom is never covered.
	t.eq(scroll.get_global_rect(), tall, "the scroll's the same with the note as without")
	app.chip("Food").mouse_exited.emit()
	app.chip("Meal" if app.chip("Meal") != null else "Wood").mouse_entered.emit()
	await picks(phone, ids)
	t.eq(scroll.get_global_rect(), tall, "and with another chip pointed at")
	t.ok(not scroll.is_ancestor_of(app.note), "it's not in the scroll")
	var note := app.note.get_global_rect()
	t.ok(note.size.y > 0.0 and app.panel.get_global_rect().encloses(note), "it's inside the panel: %s in %s" % [note, app.panel.get_global_rect()])
	t.ok(note.position.y >= scroll.get_global_rect().end.y - 0.5, "and below the scroll's edge, all of it seen: %s, %s" % [note, scroll.get_global_rect()])
	t.ok(note.end.y <= app.copy_button.get_global_rect().position.y + 0.5, "above Copy")
	t.ok(Rect2(Vector2.ZERO, UiSize.LEAST_ROOM).encloses(note), "in the window: %s, phone %s" % [note, phone.get_global_rect()])
	phone.free()
	leave_session()


# What's in a picked crate changing, as a driver buys from it, only changes what's in it: the chips and buttons stay, so
# a click that's begun still counts, and the note for the chip pointed at stays.
func test_contents_change_keeps_the_chips(t):
	in_session()
	var crate := put("crate", AT, {"tags": ["Food"], "items": ["glass"], "by": SAM})
	var fridge := put("bay", AT + Vector2i(2, 0))
	Bag.put(land.state.builds[crate].slots, "tomatoes", 5)
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [crate, fridge])
	app.stacks.clicked.emit(0, false)
	await picks(phone, [crate, fridge])
	var food := app.chip("Food")
	var add := app.add_item_button
	var only := app.only_button
	var glass := app.wanted_button("glass")
	t.ok(only != null and only.is_visible_in_tree(), "Only this, for the tomatoes")
	food.mouse_entered.emit()
	app.refresh()
	t.eq([app.note.text, app.note_shows()], ["1 can't take Food", true], "pointing at Food")
	var slots: Array = land.state.builds[crate].slots.duplicate(true)
	Bag.put(slots, "wood", 4)
	land.set_build(crate, {"slots": slots})
	app.refresh()
	for one in [food, add, only, glass]:
		t.ok(is_instance_valid(one) and not one.is_queued_for_deletion(), "kept")
	t.ok(app.chip("Food") == food and app.add_item_button == add and app.only_button == only, "the same ones")
	t.eq(app.stacks.slots, [{"item": "tomatoes", "count": 5}, {"item": "wood", "count": 4}], "the new count")
	t.ok("Doesn't belong: Wood" in app.words_shown(), "the strays line: %s" % [app.words_shown()])
	t.eq([app.note.text, app.note_shows()], ["1 can't take Food", true], "the note didn't blink off")
	# The tomatoes are bought: Only this goes, and comes back with them.
	slots = land.state.builds[crate].slots.duplicate(true)
	Bag.take(slots, "tomatoes", 5)
	land.set_build(crate, {"slots": slots})
	app.refresh()
	t.ok(is_instance_valid(food) and app.chip("Food") == food, "")
	t.eq(app.stacks.slots, [{"item": "wood", "count": 4}], "")
	t.ok(not only.is_visible_in_tree(), "no tomatoes, so no Only this")
	slots = land.state.builds[crate].slots.duplicate(true)
	Bag.take(slots, "wood", 4)
	land.set_build(crate, {"slots": slots})
	app.refresh()
	t.ok("Empty" in app.words_shown() and not app.stacks.is_visible_in_tree(), "empty")
	t.ok(not app.words_shown().any(func(words): return words.begins_with("Doesn't belong")), "nothing strays")
	# A friend changing the setup does draw the chips again.
	land.request(JO, "takes", {"ids": [crate], "tag": "Wood", "item": "", "is_on": true})
	app.refresh()
	t.eq(app.chip("Wood").state, "on", "")
	phone.free()
	leave_session()


# Paste is greyed when nothing picked can take any of what's copied, as a Wood setup on a lone fridge.
func test_paste_greyed_when_none_can_take_it(t):
	in_session()
	var wood := put("crate", AT, {"tags": ["Wood"], "items": [], "by": SAM})
	var fridge := put("fridge", AT + Vector2i(2, 0))
	var crate := put("crate", AT + Vector2i(4, 0))
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [wood])
	app.copy_button.pressed.emit()
	await picks(phone, [fridge])
	t.ok(app.paste_button.disabled, "a fridge can't take Wood")
	await picks(phone, [fridge, crate])
	t.ok(not app.paste_button.disabled, "the crate can")
	phone.free()
	leave_session()


# Town things go only by their tag: no icon of their own on the chips or in + Item, and none is drawn.
func test_town_things_go_by_their_tag(t):
	in_session()
	var crate := put("crate", AT, {"tags": ["Town"], "items": ["glass", "neon_star"], "by": SAM})
	Icons.kept.clear()
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [crate])
	t.ok(app.chip("Town") != null, "a Town chip")
	t.ok(app.wanted_button("glass") != null and app.wanted_button("neon_star") == null, "a town thing named on its own isn't shown")
	app.add_item_button.pressed.emit()
	await picks(phone, [crate])
	t.ok(not app.grid_items().is_empty() and app.grid_items().all(func(item): return not TownStock.is_town(item)), "+ Item has none from town")
	t.ok(Icons.kept.keys().all(func(key: String): return Things.FROM_TOWN.all(func(item: String): return not key.contains(item))), "no town icon drawn: %s" % [Icons.kept.keys()])


func test_waste_chip_shows_for_a_crate(t):
	in_session()
	var crate := put("crate", AT)
	var fridge := put("fridge", AT + Vector2i(4, 0))
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [crate])
	t.ok(app.chip("Waste") != null, "a crate has the Waste chip")
	t.ok(app.chip(StorageApp.ANYTHING) != null, "and Anything")
	t.eq(app.chip("Waste").state, "off", "")
	app.chip("Waste").pressed.emit()
	await picks(phone, [crate])
	t.eq(asked.back()[1].tag, "Waste", "it asks for Waste")
	t.eq(Storing.tags_for("fridge").has("Waste"), false, "a fridge has none")
	var chip: Control = app.chip("Waste")
	var panel_right: float = phone.get_global_rect().end.x
	t.ok(chip.get_global_rect().end.x <= panel_right, "inside the panel")
	phone.free()
	leave_session()
