extends RefCounted

# The creator: every choice has a button, on the page it belongs on, and they all fit the smallest window at every UI size.

const SMALLEST := Vector2i(740, 620)


func _tree() -> SceneTree:
	return Engine.get_main_loop()


# Built as Opening builds it, on the right of a full-window holder.
func _creator(starts_as: Dictionary) -> Array:
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var figure := Figure.new()
	holder.add_child(figure)
	var name_field := LineEdit.new()
	name_field.text = starts_as.get("name", "")
	var creator := Creator.new(figure, name_field, starts_as, false, Chunky.row([ChunkyButton.new([Creator.words("Start")], func(): pass)]))
	creator.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	creator.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	creator.grow_vertical = Control.GROW_DIRECTION_BOTH
	holder.add_child(creator)
	_tree().root.add_child(holder)
	return [holder, creator, figure, name_field]


func _frames(count := 3) -> void:
	for i in count:
		await _tree().process_frame


func test_every_choice_has_a_button(t):
	var made := _creator(Looks.clean({"name": "Sam"}))
	var creator: Creator = made[1]
	for field: String in Looks.CHOICES:
		for choice: String in Looks.CHOICES[field]:
			t.ok(creator._buttons.get(field, {}).has(choice), "%s %s" % [field, choice])
	for field: String in Creator.NAMES:
		for choice: String in Creator.NAMES[field]:
			t.ok(choice in Looks.CHOICES[field], "%s %s is a choice" % [field, choice])
	t.eq(Creator.NAMES.height.keys(), ["short", "middle", "tall"], "short first")
	made[0].free()


func test_every_button_fits_the_smallest_window(t):
	var window := _tree().root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = SMALLEST
	var scales := []
	for steps in range(-4, 9):
		var scale := UiSize.pixels(Vector2(SMALLEST), steps)
		if not scales.any(func(was_scale): return is_equal_approx(was_scale, scale)):
			scales.append(scale)
	for scale: float in scales:
		window.content_scale_factor = scale
		var room := Rect2(Vector2.ZERO, Vector2(SMALLEST) / scale)
		var made := _creator(Looks.clean({"name": "Sam"}))
		var creator: Creator = made[1]
		await _frames()
		for page: String in creator._pages:
			creator.show_page(page)
			await _frames(2)
			# The name at the top and the way on at the bottom too.
			t.ok(room.encloses(creator.get_global_rect()), "the whole creator on %s at %.2f: %s in %s" % [page, scale, creator.get_global_rect(), room.size])
			# The name shares its row with Male and Female, and still has room for a name.
			var name_box: Control = made[3].get_parent().get_parent()
			t.ok(name_box.size.x >= creator._buttons.gender.male.size.x, "room for a name on %s at %.2f: %s" % [page, scale, name_box.size.x])
			# And leaves room beside it for me, as it always has.
			t.ok(creator.size.x <= room.size.x * 0.82, "room beside it on %s at %.2f: %s of %s" % [page, scale, creator.size.x, room.size.x])
			for field: String in creator._buttons:
				for choice: String in creator._buttons[field]:
					var button: Control = creator._buttons[field][choice]
					if button.is_visible_in_tree():
						t.ok(room.encloses(button.get_global_rect()), "%s %s on %s at %.2f: %s in %s" % [field, choice, page, scale, button.get_global_rect(), room.size])
		made[0].free()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	await _frames(1)


# How wide the points between these heights are, side to side.
func _span(points: PackedVector3Array, low: float, high: float) -> float:
	var least := INF
	var most := -INF
	for point in points:
		if point.y >= low and point.y <= high:
			least = minf(least, point.x)
			most = maxf(most, point.x)
	return most - least


func test_choosing_shows_it(t):
	var made := _creator(Looks.clean({"name": "Sam"}))
	var creator: Creator = made[1]
	var figure: Figure = made[2]
	await _frames(2)
	var trunk := func() -> float: return _span(figure._parts.body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], 1.1, 1.3)
	var was: float = trunk.call()
	creator._buttons.build.larger.pressed.emit()
	await _frames(2)
	t.eq(creator.look.build, "larger", "")
	t.ok(trunk.call() > was * 1.1, "wider: %.3f from %.3f" % [trunk.call(), was])
	creator._buttons.glasses.sunnies.pressed.emit()
	t.eq(creator.look.glasses, "sunnies", "")
	made[0].free()


func test_an_old_look_opens(t):
	var old := {"name": "Sam"}
	for field: String in RestTalk.TODAY:
		old[field] = RestTalk.TODAY[field][0]
	old.hair = "curly"
	var made := _creator(old)
	var creator: Creator = made[1]
	await _frames(2)
	t.eq(creator.look.hair, "curly", "the old choices stay")
	for field: String in Looks.CHOICES:
		if not RestTalk.TODAY.has(field):
			t.eq(creator.look[field], Looks.CHOICES[field][0], field)
	made[0].free()


# The clothes page is the first outfit, and says so at its top.
func test_outfit_page_says_what_it_is(t):
	var made := _creator(Looks.clean({"name": "Sam"}))
	var creator: Creator = made[1]
	t.eq(Creator.CLOTHES, "Outfit", "the tab's word")
	t.ok(creator._pages.has("Outfit"), "the page is called Outfit")
	var says := false
	for child in creator._pages["Outfit"].find_children("*", "PixelLabel", true, false):
		if child.text == Creator.OUTFIT_LINE:
			says = true
	t.ok(says, "the line is on that page")
	t.eq(Creator.OUTFIT_LINE, "What you wear the first time you visit a save. Each save keeps its own after that.", "the words")
	made[0].free()


# Nothing or only what nobody can see is no name.
func test_a_blank_name_is_no_name(t):
	var field := LineEdit.new()
	for blank in ["", "   ", "\u200b"]:
		field.text = blank
		t.ok(not Creator.has_name(field), "'%s' is no name" % blank)
	field.text = "Jo"
	t.ok(Creator.has_name(field), "Jo is a name")
	field.free()


# The window can change size in the same frame the maker's taken away, before it's freed: nothing goes wrong.
func test_resized_as_it_goes(t):
	var window := _tree().root
	for when in ["after it's taken away", "while it's fitting"]:
		var made := _creator(Looks.clean({"name": "Sam"}))
		var creator: Creator = made[1]
		await _frames()
		# Twice in one frame, as dragging the window's edge does.
		if when == "while it's fitting":
			window.size_changed.emit()
			window.size_changed.emit()
		made[0].remove_child(creator)
		creator.queue_free()
		window.size_changed.emit()
		await _frames()
		t.ok(not is_instance_valid(creator), "gone %s" % when)
		made[0].free()
