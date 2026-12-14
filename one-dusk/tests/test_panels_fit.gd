extends "res://tests/pages_kit.gd"

# Every panel at its fullest, with the corner notes and a refusal showing, in the window sizes friends will have.
# 1920x1080 is laid out as 1280x720 and enlarged, because of the project's stretch setting.

const WINDOWS := {Vector2i(1280, 720): Vector2(1280, 720), Vector2i(1280, 800): Vector2(1280, 800), Vector2i(1920, 1080): Vector2(1280, 720)}
const LONG_REFUSAL := "Those won't burn together. Use four dry gum, four dry pine, or two dry pine and two green gum."

var tree: SceneTree = Engine.get_main_loop()


func test_the_window_sizes_are_laid_out_like_this(t):
	t.eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items", "mode")
	t.eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "expand", "aspect")
	for window in WINDOWS:
		var base := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))
		var scale := minf(window.x / base.x, window.y / base.y)
		t.eq(Vector2(window) / scale, WINDOWS[window], str(window))

func refusal_over(me: Vector2, screen: Vector2, hud: Hud, panel: Rect2) -> Rect2:
	return Overlay.refusal_place([LONG_REFUSAL, "Your hands are full."], me - Vector2(0.0, 80.0), ThemeDB.fallback_font, screen, hud.covers(), panel)

func labels_and_buttons(panel: Control) -> Array:
	return (panel.find_children("*", "Label", true, false) + panel.find_children("*", "Button", true, false) + panel.find_children("*", "LineEdit", true, false)).filter(func(part): return part.is_visible_in_tree())

func test_every_panel_fits_and_nothing_overlaps(t):
	await tree.process_frame
	for window in WINDOWS:
		var screen: Vector2 = WINDOWS[window]
		var root := Control.new()
		root.theme = PlainLook.theme()
		tree.root.add_child(root)
		root.size = screen
		var hud := Hud.new()
		root.add_child(hud)
		hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for view in [full_view(), full_view("dusk", 3)]:
			hud.show_view(view, "Sam")
			for badge in Goals.JOBS:
				view.players.Sam.badge = badge
				hud.show_view(view, "Sam")
				await tree.process_frame
				t.ok(Rect2(Vector2.ZERO, screen).encloses(hud.covers()), "the notes are on the screen")
			var me := screen / 2.0
			var refusal := refusal_over(me, screen, hud, Rect2())
			t.ok(refusal.end.y <= me.y - 80.0, "it's above my head")
			for corner in [Vector2(0.3, 0.2), Vector2(0.7, 0.2), Vector2(0.5, 0.3)]:
				t.ok(not hud.covers().intersects(refusal_over(screen * corner, screen, hud, Rect2())), "wherever I am")
			t.ok(not hud.covers().intersects(refusal), "a refusal %s clears the notes %s" % [refusal, hud.covers()])
			t.ok(not hud.covers().intersects(Rect2(me, Vector2.ZERO).grow(60.0)), "the notes clear me")
			for make in every_panel():
				var page: Dictionary = make.call(view, "Sam")
				if page.is_empty():
					continue
				var panel := StationPanel.new(make)
				root.add_child(panel)
				panel.show_view(view, "Sam")
				for note in panel._shown:
					panel._notes[note] = "Very savoury, very sweet, quite rich, a bit sharp, a hint of bitter."
				panel.show_view(view, "Sam")
				for i in 4:
					await tree.process_frame
				check_panel(t, panel, screen, "%s at %s" % [page.title, window], [hud.covers(), refusal_over(me, screen, hud, panel.get_global_rect()), refusal_over(me + Vector2(60.0, 0.0), screen, hud, panel.get_global_rect()), Rect2(me, Vector2.ZERO).grow(60.0)])
				panel.free()
		root.free()

func check_panel(t, panel: StationPanel, screen: Vector2, what: String, others: Array) -> void:
	var rect := panel.get_global_rect()
	t.ok(Rect2(Vector2.ZERO, screen).encloses(rect), "%s is on the screen: %s" % [what, rect])
	t.ok(rect.get_area() < screen.x * screen.y * 0.36, "%s leaves most of the world showing" % what)
	for other in others:
		t.ok(not rect.intersects(other), "%s clears %s" % [what, other])
	var parts := labels_and_buttons(panel)
	t.ok(parts.size() >= 3, what + " has something in it")
	for i in parts.size():
		var mine: Rect2 = parts[i].get_global_rect()
		t.ok(mine.position.x >= rect.position.x and mine.end.x <= rect.end.x, "%s: '%s' fits across" % [what, parts[i].text])
		t.ok(parts[i].size.x + 0.5 >= parts[i].get_combined_minimum_size().x, "%s: all of '%s' shows" % [what, parts[i].text])
		for j in i:
			t.ok(not mine.grow(-0.5).intersects(parts[j].get_global_rect().grow(-0.5)), "%s: '%s' and '%s' are apart" % [what, parts[i].text, parts[j].text])
	# Whatever doesn't fit can be scrolled to.
	t.ok(panel._scroll.get_global_rect().size.y > 100.0 or panel._shown.size() < 3, what + " has room for its list")
	t.ok(panel._rows.size.x <= panel._scroll.size.x, what + " never scrolls sideways")
