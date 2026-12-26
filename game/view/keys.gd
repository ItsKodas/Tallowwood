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
	{"id": "turn", "group": "Hands", "name": "Turn", "tip": "Turn what you're placing. Hold it and slide the mouse to spin comforts, like benches. Tap {place_freely} to put comforts off the grid", "keys": [{"key": KEY_R}], "heard": [ON_FOOT, BUILD]},
	{"id": "place_freely", "group": "Hands", "name": "Place freely", "tip": "Tap it to put comforts, like benches, off the grid, and again to line them up", "keys": [{"key": KEY_SHIFT}], "heard": [ON_FOOT, BUILD]},
	{"id": "eat", "group": "Hands", "name": "Eat or drink", "tip": "Eat the food you've picked on the hotbar or the plate in your hands, or have a drink at a tap or a sink, or out of your water bottle", "keys": [{"key": KEY_T}], "heard": [ON_FOOT]},
	{"id": "stop", "group": "Hands", "name": "Stop", "tip": "Stop what you're doing", "keys": [{"key": KEY_X}], "heard": [ON_FOOT]},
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
	{"id": "off_hand", "group": "Hands", "name": "Off hand", "tip": "Pick the Off hand, beside the hotbar. Click on nothing with it to turn the flashlight on or off", "keys": [{"key": KEY_H}], "heard": [ON_FOOT, MAP]},
	{"id": "backpack", "group": "Panels", "name": "Backpack", "tip": "Your character and backpack{also}", "keys": [{"key": KEY_I}], "heard": [ON_FOOT]},
	{"id": "craft", "group": "Panels", "name": "Craft", "tip": "Craft, by hand or at a workbench beside you", "keys": [{"key": KEY_C}], "heard": [ON_FOOT]},
	{"id": "phone", "group": "Panels", "name": "Phone", "tip": "Your phone: order deliveries, ring people{also}", "keys": [{"key": KEY_TAB}, {"key": KEY_P}], "heard": [ON_FOOT]},
	{"id": "phone_back", "group": "Panels", "name": "Phone back", "tip": "Back one screen on the phone", "keys": [{"key": KEY_BACKSPACE}], "heard": [ON_FOOT]},
	{"id": "business", "group": "Panels", "name": "Business", "tip": "Run the business: what's sold, staff, the sign and the money", "keys": [{"key": KEY_Y}], "heard": [ON_FOOT]},
	{"id": "map", "group": "Panels", "name": "Map", "tip": "The big map", "keys": [{"key": KEY_M}], "heard": [ON_FOOT, MAP]},
	{"id": "build_mode", "group": "Panels", "name": "Build mode", "tip": "Build mode", "keys": [{"key": KEY_B}], "heard": [ON_FOOT, BUILD, MAP]},
	{"id": "sleep", "group": "Panels", "name": "Sleep", "tip": "Sleep, or have a nap by day", "keys": [{"key": KEY_Z}], "heard": [ON_FOOT]},
	{"id": "turn_left", "group": "Camera", "name": "Turn view left", "tip": "Turn the view", "keys": [{"key": KEY_Q}], "heard": [ON_FOOT, BUILD]},
	{"id": "turn_right", "group": "Camera", "name": "Turn view right", "tip": "Turn the view", "keys": [{"key": KEY_E}], "heard": [ON_FOOT, BUILD]},
	{"id": "zoom_out", "group": "Camera", "name": "Zoom out", "tip": "Zoom. Ctrl + scroll does it too", "keys": [{"key": KEY_MINUS}, {"key": KEY_KP_SUBTRACT}], "heard": [ON_FOOT, BUILD]},
	{"id": "zoom_in", "group": "Camera", "name": "Zoom in", "tip": "Zoom. Ctrl + scroll does it too", "keys": [{"key": KEY_EQUAL}, {"key": KEY_KP_ADD}], "heard": [ON_FOOT, BUILD]},
	{"id": "show_names", "group": "Camera", "name": "Show names", "tip": "Hold to see names", "keys": [{"key": KEY_N}], "heard": [ON_FOOT, BUILD]},
	{"id": "pan_up", "group": "Build mode", "name": "Pan up", "tip": "Walk me in build mode while Swap with walking, above, is on, as it is to start with. Off, these move the view", "keys": [{"key": KEY_UP}], "heard": [BUILD]},
	{"id": "pan_left", "group": "Build mode", "name": "Pan left", "tip": "Walk me in build mode while Swap with walking, above, is on, as it is to start with. Off, these move the view", "keys": [{"key": KEY_LEFT}], "heard": [BUILD]},
	{"id": "pan_down", "group": "Build mode", "name": "Pan down", "tip": "Walk me in build mode while Swap with walking, above, is on, as it is to start with. Off, these move the view", "keys": [{"key": KEY_DOWN}], "heard": [BUILD]},
	{"id": "pan_right", "group": "Build mode", "name": "Pan right", "tip": "Walk me in build mode while Swap with walking, above, is on, as it is to start with. Off, these move the view", "keys": [{"key": KEY_RIGHT}], "heard": [BUILD]},
	{"id": "back_to_me", "group": "Build mode", "name": "Back to me", "tip": "Bring the view back to me", "keys": [{"key": KEY_SPACE}], "heard": [BUILD]},
	{"id": "top_down", "group": "Build mode", "name": "Top-down", "tip": "Look straight down", "keys": [{"key": KEY_V}], "heard": [BUILD]},
	{"id": "next_kind", "group": "Build mode", "name": "Next kind", "tip": "Switch to the next kind of thing to put down", "keys": [{"key": KEY_TAB}], "heard": [BUILD]},
	{"id": "delete_picked", "group": "Build mode", "name": "Take down what's picked", "tip": "Cancel the plans that are selected, and take down what's built", "keys": [{"key": KEY_DELETE}], "heard": [BUILD]},
]

# Pairs that may share a key. Walk and Place freely are both Shift, held for different things. Phone back is only heard with
# the phone open, and Undo a string only while hanging one, which the phone being open stops.
const SHARED := [["walk", "place_freely"], ["undo_string", "phone_back"]]
# The keys nobody can bind: Esc, Enter, the keypad's Enter, the backtick, and the modifiers.
const FIXED := [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_QUOTELEFT, KEY_CTRL, KEY_ALT, KEY_META]
const BINDABLE_BUTTONS := [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]
const FIXED_SAY := "That key's fixed"
# 2: Tab moved from the backpack to the phone. A file from before is read as it would have been then (_from_before_tab).
# 3: the Off hand moved from 0 to H, and the Flashlight key went: a click with the Off hand turns it on (_from_before_h).
# 4: Business took Y (_from_before_y).
# 5: Build mode moved from B to R, the backpack from I to B, and Turn from R to T (_from_before_r).
# 6: Turn back on R, build mode on B, and the backpack on T (_from_before_t).
# 7: the backpack back on I (_from_before_i).
# 8: Next kind moved from C to Tab, which was Plan / Build's before that went (_from_before_next_kind).
# 9: Eat or drink took T (_from_before_eat).
const VERSION := 9
# Actions there used to be. What a file up to this version says for them is dropped. A later build's file may have brought
# one back, so it's kept for that.
const RETIRED := ["flashlight", "plan_build"]

static var kept_in := "user://keys.cfg"
# Swap with walking: in build mode the walking keys move the view and the Pan keys walk. Nothing else changes. On for
# anyone who never set it.
const SWAP_DEFAULT := true
static var build_swap := SWAP_DEFAULT
# Bumped whenever a binding changes, so a screen showing them knows to redraw.
static var version := 0
# Whether keys.cfg itself said anything about build_swap.
static var _swap_kept := false
# The version the file said it was, if a later build wrote it.
static var _file_version := 0
# Which actions the file had keys for: {id: true}. Only changed keys are written, so these are the player's own, even one that
# matches a later default.
static var _chosen := {}
static var _drawn := {}
# What I have now: id -> [main, spare?]. Anything I'm not holding is still at its default.
static var _now := {}
# Entries in keys.cfg I don't know (from a later build): kept, and written back.
static var _unknown := {}


# Puts every action into the input map with the keys I have for it, after reading what I kept.
static func start(path := kept_in) -> void:
	_now.clear()
	_unknown.clear()
	build_swap = SWAP_DEFAULT
	_swap_kept = false
	_file_version = 0
	_chosen = {}
	for action in ACTIONS:
		_now[action["id"]] = action["keys"].duplicate(true)
	load_from(path)
	for action in ACTIONS:
		_register(action["id"])
	version += 1


# Every change to a binding ends here: into the input map, a new version, and onto disk.
static func _changed(ids: Array) -> void:
	for id in ids:
		_register(id)
		_unknown.erase(id)
	version += 1
	save()


static func _register(id: String) -> void:
	if not InputMap.has_action(id):
		InputMap.add_action(id)
	InputMap.action_erase_events(id)
	for binding in bindings(id):
		InputMap.action_add_event(id, event_for(binding))


static func bindings(id: String) -> Array:
	if _now.has(id):
		return _now[id].duplicate(true)
	return defaults(id).duplicate(true)


static func defaults(id: String) -> Array:
	for action in ACTIONS:
		if action["id"] == id:
			return action["keys"]
	return []


static func _heard(id: String) -> Array:
	for action in ACTIONS:
		if action["id"] == id:
			return action["heard"]
	return []


# Whether two actions can both be listening at once, so one key for both would be a clash.
static func heard_together(a: String, b: String) -> bool:
	if a == b:
		return false
	for pair in SHARED:
		if pair.has(a) and pair.has(b):
			return false
	return _heard(a).any(func(place): return _heard(b).has(place))


# The binding for a press I can use, rebuilt from the physical key alone. Anything else is {}.
static func binding_from(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return {}
		var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if code == KEY_NONE or FIXED.has(code):
			return {}
		return {"key": code}
	if event is InputEventMouseButton:
		if event.pressed and BINDABLE_BUTTONS.has(event.button_index):
			return {"mouse": event.button_index}
	return {}


# Why a press can't be used, or "" if it can (or it isn't a press at all).
static func refusal(event: InputEvent) -> String:
	if event is InputEventKey and event.pressed and not event.echo:
		var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		return FIXED_SAY if FIXED.has(code) else ""
	if event is InputEventMouseButton and event.pressed and not BINDABLE_BUTTONS.has(event.button_index):
		return FIXED_SAY
	return ""


static func _same(a: Dictionary, b: Dictionary) -> bool:
	return not a.is_empty() and a.keys() == b.keys() and a.values() == b.values()


static func _holds(id: String, binding: Dictionary) -> bool:
	return bindings(id).any(func(have): return _same(have, binding))


# Whether this key on this action would share a key with something heard at the same time.
static func _clashes_with_any(id: String, binding: Dictionary) -> bool:
	for action in ACTIONS:
		var other: String = action["id"]
		if heard_together(id, other) and _holds(other, binding):
			return true
	return false


# Puts binding on id's main (slot 0) or spare (slot 1). Whoever has it already is moved if that's clean, else both are marked.
static func give(id: String, slot: int, binding: Dictionary) -> Dictionary:
	var moved: Array[String] = []
	var clashing: Array[String] = []
	var out := {"moved": moved, "clashing": clashing}
	if not _valid(binding) or not _now.has(id):
		return out
	var mine: Array = _now[id]
	slot = clampi(slot, 0, 1)
	var old: Dictionary = mine[slot] if slot < mine.size() else {}
	# Already mine, in the other slot: the two just trade places.
	var other_slot := 1 - slot
	if other_slot < mine.size() and _same(mine[other_slot], binding):
		if slot >= mine.size():
			return out
		mine[other_slot] = old
		mine[slot] = binding
		_changed([id])
		return out
	if slot < mine.size():
		mine[slot] = binding
	else:
		mine.append(binding)
	var touched: Array[String] = [id]
	for action in ACTIONS:
		var other: String = action["id"]
		if other == id or not heard_together(id, other) or not _holds(other, binding):
			continue
		var theirs: Array = _now[other]
		if theirs.size() > 1 and _same(theirs[1], binding):
			theirs.remove_at(1)
			moved.append(other)
			touched.append(other)
		elif not old.is_empty() and not _holds(other, old) and not _clashes_with_any(other, old):
			theirs[0] = old
			moved.append(other)
			touched.append(other)
		else:
			if not clashing.has(id):
				clashing.append(id)
			clashing.append(other)
	_changed(touched)
	return out


# Lets go of the spare, if there is one. The main stays.
static func clear_spare(id: String) -> void:
	if _now.has(id) and _now[id].size() > 1:
		_now[id].remove_at(1)
		_changed([id])


# Every pair heard together that shares a key, each once, sorted.
static func clashes() -> Array:
	var found := []
	for i in ACTIONS.size():
		for j in range(i + 1, ACTIONS.size()):
			var a: String = ACTIONS[i]["id"]
			var b: String = ACTIONS[j]["id"]
			if heard_together(a, b) and bindings(a).any(func(binding): return _holds(b, binding)):
				found.append([a, b] if a < b else [b, a])
	found.sort()
	return found


# Puts these back to their defaults. Nobody else moves, so a clash may show up; that's marked, not fixed.
static func reset(ids: Array) -> void:
	for id in ids:
		if _now.has(id):
			_now[id] = defaults(id).duplicate(true)
	_changed(ids.filter(func(id): return _now.has(id)))


static func reset_all() -> void:
	reset(ACTIONS.map(func(action): return action["id"]))


static func _valid(binding) -> bool:
	if not binding is Dictionary or binding.size() != 1:
		return false
	if binding.has("key"):
		return binding["key"] is int and binding["key"] > 0 and binding["key"] <= KEY_CODE_MASK and not FIXED.has(binding["key"])
	if binding.has("mouse"):
		return binding["mouse"] is int and BINDABLE_BUTTONS.has(binding["mouse"])
	return false


# One or two keys, or none, as when something was left without one so that nothing clashed.
static func _usable(value) -> bool:
	if not value is Array or value.size() > 2:
		return false
	if not value.all(_valid):
		return false
	return value.size() < 2 or not _same(value[0], value[1])


# Reads keys.cfg. Anything I can't make sense of is left at its default, and what I don't know is kept for save().
static func load_from(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var file := ConfigFile.new()
	if file.load(path) != OK or not file.has_section("keys"):
		return
	var written = file.get_value("keys", "version", 0)
	_file_version = written if written is int else 0
	for entry in file.get_section_keys("keys"):
		var value = file.get_value("keys", entry)
		if entry == "version":
			continue
		if entry == "build_swap":
			if value is bool:
				build_swap = value
				_swap_kept = true
		elif entry in RETIRED and _file_version <= VERSION:
			continue
		elif _now.has(entry):
			if _usable(value):
				_now[entry] = value.duplicate(true)
				_chosen[entry] = true
			elif _file_version > VERSION:
				# A later build may know what this means. I keep it as it was.
				_unknown[entry] = value
		else:
			_unknown[entry] = value
	# Nothing was on T by itself then, so it's out of the way while the older moves are made.
	if _file_version < 9 and not _chosen.has("eat"):
		_now["eat"] = []
	if _file_version < 2:
		_from_before_tab()
	if _file_version < 3:
		_from_before_h()
	if _file_version < 4:
		_from_before_y()
	if _file_version < 5:
		_from_before_r()
	if _file_version < 6:
		_from_before_t()
	if _file_version < 7:
		_from_before_i()
	if _file_version < 8:
		_from_before_next_kind()
	if _file_version < 9:
		_from_before_eat()


# Before version 2, Tab and I were the backpack's and P the phone's. Only changed keys were written, so a backpack or
# phone not in the file takes the new defaults. If Tab was kept on the backpack, or given to anything else heard with the
# phone, it stays where it was set, and the phone stays on P alone, so Tab isn't on both. A phone that was changed is left
# as it was set.
static func _from_before_tab() -> void:
	if _now["phone"] != defaults("phone"):
		return
	var tab := {"key": KEY_TAB}
	if ACTIONS.any(func(action): return heard_together("phone", action["id"]) and _holds(action["id"], tab)):
		_now["phone"] = [{"key": KEY_P}]


# Before version 3, the Off hand was 0 and H was the flashlight's. An Off hand not in the file takes H, unless something
# else heard with it was given H, which keeps it, and then the Off hand stays on 0. An Off hand that was changed is left as
# it was set.
static func _from_before_h() -> void:
	if _now["off_hand"] != defaults("off_hand"):
		return
	var h := {"key": KEY_H}
	if ACTIONS.any(func(action): return heard_together("off_hand", action["id"]) and _holds(action["id"], h)):
		_now["off_hand"] = [{"key": KEY_0}]


# Before version 4, Y was free, and Business is new on it. A Business not in the file takes Y, unless something else heard with
# it was given Y, which keeps it, and then Business is left with no key (Settings shows it unset, and the road sign's F still
# opens it). A Business that was changed is left as it was set.
static func _from_before_y() -> void:
	if _now["business"] != defaults("business"):
		return
	var y := {"key": KEY_Y}
	if ACTIONS.any(func(action): return heard_together("business", action["id"]) and _holds(action["id"], y)):
		_now["business"] = []


# Before version 5, Turn was R, Build mode B and the backpack I. Each one not in the file takes its new key, in that order,
# unless something else heard with it already holds that key, and then it stays on its old one. So a Turn kept on R keeps
# Build mode on B, and that keeps the backpack on I. One that was changed is left as it was set.
const _MOVED_IN_5 := [["turn", KEY_R], ["build_mode", KEY_B], ["backpack", KEY_I]]
# Version 5's keys, for what moved in 6. A file from before 5 that kept its own keys has them still, as only changes are
# written.
const _MOVED_IN_6 := [["turn", KEY_T], ["build_mode", KEY_R], ["backpack", KEY_B]]


static func _from_before_r() -> void:
	_keep_clear_of(_MOVED_IN_5)


# Before version 6, Turn was T, build mode R and the backpack B. Each takes another's old key, so they move together: those
# still at their defaults all keep their old keys if anything else heard with one of them holds its new one.
static func _from_before_t() -> void:
	var moving := _MOVED_IN_6.filter(func(moved: Array) -> bool: return _is_untouched(moved[0]))
	var ids := moving.map(func(moved: Array) -> String: return moved[0])
	for moved: Array in moving:
		var id: String = moved[0]
		var new_key: Dictionary = defaults(id)[0]
		if ACTIONS.any(func(action): return not action["id"] in ids and heard_together(id, action["id"]) and _holds(action["id"], new_key)):
			for kept: Array in moving:
				_now[kept[0]] = [{"key": kept[1]}]
			return


# Before version 7, the backpack was T. One not in the file takes I, unless something else heard with it was given I, and then
# it stays on T.
static func _from_before_i() -> void:
	_keep_clear_of([["backpack", KEY_T]])


# Before version 8, Next kind was C. One not in the file takes Tab, unless something else heard with it was given Tab, and then
# it stays on C.
static func _from_before_next_kind() -> void:
	_keep_clear_of([["next_kind", KEY_C]])


# Before version 9 there was no Eat or drink. It takes T, unless something else heard with it was given T, and then it's left with no key.
static func _from_before_eat() -> void:
	if not _chosen.has("eat") and not ACTIONS.any(func(action): return action["id"] != "eat" and heard_together("eat", action["id"]) and _holds(action["id"], defaults("eat")[0])):
		_now["eat"] = defaults("eat")


# Never changed by the player, nor by an older file's move.
static func _is_untouched(id: String) -> bool:
	return not _chosen.has(id) and _now[id] == defaults(id)


static func _keep_clear_of(moves: Array) -> void:
	for moved: Array in moves:
		var id: String = moved[0]
		if not _is_untouched(id):
			continue
		var new_key: Dictionary = defaults(id)[0]
		if ACTIONS.any(func(action): return action["id"] != id and heard_together(id, action["id"]) and _holds(action["id"], new_key)):
			_now[id] = [{"key": moved[1]}]


# Writes only the actions that aren't at their defaults, and the entries I didn't know.
static func save(path := kept_in) -> void:
	var file := ConfigFile.new()
	file.set_value("keys", "version", maxi(VERSION, _file_version))
	if build_swap != SWAP_DEFAULT or _swap_kept:
		file.set_value("keys", "build_swap", build_swap)
		_swap_kept = true
	for action in ACTIONS:
		var id: String = action["id"]
		if _now.has(id) and _now[id] != action["keys"]:
			file.set_value("keys", id, _now[id])
	for entry in _unknown:
		file.set_value("keys", entry, _unknown[entry])
	file.save(path)


# Turns Swap with walking on or off, and keeps it.
static func set_build_swap(on: bool) -> void:
	build_swap = on
	_swap_kept = true
	version += 1
	save()


# Build mode used to keep its Camera keys choice in the view file. Copied over once, if keys.cfg hasn't one: WASD there
# (WASD moved the view and the arrows walked) is the swap on.
static func load_build_swap_from_view(settings_path: String) -> void:
	if _swap_kept:
		return
	var was: Variant = ViewSettings.load_camera_keys(settings_path)
	if was == null:
		return
	build_swap = was
	_swap_kept = true
	version += 1
	save()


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
		KEY_UP: "Up", KEY_DOWN: "Down", KEY_LEFT: "Left", KEY_RIGHT: "Right"}
	# What's printed on these differs by keyboard. Where I can't tell, the US marks, never their names.
	var marks := {KEY_MINUS: "-", KEY_EQUAL: "="}
	if named.has(key):
		return named[key]
	if key >= KEY_0 and key <= KEY_9:
		return str(key - KEY_0)
	if key >= KEY_KP_0 and key <= KEY_KP_9:
		return "Num%d" % (key - KEY_KP_0)
	# The letter printed on this keyboard's key, if the pixel font can draw it. Else the US name.
	if DisplayServer.get_name() != "headless":
		var code := DisplayServer.keyboard_get_label_from_physical(key)
		# A mark's code is the character itself, as get_keycode_string would spell out its name.
		var printed := char(code) if marks.has(key) and code > KEY_SPACE and code < KEY_SPECIAL else OS.get_keycode_string(code)
		if printed != "" and _printable(printed):
			return printed
	return marks.get(key, OS.get_keycode_string(key))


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
