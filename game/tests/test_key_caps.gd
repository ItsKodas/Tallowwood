extends "res://tests/build_main.gd"

# Key caps and words that name keys say the keys I have now, and the host's sim never names one.


# Puts one key on an action in the input map. Keys.start() puts every default back.
func _bind(id: String, key: Key) -> void:
	InputMap.action_erase_events(id)
	InputMap.action_add_event(id, Keys.event_for({"key": key}))


func _buttons(of: Node, found := []) -> Array:
	if of is ChunkyButton:
		found.append(of)
	for child in of.get_children():
		_buttons(child, found)
	return found


func _with_words(of: Node, words: String) -> ChunkyButton:
	for button in _buttons(of):
		if button.parts.any(func(part): return part.get("words", "") == words):
			return button
	return null


func _hands() -> Array:
	var folks := Folks.new()
	folks.spot = Vector2(18.5, 13.5)
	var parts := [PixelScreen.new(), WildLand.new(), Houses.new()]
	return [Hands.new(folks, parts[0], parts[1], parts[2]), folks] + parts


func test_caps_follow_a_rebind(t):
	await open_main()
	_bind("sleep", KEY_L)
	_bind("craft", KEY_K)
	_bind("delete_picked", KEY_J)
	Session.state.people[Session.me].asleep = true
	var asleep: Array = main._what_now()
	Session.state.people[Session.me].asleep = false
	var panel := CharacterPanel.new(main.folks)
	main.add_child(panel)
	await frames()
	var crafting := _with_words(panel, "Crafting")
	var caps: Array = crafting.parts.duplicate() if crafting != null else []
	var found := crafting != null
	var clearing := Hands.clear_dead()
	var described := Selection.describe(Selection.to_clear(Session.state, Session.me, Selection.of_box(Session.state, Rect2i()), false))
	panel.free()
	Keys.start()
	t.ok(asleep.has({"key": "L"}), "the hint for getting up says my Sleep key")
	t.ok(found and caps.has({"key": "K"}), "the Crafting button says my Craft key: %s" % str(caps))
	t.ok(clearing.ends_with("then J"), "clearing a dead crop says my take-down key: %s" % clearing)
	t.ok(described.contains("for J"), "and so does the note by the pointer: %s" % described)
	close_main()


func test_hold_f_follows(t):
	_bind("use_facing", KEY_G)
	var parts := Keys.part("use_facing", true)
	Keys.start()
	t.eq(parts, {"key": "Hold G"}, "")
	t.eq(Keys.part("use_facing", true), {"key": "Hold F"}, "and back to F")


func test_the_storage_panel_says_hold_my_key(t):
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(20, 20), "turn": 0, "left": 0, "slots": Bag.empty(Things.BUILDS.crate.slots)}})
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	_bind("use_facing", KEY_G)
	var panel := StoragePanel.new(id)
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(panel)
	await tree.process_frame
	var put := _with_words(panel, "Put in what matches")
	var caps: Array = put.parts.duplicate() if put != null else []
	panel.free()
	Keys.start()
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
	t.ok(caps.has({"key": "Hold G"}), "the put-matching button says Hold G")


func test_prose_follows(t):
	_bind("build_mode", KEY_K)
	_bind("sleep", KEY_L)
	var clear := Hands.clear_dead()
	var dig := Hands.dig_it_up()
	var tired := Tiredness.words(26.5)
	var map_words := MapView.key()
	Keys.start()
	t.ok(clear.contains("press K"), "clearing a dead crop says K: %s" % clear)
	t.ok(dig.contains("press K, click it, then Del"), "digging up says K: %s" % dig)
	t.eq(tired, "You're about to pass out! Press L to sleep", "the warning at 26.5")
	t.ok(map_words.contains("K for build mode"), "the map's words say K")
	t.ok(MapView.key().begins_with("M or Esc"), "by default the map says M or Esc")
	t.ok(MapView.key().contains("WASD to look around"), "and WASD")
	t.eq(Hands.clear_dead(), "To clear it, press B, click it, then Del", "back to B")


func test_friend_reads_own_key_for_dead_crop(t):
	var made := _hands()
	var hands: Hands = made[0]
	var heard := []
	hands.said.connect(func(text: String) -> void: heard.append(text))
	_bind("build_mode", KEY_K)
	hands.hear_answer(Farming.DEAD)
	Keys.start()
	t.eq(heard.size(), 1, "told once")
	t.ok(heard.size() == 1 and heard[0].begins_with(Farming.DEAD) and heard[0].ends_with("press K, click it, then Del."), "with my key: %s" % str(heard))
	t.eq(Farming.DEAD, "It's dead.", "and the host only says it's dead")
	for part in made.slice(1):
		if part is Node:
			part.free()
	made[0].free()


func test_numpad_digits_are_labelled(t):
	t.eq(Keys.label({"key": KEY_KP_0}), "Num0", "")
	t.eq(Keys.label({"key": KEY_KP_9}), "Num9", "")
	t.eq(Keys.label({"key": KEY_KP_5}), "Num5", "")


func test_tips_name_the_keys_i_have(t):
	_bind("walk", KEY_V)
	_bind("place_freely", KEY_V)
	var jog := Keys.tip("move_up")
	var turn := Keys.tip("turn")
	InputMap.action_erase_events("phone")
	InputMap.action_add_event("phone", Keys.event_for({"key": KEY_TAB}))
	var also := Keys.tip("phone")
	Keys.start()
	t.eq(jog, "Jog. Hold V to walk", "")
	t.ok(turn.contains("Hold V to put"), turn)
	t.eq(also, "Your phone: order deliveries, run the business, ring people", "one key left on it, so nothing more said")
	t.eq(Keys.tip("phone"), "Your phone: order deliveries, run the business, ring people. P does it too", "by default Tab and P")
	t.eq(Keys.tip("backpack"), "Your character and backpack", "and I alone for the backpack")
	for action in Keys.ACTIONS:
		var words := Keys.tip(action["id"])
		t.ok(not words.contains("{") and words != "", "%s reads plainly: %s" % [action["id"], words])


func test_no_key_names_in_sim(t):
	var named := RegEx.create_from_string("\\b(press|hold|Press|Hold) [A-Z]\\b")
	var caps := RegEx.create_from_string("\\{\"key\": (\"[^\"]*\"|Keys\\.[a-z_]+\\([^)]*\\))\\}")
	for folder in ["res://sim", "res://net"]:
		for file in _gd_files(folder):
			var text := FileAccess.get_file_as_string(file)
			t.ok(named.search(text) == null, "%s names no key in words" % file)
			t.ok(caps.search(text) == null, "%s has no key cap" % file)


func _gd_files(folder: String) -> Array:
	var out := []
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".gd"):
			out.append(folder.path_join(name))
	for name in DirAccess.get_directories_at(folder):
		out += _gd_files(folder.path_join(name))
	return out


func _empty_clear() -> Dictionary:
	return {"unplan": false, "mine": 0, "marks": {"ids": [], "ats": []}, "unmarks": {"ids": [], "ats": []}, "friends": 0, "jobs": [], "at_once": 0}


func test_hotbar_flashlight_and_delete_follow(t):
	await open_main()
	_bind("flashlight", KEY_Y)
	_bind("hotbar_3", KEY_T)
	_bind("delete_picked", KEY_BACKSPACE)
	Keys.version += 1
	var hud: Hud = main.hud
	hud.show_state(Session.state, Session.me, 0)
	hud._show_off_hand({"off_hand": "flashlight", "plates": []}, false)
	var numbers: Array = hud.bar.keys.duplicate()
	var light: Array = hud.off_hand.keys.duplicate()
	var marked := _empty_clear()
	marked.marks.ids = [1]
	var said := Selection.describe(marked)
	var nothing := Selection.describe(_empty_clear())
	Keys.start()
	hud.show_state(Session.state, Session.me, 0)
	t.eq(numbers[2], "T", "hotbar 3's corner says my key")
	t.eq(numbers[0], "1", "and the others stay")
	t.eq(light, ["0 Y"], "the off hand says my Off hand key and my Flashlight key")
	t.eq(hud.bar.keys[2], "3", "and back to 3 once the keys are put back")
	t.ok(said.begins_with("Backspace: "), "the delete note says my key: %s" % said)
	t.eq(nothing, "Nothing here for Backspace", "so does the empty note")
	close_main()


func test_caps_built_once_follow_a_rebind_while_alive(t):
	await open_main()
	var hud: Hud = main.hud
	hud.show_state(Session.state, Session.me, 0)
	var tray := BuildTray.new(Node.new(), func(_what): return 0)
	main.add_child(tray)
	await frames()
	_bind("phone", KEY_O)
	_bind("plan_build", KEY_BACKSPACE)
	_bind("top_down", KEY_U)
	Keys.version += 1
	hud.show_state(Session.state, Session.me, 0)
	await frames()
	var phone: Array = hud._pages.parts.duplicate()
	var flip: Array = tray._flips[0].parts.duplicate()
	var top: Array = tray._top_downs[0].parts.duplicate()
	var tip: String = tray._sides[true][0].tooltip_text
	Keys.start()
	hud.show_state(Session.state, Session.me, 0)
	await frames()
	t.ok(phone.has({"key": "O"}), "the Phone button says my key: %s" % str(phone))
	t.eq(flip, [{"key": "Backspace"}], "the flip cap says my key")
	t.ok(top.has({"key": "U"}), "the Top-down cap says my key")
	t.ok(tip.contains("Backspace"), "the side tooltip says my key: %s" % tip)
	t.ok(hud._pages.parts.has({"key": "Tab"}), "and the Phone button goes back")
	t.eq(tray._flips[0].parts, [{"key": "Tab"}], "and so does the flip")
	tray.free()
	close_main()
