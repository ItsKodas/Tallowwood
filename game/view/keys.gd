class_name Keys
extends RefCounted

# Every key and mouse button the game listens for: one list, put into the input map, and written on the caps.
# Keys are read by position (physical_keycode only), so a different keyboard layout moves nothing.

const ON_FOOT := "on foot"
const BUILD := "build"
const MAP := "map"
const GROUPS := ["Moving", "Hands", "Panels", "Camera", "Build mode"]

# In the order the Esc menu shows them. A binding is {"key": Key} or {"mouse": MouseButton}. "heard" is where it works.
const ACTIONS := [
	{"id": "move_up", "group": "Moving", "name": "Walk up", "tip": "Jog. Hold {walk} to walk", "keys": [{"key": KEY_W}], "heard": [ON_FOOT, BUILD, MAP]},
	{"id": "move_left", "group": "Moving", "name": "Walk left", "tip": "Jog. Hold {walk} to walk", "keys": [{"key": KEY_A}], "heard": [ON_FOOT, BUILD, MAP]},
	{"id": "move_down", "group": "Moving", "name": "Walk down", "tip": "Jog. Hold {walk} to walk", "keys": [{"key": KEY_S}], "heard": [ON_FOOT, BUILD, MAP]},
	{"id": "move_right", "group": "Moving", "name": "Walk right", "tip": "Jog. Hold {walk} to walk", "keys": [{"key": KEY_D}], "heard": [ON_FOOT, BUILD, MAP]},
	{"id": "walk", "group": "Moving", "name": "Walk slowly", "tip": "Hold it to walk, not jog", "keys": [{"key": KEY_SHIFT}], "heard": [ON_FOOT, BUILD]},
	{"id": "use_ahead", "group": "Hands", "name": "Use ahead", "tip": "Use it on what's ahead of you", "keys": [{"key": KEY_SPACE}], "heard": [ON_FOOT]},
	{"id": "use_facing", "group": "Hands", "name": "Use facing", "tip": "Use what you're facing: storage, a sign, bed or radio. Or sit on a bench beside you. Hold it to put in what matches, there and nearby", "keys": [{"key": KEY_F}], "heard": [ON_FOOT]},
	{"id": "turn", "group": "Hands", "name": "Turn", "tip": "Turn what you're placing. Hold it and slide the mouse to spin comforts, like benches. Hold {place_freely} to put comforts off the grid", "keys": [{"key": KEY_R}], "heard": [ON_FOOT, BUILD]},
	{"id": "place_freely", "group": "Hands", "name": "Place freely", "tip": "Hold it to put comforts, like benches, off the grid", "keys": [{"key": KEY_SHIFT}], "heard": [ON_FOOT, BUILD]},
	{"id": "stop", "group": "Hands", "name": "Stop", "tip": "Stop what you're doing", "keys": [{"key": KEY_X}], "heard": [ON_FOOT]},
	{"id": "flashlight", "group": "Hands", "name": "Flashlight", "tip": "Turn the flashlight on and off", "keys": [{"key": KEY_H}], "heard": [ON_FOOT]},
	{"id": "private_seat", "group": "Hands", "name": "Let visitors sit here", "tip": "Let visitors sit on a seat, or keep it for you", "keys": [{"key": KEY_G}], "heard": [ON_FOOT]},
	{"id": "expressions", "group": "Hands", "name": "Expressions", "tip": "Hold it to pick an expression to show", "keys": [{"mouse": MOUSE_BUTTON_MIDDLE}], "heard": [ON_FOOT, BUILD]},
	{"id": "undo_string", "group": "Hands", "name": "Undo a string", "tip": "Take back the last string you ran", "keys": [{"key": KEY_BACKSPACE}], "heard": [ON_FOOT]},
	{"id": "hotbar_1", "group": "Hands", "name": "Hotbar 1", "tip": "Pick from the hotbar, or use the wheel", "keys": [{"key": KEY_1}], "heard": [ON_FOOT, MAP]},
	{"id": "hotbar_2", "group": "Hands", "name": "Hotbar 2", "tip": "Pick from the hotbar, or use the wheel", "keys": [{"key": KEY_2}], "heard": [ON_FOOT, MAP]},
	{"id": "hotbar_3", "group": "Hands", "name": "Hotbar 3", "tip": "Pick from the hotbar, or use the wheel", "keys": [{"key": KEY_3}], "heard": [ON_FOOT, MAP]},
	{"id": "hotbar_4", "group": "Hands", "name": "Hotbar 4", "tip": "Pick from the hotbar, or use the wheel", "keys": [{"key": KEY_4}], "heard": [ON_FOOT, MAP]},
	{"id": "hotbar_5", "group": "Hands", "name": "Hotbar 5", "tip": "Pick from the hotbar, or use the wheel", "keys": [{"key": KEY_5}], "heard": [ON_FOOT, MAP]},
	{"id": "hotbar_6", "group": "Hands", "name": "Hotbar 6", "tip": "Pick from the hotbar, or use the wheel", "keys": [{"key": KEY_6}], "heard": [ON_FOOT, MAP]},
	{"id": "hotbar_7", "group": "Hands", "name": "Hotbar 7", "tip": "Pick from the hotbar, or use the wheel", "keys": [{"key": KEY_7}], "heard": [ON_FOOT, MAP]},
	{"id": "hotbar_8", "group": "Hands", "name": "Hotbar 8", "tip": "Pick from the hotbar, or use the wheel", "keys": [{"key": KEY_8}], "heard": [ON_FOOT, MAP]},
	{"id": "hotbar_9", "group": "Hands", "name": "Hotbar 9", "tip": "Pick from the hotbar, or use the wheel", "keys": [{"key": KEY_9}], "heard": [ON_FOOT, MAP]},
	{"id": "backpack", "group": "Panels", "name": "Backpack", "tip": "Your character and backpack{also}", "keys": [{"key": KEY_TAB}, {"key": KEY_I}], "heard": [ON_FOOT]},
	{"id": "craft", "group": "Panels", "name": "Craft", "tip": "Craft, by hand or at a workbench beside you", "keys": [{"key": KEY_C}], "heard": [ON_FOOT]},
	{"id": "phone", "group": "Panels", "name": "Phone", "tip": "Your phone: order deliveries, run the business, ring people", "keys": [{"key": KEY_P}], "heard": [ON_FOOT]},
	{"id": "map", "group": "Panels", "name": "Map", "tip": "The big map", "keys": [{"key": KEY_M}], "heard": [ON_FOOT, MAP]},
	{"id": "build_mode", "group": "Panels", "name": "Build mode", "tip": "Build mode", "keys": [{"key": KEY_B}], "heard": [ON_FOOT, BUILD, MAP]},
	{"id": "sleep", "group": "Panels", "name": "Sleep", "tip": "Sleep, from 8:00 pm", "keys": [{"key": KEY_Z}], "heard": [ON_FOOT]},
	{"id": "turn_left", "group": "Camera", "name": "Turn view left", "tip": "Turn the view", "keys": [{"key": KEY_Q}], "heard": [ON_FOOT, BUILD]},
	{"id": "turn_right", "group": "Camera", "name": "Turn view right", "tip": "Turn the view", "keys": [{"key": KEY_E}], "heard": [ON_FOOT, BUILD]},
	{"id": "zoom_out", "group": "Camera", "name": "Zoom out", "tip": "Zoom. Ctrl + scroll does it too", "keys": [{"key": KEY_MINUS}, {"key": KEY_KP_SUBTRACT}], "heard": [ON_FOOT, BUILD]},
	{"id": "zoom_in", "group": "Camera", "name": "Zoom in", "tip": "Zoom. Ctrl + scroll does it too", "keys": [{"key": KEY_EQUAL}, {"key": KEY_KP_ADD}], "heard": [ON_FOOT, BUILD]},
	{"id": "show_names", "group": "Camera", "name": "Show names", "tip": "Hold to see names", "keys": [{"key": KEY_N}], "heard": [ON_FOOT, BUILD]},
	{"id": "back_to_me", "group": "Build mode", "name": "Back to me", "tip": "Bring the view back to me", "keys": [{"key": KEY_SPACE}], "heard": [BUILD]},
	{"id": "plan_build", "group": "Build mode", "name": "Plan / Build", "tip": "Switch between planning and building", "keys": [{"key": KEY_TAB}], "heard": [BUILD]},
	{"id": "take_down", "group": "Build mode", "name": "Take down", "tip": "Mark things to take down", "keys": [{"key": KEY_X}], "heard": [BUILD]},
	{"id": "top_down", "group": "Build mode", "name": "Top-down", "tip": "Look straight down", "keys": [{"key": KEY_V}], "heard": [BUILD]},
	{"id": "next_kind", "group": "Build mode", "name": "Next kind", "tip": "Switch to the next kind of thing to put down", "keys": [{"key": KEY_C}], "heard": [BUILD]},
	{"id": "delete_picked", "group": "Build mode", "name": "Take down what's picked", "tip": "Take down what's picked", "keys": [{"key": KEY_DELETE}], "heard": [BUILD]},
]

static var kept_in := "user://keys.cfg"
static var _drawn := {}
# Bumped whenever the keys change, so a cap built earlier knows to be made again.
static var version := 0


# Puts every action into the input map with the keys I have for it.
static func start(path := kept_in) -> void:
	for action in ACTIONS:
		var id: String = action["id"]
		if not InputMap.has_action(id):
			InputMap.add_action(id)
		InputMap.action_erase_events(id)
		for binding in bindings(id):
			InputMap.action_add_event(id, event_for(binding))
	version += 1


static func bindings(id: String) -> Array:
	for action in ACTIONS:
		if action["id"] == id:
			return action["keys"]
	return []


static func event_for(binding: Dictionary) -> InputEvent:
	if binding.has("mouse"):
		var click := InputEventMouseButton.new()
		click.button_index = binding["mouse"]
		return click
	var key := InputEventKey.new()
	key.physical_keycode = binding["key"]
	return key


static func label(binding: Dictionary) -> String:
	if binding.has("mouse"):
		return {MOUSE_BUTTON_MIDDLE: "Middle", MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5"}.get(binding["mouse"], "Mouse %d" % binding["mouse"])
	var key: Key = binding["key"]
	var named := {KEY_SPACE: "Space", KEY_TAB: "Tab", KEY_SHIFT: "Shift", KEY_BACKSPACE: "Backspace", KEY_DELETE: "Del", KEY_KP_ADD: "Num+", KEY_KP_SUBTRACT: "Num-",
		KEY_UP: "Up", KEY_DOWN: "Down", KEY_LEFT: "Left", KEY_RIGHT: "Right", KEY_MINUS: "-", KEY_EQUAL: "="}
	if named.has(key):
		return named[key]
	if key >= KEY_0 and key <= KEY_9:
		return str(key - KEY_0)
	if key >= KEY_KP_0 and key <= KEY_KP_9:
		return "Num%d" % (key - KEY_KP_0)
	# The letter printed on this keyboard's key, if the pixel font can draw it. Else the US name.
	if DisplayServer.get_name() != "headless":
		var printed := OS.get_keycode_string(DisplayServer.keyboard_get_label_from_physical(key))
		if printed != "" and _printable(printed):
			return printed
	return OS.get_keycode_string(key)


static func _printable(text: String) -> bool:
	if _drawn.is_empty():
		_drawn = PixelFont._letters()
	for i in text.length():
		if not _drawn.has(text[i]):
			return false
	return text != ""


# What the action is bound to now: what's in the input map, or the defaults before it's been filled.
static func current(id: String) -> Array:
	if not InputMap.has_action(id):
		return bindings(id)
	var out := []
	for event in InputMap.action_get_events(id):
		if event is InputEventKey:
			out.append({"key": event.physical_keycode})
		elif event is InputEventMouseButton:
			out.append({"mouse": event.button_index})
	return out


static func cap(id: String) -> String:
	var all := current(id)
	return label(all[0]) if not all.is_empty() else ""


static func part(id: String, hold := false) -> Dictionary:
	return {"key": ("Hold " if hold else "") + cap(id)}


# What hovering over an action says, with the keys it names as I have them now.
static func tip(id: String) -> String:
	for action in ACTIONS:
		if action["id"] != id:
			continue
		var words: String = action["tip"]
		for other in ACTIONS:
			words = words.replace("{%s}" % other["id"], cap(other["id"]))
		var all := current(id)
		return words.replace("{also}", (". %s does it too" % label(all[1])) if all.size() > 1 else "")
	return ""


# The four walk keys side by side, as WASD: joined with spaces if any of them is more than one character.
static func walk_caps() -> String:
	var caps := ["move_up", "move_left", "move_down", "move_right"].map(cap)
	var one := caps.all(func(c): return c.length() == 1)
	return (caps[0] + caps[1] + caps[2] + caps[3]) if one else " ".join(caps)


# Whether it's one of the Camera actions' keys: turning, zooming or names, which only look.
static func is_camera(event: InputEvent) -> bool:
	return event is InputEventKey and ACTIONS.any(func(action): return action["group"] == "Camera" and event.is_action(action["id"]))


static func action_for(event: InputEvent, places: Array) -> String:
	for action in ACTIONS:
		if action["heard"].any(func(place): return places.has(place)) and event.is_action(action["id"]):
			return action["id"]
	return ""
