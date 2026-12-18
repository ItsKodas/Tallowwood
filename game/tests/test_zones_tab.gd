extends "res://tests/helper.gd"

# The Storage app's Zones tab: the list of zones, making one, picking one from the list or the map, and the host's
# refusals in its own note.

const ROOM := UiSize.LEAST_ROOM - Vector2.ONE * Hud.MARGIN * 2.0
const AT := Vector2i(10, 10)
const WIDEST := "WWWWWWWWWWWW"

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


func leave_session() -> void:
	var root: Window = Engine.get_main_loop().root
	root.size = _window[0]
	root.content_scale_size = _window[1]
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]


func put(what: String, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	land.change({"do": "build", "id": id, "build": build})
	return id


# A zone set straight into the land, any name, as a test can.
func zone(id: int, name: String, cells: Array) -> void:
	var has := {}
	for cell in cells:
		has[cell] = true
	land.change({"do": "zone", "id": id, "zone": {"name": name, "cells": has, "by": JO, "is_auto": false, "is_painted": true}})
	land.state.next_zone = maxi(land.state.next_zone, id + 1)


# What the host's changed since last asked, arriving as it does over the line.
func arrive() -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


# Sized and placed as Main does it, once it's finished turning, with what it asks written down as well as asked.
func opened() -> PhonePanel:
	var tree: SceneTree = Engine.get_main_loop()
	var phone := PhonePanel.new(PhonePanel.STORAGE)
	tree.root.add_child(phone)
	await tree.create_timer(PhonePanel.TURN_SECONDS + 0.1).timeout
	await laid_out(phone)
	phone.storage().ask = func(action: String, args: Dictionary) -> void:
		asked.append([action, args.duplicate(true)])
		Session.ask(action, args)
	return phone


func laid(phone: PhonePanel) -> void:
	phone.room = ROOM
	phone.fit(ROOM)
	phone.reset_size()
	phone.position = ((ROOM - phone.size) / 2.0).round().max(Vector2.ZERO)


func laid_out(phone: PhonePanel) -> void:
	for frame in 3:
		phone.storage().refresh()
		laid(phone)
		await Engine.get_main_loop().process_frame
	laid(phone)


# On the Zones tab, by its button.
func on_zones(phone: PhonePanel) -> StorageApp:
	var app := phone.storage()
	app.tab_buttons[StorageApp.ZONES_TAB].pressed.emit()
	await laid_out(phone)
	return app


func mouse(map: StorageMap, ground: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = map.to_window(ground) / map._scale
	map._gui_input(event)


func click(map: StorageMap, ground: Vector2) -> void:
	mouse(map, ground, true)
	mouse(map, ground, false)


func test_zones_tab_lists_zones_and_makes_one(t):
	in_session()
	t.eq(land.request(JO, "zone", {"do": "make"}), "", "")
	t.eq(land.request(JO, "zone", {"do": "make"}), "", "")
	var ids: Array = land.state.zones.keys()
	ids.sort()
	t.eq(land.request(JO, "zone", {"do": "rename", "id": ids[1], "name": "Cafe"}), "", "")
	var phone: PhonePanel = await opened()
	var app := phone.storage()
	t.eq(app.tab, StorageApp.STORAGE_TAB, "it opens on Storage")
	t.eq(app.tab_buttons.keys(), [StorageApp.STORAGE_TAB, StorageApp.ZONES_TAB], "")
	t.eq(app.tab_buttons.values().map(func(button): return button.parts[0].words), ["Storage", "Zones"], "two tabs")
	t.ok(app.tab_buttons[StorageApp.STORAGE_TAB].is_main and not app.tab_buttons[StorageApp.ZONES_TAB].is_main, "the open one's the main button")
	t.ok(not app.zones.is_visible_in_tree(), "the Zones side is hidden")
	t.eq(app.map.mode, "storage", "")
	t.ok(not app.map.shows_kept_out, "")
	await on_zones(phone)
	t.eq(app.tab, StorageApp.ZONES_TAB, "")
	t.ok(app.tab_buttons[StorageApp.ZONES_TAB].is_main and not app.tab_buttons[StorageApp.STORAGE_TAB].is_main, "Zones is the main button now")
	t.ok(app.zones.is_visible_in_tree() and not app.panel.is_visible_in_tree(), "its side shows instead of Storage's")
	t.eq(app.map.mode, "zones", "")
	t.ok(app.map.shows_kept_out, "kept-out tiles show on the Zones tab")
	var side := app.zones
	t.eq(side.zone_id, 0, "no zone picked")
	t.ok(ZonesSide.HINT in side.words_shown(), "the hint")
	t.eq(ZonesSide.HINT, "Pick a zone, then drag on the map to paint it. Right drag rubs out.", "")
	t.eq(side.listed(), ids, "a button for each zone, in order")
	for id in ids:
		var button := side.zone_button(id)
		t.eq(button.color, StorageMap.zone_color(land.state, id), "in the zone's colour")
		t.eq(button.zone_name, land.state.zones[id].name, "")
	t.eq(side.zone_button(ids[1]).zone_name, "Cafe", "")
	t.eq(side.new_button.parts[0].words, "New zone", "")
	t.ok(side.new_button.is_visible_in_tree(), "")
	side.new_button.pressed.emit()
	t.eq(asked, [["zone", {"do": "make"}]], "New zone asks the host")
	t.eq(land.state.zones.size(), 3, "and there's a third")
	var made: int = land.state.zones.keys().max()
	arrive()
	await laid_out(phone)
	t.eq(side.zone_id, made, "it's picked once it arrives")
	t.eq(side.listed(), [], "so the list's gone")
	side.pick(0)
	await laid_out(phone)
	t.eq(side.listed(), ids + [made], "the list follows")
	t.eq(side.zone_button(made).zone_name, land.state.zones[made].name, "")
	land.request(JO, "zone", {"do": "rename", "id": ids[0], "name": "Bakery"})
	await laid_out(phone)
	t.eq(side.zone_button(ids[0]).zone_name, "Bakery", "a friend's rename shows")
	side.zone_button(ids[1]).pressed.emit()
	await laid_out(phone)
	t.eq([side.zone_id, app.map.zone_id], [ids[1], ids[1]], "a button picks its zone")
	phone.free()
	leave_session()


func test_a_new_zone_is_picked_when_it_arrives(t):
	in_session()
	var phone: PhonePanel = await opened()
	var app: StorageApp = await on_zones(phone)
	var side := app.zones
	var sent := []
	app.ask = func(action: String, args: Dictionary) -> void: sent.append([action, args])
	side.new_button.pressed.emit()
	t.eq(sent, [["zone", {"do": "make"}]], "")
	t.eq(land.request(JO, "zone", {"do": "make"}), "", "Jo makes one first")
	var jos: int = land.state.zones.keys().max()
	arrive()
	t.eq(side.zone_id, 0, "Jo's isn't picked")
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "sign", "cell": AT, "turn": 0, "left": 0, "by": SAM}})
	t.eq(land.state.zones.size(), 2, "a zone grew round my sign")
	arrive()
	t.eq(side.zone_id, 0, "nor one that grew by itself")
	t.eq(land.request(SAM, "zone", {"do": "make"}), "", "mine")
	var mine: int = land.state.zones.keys().max()
	arrive()
	t.eq([side.zone_id, app.map.zone_id], [mine, mine], "mine's picked as it arrives")
	await laid_out(phone)
	t.eq(side.listed(), [], "the list's gone")
	t.eq(side.zone_button(jos), null, "")
	side.pick(0)
	t.eq(land.request(SAM, "zone", {"do": "make"}), "", "another of mine, made some other way")
	arrive()
	t.eq(side.zone_id, 0, "isn't picked: New zone wasn't pressed")
	# Refused, it stops waiting.
	side.new_button.pressed.emit()
	Session.answered.emit("zone", Zones.TOO_MANY)
	t.eq(land.request(SAM, "zone", {"do": "make"}), "", "")
	arrive()
	t.eq(side.zone_id, 0, "a refused New zone picks nothing later")
	phone.free()
	leave_session()


func test_clicking_the_map_picks_a_zone(t):
	in_session()
	zone(1, "Cafe", [AT, AT + Vector2i(1, 0), AT + Vector2i(0, 1), AT + Vector2i(1, 1)])
	zone(2, "Bakery", [AT + Vector2i(6, 0)])
	var crate := put("crate", AT)
	var phone: PhonePanel = await opened()
	var app := phone.storage()
	var map := app.map
	map.look_at(Vector2(AT) + Vector2(3.0, 1.0))
	var got := []
	map.zone_picked.connect(func(id): got.append(id))
	click(map, Vector2(AT) + Vector2(0.5, 0.5))
	t.eq(app.picked_ids, [crate], "on the Storage tab a click picks storage")
	t.eq(got, [], "not a zone")
	await on_zones(phone)
	map.look_at(Vector2(AT) + Vector2(3.0, 1.0))
	click(map, Vector2(AT) + Vector2(4.5, 4.5))
	t.eq(got, [], "bare ground picks nothing")
	click(map, Vector2(AT) + Vector2(1.5, 1.5))
	t.eq(got, [1], "a click picks the zone under it")
	t.eq([app.zones.zone_id, map.zone_id], [1, 1], "")
	t.eq(app.picked_ids, [crate], "and leaves the storage picked")
	click(map, Vector2(AT) + Vector2(6.5, 0.5))
	t.eq(got, [1], "with a zone picked, a click doesn't pick another")
	app.zones.pick(0)
	click(map, Vector2(AT) + Vector2(6.5, 0.5))
	t.eq(got, [1, 2], "")
	t.eq(map.zone_id, 2, "")
	phone.free()
	leave_session()


func test_a_refusal_shows_in_the_zones_note(t):
	in_session()
	var listening := [Session.answered.get_connections().size(), Session.changed.get_connections().size()]
	for i in Zones.MOST:
		t.eq(land.request(JO, "zone", {"do": "make"}), "", "")
	var phone: PhonePanel = await opened()
	var app: StorageApp = await on_zones(phone)
	var side := app.zones
	t.ok(not side.note_shows(), "no note yet")
	side.new_button.pressed.emit()
	t.eq(asked, [["zone", {"do": "make"}]], "")
	t.eq(side.note.text, "8 zones at most.", "the host's refusal")
	t.ok(side.note_shows(), "shows")
	await laid_out(phone)
	var note := side.note.get_global_rect()
	t.ok(side.get_global_rect().encloses(note) and Rect2(Vector2.ZERO, UiSize.LEAST_ROOM).encloses(note), "in the side panel and the window: %s" % note)
	side._process(ZonesSide.NOTE_SECONDS - 0.5)
	t.ok(side.note_shows(), "for a while")
	side._process(1.0)
	t.ok(not side.note_shows(), "then it goes")
	Session.answered.emit("zone_paint", Zones.FULL % "Cafe")
	t.eq(side.note.text, "Cafe is full (600 tiles)", "painting's refusals too")
	t.ok(side.note_shows(), "")
	Session.answered.emit("put_in_zone", Zones.GONE)
	t.eq(side.note.text, "That zone's gone.", "and Put in's")
	side._process(ZonesSide.NOTE_SECONDS + 0.1)
	Session.answered.emit("takes", "Nope")
	t.ok(not side.note_shows(), "not another app's")
	Session.answered.emit("zone", "")
	t.ok(not side.note_shows(), "nor a yes")
	phone.free()
	t.eq([Session.answered.get_connections().size(), Session.changed.get_connections().size()], listening, "it stops listening once it's gone")
	leave_session()


func test_switching_tabs_keeps_each_pick(t):
	in_session()
	zone(1, "Cafe", [AT + Vector2i(0, 4)])
	var fridge := put("fridge", AT)
	var phone: PhonePanel = await opened()
	var app := phone.storage()
	app.pick([fridge])
	await laid_out(phone)
	t.eq(app.title.text, "Fridge (Back store)", "")
	await on_zones(phone)
	app.zones.pick(1)
	await laid_out(phone)
	t.eq(app.map.zone_id, 1, "")
	# While the Zones tab is open, the Storage side doesn't change, nor its note.
	app._said = "Wood"
	app.refresh()
	t.eq(app.note.text, " ", "the Storage note doesn't run: a fridge can't take Wood")
	land.change({"do": "build", "id": fridge, "build": null})
	await laid_out(phone)
	t.eq(app.title.text, "Fridge (Back store)", "nor its panel")
	app._said = ""
	var crate := put("crate", AT + Vector2i(2, 0))
	app.tab_buttons[StorageApp.STORAGE_TAB].pressed.emit()
	await laid_out(phone)
	t.eq(app.tab, StorageApp.STORAGE_TAB, "")
	t.eq(app.map.mode, "storage", "")
	t.ok(not app.map.shows_kept_out, "")
	t.ok(app.panel.is_visible_in_tree() and not app.zones.is_visible_in_tree(), "")
	t.eq(app.picked_ids, [], "it catches up: the fridge is gone")
	app.pick([crate])
	await laid_out(phone)
	await on_zones(phone)
	t.eq([app.zones.zone_id, app.map.zone_id], [1, 1], "the zone's still picked")
	app.tab_buttons[StorageApp.STORAGE_TAB].pressed.emit()
	await laid_out(phone)
	t.eq(app.picked_ids, [crate], "and so's the storage")
	t.eq(app.map.picked_ids, [crate], "")
	t.eq(app.title.text, "Crate (Back store)", "")
	phone.free()
	leave_session()


func test_eight_widest_names_fit_the_list(t):
	in_session()
	for i in Zones.MOST:
		zone(i + 1, WIDEST, [AT + Vector2i(i * 2, 0)])
	var phone: PhonePanel = await opened()
	var app: StorageApp = await on_zones(phone)
	var side := app.zones
	Session.answered.emit("zone_paint", Zones.FULL % WIDEST)
	await laid_out(phone)
	t.eq(side.listed().size(), 8, "")
	var panel := side.get_global_rect()
	var window := Rect2(Vector2.ZERO, UiSize.LEAST_ROOM)
	t.ok(panel.size.x <= StorageApp.WIDE + 0.5, "the panel's no wider: %s" % panel.size.x)
	t.ok(phone.get_global_rect().grow(0.5).encloses(panel), "the panel's inside the phone")
	t.ok(window.encloses(phone.get_global_rect()), "the phone's inside the window: %s" % phone.get_global_rect())
	var wide := []
	var cut := []
	for part: Control in side.find_children("*", "Control", true, false):
		if not part.is_visible_in_tree() or part is ScrollBar:
			continue
		var rect := part.get_global_rect()
		if rect.position.x < panel.position.x - 0.5 or rect.end.x > panel.end.x + 0.5:
			wide.append("%s %s" % [part.get_class(), rect])
		if part is PixelLabel and part.wraps_at <= 0.0 and Brush.words_size(part.text, -1.0, part.font_size).x > part.size.x + 0.5:
			cut.append(part.text)
	t.eq(wide, [], "nothing wider than the panel")
	t.eq(cut, [], "no words cut")
	for id in side.listed():
		var button := side.zone_button(id)
		var drawn := button.drawn_name()
		t.ok(drawn == WIDEST or drawn.ends_with("…"), "whole, or trimmed: %s" % drawn)
		t.ok(Brush.words_size(drawn, -1.0, ZonesSide.WORDS).x <= button.name_room() + 0.5, "what's drawn fits its button: %s" % drawn)
		t.ok(button.name_room() > 0.0, "")
	t.ok(side.note_shows(), "")
	for part: Control in [side.note, side.new_button]:
		t.ok(panel.encloses(part.get_global_rect()) and window.encloses(part.get_global_rect()), "%s in the panel and window" % part.get_class())
	phone.free()
	leave_session()
