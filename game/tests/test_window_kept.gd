extends RefCounted

# The window's size, and whether it was maximised or filled the screen, are kept for next time.

const FILE := "user://test_window_kept.cfg"


func test_nothing_kept_starts_as_it_always_has(t) -> void:
	DirAccess.remove_absolute(FILE)
	t.eq(ViewSettings.load_window(FILE), {"size": null, "screen": -1, "maximized": false, "full_screen": false})


func test_the_window_is_kept_and_nothing_else_is_lost(t) -> void:
	DirAccess.remove_absolute(FILE)
	ViewSettings.save_turn(2, FILE)
	ViewSettings.save_discord(false, FILE)
	ViewSettings.save_window(Vector2i(1600, 900), 1, true, true, FILE)
	t.eq(ViewSettings.load_window(FILE), {"size": Vector2i(1600, 900), "screen": 1, "maximized": true, "full_screen": true})
	t.eq([ViewSettings.load_turn(FILE), ViewSettings.load_discord(FILE)], [2, false], "the turn and Discord are still kept")
	ViewSettings.save_window(Vector2i(1280, 720), 0, false, false, FILE)
	t.eq(ViewSettings.load_window(FILE), {"size": Vector2i(1280, 720), "screen": 0, "maximized": false, "full_screen": false}, "and changed")
	DirAccess.remove_absolute(FILE)


func test_odd_values_are_left_out(t) -> void:
	var bad := ConfigFile.new()
	bad.set_value("view", "window_size", "big")
	bad.set_value("view", "maximized", "yes")
	bad.set_value("view", "full_screen", 1)
	bad.set_value("view", "screen", -3)
	bad.save(FILE)
	t.eq(ViewSettings.load_window(FILE), {"size": null, "screen": -1, "maximized": false, "full_screen": false})
	bad.set_value("view", "window_size", Vector2i(0, 700))
	bad.save(FILE)
	t.eq(ViewSettings.load_window(FILE)["size"], null, "no size at all")
	DirAccess.remove_absolute(FILE)


func test_a_kept_size_still_fits_the_screen(t) -> void:
	var smallest := Vector2i(740, 620)
	t.eq(FullScreen.fitted(Vector2i(1600, 900), smallest, Vector2i(1920, 1040)), Vector2i(1600, 900))
	t.eq(FullScreen.fitted(Vector2i(2560, 1400), smallest, Vector2i(1920, 1040)), Vector2i(1920, 1040), "from a bigger screen")
	t.eq(FullScreen.fitted(Vector2i(500, 400), smallest, Vector2i(1920, 1040)), smallest, "not smaller than the game allows")


func test_only_the_real_game_keeps_its_window(t) -> void:
	t.ok(not FullScreen.new(FILE).remembers(), "not unless asked")
	t.ok(not FullScreen.new(FILE, true).remembers(), "and never with nothing to show")

