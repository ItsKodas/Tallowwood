class_name ViewSettings
extends RefCounted

# What's kept about how this PC looks at the world. It's the same on every game, so it's not in a save.

const BREEZES := ["full", "less", "still"]
const SETTINGS_FILE := "user://view.cfg"
const PART := "view"


# Which way the camera was turned, in eighths of a turn (Iso.TURNS). One kept before there were eight was in quarter
# turns, under "turn", and is the same corner. Anything missing or odd is the way it starts.
static func load_turn(path := SETTINGS_FILE) -> int:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return 0
	if not file.has_section_key(PART, "eighths"):
		var old: Variant = file.get_value(PART, "turn", 0)
		return old * 2 if old is int and old >= 0 and old < 4 else 0
	var kept: Variant = file.get_value(PART, "eighths", 0)
	return kept if kept is int and kept >= 0 and kept < Iso.TURNS else 0


static func save_turn(turn: int, path := SETTINGS_FILE) -> void:
	_keep("eighths", posmod(turn, Iso.TURNS), path)


# Whether the list of who's here is folded up to its heading. Open unless it's been folded.
static func load_people_folded(path := SETTINGS_FILE) -> bool:
	var file := ConfigFile.new()
	return file.load(path) == OK and file.get_value(PART, "people_folded", false) == true


static func save_people_folded(is_folded: bool, path := SETTINGS_FILE) -> void:
	_keep("people_folded", is_folded, path)


# Whether Discord shows what I'm doing and lets friends join. On unless it's been turned off.
static func load_discord(path := SETTINGS_FILE) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return true
	return file.get_value(PART, "discord", true) != false


static func save_discord(on: bool, path := SETTINGS_FILE) -> void:
	_keep("discord", on, path)


# Whether I open the router for friends to join, when I host. On unless it's been turned off.
static func load_open_router(path := SETTINGS_FILE) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return true
	return file.get_value(PART, "open_router", true) != false


static func save_open_router(on: bool, path := SETTINGS_FILE) -> void:
	_keep("open_router", on, path)


# Whether, while I host, people who aren't my Steam friends can come in through Steam. Off unless it's been turned on.
static func load_friends_of_friends(path := SETTINGS_FILE) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return false
	return file.get_value(PART, "friends_of_friends", false) == true


static func save_friends_of_friends(on: bool, path := SETTINGS_FILE) -> void:
	_keep("friends_of_friends", on, path)


# Whether, while I host, friends get no Join button on anyone in the game, in Steam or Discord. Invites, join codes and
# the address work either way. On unless it's been turned off.
static func load_invite_only(path := SETTINGS_FILE) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return true
	return file.get_value(PART, "invite_only", true) != false


static func save_invite_only(on: bool, path := SETTINGS_FILE) -> void:
	_keep("invite_only", on, path)


# Whether new land I host starts with the first-days guide. On unless it's been turned off.
static func load_guide(path := SETTINGS_FILE) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return true
	return file.get_value(PART, "guide", true) != false


static func save_guide(on: bool, path := SETTINGS_FILE) -> void:
	_keep("guide", on, path)


# Whether the next deeds show in the top left once the guide's over (DeedsCard). On until it's hidden.
static func load_deeds(path := SETTINGS_FILE) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return true
	return file.get_value(PART, "deeds", true) != false


static func save_deeds(on: bool, path := SETTINGS_FILE) -> void:
	_keep("deeds", on, path)


# Whether the console opens with the key left of 1. Off unless it's been turned on.
static func load_console(path := SETTINGS_FILE) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return false
	return file.get_value(PART, "console", false) == true


static func save_console(on: bool, path := SETTINGS_FILE) -> void:
	_keep("console", on, path)


# How much the grass and trees move, one of BREEZES, which Breeze explains. Until it's been chosen it's all of it, or Less on a PC with no
# graphics card of its own.
static func load_breeze(path := SETTINGS_FILE) -> String:
	var file := ConfigFile.new()
	file.load(path)
	var kept: Variant = file.get_value(PART, "breeze", "")
	if kept is String and kept in BREEZES:
		return kept
	return BREEZES[1] if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU else BREEZES[0]


static func save_breeze(choice: String, path := SETTINGS_FILE) -> void:
	_keep("breeze", choice, path)


# Whether this PC's been told, the first time down the mine, that Settings has Brighter underground.
static func load_told_of_dark(path := SETTINGS_FILE) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return false
	return file.get_value(PART, "told_of_dark", false) == true


static func save_told_of_dark(path := SETTINGS_FILE) -> void:
	_keep("told_of_dark", true, path)


# How the window was when the game was last left: its size when it's neither maximised nor filling the screen (or null,
# the size it starts), and whether it was either of those.
static func load_window(path := SETTINGS_FILE) -> Dictionary:
	var file := ConfigFile.new()
	var kept := {"size": null, "screen": -1, "maximized": false, "full_screen": false}
	if file.load(path) != OK:
		return kept
	var size: Variant = file.get_value(PART, "window_size", null)
	if size is Vector2i and size.x > 0 and size.y > 0:
		kept["size"] = size
	var screen: Variant = file.get_value(PART, "screen", -1)
	if screen is int and screen >= 0:
		kept["screen"] = screen
	for key: String in ["maximized", "full_screen"]:
		var on: Variant = file.get_value(PART, key, false)
		kept[key] = on is bool and on
	return kept


static func save_window(size: Vector2i, screen: int, maximized: bool, full_screen: bool, path := SETTINGS_FILE) -> void:
	var file := ConfigFile.new()
	file.load(path)
	file.set_value(PART, "window_size", size)
	file.set_value(PART, "screen", screen)
	file.set_value(PART, "maximized", maximized)
	file.set_value(PART, "full_screen", full_screen)
	file.save(path)


# Follow me, in build mode: the camera stays on my character.
static func load_build_follow(path := SETTINGS_FILE) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return false
	return file.get_value(PART, "build_follow", false) == true


static func save_build_follow(follows: bool, path := SETTINGS_FILE) -> void:
	_keep("build_follow", follows, path)


# Build mode's old Camera keys choice, kept here before it moved to keys.cfg as Swap with walking: true for "wasd" (WASD
# moved the view, the arrows walked), false for "arrows", null if it was never picked. Only read to copy it over once.
static func load_camera_keys(path := SETTINGS_FILE) -> Variant:
	var file := ConfigFile.new()
	if file.load(path) != OK or not file.has_section_key(PART, "camera_keys"):
		return null
	var kept: Variant = file.get_value(PART, "camera_keys")
	if kept is String and kept in ["wasd", "arrows"]:
		return kept == "wasd"
	return null


# Keeps the rest of what's there.
static func _keep(key: String, value: Variant, path: String) -> void:
	var file := ConfigFile.new()
	file.load(path)
	file.set_value(PART, key, value)
	file.save(path)
