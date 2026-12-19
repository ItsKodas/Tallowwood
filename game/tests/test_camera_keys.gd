extends "res://tests/build_main.gd"

# Esc → "Camera keys": in build mode the arrows pan and WASD walks, or the other way round. Kept with the view settings.

const PATH := "user://test_camera_keys.cfg"


func test_kept_with_the_view_settings(t):
	DirAccess.remove_absolute(PATH)
	t.eq(ViewSettings.load_camera_keys(PATH), BuildMode.ARROWS, "arrows with nothing kept")
	ViewSettings.save_turn(3, PATH)
	ViewSettings.save_camera_keys(BuildMode.WASD, PATH)
	t.eq(ViewSettings.load_camera_keys(PATH), BuildMode.WASD, "WASD kept")
	t.eq(ViewSettings.load_turn(PATH), 3, "and the turn's still there")
	ViewSettings.save_camera_keys(BuildMode.ARROWS, PATH)
	t.eq(ViewSettings.load_camera_keys(PATH), BuildMode.ARROWS, "and back")
	var file := ConfigFile.new()
	file.load(PATH)
	for odd in ["mouse", 7, null]:
		file.set_value(ViewSettings.PART, "camera_keys", odd)
		file.save(PATH)
		t.eq(ViewSettings.load_camera_keys(PATH), BuildMode.ARROWS, "anything odd is arrows: %s" % [odd])
	DirAccess.remove_absolute(PATH)


func _switch(menu: EscMenu, words: String) -> Array:
	return menu.find_children("*", "ChunkyButton", true, false).filter(func(button): return button.parts == [{"words": words}])


func _labels(under: Node) -> Array:
	var out := []
	for child in under.get_children():
		if child is PixelLabel:
			out.append(child.text)
		out += _labels(child)
	return out


func test_the_esc_menu_switches_them(t):
	await open_main()
	var tree: SceneTree = Engine.get_main_loop()
	var night := NightBrightness.new()
	var menu := EscMenu.new(main.around._music, main._sounds, main._radios.volume, night, main.ui, null, null, main.settings_path)
	main.around.add_child(menu)
	await tree.process_frame
	t.ok(_labels(menu).has("Camera keys"), "a Camera keys row: %s" % [_labels(menu)])
	var arrows := _switch(menu, "Arrows")
	t.eq(arrows.size(), 1, "saying Arrows to start with")
	arrows[0].pressed.emit()
	t.eq([arrows[0].parts, ViewSettings.load_camera_keys(main.settings_path)], [[{"words": "WASD"}], BuildMode.WASD], "pressed, it's WASD and kept")
	menu.queue_free()
	await tree.process_frame
	# Build mode reads it as it opens: WASD pans now.
	press(KEY_B)
	t.eq(main.build_mode.camera_keys, BuildMode.WASD, "build mode follows")
	press(KEY_B)
	menu = EscMenu.new(main.around._music, main._sounds, main._radios.volume, night, main.ui, null, null, main.settings_path)
	main.around.add_child(menu)
	await tree.process_frame
	var wasd := _switch(menu, "WASD")
	t.eq(wasd.size(), 1, "a new menu says WASD")
	wasd[0].pressed.emit()
	t.eq(ViewSettings.load_camera_keys(main.settings_path), BuildMode.ARROWS, "and back to arrows")
	menu.queue_free()
	await tree.process_frame
	press(KEY_B)
	t.eq(main.build_mode.camera_keys, BuildMode.ARROWS, "")
	close_main()
	night.free()
