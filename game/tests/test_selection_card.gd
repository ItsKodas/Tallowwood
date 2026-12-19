extends "res://tests/build_main.gd"

# The card that says what's selected in build mode, and the panel that asks before taking down a lot.


func make_card() -> SelectionCard:
	var card := SelectionCard.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(card)
	return card


func make_panel(count: int) -> TakeDownPanel:
	var panel := TakeDownPanel.new(count)
	(Engine.get_main_loop() as SceneTree).root.add_child(panel)
	return panel


func key(code: Key, is_echo := false, is_down := true) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = is_down
	event.echo = is_echo
	return event


func test_card_shows_what_it_is_given(t):
	var card := make_card()
	await frames()
	t.ok(not card.visible, "nothing selected, no card")
	card.show_for({"name": "Shelves", "what": "shelves", "icon": "", "button": "Take down", "greyed": ""})
	await frames()
	t.ok(card.visible, "a selection shows it")
	t.eq(card.name_text(), "Shelves", "the name")
	t.eq(card.button_text(), "Take down", "the button's words")
	t.ok(not card.is_greyed(), "ready to press")
	var got := []
	card.pressed.connect(func(): got.append(1))
	card.press()
	t.eq(got.size(), 1, "pressing it says so")
	card.show_for({"name": "Roof", "what": "", "icon": "roof", "button": "Take down", "greyed": "Too far: leave build mode and walk closer"})
	await frames()
	t.ok(card.is_greyed(), "greyed when there's a reason")
	t.eq(card.why_greyed(), "Too far: leave build mode and walk closer", "the reason is its tooltip")
	card.press()
	t.eq(got.size(), 1, "a greyed button does nothing")
	card.show_for({})
	await frames()
	t.ok(not card.visible, "an empty card hides it")
	card.free()


func test_card_from_a_real_selection(t):
	var card := make_card()
	var out := {"name": "23 things", "what": "", "icon": "", "button": Selection.MARK, "greyed": ""}
	card.show_for(out)
	await frames()
	t.eq(card.name_text(), "23 things", "many things")
	t.eq(card.button_text(), "Mark to come down", "in Plan")
	for icon in ["roof", "soil", "move"]:
		card.show_for({"name": "x", "what": "", "icon": icon, "button": "Take down", "greyed": ""})
		await frames()
		t.ok(card.size.x > 0.0, "%s draws" % icon)
	card.free()


# The smallest window, at every UI size: the longest name and button fit inside the card, and the card inside the window.
func test_card_fits_at_every_ui_size(t):
	var tree: SceneTree = Engine.get_main_loop()
	var window := tree.root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	var names := ["23 things", "Tilled soil"]
	for what: String in Things.BUILDS:
		names.append("Move: %s" % Things.BUILDS[what].name)
		names.append("Plan: %s" % Things.BUILDS[what].name)
	for what: String in Things.PIECES:
		names.append("Plan: %s" % Things.PIECES[what].name)
		names.append("Move: %s" % Things.PIECES[what].name)
	names.append("Move: %d things" % Shifting.MOST)
	# Planted soil goes by its crop's name.
	for crop: String in Things.CROPS:
		names.append(Things.ITEMS[crop].name)
	names.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var longest: String = names[0]
	for steps in [-4, 0, 8]:
		var scale := UiSize.pixels(UiSize.LEAST_ROOM, steps)
		window.content_scale_factor = scale
		var room := UiSize.LEAST_ROOM / scale
		var card := make_card()
		for words: String in [Selection.CALL_OFF, "Mark to come down", "Take down"]:
			card.show_for({"name": longest, "what": "", "icon": "move", "button": words, "greyed": ""})
			await frames()
			await frames()
			var rect := card.get_global_rect()
			t.ok(rect.size.x <= room.x - Hud.MARGIN * 2.0, "%s with %s fits across at %s: %s of %s" % [longest, words, scale, rect.size.x, room.x])
			t.ok(rect.size.y <= room.y * 0.4, "and isn't tall at %s: %s" % [scale, rect.size.y])
			t.ok(Rect2(Vector2.ZERO, card.size).encloses(card.button_rect()), "the button is inside the card at %s" % scale)
			t.ok(card.button_rect().size.x > 0.0 and card.button_rect().position.x >= 0.0, "and has a size")
			t.ok(Brush.words_size(longest).x + SelectionCard.ROOM * 2.0 <= card.size.x, "the name is inside the card at %s" % scale)
		card.free()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	await tree.process_frame


func test_panel_asks_and_answers(t):
	var panel := make_panel(23)
	await frames()
	t.eq(panel.count, 23, "it knows how many")
	var yes := []
	var no := []
	panel.sure.connect(func(): yes.append(1))
	panel.closed.connect(func(): no.append(1))
	t.ok(panel.hear_key(key(KEY_ENTER)) and yes.size() == 1, "Enter takes them down")
	t.ok(panel.hear_key(key(KEY_KP_ENTER)) and yes.size() == 2, "so does the number pad's")
	t.ok(panel.hear_key(key(KEY_DELETE, true)) and yes.size() == 2, "Del held down from before does nothing")
	t.ok(panel.hear_key(key(KEY_DELETE)) and yes.size() == 3, "a fresh Del press takes them down")
	t.ok(not panel.hear_key(key(KEY_DELETE, false, false)) and yes.size() == 3, "letting go does nothing")
	t.ok(panel.hear_key(key(KEY_ESCAPE)) and no.size() == 1 and yes.size() == 3, "Esc keeps them")
	t.ok(not panel.hear_key(key(KEY_A)) and no.size() == 1, "other keys aren't its")
	panel.free()


func test_panel_fits_at_every_ui_size(t):
	var tree: SceneTree = Engine.get_main_loop()
	var window := tree.root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	for steps in [-4, 0, 8]:
		var scale := UiSize.pixels(UiSize.LEAST_ROOM, steps)
		window.content_scale_factor = scale
		var room := UiSize.LEAST_ROOM / scale
		var panel := make_panel(400)
		await frames()
		await frames()
		var rect := panel.get_global_rect()
		t.ok(rect.size.x <= room.x and rect.size.y <= room.y, "the panel fits the window at %s: %s of %s" % [scale, rect.size, room])
		panel.free()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	await tree.process_frame
