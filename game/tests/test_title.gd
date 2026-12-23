extends RefCounted

# The trains on the title screen, and its signs.


func test_one_train_at_a_time(t):
	var trains := TitleTrains.new()
	var gone_by := []
	for i in 36000:
		var before := trains.going
		trains.step(0.1, 20.0, 21.0)
		if trains.going != "" and before == "":
			gone_by.append(trains.going)
		if trains._trains.values().filter(func(one): return one.visible).size() > 1:
			t.ok(false, "two at once")
			break
	t.eq(gone_by[0], TitleTrains.COMMUTER, "never freight first")
	t.ok(gone_by.size() > 60 and gone_by.size() < 180, "%d in an hour" % gone_by.size())
	var freight := gone_by.count(TitleTrains.FREIGHT)
	t.ok(freight > 5 and freight < gone_by.size() / 2.0, "%d of them freight" % freight)
	trains.free()


func test_every_sign_can_be_written(t):
	for words in ["NEW", "LOAD", "CO-OP", "EXIT", "SETTINGS", "CHARACTERS"]:
		for letter in words:
			t.ok(letter in SignLetters.LETTERS, letter)
			for sizes in [SignButton.BIG, SignButton.SMALL]:
				var size: Vector2i = sizes.letter
				var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
				SignLetters.paint(image, letter, Rect2i(Vector2i.ZERO, size), sizes.thick, Color.WHITE)
				t.ok(not image.get_used_rect().size == Vector2i.ZERO, letter)


func _frames(count := 3) -> void:
	for i in count:
		await Engine.get_main_loop().process_frame


# The title as the game builds it, with the music button in its corner, in a window this size at this UI scale.
func test_the_signs_fit_every_window(t):
	var tree: SceneTree = Engine.get_main_loop()
	# The first test of a run starts before the window's in the tree.
	await _frames(1)
	var window := tree.root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size, window.content_scale_size, window.content_scale_aspect]
	# As the project stretches, so a unit is what UiSize.pixels says it is.
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_size = Vector2i(1280, 720)
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	# It's what sets the window's stretch, as it does in the game.
	var ui := UiSize.new()
	tree.root.add_child(ui)
	for size in [Vector2i(740, 620), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(3840, 2160)]:
		window.size = size
		var scales := []
		var scale_steps := {}
		for steps in range(-4, 9):
			var scale := UiSize.pixels(Vector2(size), steps)
			if not scales.any(func(was_scale): return is_equal_approx(was_scale, scale)):
				scales.append(scale)
				scale_steps[scale] = steps
		for scale: float in scales:
			ui.steps = scale_steps[scale]
			ui._fit()
			# The window takes the new size on the next frame.
			await _frames(2)
			var room := Rect2(Vector2.ZERO, window.get_visible_rect().size)
			var holder := Control.new()
			holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var view := TitleView.new()
			holder.add_child(view)
			var screen := TitleScreen.new(view, true)
			holder.add_child(screen)
			var music := Music.new()
			var sounds := Sounds.new()
			var radio := RadioVolume.new()
			var music_button := MusicButton.new(music, sounds, radio, ui)
			holder.add_child(music_button)
			tree.root.add_child(holder)
			screen.show_newer("9.9.9", "https://example.com")
			screen.show_silent()
			music_button._toggle()
			await _frames()
			var where := "%s at %.2f" % [size, scale]
			var parts := {}
			for i in screen._buttons.size():
				parts["sign %d" % i] = screen._buttons[i]
				t.ok(room.encloses(screen._buttons[i].get_global_rect()), "sign %d is in the window, %s: %s in %s" % [i, where, screen._buttons[i].get_global_rect(), room])
			parts["exit"] = screen._exit
			parts["settings"] = screen._settings
			parts["newer"] = screen.newer
			parts["silent"] = screen.silent
			for note: Control in [screen.newer, screen.silent]:
				t.ok(room.encloses(note.get_global_rect()), "a note is in the window, %s: %s" % [where, note.get_global_rect()])
				t.ok(not note.get_global_rect().intersects(view._sign.get_global_rect()), "a note clears the title, %s: %s, %s" % [where, note.get_global_rect(), view._sign.get_global_rect()])
			parts["music"] = music_button
			parts["credit"] = screen._credit
			if screen._version.visible:
				parts["version"] = screen._version
			t.ok(room.encloses(screen._exit.get_global_rect()), "exit is in the window, %s" % where)
			t.ok(room.encloses(screen._settings.get_global_rect()), "settings is in the window, %s" % where)
			var names := parts.keys()
			for i in names.size():
				for j in range(i + 1, names.size()):
					var a: Control = parts[names[i]]
					var b: Control = parts[names[j]]
					t.ok(not a.get_global_rect().intersects(b.get_global_rect()), "%s and %s overlap, %s: %s %s" % [names[i], names[j], where, a.get_global_rect(), b.get_global_rect()])
			holder.free()
			for each in [music, sounds, radio]:
				each.free()
	ui.free()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	window.content_scale_size = was[3]
	window.content_scale_aspect = was[4]
	await _frames(1)


# Two rows: the three ways to play big along the top, and Characters, Settings and Exit smaller under them, Exit last.
func test_two_rows_play_on_top(t):
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	var view := TitleView.new()
	holder.add_child(view)
	var screen := TitleScreen.new(view, true)
	holder.add_child(screen)
	(Engine.get_main_loop() as SceneTree).root.add_child(holder)
	await _frames()
	var top: Array = screen._buttons.slice(0, 3)
	var under: Array = [screen._buttons[3], screen._settings, screen._exit]
	t.eq(top.map(func(b): return b.words), ["New", "Load", "Co-op"], "the ways to play on top")
	t.eq(under.map(func(b): return b.words), ["Characters", "Settings", "Exit"], "the rest under them, Exit last")
	for row in [top, under]:
		for i in range(1, row.size()):
			t.near(row[i].position.y, row[0].position.y, "%s lines up with %s" % [row[i].words, row[0].words])
			t.ok(row[i].position.x > row[i - 1].position.x + row[i - 1].size.x, "%s is right of %s" % [row[i].words, row[i - 1].words])
		var middle: float = (row[0].position.x + row[-1].position.x + row[-1].size.x) / 2.0
		t.ok(absf(middle - screen.size.x / 2.0) <= view.unit() * 1.01, "%s's row is in the middle: %s" % [row[0].words, middle])
	t.ok(under[0].position.y >= top[0].position.y + top[0].size.y, "the small row is under the big one")
	t.ok(under[0].size.y < top[0].size.y, "and smaller")
	t.eq(under[0].cells.y, screen._settings.cells.y, "Characters is the size of the small signs")
	var letters: Vector2i = under[0]._sizes.letter
	t.ok(SignLetters.width("CHARACTERS", letters, under[0]._sizes.gap) < under[0].cells.x - 4, "CHARACTERS fits its sign")
	holder.free()


func test_characters_sign_says_where_it_goes(t):
	var view := TitleView.new()
	var screen := TitleScreen.new(view, true)
	var heard := []
	screen.chosen.connect(func(way): heard.append(way))
	screen.characters_pressed.connect(func(): heard.append("characters"))
	var sign: SignButton = screen._buttons[3]
	t.eq(sign.words, "Characters", "it's the fourth sign")
	t.eq(sign.tooltip_text, "Make and change your characters", "what it says")
	sign.pressed.emit()
	t.eq(heard, ["characters"], "to its own signal, not chosen")
	screen.free()
	view.free()


func test_the_name_can_be_written(t):
	var name := Brand.NAME.to_upper()
	for letter in name:
		t.ok(letter in Wordmark.LETTERS, letter)
	var picture := TitleSign.picture()
	t.eq(picture.get_size(), TitleSign.size(), "the picture's the size it says")
	t.eq(picture.get_used_rect().size, picture.get_size(), "nothing wasted round it")


func test_two_ws_stay_apart(t):
	# Between the Ws there's a wider gap than between other letters, and it goes all the way down.
	var cell := 1
	var picture := Wordmark.picture("WW", cell)
	var outline := maxi(1, cell / 2)
	var gap_at: int = outline + Wordmark.LETTERS.W[0].length() * cell
	for y in Wordmark.ROWS * cell:
		for x in Wordmark.DOUBLE_GAP * cell:
			var color := picture.get_pixel(gap_at + x, y + outline)
			t.ok(not color in Wordmark.FILL and color != Wordmark.LIGHT, "no letter in the gap at %d, %d" % [x, y])


func test_the_name_fits_the_narrowest_title(t):
	t.ok(TitleSign.size().x < TitleView.COLUMNS - 20, "%d across" % TitleSign.size().x)


func test_the_name_sits_halfway_down_to_the_trees(t):
	for rows in [240, 260, 320, 480]:
		var top := TitleView.sign_top(rows)
		var above := top
		var below := TitleView.treeline(rows) - top - TitleSign.size().y
		t.ok(absi(above - below) <= 1, "%d rows: %d above, %d below" % [rows, above, below])
		t.ok(top >= TitleView.SIGN_TOP, "%d rows: not off the top" % rows)


func test_the_name_fits_a_narrow_loading_screen(t):
	var across: float = Loading.SIGN.get_width() / PixelScreen.SHRINK
	# The narrowest window, where a small pixel would be 3 of the window's pixels.
	var pixel := Loading.name_pixel(740.0, 3.0, 1.0)
	t.ok(across * pixel <= 740.0 * Loading.FITS, "%d wide" % (across * pixel))
	t.eq(pixel, roundf(pixel), "whole pixels, so the letters stay crisp")
	t.eq(Loading.name_pixel(1920.0, 3.0, 1.0), 3.0, "the usual size when there's room")
