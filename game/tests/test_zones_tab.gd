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
	if what == Tills.BOX:
		build.merge({"till": Tills.fresh(what), "coins": 0, "notes": []})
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


func mouse(map: StorageMap, ground: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = map.to_window(ground) / map._scale
	map._gui_input(event)


func move(map: StorageMap, ground: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = map.to_window(ground) / map._scale
	map._gui_input(event)


func click(map: StorageMap, ground: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	mouse(map, ground, true, button)
	mouse(map, ground, false, button)


# Pressed at one spot, moved through the middle to another, and let go there.
func drag(map: StorageMap, from: Vector2, to: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	mouse(map, from, true, button)
	move(map, from.lerp(to, 0.5))
	move(map, to)
	mouse(map, to, false, button)


# Whether a spot on the ground is on the map, so a click there goes to it.
func on_map(map: StorageMap, ground: Vector2) -> bool:
	return Rect2(Vector2.ZERO, map.size).has_point(map.to_window(ground) / map._scale)


# The zone's tiles, in order.
func tiles(id: int) -> Array:
	var out: Array = land.state.zones[id].cells.keys()
	out.sort()
	return out


# Every tile from one corner to the other, in order.
func rectangle(from: Vector2i, to: Vector2i) -> Array:
	var out := Plot.cells(Rect2i(from, to - from + Vector2i.ONE))
	out.sort()
	return out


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
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": Tills.BOX, "cell": AT, "turn": 0, "left": 0, "by": SAM,
		"till": Tills.fresh(Tills.BOX), "coins": 0, "notes": []}})
	t.eq(land.state.zones.size(), 2, "a zone grew round my honesty box")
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
	zone(2, "Bakery", [AT + Vector2i(6, 0), AT + Vector2i(7, 0)])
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
	t.eq(got, [1, 2], "with a zone picked, a click on another zone picks that one")
	t.eq([app.zones.zone_id, map.zone_id], [2, 2], "")
	t.eq(asked, [], "and takes none of its tiles")
	click(map, Vector2(AT) + Vector2(0.5, 0.5), MOUSE_BUTTON_RIGHT)
	t.eq(got, [1, 2], "a right click on another zone picks nothing")
	t.eq(asked, [], "and rubs nothing out: it isn't mine")
	app.zones.pick(0)
	click(map, Vector2(AT) + Vector2(7.5, 0.5))
	t.eq(got, [1, 2, 2], "")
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
	var question := "Delete Cafe? Its storage stops selling."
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
	t.ok("Delete Diner? Its storage stops selling." in side.words_shown(), "by its name now")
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
	put(Tills.BOX, AT)
	put("counter", AT + Vector2i(3, 0))
	var bell := put("bell", AT + Vector2i(5, 0))
	put("prep_table", AT + Vector2i(0, 2))
	put("fridge", AT + Vector2i(3, 2))
	put("crate", AT + Vector2i(6, 2))
	put("crate", AT + Vector2i(7, 2))
	var plans := put("crate", AT + Vector2i(8, 2))
	land.state.builds[plans].left = 3
	put("crate", AT + Vector2i(20, 20))
	put(Tills.BOX, AT + Vector2i(30, 0))
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	var tiles: int = land.state.zones[1].cells.size()
	var lines := ["Honesty boxes: 1", "Counters and bells: 2", "Prep tables: 1", "Storage: 3", "%d tiles (600 at most)" % tiles]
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
	t.eq(ZonesSide.NO_SHOP, "Nothing sells here: add a counter, bell or honesty box", "")
	t.ok(ZonesSide.NO_SHOP in side.words_shown(), "%s" % [side.words_shown()])
	t.ok("Honesty boxes: 0" in side.words_shown() and "Counters and bells: 0" in side.words_shown(), "")
	t.ok("Prep tables: 0" in side.words_shown() and "Storage: 1" in side.words_shown(), "a kitchen with nowhere to serve is back store: %s" % [side.words_shown()])
	put("counter", AT + Vector2i(6, 0))
	await laid_out(phone)
	t.ok(not ZonesSide.NO_SHOP in side.words_shown(), "a counter's a shop")
	t.ok("Prep tables: 1" in side.words_shown() and "Storage: 2" in side.words_shown(), "and its kitchen's the zone's: %s" % [side.words_shown()])
	phone.free()
	leave_session()


# Tab is the phone's key. In a name it goes no further, so it never closes the phone mid-word.
func test_tab_in_a_name_doesnt_close_the_phone(t):
	in_session()
	zone(1, "Cafe", [AT])
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	var keys := KeyHolder.new()
	phone.add_child(keys)
	side.name_edit.grab_focus()
	key(phone, KEY_TAB, 0)
	t.eq(keys.heard, [], "nothing else hears Tab")
	keys.free()
	phone.free()
	leave_session()


# Takes any key nothing else did, as Main does.
class KeyHolder extends Node:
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
	var keys := KeyHolder.new()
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
	t.eq(asked, [["zone", {"do": "rename", "id": 1, "name": "p"}]], "and sends it, painting nothing")
	key(phone, KEY_P, "p".unicode_at(0))
	t.eq(keys.heard, [KEY_P], "then P is everyone's again")
	keys.free()
	phone.free()
	leave_session()


func test_the_widest_name_fits_the_zone_panel(t):
	in_session()
	# 600 tiles, the most, with ten storage, and no shop yet.
	zone(1, WIDEST, rectangle(AT, AT + Vector2i(29, 19)))
	for i in 10:
		put("crate", AT + Vector2i(i * 3, 0))
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	Session.answered.emit("zone", Zones.FULL % WIDEST)
	await laid_out(phone)
	t.ok(ZonesSide.NO_SHOP in side.words_shown(), "")
	t.ok("600 tiles (600 at most)" in side.words_shown() and "Storage: 10" in side.words_shown(), "%s" % [side.words_shown()])
	# The two-line "Nothing sells here" is the worst case: the panel may scroll a little, never cut words.
	_fits(t, phone, side, [side.name_field, side.all_button, side.delete_button, side.note], true)
	# Ten of everything.
	for i in 10:
		put(Tills.BOX, AT + Vector2i(i * 3, 4))
		put("counter", AT + Vector2i(i * 3, 8))
		put("prep_table", AT + Vector2i(i * 3, 12))
	await laid_out(phone)
	for line in ["Honesty boxes: 10", "Counters and bells: 10", "Prep tables: 10", "Storage: 10", "600 tiles (600 at most)"]:
		t.ok(line in side.words_shown(), "%s: %s" % [line, side.words_shown()])
	_fits(t, phone, side, [side.name_field, side.all_button, side.delete_button, side.note])
	var room := (side.name_edit.get_parent() as Control).size.x
	var name := Brush.words_size(WIDEST, -1.0, ZonesSide.FIELD_WORDS).x
	t.ok(name <= room, "the whole name shows in its box: %s in %s" % [name, room])
	side.delete_button.pressed.emit()
	await laid_out(phone)
	t.ok("Delete WWWWWWWWWWWW? Its storage stops selling." in side.words_shown(), "%s" % [side.words_shown()])
	_fits(t, phone, side, [side.name_field, side._question, side.yes_button, side.keep_button, side.note])
	phone.free()
	leave_session()


# Everything in the panel, in sight without scrolling, with no words cut, and these parts in the panel and the window.
func _fits(t, phone: PhonePanel, side: ZonesSide, parts: Array, may_scroll := false) -> void:
	var panel := side.get_global_rect()
	var window := Rect2(Vector2.ZERO, UiSize.LEAST_ROOM)
	t.ok(panel.size.x <= StorageApp.WIDE + 0.5, "the panel's no wider: %s" % panel.size.x)
	t.ok(phone.get_global_rect().grow(0.5).encloses(panel), "the panel's inside the phone")
	t.ok(window.encloses(phone.get_global_rect()), "the phone's inside the window")
	t.ok(may_scroll or side.scroll.get_global_rect().grow(0.5).encloses(side._parts.get_global_rect()), "nothing's scrolled out of sight: %s in %s" % [side._parts.get_global_rect(), side.scroll.get_global_rect()])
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


func test_a_drag_sends_one_rectangle_on_release(t):
	in_session()
	zone(1, "Cafe", [AT])
	var crate := put("crate", AT + Vector2i(3, 2))
	var phone: PhonePanel = await opened()
	var app := phone.storage()
	var map := app.map
	var side: ZonesSide = await picked(phone, 1)
	map.look_at(Vector2(AT) + Vector2(3.0, 2.0))
	var storage := []
	map.picked.connect(func(ids): storage.append(ids))
	var from := Vector2(AT) + Vector2(2.3, 1.6)
	var to := Vector2(AT) + Vector2(4.8, 3.2)
	t.ok(on_map(map, from) and on_map(map, to), "")
	mouse(map, from, true)
	move(map, from.lerp(to, 0.5))
	move(map, to)
	t.eq(asked, [], "nothing's sent while it's dragged")
	t.eq(map.painting(), Rect2i(AT + Vector2i(2, 1), Vector2i(3, 3)), "the tiles it would paint")
	await laid_out(phone)
	t.eq(map.paint_drawn(), [Rect2i(AT + Vector2i(2, 1), Vector2i(3, 3)), StorageMap.zone_color(land.state, 1)], "drawn as a box in the zone's colour")
	mouse(map, to, false)
	t.eq(asked, [["zone_paint", {"id": 1, "from": AT + Vector2i(2, 1), "to": AT + Vector2i(4, 3), "is_on": true}]], "sent once, let go")
	t.eq(tiles(1), [AT] + rectangle(AT + Vector2i(2, 1), AT + Vector2i(4, 3)), "painted")
	t.eq(map.painting(), Rect2i(), "")
	t.eq(storage, [], "it picks no storage")
	t.eq(app.picked_ids, [], "")
	arrive()
	await laid_out(phone)
	t.eq(map.paint_drawn(), [], "the box goes")
	t.ok(ZonesSide.TILES % 10 in side.words_shown(), "%s" % [side.words_shown()])
	# Dragged up and left, it's the same rectangle.
	asked = []
	drag(map, Vector2(AT) + Vector2(1.5, 5.5), Vector2(AT) + Vector2(0.5, 4.5))
	t.eq(asked, [["zone_paint", {"id": 1, "from": AT + Vector2i(0, 4), "to": AT + Vector2i(1, 5), "is_on": true}]], "any way round")
	arrive()
	# A friend's repaint shows at once.
	await laid_out(phone)
	var was := map.tinted()
	t.eq(land.request(JO, "zone_paint", {"id": 1, "from": AT + Vector2i(6, 0), "to": AT + Vector2i(7, 0), "is_on": true}), "", "Jo paints")
	arrive()
	await laid_out(phone)
	t.eq(map.tinted(), was + 2, "a friend's paint shows")
	# The middle button still looks round, and the wheel zooms, sending nothing.
	asked = []
	map.look_at(Vector2(Plot.SIZE) / 2.0)
	var middle := map.middle()
	mouse(map, from, true, MOUSE_BUTTON_MIDDLE)
	var event := InputEventMouseMotion.new()
	event.position = map.to_window(to) / map._scale
	event.relative = Vector2(-40.0, 0.0)
	map._gui_input(event)
	mouse(map, to, false, MOUSE_BUTTON_MIDDLE)
	t.ok(absf(map.middle().x - middle.x) > 0.5, "a middle drag pans: %s, was %s" % [map.middle(), middle])
	var tile := map.tile
	click(map, Vector2(AT) + Vector2(3.0, 2.0), MOUSE_BUTTON_WHEEL_DOWN)
	t.ok(map.tile < tile, "the wheel zooms")
	t.eq(asked, [], "")
	# The Storage tab's drags pick storage, and paint nothing.
	app.tab_buttons[StorageApp.STORAGE_TAB].pressed.emit()
	await laid_out(phone)
	map.look_at(Vector2(AT) + Vector2(3.0, 2.0))
	drag(map, from, to)
	t.eq(storage, [[crate]], "a drag on the Storage tab picks storage")
	drag(map, from, to, MOUSE_BUTTON_RIGHT)
	t.eq(asked, [], "and never paints, nor does a right drag")
	t.eq(storage.size(), 1, "")
	phone.free()
	leave_session()


func test_right_drag_rubs_out(t):
	in_session()
	var cells := rectangle(AT, AT + Vector2i(3, 3))
	zone(1, "Cafe", cells)
	var phone: PhonePanel = await opened()
	var map := phone.storage().map
	var side: ZonesSide = await picked(phone, 1)
	map.look_at(Vector2(AT) + Vector2(2.0, 2.0))
	var from := Vector2(AT) + Vector2(1.5, 0.5)
	var to := Vector2(AT) + Vector2(2.5, 4.5)
	mouse(map, from, true, MOUSE_BUTTON_RIGHT)
	move(map, to)
	t.eq(map.painting(), Rect2i(AT + Vector2i(1, 0), Vector2i(2, 5)), "")
	await laid_out(phone)
	t.eq(map.paint_drawn(), [Rect2i(AT + Vector2i(1, 0), Vector2i(2, 5)), StorageMap.STRAY], "drawn in the rubbing-out colour")
	mouse(map, to, false, MOUSE_BUTTON_RIGHT)
	t.eq(asked, [["zone_paint", {"id": 1, "from": AT + Vector2i(1, 0), "to": AT + Vector2i(2, 4), "is_on": false}]], "a right drag rubs out")
	var left := cells.filter(func(cell): return cell.x != AT.x + 1 and cell.x != AT.x + 2)
	t.eq(tiles(1), left, "")
	t.ok(land.state.kept_out.has(AT + Vector2i(1, 0)), "kept out")
	arrive()
	await laid_out(phone)
	t.ok(ZonesSide.TILES % 8 in side.words_shown(), "%s" % [side.words_shown()])
	t.eq(side.zone_id, 1, "still picked")
	# With no zone picked, a right drag does nothing.
	side.pick(0)
	await laid_out(phone)
	asked = []
	drag(map, Vector2(AT) + Vector2(0.5, 0.5), Vector2(AT) + Vector2(3.5, 3.5), MOUSE_BUTTON_RIGHT)
	click(map, Vector2(AT) + Vector2(0.5, 0.5), MOUSE_BUTTON_RIGHT)
	t.eq(asked, [], "nothing to rub out of")
	t.eq(side.zone_id, 0, "nor a zone picked")
	phone.free()
	leave_session()


func test_a_click_paints_one_tile(t):
	in_session()
	zone(1, "Cafe", [AT])
	zone(2, "Grill", [AT + Vector2i(4, 0), AT + Vector2i(5, 0)])
	var phone: PhonePanel = await opened()
	var map := phone.storage().map
	var side: ZonesSide = await picked(phone, 1)
	map.look_at(Vector2(AT) + Vector2(2.0, 1.0))
	click(map, Vector2(AT) + Vector2(1.5, 0.5))
	t.eq(asked, [["zone_paint", {"id": 1, "from": AT + Vector2i(1, 0), "to": AT + Vector2i(1, 0), "is_on": true}]], "a click paints its tile")
	# A wobble too small to be a drag is still a click, on the tile it went down on.
	var at := Vector2(AT) + Vector2(2.95, 0.5)
	mouse(map, at, true)
	move(map, at + Vector2(0.1, 0.0))
	t.ok(not map.is_boxing(), "")
	mouse(map, at + Vector2(0.1, 0.0), false)
	t.eq(asked.back(), ["zone_paint", {"id": 1, "from": AT + Vector2i(2, 0), "to": AT + Vector2i(2, 0), "is_on": true}], "")
	var many := asked.size()
	click(map, Vector2(AT) + Vector2(4.5, 0.5), MOUSE_BUTTON_RIGHT)
	t.eq(asked.size(), many, "a right click on another zone's tile does nothing: it isn't mine to rub out")
	t.eq(side.zone_id, 1, "")
	# Taking another zone's tile takes a drag, even one that ends in the same tile.
	mouse(map, Vector2(AT) + Vector2(4.1, 0.5), true)
	move(map, Vector2(AT) + Vector2(4.9, 0.5))
	t.ok(map.is_boxing(), "")
	mouse(map, Vector2(AT) + Vector2(4.9, 0.5), false)
	t.eq(asked.back(), ["zone_paint", {"id": 1, "from": AT + Vector2i(4, 0), "to": AT + Vector2i(4, 0), "is_on": true}], "a drag takes it")
	t.eq(side.zone_id, 1, "")
	t.eq(tiles(1), rectangle(AT, AT + Vector2i(2, 0)) + [AT + Vector2i(4, 0)], "")
	t.eq(tiles(2), [AT + Vector2i(5, 0)], "taken from Grill")
	click(map, Vector2(AT) + Vector2(0.5, 0.5), MOUSE_BUTTON_RIGHT)
	t.eq(asked.back(), ["zone_paint", {"id": 1, "from": AT, "to": AT, "is_on": false}], "a right click on my own tile rubs it out")
	t.eq(tiles(1), [AT + Vector2i(1, 0), AT + Vector2i(2, 0), AT + Vector2i(4, 0)], "")
	t.ok(land.state.kept_out.has(AT), "kept out")
	click(map, Vector2(AT) + Vector2(0.5, 0.5))
	t.eq(asked.back(), ["zone_paint", {"id": 1, "from": AT, "to": AT, "is_on": true}], "a click on a kept-out tile paints it")
	t.eq(tiles(1), rectangle(AT, AT + Vector2i(2, 0)) + [AT + Vector2i(4, 0)], "")
	# A click on another zone's tile picks it.
	click(map, Vector2(AT) + Vector2(5.5, 0.5))
	t.eq(side.zone_id, 2, "a click on another zone's tile picks that zone")
	t.eq(tiles(2), [AT + Vector2i(5, 0)], "and takes nothing")
	side.pick(1)
	# Off the plot, on the road, there's nothing to paint.
	map.look_at(Vector2(AT.x, -2.0))
	many = asked.size()
	t.ok(on_map(map, Vector2(AT.x + 0.5, -3.5)), "")
	click(map, Vector2(AT.x + 0.5, -3.5))
	t.eq(asked.size(), many, "a click on the road sends nothing")
	# Dragged from the road onto the plot, only the plot's part is sent.
	drag(map, Vector2(AT.x + 0.5, -3.5), Vector2(AT.x + 1.5, 0.5))
	t.eq(asked.back(), ["zone_paint", {"id": 1, "from": Vector2i(AT.x, 0), "to": Vector2i(AT.x + 1, 0), "is_on": true}], "")
	phone.free()
	leave_session()


func test_painting_past_600_shows_the_refusal(t):
	in_session()
	zone(1, "Cafe", [AT])
	var phone: PhonePanel = await opened()
	var map := phone.storage().map
	var side: ZonesSide = await picked(phone, 1)
	map.zoom(-5)
	map.look_at(Vector2(AT) + Vector2(15.0, 10.0))
	var from := Vector2(AT) + Vector2(0.5, 0.5)
	var to := Vector2(AT) + Vector2(29.5, 20.5)
	t.ok(on_map(map, from) and on_map(map, to), "")
	t.ok(not side.note_shows(), "")
	drag(map, from, to)
	t.eq(asked, [["zone_paint", {"id": 1, "from": AT, "to": AT + Vector2i(29, 20), "is_on": true}]], "630 tiles asked for")
	t.eq(tiles(1), [AT], "and refused")
	t.eq(side.note.text, "Cafe is full (600 tiles)", "")
	t.ok(side.note_shows(), "the refusal shows")
	await laid_out(phone)
	var note := side.note.get_global_rect()
	t.ok(side.get_global_rect().encloses(note) and Rect2(Vector2.ZERO, UiSize.LEAST_ROOM).encloses(note), "in the panel and window: %s" % note)
	asked = []
	drag(map, from, Vector2(AT) + Vector2(29.5, 19.5))
	t.eq(asked.size(), 1, "")
	t.eq(land.state.zones[1].cells.size(), 600, "600 fits")
	phone.free()
	leave_session()


func test_zooming_or_panning_while_typing_keeps_the_name(t):
	in_session()
	zone(1, "Cafe", [AT])
	var phone: PhonePanel = await opened()
	var map := phone.storage().map
	var side: ZonesSide = await picked(phone, 1)
	var edit := side.name_edit
	edit.grab_focus()
	edit.text = "Caf"
	click(map, Vector2(AT) + Vector2(3.5, 3.5), MOUSE_BUTTON_WHEEL_UP)
	t.ok(edit.has_focus(), "the wheel leaves me typing")
	mouse(map, Vector2(AT) + Vector2(3.5, 3.5), true, MOUSE_BUTTON_MIDDLE)
	mouse(map, Vector2(AT) + Vector2(3.5, 3.5), false, MOUSE_BUTTON_MIDDLE)
	t.ok(edit.has_focus(), "so does the middle button")
	t.eq(asked, [], "and nothing half typed is sent")
	click(map, Vector2(AT) + Vector2(3.5, 3.5), MOUSE_BUTTON_RIGHT)
	t.ok(not edit.has_focus(), "a right click stops the typing")
	t.eq(asked, [["zone", {"do": "rename", "id": 1, "name": "Caf"}]], "and sends it, rubbing nothing out")
	phone.free()
	leave_session()


func test_a_rename_is_sent_once_while_it_is_on_its_way(t):
	in_session()
	zone(1, "Cafe", [AT])
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	# The host hasn't heard yet.
	side.ask = func(action: String, args: Dictionary) -> void: asked.append([action, args.duplicate(true)])
	var edit := side.name_edit
	edit.grab_focus()
	edit.text = "Bakery"
	edit.release_focus()
	t.eq(asked, [["zone", {"do": "rename", "id": 1, "name": "Bakery"}]], "")
	await laid_out(phone)
	t.eq(edit.text, "Bakery", "the box keeps it while it's on its way")
	edit.grab_focus()
	edit.release_focus()
	t.eq(asked.size(), 1, "clicking in and out again doesn't send it twice")
	edit.grab_focus()
	edit.text = "Cafe"
	edit.release_focus()
	t.eq(asked.back(), ["zone", {"do": "rename", "id": 1, "name": "Cafe"}], "the old name typed back while it's on its way is sent too")
	edit.grab_focus()
	edit.text = "Bakery"
	edit.release_focus()
	t.eq(asked.size(), 3, "")
	t.eq(land.request(SAM, "zone", {"do": "rename", "id": 1, "name": "Bakery"}), "", "it arrives")
	arrive()
	await laid_out(phone)
	t.eq(edit.text, "Bakery", "")
	edit.grab_focus()
	edit.text = "Grill"
	edit.release_focus()
	t.eq(asked.back(), ["zone", {"do": "rename", "id": 1, "name": "Grill"}], "the next one's sent")
	Session.answered.emit("zone", Zones.NAME_TAKEN)
	await laid_out(phone)
	t.eq(edit.text, "Bakery", "refused, the box goes back")
	edit.grab_focus()
	edit.release_focus()
	t.eq(asked.size(), 4, "")
	edit.grab_focus()
	edit.text = "Pies"
	edit.release_focus()
	t.eq(asked.size(), 5, "")
	edit.grab_focus()
	Session.answered.emit("zone", Zones.NAME_TAKEN)
	t.eq(edit.text, "Pies", "refused while I'm back in the box, it's left")
	edit.release_focus()
	t.eq(asked.size(), 6, "and leaving it tries again, rather than keep a name the zone hasn't got")
	phone.free()
	leave_session()


func test_a_bell_on_a_counter_is_one_place_to_serve(t):
	in_session()
	zone(1, "Cafe", rectangle(AT, AT + Vector2i(8, 3)))
	var counter := put("counter", AT + Vector2i(2, 1))
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": Tops.riding("bell", {"on": counter, "at": Vector2(AT) + Vector2(2.5, 1.5)}, 0).merged({"left": 0})})
	put("bell", AT + Vector2i(6, 1))
	t.eq(Zones.zone_of(land.state, id), 1, "")
	var phone: PhonePanel = await opened()
	var side: ZonesSide = await picked(phone, 1)
	t.ok(ZonesSide.SERVING % 2 in side.words_shown(), "a counter with its bell, and a bell on its own: %s" % [side.words_shown()])
	t.eq(ZonesSide.SERVING, "Counters and bells: %d", "")
	phone.free()
	leave_session()


func test_a_click_while_typing_only_stops_the_typing(t):
	in_session()
	zone(1, "Cafe", [AT])
	zone(2, "Grill", [AT + Vector2i(4, 0)])
	var phone: PhonePanel = await opened()
	var map := phone.storage().map
	var side: ZonesSide = await picked(phone, 1)
	map.look_at(Vector2(AT) + Vector2(2.0, 1.0))
	var edit := side.name_edit
	for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		asked = []
		edit.grab_focus()
		edit.text = "Diner" if button == MOUSE_BUTTON_LEFT else "Cafe"
		var from := Vector2(AT) + Vector2(1.5, 0.5)
		var to := Vector2(AT) + Vector2(3.5, 2.5)
		mouse(map, from, true, button)
		t.ok(not edit.has_focus(), "a press stops the typing (%d)" % button)
		move(map, to)
		t.eq(map.painting(), Rect2i(), "and starts no box")
		mouse(map, to, false, button)
		t.eq(asked, [["zone", {"do": "rename", "id": 1, "name": edit.text}]], "the name's sent, and nothing painted or rubbed out (%d)" % button)
		t.eq(tiles(1), [AT], "")
	# Nor does it pick another zone.
	edit.grab_focus()
	click(map, Vector2(AT) + Vector2(4.5, 0.5))
	t.eq(side.zone_id, 1, "")
	click(map, Vector2(AT) + Vector2(4.5, 0.5))
	t.eq(side.zone_id, 2, "the next click does")
	phone.free()
	leave_session()
