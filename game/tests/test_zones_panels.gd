extends "res://tests/build_main.gd"

# The world's panels say which shop they're in. Storage that can hold what drivers buy says its zone, with Not for sale,
# or that it's in the back store, with Put in for the zone beside it. A menu board says when its counter's in no shop.

const BOX_AT := Vector2i(21, 1)
# On the room round the honesty box, so in its shop.
const IN_SHOP := Vector2i(22, 4)
# Within 10 of the box, but not on its room.
const BESIDE := Vector2i(28, 3)
# Nowhere near it.
const AWAY := Vector2i(40, 12)
const COUNTER_AT := Vector2i(30, 30)
const WIDE := "WWWWWWWWWWWW"

var _session := []
var _window := []
# What the panels asked for, as [action, why it was refused].
var asked := []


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


# An honesty box with its shop, called Cafe. Gives the zone.
func a_cafe(called := "Cafe") -> int:
	var zone := zone_of(put(Tills.BOX, BOX_AT))
	assert(zone != 0)
	rename(zone, called)
	return zone


# Back-store storage beside the shop. Gives its id.
func beside_it(what := "crate", cell := BESIDE) -> int:
	var id := put(what, cell)
	# One put here before is kept out already.
	if zone_of(id) != 0:
		assert(land.request(SAM, "not_for_sale", {"id": id}) == "")
	assert(zone_of(id) == 0)
	return id


# On screen for a few frames.
func shown(panel: ChunkyPanel) -> ChunkyPanel:
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(panel)
	for frame in 3:
		await tree.process_frame
	return panel


# [what it says, what the button says], "" for either that isn't shown, or [] for a panel with no row.
func row(panel: StoragePanel) -> Array:
	if panel.zone_words == null:
		return []
	var said: String = panel.zone_words.text if panel.zone_words.is_visible_in_tree() else ""
	var button: String = panel.zone_button.parts[0].words if panel.zone_button.is_visible_in_tree() else ""
	return [said, button]


func test_storage_panel_says_in_cafe_and_not_for_sale_sends(t):
	in_session()
	var zone := a_cafe()
	var crate := put("crate", IN_SHOP)
	t.eq(zone_of(crate), zone, "")
	var panel: StoragePanel = await shown(StoragePanel.new(crate))
	t.eq(row(panel), ["In Cafe", "Not for sale"], "")
	panel.zone_button.pressed.emit()
	t.eq(asked, [["not_for_sale", ""]], "")
	t.eq(zone_of(crate), 0, "it's in the back store")
	panel.refresh()
	t.eq(row(panel), ["Back store", "Put in Cafe"], "and the shop's still beside it")
	panel.free()
	leave_session()


func test_storage_panel_offers_put_in_beside_a_zone(t):
	in_session()
	# Another zone first, so the cafe's id isn't the first.
	t.eq(land.request(SAM, "zone", {"do": "make"}), "", "")
	var zone := a_cafe()
	t.ok(zone > 1, "%d" % zone)
	var crate := beside_it()
	var panel: StoragePanel = await shown(StoragePanel.new(crate))
	t.eq(row(panel), ["Back store", "Put in Cafe"], "")
	# With no room for both, "Back store" goes, and the button stays at the right.
	var line: Control = panel.zone_words.get_parent()
	var width := line.size.x
	line.size.x = panel.zone_button.size.x + 20.0
	panel._fit_zone_row()
	t.eq(row(panel), ["", "Put in Cafe"], "")
	t.eq(panel.zone_button.size_flags_horizontal, Control.SIZE_SHRINK_END | Control.SIZE_EXPAND, "")
	line.size.x = width
	panel._fit_zone_row()
	t.eq(row(panel), ["Back store", "Put in Cafe"], "it comes back with room")
	panel.zone_button.pressed.emit()
	t.eq(asked, [["put_in_zone", ""]], "")
	t.eq(zone_of(crate), zone, "it went in the cafe")
	panel.refresh()
	t.eq(row(panel), ["In Cafe", "Not for sale"], "")
	panel.free()
	var away := put("crate", AWAY)
	var alone: StoragePanel = await shown(StoragePanel.new(away))
	t.eq(row(alone), ["Back store", ""], "no zone beside it, so no button")
	alone.free()
	leave_session()


# Fills the zone with tiles out of the way, to this many.
func fill(zone: int, many: int) -> void:
	var cells: Dictionary = land.state.zones[zone].cells
	for y in range(50, Plot.SIZE.y):
		for x in Plot.SIZE.x:
			if cells.size() < many:
				cells[Vector2i(x, y)] = true
	Zones.changed()


func test_storage_panel_says_a_full_zone_is_full(t):
	in_session()
	var zone := a_cafe()
	var crate := beside_it()
	var shelves := beside_it("shelves", BESIDE + Vector2i(0, 2))
	fill(zone, Zones.MOST_TILES - 1)
	var panel: StoragePanel = await shown(StoragePanel.new(crate))
	var wide: StoragePanel = await shown(StoragePanel.new(shelves))
	t.eq([row(panel), row(wide)], [["Back store", "Put in Cafe"], ["Cafe is full (600 tiles)", ""]], "a crate's one tile fits, and the shelves' two don't")
	fill(zone, Zones.MOST_TILES)
	panel.refresh()
	t.eq(row(panel), ["Cafe is full (600 tiles)", ""], "")
	panel.free()
	wide.free()
	leave_session()


func test_no_zone_row_on_fridges_or_plank_piles(t):
	in_session()
	a_cafe()
	var x := 2
	var has_row := {}
	for what in ["fridge", "planks_stockpile", "bricks_stockpile", "pallet", "crate", "shelves", "wood_rack", "bay", "wood_stockpile", "gravel_stockpile"]:
		var id := put(what, Vector2i(x, 20))
		x += 4
		var panel: StoragePanel = await shown(StoragePanel.new(id))
		has_row[what] = not row(panel).is_empty()
		var said := []
		for label: PixelLabel in panel.find_children("*", "PixelLabel", true, false):
			if label.is_visible_in_tree():
				said.append(label.text)
		for button: ChunkyButton in panel.find_children("*", "ChunkyButton", true, false):
			if button.is_visible_in_tree():
				said += button.parts.map(func(part): return part.get("words", ""))
		if not has_row[what]:
			t.ok(not said.any(func(words): return words in [Zones.BACK_STORE, "Not for sale", "Put in Cafe"] or words.begins_with("In ")), "%s: %s" % [what, said])
		panel.free()
	t.eq(has_row, {"fridge": false, "planks_stockpile": false, "bricks_stockpile": false, "pallet": false, "crate": true, "shelves": true, "wood_rack": true, "bay": true, "wood_stockpile": true, "gravel_stockpile": true}, "")
	leave_session()


# The visible warning on a menu board, or "" for none.
func warning(panel: MenuPanel) -> String:
	for label: PixelLabel in panel.find_children("*", "PixelLabel", true, false):
		if label.is_visible_in_tree() and label.text.begins_with("Not in a shop"):
			return label.text
	return ""


# A counter and a board in front of it. Gives [counter, board].
func a_kitchen() -> Array:
	var counter := put("counter", COUNTER_AT)
	var board := put("menu_board", COUNTER_AT + Vector2i(2, 1), {"menu": ["garden_salad"], "is_open": true})
	assert(Dishes.counter_for(land.state, land.state.builds[board]) == counter)
	return [counter, board]


func test_menu_panel_says_not_in_a_shop(t):
	in_session()
	var kitchen := a_kitchen()
	var panel: MenuPanel = await shown(MenuPanel.new(kitchen[1]))
	t.eq(warning(panel), "", "the counter's in a shop")
	var own := Zones.cell_of(land.state, land.state.builds[kitchen[0]])
	t.eq(land.request(SAM, "zone_paint", {"id": zone_of(kitchen[0]), "from": own, "to": own, "is_on": false}), "", "")
	panel.refresh()
	t.eq(warning(panel), "Not in a shop", "rubbed out")
	var lone := put("menu_board", Vector2i(60, 40))
	var far: MenuPanel = await shown(MenuPanel.new(lone))
	t.eq(warning(far), "", "no counter, which it says already")
	panel.free()
	far.free()
	leave_session()
	in_session()
	for i in Zones.MOST:
		land.request(SAM, "zone", {"do": "make"})
	kitchen = a_kitchen()
	t.eq(zone_of(kitchen[0]), 0, "eight zones already")
	var full: MenuPanel = await shown(MenuPanel.new(kitchen[1]))
	t.eq(warning(full), "Not in a shop. 8 shops is the most.", "")
	full.free()
	leave_session()


# Every line, with the widest name there can be, inside the panel and the panel inside the smallest window.
func fits(t, panel: ChunkyPanel, what: String) -> void:
	var rect := panel.get_global_rect()
	t.ok(Rect2(Vector2.ZERO, UiSize.LEAST_ROOM).encloses(rect), "%s inside the window: %s" % [what, rect])
	for part: Control in panel.find_children("*", "Control", true, false):
		if part.is_visible_in_tree():
			var at := part.get_global_rect()
			t.ok(at.position.x >= rect.position.x - 0.5 and at.end.x <= rect.end.x + 0.5, "%s: %s inside the panel" % [what, part.get_class()])
	for label: PixelLabel in panel.find_children("*", "PixelLabel", true, false):
		if label.is_visible_in_tree():
			t.ok(Brush.words_size(label.text, maxf(label.wraps_at, label.size.x) if label.wraps_at > 0.0 else -1.0, label.font_size).x <= label.size.x + 0.5, "%s: \"%s\" isn't cut" % [what, label.text])


func test_the_widest_zone_name_fits(t):
	in_session()
	var zone := a_cafe(WIDE)
	for what in ["crate", "shelves", "wood_rack", "bay", "wood_stockpile"]:
		var inside := put(what, IN_SHOP)
		t.eq(zone_of(inside), zone, what)
		var panel: StoragePanel = await shown(StoragePanel.new(inside))
		t.eq(row(panel), ["In " + WIDE, "Not for sale"], what)
		fits(t, panel, "in: " + what)
		panel.free()
		land.change({"do": "build", "id": inside, "build": null})
		var back := beside_it(what)
		var other: StoragePanel = await shown(StoragePanel.new(back))
		t.ok(row(other) in [[Zones.BACK_STORE, "Put in " + WIDE], ["", "Put in " + WIDE]], "%s: %s" % [what, row(other)])
		fits(t, other, "put in: " + what)
		var was: Dictionary = land.state.zones[zone].cells.duplicate()
		fill(zone, Zones.MOST_TILES)
		other.refresh()
		await Engine.get_main_loop().process_frame
		t.eq(row(other), [WIDE + " is full (600 tiles)", ""], what)
		fits(t, other, "full: " + what)
		other.free()
		land.change({"do": "build", "id": back, "build": null})
		land.state.zones[zone].cells = was
		Zones.changed()
	leave_session()
	in_session()
	for i in Zones.MOST:
		land.request(SAM, "zone", {"do": "make"})
	var kitchen := a_kitchen()
	var board: MenuPanel = await shown(MenuPanel.new(kitchen[1]))
	t.eq(warning(board), "Not in a shop. 8 shops is the most.", "")
	fits(t, board, "menu board")
	board.free()
	leave_session()


# A friend's change to a zone, heard as a joiner hears it, changes what's open.
func hear_all() -> void:
	for change in land.take_changes():
		main._on_changed(change)


func test_storage_panel_follows_a_friends_paint(t):
	await open_main()
	land.arrive(JO, Looks.clean({"name": JO}))
	land.stand(JO, Vector2(60.5, 30.5))
	var at := Vector2i(Plot.START)
	var box := put(Tills.BOX, at + Vector2i(5, -3))
	# In reach, or the panel closes.
	var crate := put("crate", at + Vector2i(1, 0))
	var zone := zone_of(box)
	t.ok(zone != 0 and zone_of(crate) == zone, "")
	land.take_changes()
	main.open_build(crate)
	await frames()
	t.ok(main.panel is StoragePanel, "")
	t.eq(row(main.panel), ["In Shop 1", "Not for sale"], "")
	t.eq(land.request(JO, "zone", {"do": "rename", "id": zone, "name": "Cafe"}), "", "")
	hear_all()
	t.eq(row(main.panel), ["In Cafe", "Not for sale"], "renamed")
	var own := Zones.cell_of(land.state, land.state.builds[crate])
	t.eq(land.request(JO, "zone_paint", {"id": zone, "from": own, "to": own, "is_on": false}), "", "")
	hear_all()
	await frames()
	t.eq(row(main.panel), ["Back store", "Put in Cafe"], "rubbed out")
	main.close_panel()
	await frames()
	var counter := put("counter", at + Vector2i(-3, 1))
	var board := put("menu_board", at + Vector2i(-1, 1), {"menu": ["garden_salad"], "is_open": true})
	t.eq(Dishes.counter_for(land.state, land.state.builds[board]), counter, "")
	t.ok(zone_of(counter) != 0, "")
	land.take_changes()
	main.open_build(board)
	await frames()
	t.ok(main.panel is MenuPanel, "")
	t.eq(warning(main.panel), "", "")
	var spot := Zones.cell_of(land.state, land.state.builds[counter])
	t.eq(land.request(JO, "zone_paint", {"id": zone_of(counter), "from": spot, "to": spot, "is_on": false}), "", "")
	hear_all()
	await frames()
	t.eq(warning(main.panel), "Not in a shop", "rubbed out")
	close_main()
