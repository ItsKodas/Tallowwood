extends "res://tests/build_main.gd"

# The tray along the bottom of build mode: Plan or Build, the categories, the tools, and a row of pictures.


func make_tray(has: Callable) -> BuildTray:
	var holder := Node.new()
	var tray := BuildTray.new(holder, has)
	tray.add_child(holder)
	(Engine.get_main_loop() as SceneTree).root.add_child(tray)
	return tray


# Review Focus 3. The smallest window, at every UI size: the strip fits across, and no picture's words run out of it.
func test_tray_fits_at_every_ui_size(t):
	var tree: SceneTree = Engine.get_main_loop()
	var window := tree.root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	var names := []
	for steps in range(-4, 9):
		var scale := UiSize.pixels(UiSize.LEAST_ROOM, steps)
		window.content_scale_factor = scale
		var room := UiSize.LEAST_ROOM / scale
		var tray := make_tray(func(_item: String) -> int: return 999)
		await tree.process_frame
		await tree.process_frame
		for category in BuildTray.names():
			tray.open_category(category)
			await tree.process_frame
			t.ok(tray.strip_width() <= room.x - Hud.MARGIN * 2.0, "the strip fits across at %s: %s of %s" % [scale, tray.strip_width(), room.x])
			t.ok(tray.height() <= room.y * 0.4, "and leaves the land at %s: %s" % [scale, tray.height()])
			for tile in tray.tiles():
				names.append(tile.what)
				t.ok(tile.words_fit(), "%s fits its picture at %s" % [tile.what, scale])
		# The holding card, with a window's chips and its key, stays inside the window and above the box.
		tray.holding = "stone_glass_window"
		for keys in [[{"key": "C"}, {"words": "Kind"}], [{"key": "R"}, {"words": "Turn"}, {"words": "or hold it to spin"}, {"key": "Shift"}, {"words": "Place freely"}]]:
			tray.hint = keys
			await tree.process_frame
			await tree.process_frame
			var card := tray.card().get_global_rect()
			t.ok(card.position.x >= 0.0 and card.end.x <= room.x and card.position.y >= 0.0, "the holding card is inside the window at %s: %s of %s" % [scale, card, room])
			t.ok(card.end.y <= tray.get_viewport_rect().size.y / scale - tray.height(), "and above the box at %s" % scale)
		tray.free()
	for name: String in BuildTray.names():
		t.ok(IconPictures.PICTURES.has(BuildTray.TAB_ICONS[name]), "%s has a picture" % name)
	t.eq(BuildTray.TAB_ICONS["Garden"], Things.WATERING_CAN, "the garden's tab is the can")
	t.ok("help_wanted" in names or names.any(func(what): return Things.BUILDS.get(what, {}).get("name", "") == "Help Wanted sign"), "the longest names were tried")
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	await tree.process_frame


func test_picking_keeps_placing(t):
	var window := (Engine.get_main_loop() as SceneTree).root
	var was_size := window.size
	window.size = Vector2i(1280, 720)
	await open_main()
	press(KEY_B)
	main.build_mode.set_side(false)
	main.tray.picked.emit("crate")
	t.eq(main.hands.mode, Hands.PLACING, "")
	main.build_mode.eye = main.folks.spot + Vector2(5, 6)
	await frames(4)
	main._pointer = main.get_viewport_rect().size / 2.0
	await frames(2)
	t.eq(main.hands.cursor, "pencil", "a pencil in Plan")
	t.ok(main.hands.note.begins_with("Plan: "), main.hands.note)
	main.hands.press(true)
	await frames(2)
	main.hands.press(false)
	await frames(2)
	t.eq(land.state.wanted.size(), 1, "planned from afar")
	t.eq(main.hands.mode, Hands.PLACING, "and still placing")
	main.tray.piece_picked.emit("timber_wall")
	await frames(2)
	t.ok(main.hands.note.ends_with("Shift: line, Ctrl+Shift: area"), main.hands.note)
	main.build_mode.set_side(true)
	main.tray.picked.emit("crate")
	await frames(2)
	t.ok(main.hands.cursor.begins_with(Things.HAMMER), "a hammer in Build: %s" % main.hands.cursor)
	t.ok(main.hands.note.begins_with("Build: "), main.hands.note)
	close_main()
	window.size = was_size


func test_plan_greys_move_roof_and_table_tops(t):
	var tray := make_tray(func(_item: String) -> int: return 9)
	await frames()
	tray.set_side(false)
	for tool in [BuildMode.MOVE, BuildMode.ROOF]:
		t.ok(tray.tool_button(tool).disabled, "%s can't in Plan" % tool)
		t.eq(tray.tool_button(tool).tooltip_text, "Switch to Build", "")
	t.ok(not tray.place_switch().disabled, "take down can")
	tray.open_category("Comforts")
	var radio: Variant = tray.tiles().filter(func(tile): return tile.what == "wireless")[0]
	t.ok(radio.disabled, "a radio goes on a table")
	t.eq(radio.tooltip_text, "Switch to Build to put this on a table", "")
	for tile in tray.tiles().filter(func(one): return Strings.is_kind(one.what)):
		t.ok(tile.disabled and tile.tooltip_text == "Switch to Build to hang these", "%s hangs from hooks" % tile.what)
	tray.set_side(true)
	t.ok(not tray.tool_button(BuildMode.MOVE).disabled and not radio.disabled, "all of them in Build")
	var sides := []
	tray.side_changed.connect(func(is_build): sides.append(is_build))
	tray.side_button(false).pressed.emit()
	t.eq(sides, [false], "the switch says so")
	tray.free()


func test_place_switch(t):
	PieceKinds.forget()
	var tray := make_tray(func(_item: String) -> int: return 9)
	await frames()
	var picked := []
	tray.tool_picked.connect(func(tool): picked.append(tool))
	tray.set_tool(BuildMode.PLACE)
	t.eq(tray.place_switch().on, BuildMode.PLACE, "Place is on")
	tray.place_switch().pressed.emit()
	t.eq(picked, [BuildMode.TAKE_DOWN], "pressing it takes down")
	tray.set_tool(BuildMode.TAKE_DOWN)
	t.eq(tray.place_switch().on, BuildMode.TAKE_DOWN, "Take down is on")
	tray.place_switch().pressed.emit()
	t.eq(picked, [BuildMode.TAKE_DOWN, BuildMode.PLACE], "and back to Place")
	tray.set_tool(BuildMode.MOVE)
	t.eq(tray.place_switch().on, "", "neither is on for Move")
	t.ok(tray.tool_button(BuildMode.MOVE).is_main, "Move is lit")
	tray.place_switch().pressed.emit()
	t.eq(picked.back(), BuildMode.TAKE_DOWN, "from Move it takes down")
	tray.free()


func test_counts_show_have_and_need(t):
	PieceKinds.forget()
	var has := {"planks": 3}
	var tray := make_tray(func(item: String) -> int: return has.get(item, 0))
	await frames()
	tray.open_category(BuildTray.BUILDINGS)
	var wall: Variant = tray.tiles().filter(func(tile): return tile.what == "timber_wall")[0]
	t.eq(wall.make_text(), BuildTray.Tile.CAN_MAKE % 1, "3 planks make one wall of 2")
	t.eq(wall.parts(), [{"item": "planks", "text": "3/2", "is_short": false}], "have 3, a wall takes 2")
	has.planks = 1
	tray.show_counts(func(item: String) -> int: return has.get(item, 0))
	t.eq([wall.make_text(), wall.parts()[0].is_short], [BuildTray.Tile.CAN_MAKE % 0, true], "short")
	has.planks = 40
	tray.show_counts(func(item: String) -> int: return has.get(item, 0))
	t.eq(wall.make_text(), BuildTray.Tile.CAN_MAKE % 20, "")
	t.ok(wall.tooltip_text.contains("2 planks"), wall.tooltip_text)
	# Two parts: as many as the scarcer allows, and each has its own colour.
	tray.open_category("Kitchen")
	var fridge: Variant = tray.tiles().filter(func(tile): return tile.what == "fridge")[0]
	t.eq(fridge.make_text(), BuildTray.Tile.CAN_MAKE % 0, "no glass, no fridge")
	t.eq(fridge.parts(), [{"item": "planks", "text": "40/8", "is_short": false}, {"item": "glass", "text": "0/1", "is_short": true}], "")
	t.ok(fridge.parts_fit(), "both fit across the card: %s of %s" % [fridge._parts_width(), BuildTray.Tile.inner_width(fridge._each())])
	tray.free()


func shape_card(tray: BuildTray, name: String) -> Variant:
	return tray.tiles().filter(func(tile): return tile.title() == name)[0]


func test_buildings_has_one_card_per_shape(t):
	PieceKinds.forget()
	var tray := make_tray(func(_item: String) -> int: return 9)
	await frames()
	tray.open_category(BuildTray.BUILDINGS)
	t.eq(tray.tiles().map(func(tile): return tile.what), ["timber_floor", "timber_wall", "timber_window", "door", "serving_window"], "")
	t.eq(shape_card(tray, "Window").kinds.size(), 4, "a window comes in four")
	t.eq(shape_card(tray, "Door").kinds.size(), 1, "a door in one")
	tray.free()


func test_choosing_a_kind_changes_the_card(t):
	PieceKinds.forget()
	var has := {"bricks": 5, "glass": 0}
	var tray := make_tray(func(item: String) -> int: return has.get(item, 0))
	await frames()
	var drawn := []
	tray.piece_picked.connect(func(what): drawn.append(what))
	tray.open_category(BuildTray.BUILDINGS)
	tray.choose_kind("stone_glass_window")
	var window: Variant = shape_card(tray, "Window")
	t.eq(window.what, "stone_glass_window", "")
	t.eq(window.parts(), [{"item": "bricks", "text": "5/2", "is_short": false}, {"item": "glass", "text": "0/1", "is_short": true}], "")
	t.ok(window.tooltip_text.contains("Stone glass window"), window.tooltip_text)
	t.eq(drawn, [], "choosing doesn't start drawing")
	tray.open_category("Storage")
	tray.open_category(BuildTray.BUILDINGS)
	t.eq(shape_card(tray, "Window").what, "stone_glass_window", "reopening keeps it")
	PieceKinds.forget()
	tray.free()


func test_clicking_a_chip_picks_not_draws(t):
	PieceKinds.forget()
	var window := (Engine.get_main_loop() as SceneTree).root
	var was_size := window.size
	window.size = Vector2i(1280, 720)
	# The widest name is worked out once, at whatever size the first card was made, so work it out again at this one.
	BuildTray.Tile._names_need = -1.0
	await frames(2)
	var tray := make_tray(func(_item: String) -> int: return 9)
	await frames(3)
	var drawn := []
	tray.piece_picked.connect(func(what): drawn.append(what))
	tray.open_category(BuildTray.BUILDINGS)
	await frames(3)
	var wall: Variant = shape_card(tray, "Wall")
	click_on(wall, wall.chip_rect(1).get_center())
	await frames(2)
	t.eq(wall.what, "stone_wall", "a click on a chip picks it")
	t.eq(drawn, [], "and doesn't draw")
	click_on(wall, Vector2(wall.size.x / 2.0, 20.0))
	await frames(2)
	t.eq(drawn, ["stone_wall"], "a click on the picture draws the picked kind")
	PieceKinds.forget()
	tray.free()
	BuildTray.Tile._names_need = -1.0
	window.size = was_size


func test_piece_kinds_cycle(t):
	t.eq(PieceKinds.next("stone_glass_window"), "timber_window", "wraps round")
	t.eq(PieceKinds.next("door"), "door", "")
	t.eq(PieceKinds.kinds_of("crate"), ["crate"], "")


func test_holding_card(t):
	PieceKinds.forget()
	var tray := make_tray(func(item: String) -> int: return 4 if item == "bricks" else 12 if item == "wood" else 0)
	await frames()
	var card := tray.card()
	t.ok(not card.visible, "nothing held, no card")
	tray.holding = "stone_wall"
	await frames()
	t.ok(card.visible, "holding a wall shows the card")
	t.eq(card.name_text(), "Stone wall", "the wall's full name")
	t.eq(card.make_text(), "x2", "and how many I can build")
	tray.holding = "crate"
	await frames()
	t.eq(card.name_text(), "Crate", "a crate")
	t.eq(card.make_text(), "x2", "twelve wood is two crates")
	tray.holding = BuildMode.TAKE_DOWN
	await frames()
	t.ok(card.visible, "Take down shows it too")
	t.eq(card.name_text(), "Take down", "named")
	t.eq(card.make_text(), "", "with no count")
	tray.holding = "stone_wall"
	tray.show_counts(func(_item: String) -> int: return 0)
	t.eq(card.make_text(), "x0", "none left reads x0")
	tray.holding = ""
	await frames()
	t.ok(not card.visible, "nothing held hides it again")
	t.eq(BuildTray.Tile.can_make({"wood": 3, "bricks": 2}, func(item: String) -> int: return 7 if item == "wood" else 3), 1, "the scarcest part sets how many")
	t.eq(BuildTray.Tile.can_make({}, func(_item: String) -> int: return 9), -1, "nothing to make from")
	tray.free()


# Holding the same thing again doesn't make the card again.
func test_holding_card_isnt_remade_for_nothing(t):
	var tray := make_tray(func(_item: String) -> int: return 9)
	await frames()
	var card := tray.card()
	tray.holding = "stone_wall"
	tray.hint = [{"key": "C"}, {"words": "Kind"}]
	await frames(2)
	var made := card.refreshes
	t.ok(made > 0, "it was made")
	for i in 5:
		tray.holding = "stone_wall"
		tray.hint = [{"key": "C"}, {"words": "Kind"}]
		await frames()
	t.eq(card.refreshes, made, "the same again, and it's left alone")
	tray.holding = "crate"
	tray.hint = []
	await frames(2)
	t.eq(card.refreshes, made + 1, "a change to both makes it once")
	tray.free()


func test_chips_have_tooltips(t):
	PieceKinds.forget()
	var tray := make_tray(func(_item: String) -> int: return 9)
	await frames(2)
	tray.open_category(BuildTray.BUILDINGS)
	await frames(2)
	var window: Variant = shape_card(tray, "Window")
	for i in window.kinds.size():
		t.eq(window._get_tooltip(window.chip_rect(i).get_center()), Things.PIECES[window.kinds[i]].name, "chip %d names its kind" % i)
	t.eq(window._get_tooltip(Vector2(window.size.x / 2.0, 10.0)), window.tooltip_text, "the picture has the card's own")
	var door: Variant = shape_card(tray, "Door")
	t.eq(door._get_tooltip(Vector2(door.size.x / 2.0, door.size.y - 8.0)), door.tooltip_text, "a card with one kind has no chips to name")
	tray.free()


func test_holding_card_leaves_the_count_off_while_moving(t):
	var tray := make_tray(func(_item: String) -> int: return 0)
	await frames()
	tray.holding = "crate"
	await frames(2)
	t.eq(tray.card().make_text(), "x0", "placing counts")
	tray.is_counted = false
	await frames(2)
	t.eq(tray.card().make_text(), "", "moving doesn't")
	t.eq(tray.card().name_text(), "Crate", "but still names it")
	tray.is_counted = true
	await frames(2)
	t.eq(tray.card().make_text(), "x0", "and counts again after")
	tray.free()


func test_every_piece_has_a_shape(t):
	for piece in Things.PIECES:
		t.ok(PieceKinds.shape_of(piece) >= 0, piece)


# Shifting tabs never moves the tray: every card is as tall as every other, at any size.
func test_cards_are_as_tall_on_every_tab(t):
	var tree: SceneTree = Engine.get_main_loop()
	var window := tree.root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	for steps in [-2, 0, 3, 6]:
		window.content_scale_factor = UiSize.pixels(UiSize.LEAST_ROOM, steps)
		var tray := make_tray(func(_item: String) -> int: return 9)
		await frames(3)
		var heights := {}
		for category in BuildTray.names():
			tray.open_category(category)
			await frames(2)
			for tile in tray.tiles():
				heights[tile.size.y] = "%s on %s" % [tile.what, category]
		t.eq(heights.size(), 1, "one height at step %d: %s" % [steps, heights])
		tray.free()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	await frames(1)


# The widest name was worked out once, so a change of UI size left the cards sure of room they no longer had.
func test_names_are_measured_again_when_the_scale_changes(t):
	var tree: SceneTree = Engine.get_main_loop()
	var window := tree.root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	var needs := []
	for steps in [-3, 7, -3]:
		window.content_scale_factor = UiSize.pixels(UiSize.LEAST_ROOM, steps)
		await frames(2)
		var tray := make_tray(func(_item: String) -> int: return 9)
		await frames(3)
		tray.open_category(BuildTray.BUILDINGS)
		await frames(2)
		for tile in tray.tiles():
			t.ok(tile.words_fit(), "%s fits at step %d" % [tile.what, steps])
		for kind in ["timber_window", "stone_glass_window", "serving_window"]:
			tray.choose_kind(kind)
		for tile in tray.tiles():
			t.ok(tile.words_fit(), "%s still fits after a kind at step %d" % [tile.what, steps])
		needs.append(BuildTray.Tile._names_need)
		tray.free()
	t.ok(needs[0] != needs[1], "the width follows the scale: %s" % [needs])
	t.eq(needs[0], needs[2], "and back again")
	PieceKinds.forget()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	await frames(1)
