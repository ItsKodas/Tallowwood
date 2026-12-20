extends "res://tests/build_main.gd"

# The Storage app's map: finding storage under a click or in a box, picking it, and the dots for everyone about.

const AT := Vector2i(10, 10)

var _session := []
var _window := []


# A real window, the smallest there is, with a unit to each pixel, as the phone tests have it.
func small_window() -> void:
	var root: Window = Engine.get_main_loop().root
	_window = [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)


func restore_window() -> void:
	var root: Window = Engine.get_main_loop().root
	root.size = _window[0]
	root.content_scale_size = _window[1]


func in_session() -> void:
	start([SAM])
	clear_land()
	_session = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land


func leave_session() -> void:
	Session.state = _session[0]
	Session.me = _session[1]
	Session.world = _session[2]


func put(what: String, cell: Vector2i, left := 0) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": left}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	land.change({"do": "build", "id": id, "build": build})
	return id


# A crate, shelves and a stockpile, and a pile and a sign that aren't storage, along a row.
func lay_out() -> Dictionary:
	return {
		"crate": put("crate", AT),
		"shelves": put("shelves", AT + Vector2i(2, 0)),
		"stockpile": put("wood_stockpile", AT + Vector2i(6, 0)),
		"pile": put("pile", AT + Vector2i(10, 0)),
		"sign": put("sign", AT + Vector2i(12, 0)),
		"half_built": put("crate", AT + Vector2i(0, 3), 2),
	}


# Laid out at a known size and scale, looking at a spot. Off screen: only clicks go to it.
func fitted_map(at: Vector2) -> StorageMap:
	var map := StorageMap.new()
	map.fit_to(Vector2i(600, 400), at, 1.0)
	return map


# On screen, at a size, looking at a spot.
func shown_map(at: Vector2) -> StorageMap:
	var map := StorageMap.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	map.size = Vector2(600.0, 400.0)
	await frames()
	map.look_at(at)
	return map


func mouse(map: StorageMap, ground: Vector2, pressed: bool, shift := false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.shift_pressed = shift
	event.position = map.to_window(ground) / map._scale
	map._gui_input(event)


func move(map: StorageMap, ground: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = map.to_window(ground) / map._scale
	map._gui_input(event)


func click(map: StorageMap, ground: Vector2, shift := false) -> void:
	mouse(map, ground, true, shift)
	mouse(map, ground, false, shift)


func test_storage_at_and_in(t):
	in_session()
	var ids := lay_out()
	var state := land.state
	t.eq(StorageMap.storage_at(state, Vector2(10.5, 10.5)), ids.crate, "the crate")
	t.eq(StorageMap.storage_at(state, Vector2(13.7, 10.2)), ids.shelves, "the shelves, at either end")
	t.eq(StorageMap.storage_at(state, Vector2(17.5, 11.5)), ids.stockpile, "the stockpile")
	t.eq(StorageMap.storage_at(state, Vector2(20.5, 10.5)), 0, "a pile on the ground isn't storage")
	t.eq(StorageMap.storage_at(state, Vector2(22.5, 10.5)), 0, "nor is a sign")
	t.eq(StorageMap.storage_at(state, Vector2(10.5, 13.5)), 0, "nor a crate that's half built")
	t.eq(StorageMap.storage_at(state, Vector2(30.5, 30.5)), 0, "nor bare ground")
	t.eq(StorageMap.storage_in(state, Rect2(9.5, 9.5, 5.0, 2.0)), [ids.crate, ids.shelves], "a box over the crate and shelves")
	t.eq(StorageMap.storage_in(state, Rect2(9.0, 9.0, 16.0, 6.0)), [ids.crate, ids.shelves, ids.stockpile], "every storage in a big box, in id order")
	t.eq(StorageMap.storage_in(state, Rect2(30.0, 30.0, 4.0, 4.0)), [], "none in an empty box")
	leave_session()


func test_click_drag_and_shift_click_pick(t):
	in_session()
	var ids := lay_out()
	var map := fitted_map(Vector2(15.0, 12.0))
	var got := []
	map.picked.connect(func(ids): got.append(ids))
	for spot in [Vector2(9.7, 9.7), Vector2(17.5, 11.5), Vector2(25.5, 20.5)]:
		t.ok(Rect2(Vector2.ZERO, Vector2(map.window)).has_point(map.to_window(spot)), "%s is on the map" % spot)
	click(map, Vector2(10.5, 10.5))
	t.eq(got, [[ids.crate]], "a click picks one")
	mouse(map, Vector2(9.7, 9.7), true)
	move(map, Vector2(12.0, 10.5))
	move(map, Vector2(14.3, 11.3))
	t.eq(got.size(), 1, "nothing's picked while the box is still being dragged")
	t.ok(map.is_boxing(), "a box is drawn")
	mouse(map, Vector2(14.3, 11.3), false)
	t.eq(got.back(), [ids.crate, ids.shelves], "dragging a box picks what's in it")
	t.ok(not map.is_boxing(), "")
	map.picked_ids = [ids.crate]
	click(map, Vector2(17.5, 11.5), true)
	t.eq(got.back(), [ids.crate, ids.stockpile], "Shift-click adds one")
	map.picked_ids = got.back()
	click(map, Vector2(10.5, 10.5), true)
	t.eq(got.back(), [ids.stockpile], "and takes one away")
	map.picked_ids = got.back()
	var many := got.size()
	click(map, Vector2(25.5, 20.5), true)
	t.eq(got.size(), many, "Shift-click on bare ground changes nothing")
	click(map, Vector2(25.5, 20.5))
	t.eq(got.back(), [], "a click on bare ground picks nothing")
	click(map, Vector2(20.5, 10.5))
	t.eq(got.back(), [], "nor does a click on a pile")
	map.free()
	leave_session()


func test_people_and_staff_are_dots(t):
	in_session()
	lay_out()
	var friend := Vector2(11.5, 12.5)
	var staff := Vector2(14.0, 13.0)
	var map: StorageMap = await shown_map(Vector2(15.0, 12.0))
	map.spots = [friend, staff]
	map.queue_redraw()
	await frames()
	t.eq(map.dots(), [friend, staff], "a friend and a staff walker, drawn")
	map.spots = []
	map.queue_redraw()
	await frames()
	t.eq(map.dots(), [], "and gone again")
	map.free()
	leave_session()


func test_full_and_stray_storage_draws(t):
	in_session()
	var ids := lay_out()
	Bag.put(land.state.builds[ids.crate].slots, "wood", Bag.stack_of("wood") * 4)
	land.state.builds[ids.shelves].takes = {"tags": ["Food"], "items": []}
	Bag.put(land.state.builds[ids.shelves].slots, "stone", 3)
	t.eq(StorageMap.fullness(land.state.builds[ids.crate]), 1.0, "a crate full of wood")
	t.eq(StorageMap.fullness(land.state.builds[ids.shelves]), 1.0 / 8.0, "shelves with one stack")
	t.eq(StorageMap.fullness(land.state.builds[ids.stockpile]), 0.0, "an empty stockpile")
	var map: StorageMap = await shown_map(Vector2(15.0, 12.0))
	map.picked_ids = [ids.crate, ids.shelves]
	move(map, Vector2(17.5, 11.5))
	map.queue_redraw()
	await frames()
	t.eq(map.marked(), [ids.shelves], "the shelves hold stone they don't take")
	map.free()
	leave_session()


func zone(id: int, name: String, cells: Array) -> void:
	var has := {}
	for cell in cells:
		has[cell] = true
	land.change({"do": "zone", "id": id, "zone": {"name": name, "cells": has, "by": SAM, "is_auto": false, "is_painted": true}})


func test_zone_colours_are_distinct_from_kinds(t):
	t.eq(StorageMap.ZONE_COLORS.size(), 8, "eight")
	for color: Color in StorageMap.ZONE_COLORS:
		t.ok(not color in MapView.KINDS.values(), "%s isn't a kind's colour" % color.to_html(false))
		t.eq(StorageMap.ZONE_COLORS.count(color), 1, "nor another zone's")
		# Nor near the map's own marks: how full, what doesn't belong, what's pointed at or picked, and its ink.
		for mark: Color in [StorageMap.STRAY, StorageMap.FULL, StorageMap.FILLED, StorageMap.HOVER, MapView.GHOST, MapView.INK]:
			var far := Vector3(color.r, color.g, color.b).distance_to(Vector3(mark.r, mark.g, mark.b))
			t.ok(far >= 0.15, "%s is well away from %s: %.3f" % [color.to_html(false), mark.to_html(false), far])


# The second zone's pink, tinted over grass as zones are, still reads as pink, not brown dirt.
func test_the_pink_zone_reads_as_pink_on_grass(t):
	var pink: Color = StorageMap.ZONE_COLORS[1]
	var tinted := MapView.GRASS.lerp(pink, StorageMap.TINT)
	var off := absf(tinted.h - pink.h)
	off = minf(off, 1.0 - off)
	t.ok(off < 0.1, "its hue's %.3f, and %.3f over grass" % [pink.h, tinted.h])
	t.ok(tinted.r > tinted.g and tinted.b > tinted.g, "more red and blue than green: %s" % tinted)


# Ids are never used again, so colours go by a zone's place among the zones there are: with 8 at most, no two share one.
func test_zone_colours_go_by_place(t):
	in_session()
	for i in 8:
		t.eq(land.request(SAM, "zone", {"do": "make"}), "", "")
	var ids: Array = land.state.zones.keys()
	ids.sort()
	for id in ids.slice(1):
		t.eq(land.request(SAM, "zone", {"do": "delete", "id": id}), "", "")
	t.eq(land.request(SAM, "zone", {"do": "make"}), "", "")
	var live: Array = land.state.zones.keys()
	live.sort()
	t.eq(live, [ids[0], ids[0] + 8], "two zones, eight ids apart")
	var state := land.state
	t.eq(StorageMap.zone_color(state, live[0]), StorageMap.ZONE_COLORS[0], "the first has the first")
	t.eq(StorageMap.zone_color(state, live[1]), StorageMap.ZONE_COLORS[1], "the other the second")
	for i in 6:
		t.eq(land.request(SAM, "zone", {"do": "make"}), "", "")
	live = state.zones.keys()
	t.eq(live.size(), 8, "")
	var colours := live.map(func(id): return StorageMap.zone_color(state, id))
	t.ok(colours.all(func(one): return colours.count(one) == 1), "eight zones, eight colours: %s" % [live])
	leave_session()


# An L's middle isn't on it: the name goes on the zone's tile nearest it.
func test_zone_name_sits_on_its_own_tile(t):
	in_session()
	var cells := []
	for i in 7:
		cells.append(Vector2i(20 + i, 30))
		cells.append(Vector2i(20, 24 + i))
	zone(1, "Shop 1", cells)
	var spot := StorageMap.zone_spot(land.state, 1)
	var sum := Vector2.ZERO
	for cell in land.state.zones[1].cells:
		sum += Vector2(cell) + Vector2.ONE * 0.5
	var middle: Vector2 = sum / land.state.zones[1].cells.size()
	t.ok(not land.state.zones[1].cells.has(Vector2i(middle.floor())), "the L's middle is off it: %s" % middle)
	t.ok(land.state.zones[1].cells.has(Vector2i(spot.floor())), "its name's on one of its tiles: %s" % spot)
	t.eq(spot, spot.floor() + Vector2.ONE * 0.5, "in the middle of the tile")
	for cell in land.state.zones[1].cells:
		t.ok((Vector2(cell) + Vector2.ONE * 0.5).distance_to(middle) >= spot.distance_to(middle) - 0.001, "none nearer")
	zone(2, "Shop 2", [Vector2i(30, 5), Vector2i(31, 5), Vector2i(32, 5), Vector2i(33, 5), Vector2i(34, 5)])
	t.eq(StorageMap.zone_spot(land.state, 2), Vector2(32.5, 5.5), "a row's in its middle")
	t.eq(StorageMap.zone_spot(land.state, 3), Vector2.INF, "a zone that's gone has no spot")
	# A tile in two zones is the lower id's, for its name as when it's drawn.
	land.state.zones[3] = {"name": "Shop 3", "cells": {}, "by": SAM, "is_auto": false, "is_painted": true}
	for x in range(30, 37):
		land.state.zones[3].cells[Vector2i(x, 5)] = true
	Zones.changed()
	t.eq(StorageMap.zone_spot(land.state, 3), Vector2(35.5, 5.5), "only its own tiles count")
	land.state.zones.erase(3)
	Zones.changed()
	leave_session()


# The names drawn for a zone, one for each piece named.
func names_of(map: StorageMap, id: int) -> Array:
	return map.names_drawn().get(id, []).map(func(one): return one.name)


# Whether every name drawn sits wholly on the map.
func all_on_map(map: StorageMap) -> bool:
	var room := Rect2(Vector2.ZERO, map.size)
	return map.names_drawn().values().all(func(names): return names.all(func(one): return room.encloses(one.box)))


# A name too wide for the zone's own tiles along its row is drawn whole on a dark plate over the zone, never trimmed.
func test_a_name_too_wide_for_its_row_sits_whole_on_a_plate(t):
	small_window()
	in_session()
	var cells := []
	for i in 7:
		cells.append(Vector2i(20 + i, 30))
		cells.append(Vector2i(20, 24 + i))
	zone(1, "Shop 1", cells)
	var spot := StorageMap.zone_spot(land.state, 1)
	var map: StorageMap = await shown_map(spot)
	map.zoom(StorageMap.TILES.size())
	map.queue_redraw()
	await frames()
	var drawn: Array = map.names_drawn().get(1, [])
	t.eq(drawn.map(func(one): return [one.name, one.has_plate]), [["Shop 1", true]], "whole, on a plate: %s" % [drawn])
	var middle := map.to_window(spot) / map._scale
	t.ok(drawn.size() == 1 and drawn[0].box.get_center().distance_to(middle) < 1.0, "centred on its spot")
	t.ok(all_on_map(map), "on the map")
	map.free()
	leave_session()
	restore_window()


# Each zone's tinted and named on the map, a narrow one's name whole on a plate, and tiles kept out only show on the Zones
# tab.
func test_zones_drawn_and_named(t):
	small_window()
	in_session()
	var wide := []
	for x in 8:
		for y in 4:
			wide.append(AT + Vector2i(x, y))
	zone(1, "Shop 1", wide)
	var narrow := []
	for x in 3:
		for y in 4:
			narrow.append(AT + Vector2i(10 + x, y))
	zone(2, "WWWWWWWWWWWW", narrow)
	land.state.get_or_add("kept_out", {})[AT + Vector2i(14, 0)] = true
	var map: StorageMap = await shown_map(Vector2(15.0, 12.0))
	map.queue_redraw()
	await frames()
	var names := map.names_drawn()
	t.eq(names.get(1, []).map(func(one): return [one.name, one.has_plate]), [["Shop 1", false]], "a wide zone's whole name")
	t.eq(names.get(2, []).map(func(one): return [one.name, one.has_plate]), [["WWWWWWWWWWWW", true]], "a narrow one's whole too, on a plate")
	t.ok(all_on_map(map), "")
	t.eq(map.tinted(), 32 + 12, "every tile of both is tinted")
	t.eq(map.kept_out_drawn(), 0, "kept out tiles don't show on the Storage tab")
	map.shows_kept_out = true
	map.queue_redraw()
	await frames()
	t.eq(map.kept_out_drawn(), 1, "they do on the Zones tab")
	map.free()
	leave_session()
	restore_window()


# A sign and a counter's shop grows as two pieces whose rooms don't touch: each piece big enough has the name, and a
# zone whose pieces are all small still has it on its biggest.
func test_each_big_piece_of_a_zone_is_named(t):
	small_window()
	in_session()
	var cells := []
	for x in 5:
		for y in 4:
			cells.append(AT + Vector2i(x, y))
			cells.append(AT + Vector2i(x + 8, y + 1))
	cells.append(AT + Vector2i(0, 7))
	zone(1, "Cafe", cells)
	zone(2, "Shop 2", [AT + Vector2i(0, 10), AT + Vector2i(1, 10), AT + Vector2i(4, 10), AT + Vector2i(4, 11)])
	var map: StorageMap = await shown_map(Vector2(16.0, 13.0))
	map.queue_redraw()
	await frames()
	t.eq(names_of(map, 1), ["Cafe", "Cafe"], "both big pieces, not the lone tile")
	t.eq(names_of(map, 2), ["Shop 2"], "only the biggest of the small pieces")
	t.ok(all_on_map(map), "")
	map.free()
	leave_session()
	restore_window()


# A zone at the map's edge has its name pulled in whole, rather than cut off.
func test_a_name_at_the_maps_edge_stays_on_it(t):
	# As the first test here, the window only takes its size once it's been drawn.
	await frames()
	small_window()
	in_session()
	var cells := []
	for x in 6:
		for y in 4:
			cells.append(Vector2i(40 + x, 30 + y))
	zone(1, "WWWWWWWWWWWW", cells)
	# The map's turned to face the road, so the zone's at its right.
	var map: StorageMap = await shown_map(Vector2(65.0, 31.5))
	map.queue_redraw()
	await frames()
	t.ok(map.to_window(Vector2(42.5, 31.5)).x > map.window.x * 0.8, "the zone's at the right of the map")
	var spot := map.to_window(StorageMap.zone_spot(land.state, 1)) / map._scale
	t.ok(spot.x + Brush.words_size("WWWWWWWWWWWW", -1.0, StorageMap.NAMES).x / 2.0 > map.size.x, "centred there, the name would run off: %s" % spot)
	t.eq(names_of(map, 1), ["WWWWWWWWWWWW"], "whole")
	t.ok(all_on_map(map), "and on the map: %s" % [map.names_drawn()])
	map.free()
	leave_session()
	restore_window()


# On the Zones tab, storage in no zone is crossed with a dark hatch, so a crate kept out inside a shop's tint plainly
# isn't selling. The Storage tab shows storage as it always has.
func test_back_store_storage_is_hatched_on_the_zones_tab(t):
	small_window()
	in_session()
	var selling := put("crate", AT)
	var kept := put("crate", AT + Vector2i(2, 0))
	var away := put("crate", AT + Vector2i(6, 0))
	var cells := []
	for x in 4:
		for y in 3:
			cells.append(AT + Vector2i(x, y))
	zone(1, "Cafe", cells)
	land.request(SAM, "not_for_sale", {"id": kept})
	t.eq([Zones.zone_of(land.state, selling), Zones.zone_of(land.state, kept), Zones.zone_of(land.state, away)], [1, 0, 0], "")
	var map: StorageMap = await shown_map(Vector2(13.0, 11.0))
	map.queue_redraw()
	await frames()
	t.eq(map.back_store_drawn(), [], "not on the Storage tab")
	map.mode = StorageMap.ZONES
	map.queue_redraw()
	await frames()
	t.eq(map.back_store_drawn(), [kept, away], "the kept-out crate and the one away from the shop, not the one that sells")
	map.free()
	leave_session()
	restore_window()


func test_starts_on_me_zoomed_in(t):
	in_session()
	var map := StorageMap.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	map.size = Vector2(600.0, 400.0)
	await frames()
	t.ok(map.tile >= roundi(StorageMap.LEAST_TILE * map._scale) and map.tile >= StorageMap.LEAST_TILE, "a tile is at least %d pixels: %d" % [StorageMap.LEAST_TILE, map.tile])
	var me := map.my_spot()
	t.ok(Rect2(Vector2.ZERO, Vector2(map.window)).has_point(map.to_window(me)), "I'm on it")
	t.ok(absf(map.middle().x - me.x) < 1.0, "in the middle, across: %s, I'm at %s" % [map.middle(), me])
	var was := map.tile
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = map.size / 2.0
	var under := map.to_ground(wheel.position * map._scale)
	map._gui_input(wheel)
	t.ok(map.tile > was, "the wheel zooms in: %d" % map.tile)
	t.ok(map.to_ground(wheel.position * map._scale).distance_to(under) < 0.5, "round the pointer")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	for i in 10:
		map._gui_input(wheel)
	t.ok(map.tile < was, "and out: %d" % map.tile)
	map.free()
	leave_session()


func test_wasd_pans_the_map_and_doesnt_walk_me(t):
	small_window()
	await open_main()
	main.toggle_phone(PhonePanel.STORAGE)
	await (Engine.get_main_loop() as SceneTree).create_timer(PhonePanel.TURN_SECONDS + 0.1).timeout
	await frames(3)
	var app: StorageApp = main.panel.storage()
	t.ok(app != null and app.map.is_visible_in_tree(), "the map's showing")
	t.ok(app.map.size.x > 100.0 and app.map.size.y > 100.0, "and fills the app: %s" % app.map.size)
	t.ok(not main.folks.keys.are_free(), "the app has the keys")
	var me := main.folks.spot
	var was := app.map.middle()
	Input.action_press("move_right")
	await frames(20)
	Input.action_release("move_right")
	await frames()
	t.ok(main.folks.spot.distance_to(me) < 0.01, "I stayed put: %s, was %s" % [main.folks.spot, me])
	t.ok(app.map.middle().x < was.x - 0.05, "the map looked right, where x is smaller: %s, was %s" % [app.map.middle(), was])
	t.ok(app.map.dots().size() >= 1, "I'm a dot on it")
	press(KEY_P)
	t.eq(main.panel, null, "P still closes the phone")
	await frames()
	t.ok(main.folks.keys.are_free(), "and the keys come back")
	main.toggle_phone(PhonePanel.STORAGE)
	await frames()
	# Esc is Back: Storage goes home, and home puts the phone away.
	press(KEY_ESCAPE)
	t.ok(main.panel is PhonePanel and main.panel.app == PhonePanel.HOME, "Esc goes home first")
	press(KEY_ESCAPE)
	t.eq(main.panel, null, "then puts it away")
	await frames()
	t.ok(main.folks.keys.are_free(), "")
	close_main()
	restore_window()


func test_set_up_opens_the_storage_app_on_it(t):
	small_window()
	await open_main()
	var id := put_build("crate", Vector2i(Plot.START) + Vector2i(3, 0))
	land.state.builds[id].slots = Bag.empty(Things.BUILDS.crate.slots)
	main.open_build(id)
	await frames()
	t.ok(main.panel is StoragePanel, "the crate's open")
	var button: ChunkyButton = main.panel.find_children("*", "ChunkyButton", true, false).filter(func(one): return one.parts.any(func(part): return part.get("words", "") == "Set up"))[0]
	button.pressed.emit()
	await frames()
	t.ok(main.panel is PhonePanel, "the phone's open")
	t.eq(main.panel.app, PhonePanel.STORAGE, "on Storage")
	t.ok(main.panel.is_sideways, "sideways")
	t.eq(main.panel.storage().picked_ids, [id], "with the crate picked")
	main.toggle_phone(PhonePanel.HOME)
	await frames()
	main.open_build(id)
	await frames()
	main.toggle_phone(PhonePanel.CONTACTS)
	await frames()
	t.eq(main.panel.app, PhonePanel.CONTACTS, "another app's open on the phone")
	close_main()
	restore_window()



# The tallest a storage panel in the world gets: a long list of what it takes and of what doesn't belong, on each kind
# that can be set up. It fits above the hotbar in a 1090x617 window: 1280x724 units at the usual size, and 1090x617 at
# the biggest, which every panel has to fit in.
func test_tallest_world_panel_fits_at_1090x617(t):
	for canvas in [Vector2i(1280, 720), Vector2i(UiSize.LEAST_ROOM)]:
		small_window()
		Engine.get_main_loop().root.content_scale_size = canvas
		await open_main()
		var kinds := Things.BUILDS.keys().filter(func(what): return Storing.can_set(what))
		t.ok(kinds.has("shelves") and kinds.has("fridge"), "%s" % [kinds])
		# In a shop with the widest name there can be, so it says which.
		t.eq(land.request(SAM, "zone", {"do": "make"}), "", "")
		var zone: int = land.state.zones.keys().max()
		t.eq(land.request(SAM, "zone", {"do": "rename", "id": zone, "name": "WWWWWWWWWWWW"}), "", "")
		for what in kinds:
			var id := put_build(what, Vector2i(Plot.START) + Vector2i(3, 0))
			var cells := Plot.cells_of(land.state.builds[id])
			t.eq(land.request(SAM, "zone_paint", {"id": zone, "from": cells[0], "to": cells[-1], "is_on": true}), "", what)
			# What a setup can name: town things go only by their tag.
			var held := Storing.nameable(what)
			var strays := []
			if what != "fridge":
				# The longest names of all it can hold, town things too, which don't belong unless the Town tag's on.
				var named := Storing.items_for(what).duplicate()
				named.sort_custom(func(a, b): return Things.ITEMS[a].name.length() > Things.ITEMS[b].name.length())
				strays = named.slice(0, mini(Things.BUILDS[what].slots, named.size() - 1))
			land.state.builds[id].slots = Bag.empty(Things.BUILDS[what].slots)
			land.state.builds[id].takes = {"tags": [], "items": held.filter(func(item): return not item in strays), "by": SAM}
			for item in strays:
				Bag.put(land.state.builds[id].slots, item, 1)
			main.open_build(id)
			await frames(4)
			t.ok(main.panel is StoragePanel, "")
			var words: Array = main.panel.find_children("*", "PixelLabel", true, false).filter(func(label): return label.is_visible_in_tree()).map(func(label): return label.text)
			t.ok(words.any(func(one): return one.begins_with("Takes: ")), "%s says what it takes" % what)
			t.eq(words.any(func(one): return one.begins_with("Doesn't belong: ")), what != "fridge", "%s says what doesn't belong: %s" % [what, words])
			t.eq(words.has("In WWWWWWWWWWWW"), what != "fridge", "%s says which shop it's in: %s" % [what, words])
			var rect: Rect2 = main.panel.get_global_rect()
			t.ok(Rect2(Vector2.ZERO, main.get_viewport_rect().size).encloses(rect), "%s inside the window at %s: %s" % [what, canvas, rect])
			t.ok(rect.end.y <= main.hud.top_of_bar() + 0.5, "%s above the hotbar at %s: %s, %s" % [what, canvas, rect, main.hud.top_of_bar()])
			main.close_panel()
			land.change({"do": "build", "id": id, "build": null})
			await frames(2)
		close_main()
		restore_window()
