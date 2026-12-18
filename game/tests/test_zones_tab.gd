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
	var tall := side.scroll.size.y
	Session.answered.emit("zone_paint", Zones.FULL % WIDEST)
	await laid_out(phone)
	t.ok(side.note.size.y > Brush.words_size("A", -1.0, ZonesSide.WORDS).y * 1.5, "two lines: %s" % side.note.size.y)
	t.eq(side.scroll.size.y, tall, "the list stays as tall")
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


# On the Zones tab with this zone picked.
func picked(phone: PhonePanel, id: int) -> ZonesSide:
	var app: StorageApp = await on_zones(phone)
	app.zones.pick(id)
	await laid_out(phone)
	return app.zones


func test_renaming_sends_on_enter(t):
	in_session()
	zone(1, "Cafe", [AT])
	zone(2, "Grill", [AT + Vector2i(4, 0)])
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	var edit := side.name_edit
	t.ok(edit != null and edit.is_visible_in_tree(), "the name's a box to type in")
	t.ok(side.name_field is ChunkyPanel and side.name_field.is_ancestor_of(edit), "in a field")
	t.eq(edit.text, "Cafe", "")
	t.eq(edit.max_length, Zones.NAME_LETTERS, "")
	edit.grab_focus()
	edit.text = "Bakery"
	edit.text_submitted.emit(edit.text)
	t.eq(asked, [["zone", {"do": "rename", "id": 1, "name": "Bakery"}]], "Enter sends it")
	t.ok(not edit.has_focus(), "and stops the typing")
	t.eq(land.state.zones[1].name, "Bakery", "")
	arrive()
	await laid_out(phone)
	t.ok(is_same(side.name_edit, edit), "the same box")
	t.eq(edit.text, "Bakery", "")
	t.eq(asked.size(), 1, "sent once")
	edit.grab_focus()
	edit.text = "  Diner "
	edit.release_focus()
	t.eq(asked.back(), ["zone", {"do": "rename", "id": 1, "name": "Diner"}], "leaving it sends it too, tidied")
	arrive()
	await laid_out(phone)
	t.eq(edit.text, "Diner", "")
	edit.grab_focus()
	edit.text = "grill"
	edit.text_submitted.emit(edit.text)
	t.eq(asked.back(), ["zone", {"do": "rename", "id": 1, "name": "grill"}], "")
	t.eq(side.note.text, "Another zone has that name.", "the host's refusal shows")
	await laid_out(phone)
	t.eq(edit.text, "Diner", "and the box goes back to the zone's name")
	phone.free()
	leave_session()


func test_leaving_the_name_unchanged_sends_nothing(t):
	in_session()
	zone(1, "Cafe", [AT])
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	var edit := side.name_edit
	edit.grab_focus()
	edit.release_focus()
	edit.grab_focus()
	edit.text_submitted.emit(edit.text)
	t.eq(asked, [], "untouched, nothing's sent")
	edit.grab_focus()
	edit.text = " Cafe  "
	edit.release_focus()
	t.eq(asked, [], "nor the same name with spaces round it")
	edit.grab_focus()
	edit.text = "   "
	edit.release_focus()
	t.eq(asked, [], "nor nothing")
	await laid_out(phone)
	t.eq(edit.text, "Cafe", "which goes back to the name")
	phone.free()
	leave_session()


func test_a_friends_paint_keeps_my_typing(t):
	in_session()
	zone(1, "Cafe", [AT])
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	var edit := side.name_edit
	t.ok(ZonesSide.TILES % 1 in side.words_shown(), "1 tile: %s" % [side.words_shown()])
	edit.grab_focus()
	edit.text = "Caf"
	edit.caret_column = 3
	t.eq(land.request(JO, "zone_paint", {"id": 1, "from": AT + Vector2i(1, 0), "to": AT + Vector2i(3, 0), "is_on": true}), "", "Jo paints")
	arrive()
	await laid_out(phone)
	t.ok(is_same(side.name_edit, edit) and edit.is_inside_tree(), "the box isn't made again")
	t.eq([edit.text, edit.caret_column], ["Caf", 3], "my typing's kept")
	t.ok(edit.has_focus(), "and I'm still typing")
	t.ok(ZonesSide.TILES % 4 in side.words_shown(), "the tiles change: %s" % [side.words_shown()])
	edit.release_focus()
	t.eq(asked, [["zone", {"do": "rename", "id": 1, "name": "Caf"}]], "")
	phone.free()
	leave_session()


func test_a_friends_rename_doesnt_overwrite_my_typing(t):
	in_session()
	zone(1, "Cafe", [AT])
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	var edit := side.name_edit
	edit.grab_focus()
	edit.text = "Bakery"
	t.eq(land.request(JO, "zone", {"do": "rename", "id": 1, "name": "Diner"}), "", "Jo renames it")
	arrive()
	await laid_out(phone)
	t.ok(is_same(side.name_edit, edit), "")
	t.eq(edit.text, "Bakery", "my typing's kept")
	edit.release_focus()
	t.eq(asked, [["zone", {"do": "rename", "id": 1, "name": "Bakery"}]], "and sent")
	arrive()
	await laid_out(phone)
	edit.grab_focus()
	t.eq(land.request(JO, "zone", {"do": "rename", "id": 1, "name": "Grill"}), "", "")
	arrive()
	await laid_out(phone)
	t.eq(edit.text, "Bakery", "")
	edit.release_focus()
	t.eq(asked.size(), 1, "clicking in and out without typing doesn't change it back")
	await laid_out(phone)
	t.eq(edit.text, "Grill", "the box catches up")
	t.eq(land.request(JO, "zone", {"do": "rename", "id": 1, "name": "Pies"}), "", "")
	await laid_out(phone)
	t.eq(edit.text, "Pies", "and follows a rename while I'm not typing")
	phone.free()
	leave_session()


func test_zones_tab_follows_a_friend_deleting_the_zone(t):
	in_session()
	zone(1, "Cafe", [AT])
	zone(2, "Grill", [AT + Vector2i(4, 0)])
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	var app := phone.storage()
	side.name_edit.grab_focus()
	side.name_edit.text = "Bakery"
	t.eq(land.request(JO, "zone", {"do": "delete", "id": 1}), "", "Jo deletes it while I type")
	arrive()
	await laid_out(phone)
	t.eq([side.zone_id, app.map.zone_id], [0, 0], "back to the list")
	t.eq(side.listed(), [2], "")
	t.eq(side.name_edit, null, "")
	t.eq(asked, [], "nothing's sent for it")
	t.ok(not phone.get_viewport().gui_get_focus_owner() is LineEdit, "nothing's being typed in")
	side.pick(2)
	await laid_out(phone)
	side.delete_button.pressed.emit()
	t.eq(land.request(JO, "zone", {"do": "delete", "id": 2}), "", "and while I'm asked if I'm sure")
	await laid_out(phone)
	t.eq(side.zone_id, 0, "")
	t.eq(asked, [], "")
	phone.free()
	leave_session()


func test_delete_asks_first(t):
	in_session()
	zone(1, "Cafe", [AT])
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	var question := "Delete Cafe? Its storage goes back to the back store."
	t.eq(side.delete_button.parts[0].words, "Delete zone", "")
	t.eq(side.all_button.parts[0].words, "All zones", "")
	t.ok(side.delete_button.is_visible_in_tree() and side.all_button.is_visible_in_tree(), "")
	t.ok(not question in side.words_shown(), "")
	side.delete_button.pressed.emit()
	await laid_out(phone)
	t.eq(asked, [], "it asks first")
	t.ok(question in side.words_shown(), "%s" % [side.words_shown()])
	t.eq([side.yes_button.parts[0].words, side.keep_button.parts[0].words], ["Delete", "Keep it"], "")
	t.ok(side.yes_button.is_visible_in_tree() and side.keep_button.is_visible_in_tree(), "")
	t.ok(not side.delete_button.is_visible_in_tree() and not side.all_button.is_visible_in_tree(), "put away while it asks")
	t.ok(not ZonesSide.HINT in side.words_shown(), "and the hint, so the question's in sight")
	side.keep_button.pressed.emit()
	await laid_out(phone)
	t.ok(not question in side.words_shown() and not side.yes_button.is_visible_in_tree(), "Keep it puts it away")
	t.ok(side.delete_button.is_visible_in_tree() and side.all_button.is_visible_in_tree() and ZonesSide.HINT in side.words_shown(), "")
	t.eq(asked, [], "")
	t.eq(land.request(JO, "zone", {"do": "rename", "id": 1, "name": "Diner"}), "", "")
	side.delete_button.pressed.emit()
	await laid_out(phone)
	t.ok("Delete Diner? Its storage goes back to the back store." in side.words_shown(), "by its name now")
	side.yes_button.pressed.emit()
	t.eq(asked, [["zone", {"do": "delete", "id": 1}]], "Delete deletes it")
	t.ok(not land.state.zones.has(1), "")
	arrive()
	await laid_out(phone)
	t.eq(side.zone_id, 0, "back to the list")
	phone.free()
	leave_session()


func test_zone_panel_counts_what_is_in_it(t):
	in_session()
	var cells := []
	for x in 12:
		for y in 6:
			cells.append(AT + Vector2i(x, y))
	zone(1, "Cafe", cells)
	put("sign", AT)
	put("counter", AT + Vector2i(3, 0))
	var bell := put("bell", AT + Vector2i(5, 0))
	put("prep_table", AT + Vector2i(0, 2))
	put("fridge", AT + Vector2i(3, 2))
	put("crate", AT + Vector2i(6, 2))
	put("crate", AT + Vector2i(7, 2))
	var plans := put("crate", AT + Vector2i(8, 2))
	land.state.builds[plans].left = 3
	put("crate", AT + Vector2i(20, 20))
	put("sign", AT + Vector2i(30, 0))
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	var tiles: int = land.state.zones[1].cells.size()
	var lines := ["Signs: 1", "Counters and bells: 2", "Prep tables: 1", "Storage: 3", "%d tiles (600 at most)" % tiles]
	for line in lines:
		t.ok(line in side.words_shown(), "%s: %s" % [line, side.words_shown()])
	t.ok(not ZonesSide.NO_SHOP in side.words_shown(), "")
	var edit := side.name_edit
	edit.grab_focus()
	put("crate", AT + Vector2i(9, 4))
	land.change({"do": "build", "id": bell, "build": null})
	await laid_out(phone)
	t.ok("Storage: 4" in side.words_shown() and "Counters and bells: 1" in side.words_shown(), "they follow what's built: %s" % [side.words_shown()])
	t.ok(is_same(side.name_edit, edit) and edit.has_focus(), "in place")
	phone.free()
	leave_session()


func test_a_zone_with_no_shop_says_so(t):
	in_session()
	var cells := []
	for x in 8:
		for y in 4:
			cells.append(AT + Vector2i(x, y))
	zone(1, "Cafe", cells)
	put("crate", AT)
	put("fridge", AT + Vector2i(2, 2))
	put("prep_table", AT + Vector2i(5, 2))
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	t.eq(ZonesSide.NO_SHOP, "No sign or counter here", "")
	t.ok(ZonesSide.NO_SHOP in side.words_shown(), "%s" % [side.words_shown()])
	t.ok("Signs: 0" in side.words_shown() and "Counters and bells: 0" in side.words_shown(), "")
	t.ok("Prep tables: 0" in side.words_shown() and "Storage: 1" in side.words_shown(), "a kitchen with nowhere to serve is back store: %s" % [side.words_shown()])
	put("counter", AT + Vector2i(6, 0))
	await laid_out(phone)
	t.ok(not ZonesSide.NO_SHOP in side.words_shown(), "a counter's a shop")
	t.ok("Prep tables: 1" in side.words_shown() and "Storage: 2" in side.words_shown(), "and its kitchen's the zone's: %s" % [side.words_shown()])
	phone.free()
	leave_session()


# Takes any key nothing else did, as Main does.
class Keys extends Node:
	var heard := []

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed:
			heard.append(event.physical_keycode)


func key(phone: PhonePanel, code: Key, letter: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.unicode = letter
	event.pressed = true
	phone.get_viewport().push_input(event)
	event = event.duplicate()
	event.pressed = false
	event.unicode = 0
	phone.get_viewport().push_input(event)


func test_typing_a_name_doesnt_move_the_map(t):
	in_session()
	zone(1, "Cafe", [AT])
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	var map := phone.storage().map
	var keys := Keys.new()
	phone.add_child(keys)
	map.has_keys = true
	Input.action_press("move_right")
	var was := map.middle()
	map._process(0.1)
	t.ok(map.middle().x < was.x - 0.05, "WASD looks round the map: %s, was %s" % [map.middle(), was])
	var edit := side.name_edit
	edit.grab_focus()
	was = map.middle()
	map._process(0.1)
	Input.action_release("move_right")
	t.eq(map.middle(), was, "not while I'm typing a name")
	edit.text = ""
	key(phone, KEY_P, "p".unicode_at(0))
	t.eq(edit.text, "p", "P types")
	t.eq(keys.heard, [], "and nothing else hears it, so it doesn't close the phone")
	mouse(map, Vector2(AT) + Vector2(3.5, 3.5), true)
	mouse(map, Vector2(AT) + Vector2(3.5, 3.5), false)
	t.ok(not edit.has_focus(), "a click on the map stops the typing")
	t.eq(asked, [["zone", {"do": "rename", "id": 1, "name": "p"}]], "and sends it")
	key(phone, KEY_P, "p".unicode_at(0))
	t.eq(keys.heard, [KEY_P], "then P is everyone's again")
	keys.free()
	phone.free()
	leave_session()


func test_the_widest_name_fits_the_zone_panel(t):
	in_session()
	zone(1, WIDEST, [AT])
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	Session.answered.emit("zone", Zones.FULL % WIDEST)
	await laid_out(phone)
	t.ok(ZonesSide.NO_SHOP in side.words_shown(), "")
	_fits(t, phone, side, [side.name_field, side.all_button, side.delete_button, side.note])
	var room := (side.name_edit.get_parent() as Control).size.x
	var name := Brush.words_size(WIDEST, -1.0, ZonesSide.FIELD_WORDS).x
	t.ok(name <= room, "the whole name shows in its box: %s in %s" % [name, room])
	side.delete_button.pressed.emit()
	await laid_out(phone)
	t.ok("Delete WWWWWWWWWWWW? Its storage goes back to the back store." in side.words_shown(), "%s" % [side.words_shown()])
	_fits(t, phone, side, [side.name_field, side._question, side.yes_button, side.keep_button, side.note])
	phone.free()
	leave_session()


# Everything in the panel, in sight without scrolling, with no words cut, and these parts in the panel and the window.
func _fits(t, phone: PhonePanel, side: ZonesSide, parts: Array) -> void:
	var panel := side.get_global_rect()
	var window := Rect2(Vector2.ZERO, UiSize.LEAST_ROOM)
	t.ok(panel.size.x <= StorageApp.WIDE + 0.5, "the panel's no wider: %s" % panel.size.x)
	t.ok(phone.get_global_rect().grow(0.5).encloses(panel), "the panel's inside the phone")
	t.ok(window.encloses(phone.get_global_rect()), "the phone's inside the window")
	t.ok(side.scroll.get_global_rect().grow(0.5).encloses(side._parts.get_global_rect()), "nothing's scrolled out of sight: %s in %s" % [side._parts.get_global_rect(), side.scroll.get_global_rect()])
	var wide := []
	var cut := []
	for part: Control in side.find_children("*", "Control", true, false):
		if not part.is_visible_in_tree() or part is ScrollBar or part is LineEdit:
			continue
		var rect := part.get_global_rect()
		if not panel.grow(0.5).encloses(rect):
			wide.append("%s %s" % [part.get_class(), rect])
		if part is PixelLabel and part.wraps_at <= 0.0 and Brush.words_size(part.text, -1.0, part.font_size).x > part.size.x + 0.5:
			cut.append(part.text)
		if part is PixelLabel and part.wraps_at > 0.0 and Brush.words_size(part.text, part.size.x, part.font_size).y > part.size.y + 0.5:
			cut.append(part.text)
	t.eq(wide, [], "nothing outside the panel")
	t.eq(cut, [], "no words cut")
	for part: Control in parts:
		t.ok(part.is_visible_in_tree(), "%s shows" % part.get_class())
		t.ok(panel.encloses(part.get_global_rect()) and window.encloses(part.get_global_rect()), "%s in the panel and window: %s" % [part.get_class(), part.get_global_rect()])
