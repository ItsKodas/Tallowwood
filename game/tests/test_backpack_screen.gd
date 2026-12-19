extends RefCounted

# E shows me and my backpack, C crafts, and stacks drag and fly between the hotbar and backpack, in the whole scene.

const SAM := "Sam"
const SMALLEST := Vector2i(1090, 617)


func _start(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(Plot.START) < 8.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	land.set_person(SAM, {"bar": [{"item": "wood", "count": 12}, {"item": "stone", "count": 4}] + Bag.empty(Things.BAR - 2), "pack": [{"item": "gravel", "count": 3}, {"item": "day_pack", "count": 1}] + Bag.empty(6)})
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	main.get_window().size = Vector2i(1280, 720)
	await tree.process_frame
	await tree.process_frame
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func _tell(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func _key(main: Main, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	main._hear_key(event)


func _frames(tree: SceneTree, many := 2) -> void:
	for i in many:
		await tree.process_frame


func test_tab_c_i_q_and_e(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	_key(main, KEY_TAB)
	await _frames(tree)
	t.ok(main.panel is PocketPanel and main.panel.column.visible, "Tab shows me")
	var room := Vector2(main.size.x, main.hud.top_of_bar())
	t.ok(main.panel.get_rect().get_center().distance_to(room / 2.0) <= 2.0, "in the middle: %s in %s" % [main.panel.get_rect(), room])
	_key(main, KEY_C)
	await _frames(tree)
	t.ok(main.panel is CraftPanel, "C crafts")
	_key(main, KEY_TAB)
	await _frames(tree)
	t.ok(main.panel is PocketPanel and main.panel.column.visible, "Tab goes back to me")
	_key(main, KEY_TAB)
	await _frames(tree)
	t.eq(main.panel, null, "and Tab again closes it")
	var turn := Iso.turn
	_key(main, KEY_E)
	await tree.create_timer(1.5).timeout
	t.ok(Iso.turn != turn and main.panel == null, "E turns the view")
	_key(main, KEY_Q)
	await tree.create_timer(1.5).timeout
	t.eq(Iso.turn, turn, "and Q turns it back")
	_key(main, KEY_I)
	await _frames(tree)
	t.ok(main.panel is PocketPanel and main.panel.column.visible, "and I shows me")
	await _end(tree, main, started[2])


func test_fits_the_smallest_window(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var window := main.get_window()
	var was := window.size
	land.set_person(SAM, {"back": "hiking_pack", "pack": range(16).map(func(_i): return {"item": "planks", "count": 20})})
	_tell(land)
	for size in [Vector2i(1280, 720), SMALLEST]:
		window.size = size
		for opens in [main.open_character, main.open_crafting]:
			opens.call()
			await _frames(tree, 3)
			var rect: Rect2 = main.panel.shown_rect() if main.panel is PocketPanel else main.panel.get_global_rect()
			var at := "%s on %dx%d" % [main.panel.get_class(), size.x, size.y]
			t.ok(Rect2(Vector2.ZERO, Vector2(main.get_viewport_rect().size.x, main.hud.top_of_bar())).encloses(rect), "above the hotbar: %s, %s" % [rect, at])
	window.size = was
	await _end(tree, main, started[2])


func test_the_column_is_narrow(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	main.open_character()
	await _frames(tree, 3)
	var me: CharacterPanel = main.panel.column
	# The whole row: the clothes, the portrait and the backpack.
	var worn: Control = me.back_slot.get_parent().get_parent()
	var wide := maxf(me.pack_row.get_combined_minimum_size().x, worn.get_combined_minimum_size().x)
	var edges := 28.0
	t.ok(me.get_combined_minimum_size().x <= wide + edges + 1.0, "no wider than the grid or the worn row: %s vs %s" % [me.get_combined_minimum_size().x, wide + edges])
	t.ok(me.get_combined_minimum_size().x < 360.0, "and narrow: %s" % me.get_combined_minimum_size().x)
	await _end(tree, main, started[2])


func test_clothes_stack_beside_me(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	main.open_character()
	await _frames(tree, 3)
	var me: CharacterPanel = main.panel.column
	var boxes := me.find_children("*", "WearSlot", true, false)
	t.eq(boxes.size(), 5, "five worn boxes")
	var portrait: Rect2 = me.find_children("*", "Portrait", true, false)[0].get_global_rect()
	var clothes := boxes.filter(func(box): return box != me.back_slot)
	t.eq(clothes.map(func(box): return box._caption), ["Hat", "Shirt", "Pants", "Boots"], "the four clothes, in order")
	var xs := {}
	var last := -INF
	var down := true
	for box in clothes:
		var rect: Rect2 = box.get_global_rect()
		xs[rect.position.x] = true
		down = down and rect.position.y >= last - 0.5
		last = rect.end.y
		t.ok(rect.end.x <= portrait.position.x + 0.5, "%s is left of me: %s, %s" % [box._caption, rect, portrait])
	t.eq(xs.size(), 1, "one above the other")
	t.ok(down, "each below the last")
	t.ok(me.back_slot.get_global_rect().position.x >= portrait.end.x - 0.5, "the backpack's right of me: %s, %s" % [me.back_slot.get_global_rect(), portrait])
	await _end(tree, main, started[2])


# The names and the hint show on hover, so the column has room for the clothes stacked beside me.
func test_names_and_the_hint_on_hover(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	land.set_person(SAM, {"back": "day_pack"})
	var look: Dictionary = land.state.people[SAM].look.duplicate()
	look.hat = "none"
	land.set_person(SAM, {"look": look})
	_tell(land)
	main.open_character()
	await _frames(tree, 3)
	var me: CharacterPanel = main.panel.column
	var boxes := me.find_children("*", "WearSlot", true, false)
	var tips: Array = boxes.map(func(box): return box.tooltip_text)
	t.eq(tips[0], "Hat", "an empty hat box just says Hat")
	for i in range(1, 4):
		t.ok(tips[i].begins_with(["", "Shirt: ", "Pants: ", "Boots: "][i]) and tips[i].length() > 7, "the name, then what it is: %s" % tips[i])
	t.ok(tips[4].begins_with("Backpack: Day pack, "), "the backpack's too: %s" % tips[4])
	for box in boxes:
		t.ok(box.get_combined_minimum_size().y <= box.cells.y * Pixels.of(box) + 0.5, "no caption under %s: %s" % [box.tooltip_text, box.get_combined_minimum_size()])
	var hint := "Drag things around. Hold Shift and click a stack to send it across."
	var said: Array = me.find_children("*", "PixelLabel", true, false).map(func(label): return label.text)
	t.ok(not said.has(hint), "the hint isn't in the column: %s" % [said])
	t.ok(me.pack_row.tooltip_text.contains(hint), "it's the grid's tooltip: %s" % me.pack_row.tooltip_text)
	me.pack_row._look_at(0)
	t.eq(me.pack_row.tooltip_text, "Gravel\n" + hint, "under a stack's name")
	await _end(tree, main, started[2])


func test_a_bigger_backpack_moves_nothing(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	land.set_person(SAM, {"back": "day_pack"})
	_tell(land)
	main.open_character()
	await _frames(tree, 3)
	var me: CharacterPanel = main.panel.column
	var grid := me.pack_row.get_global_rect().position
	var size := me.size
	land.set_person(SAM, {"back": "hiking_pack", "pack": range(16).map(func(_i): return Bag.empty(1)[0])})
	_tell(land)
	await _frames(tree, 3)
	t.eq(me.pack_row.slots.size(), 16, "the big one's on")
	t.eq([me.size, me.pack_row.get_global_rect().position], [size, grid], "nothing moved")
	await _end(tree, main, started[2])


func test_ctrl_click_sends_across(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	main.open_character()
	await _frames(tree)
	var me: CharacterPanel = main.panel.column
	me.pack_row.quick_clicked.emit(0)
	_tell(land)
	t.eq(Bag.count(land.state.people[SAM].bar, "gravel"), 3, "from the backpack to the hotbar")
	t.eq([main.drag.state, main.hud.bar.faded], ["gliding", 2], "flying there, on the host too")
	main.hud.bar.quick_clicked.emit(0)
	t.eq([Bag.count(land.state.people[SAM].pack, "wood"), main.hud.bar.faded], [12, -1], "a quick second one goes too, and the first picture's gone")
	await tree.create_timer(SlotDrag.GLIDE * 3.0).timeout
	main.hud.bar.quick_clicked.emit(0)
	_tell(land)
	t.eq(Bag.count(land.state.people[SAM].pack, "wood"), 12, "and back")
	await _end(tree, main, started[2])


func test_dragging_settles_where_it_is_dropped(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	main.open_character()
	await _frames(tree, 3)
	var me: CharacterPanel = main.panel.column
	main.drag.start("bar", main.hud.bar, 1)
	t.eq([main.drag.state, main.hud.bar.faded], ["dragging", 1], "picked up")
	main.drag.let_go(me.pack_row.global_rect_of(5).get_center())
	_tell(land)
	t.eq(land.state.people[SAM].pack[5], {"item": "stone", "count": 4}, "the host moved it")
	t.eq([main.drag.state, main.hud.bar.faded, me.pack_row.faded], ["gliding", -1, 5], "it lands, over the slot that already has it")
	await tree.create_timer(SlotDrag.GLIDE * 2.0).timeout
	t.eq([main.drag.state, me.pack_row.faded], ["", -1], "and then it's gone, on the host")
	main.drag.start("pack", me.pack_row, 5)
	main.drag.let_go(Vector2(-50.0, -50.0))
	t.eq(main.drag.state, "gliding", "dropped nowhere, it goes home")
	await tree.create_timer(SlotDrag.GLIDE * 2.0).timeout
	t.eq(main.drag.state, "", "")
	main.drag.start("pack", me.pack_row, 1)
	main.drag.let_go(me.back_slot.get_global_rect().get_center())
	_tell(land)
	t.eq([land.state.people[SAM].back, land.state.people[SAM].pack[1]], ["day_pack", {"item": "small_pack", "count": 1}], "onto the backpack slot, it's worn")
	await _end(tree, main, started[2])


func test_a_refused_drop_glides_home(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	main.open_character()
	await _frames(tree, 3)
	var me: CharacterPanel = main.panel.column
	main.drag.start("bar", main.hud.bar, 0)
	main.drag.let_go(me.back_slot.get_global_rect().get_center())
	t.eq(main.drag.state, "gliding", "wood can't be worn, so it goes home")
	land.set_person(SAM, {"pack": [{"item": "gravel", "count": 3}, {"item": "day_pack", "count": 1}] + range(6).map(func(_i): return {"item": "planks", "count": 1})})
	land.set_person(SAM, {"back": "day_pack", "pack": range(12).map(func(_i): return {"item": "planks", "count": 1})})
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[3] = {"item": "small_pack", "count": 1}
	land.set_person(SAM, {"bar": bar})
	_tell(land)
	await tree.create_timer(SlotDrag.GLIDE * 2.0).timeout
	main.drag.start("bar", main.hud.bar, 3)
	main.drag.let_go(me.back_slot.get_global_rect().get_center())
	await tree.create_timer(SlotDrag.GLIDE * 2.0).timeout
	t.eq([main.drag.state, land.state.people[SAM].back], ["", "day_pack"], "a smaller pack that won't fit glides home")
	await _end(tree, main, started[2])


func test_storage_takes_from_the_backpack(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(Plot.START) + Vector2i(1, 0), "turn": 0, "left": 0, "slots": Bag.empty(4)}})
	_tell(land)
	main.open_build(id)
	await _frames(tree)
	t.ok(main.panel is StoragePanel, "")
	main.panel.pack_row.clicked.emit(0, false)
	_tell(land)
	t.eq(Bag.count(land.state.builds[id].slots, "gravel"), 3, "clicked in from the backpack")
	await _end(tree, main, started[2])


func test_a_bigger_pack_worn_while_its_open_makes_room(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	main.get_window().size = SMALLEST
	main.open_character()
	await _frames(tree, 3)
	var me: CharacterPanel = main.panel.column
	land.set_person(SAM, {"back": "hiking_pack", "pack": land.state.people[SAM].pack + Bag.empty(8)})
	_tell(land)
	await _frames(tree, 4)
	var grid := me.pack_row.get_global_rect()
	t.eq(me.pack_row.slots.size(), 16, "")
	for label in me.find_children("*", "PixelLabel", true, false):
		t.ok(not label.get_global_rect().intersects(grid), "%s is clear of the slots" % label.text)
	t.ok(Rect2(Vector2.ZERO, Vector2(main.size.x, main.hud.top_of_bar())).encloses(me.get_global_rect()), "and it still fits")
	t.eq(me.title.text, "Hiking pack 2/16", "")
	await _end(tree, main, started[2])


# As if I'd joined someone else's game: the answer comes first, then the change at the host's next step.
func _held_on_a_client(main: Main, me: CharacterPanel) -> void:
	main.drag.start("bar", main.hud.bar, 1)
	main.drag._glide(me.pack_row.global_rect_of(5).get_center(), "held")
	main._drop_asks = 1
	Session.world = null
	main._hear_drop("carry_move", "")


func test_on_a_joined_client_it_waits_for_the_change(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	main.open_character()
	await _frames(tree, 3)
	var me: CharacterPanel = main.panel.column
	_held_on_a_client(main, me)
	t.eq([main.drag.state != "", main.drag.waits, main.hud.bar.faded], [true, true, 1], "answered, still held")
	main.drag.start("pack", me.pack_row, 0)
	t.eq([main.hud.bar.faded, me.pack_row.faded], [1, -1], "nothing else picked up meanwhile")
	land.request(SAM, "carry_move", {"from_list": "bar", "from": 1, "to_list": "pack", "to": 5, "item": "stone"})
	_tell(land)
	await tree.create_timer(SlotDrag.GLIDE * 2.0).timeout
	t.eq([main.drag.state, main.drag.waits, main.hud.bar.faded], ["", false, -1], "the change came, so it's gone")
	main.drag.start("pack", me.pack_row, 0)
	t.eq(main.drag.state, "dragging", "and the next one's fine")
	main.drag.settle()
	_held_on_a_client(main, me)
	await tree.create_timer(SlotDrag.WAIT + 0.3).timeout
	t.eq([main.drag.state, main.hud.bar.faded], ["", -1], "no change ever came, and it goes anyway")
	Session.world = land
	await _end(tree, main, started[2])


func test_onto_a_full_stack_it_goes_home(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[2] = {"item": "wood", "count": Bag.stack_of("wood")}
	land.set_person(SAM, {"bar": bar})
	_tell(land)
	await _frames(tree)
	main.drag.start("bar", main.hud.bar, 0)
	main.drag.let_go(main.hud.bar.global_rect_of(2).get_center())
	t.eq([main.drag.state, land.state.people[SAM].bar[0].count], ["gliding", 12], "")
	await tree.create_timer(SlotDrag.GLIDE * 2.0).timeout
	t.eq([main.drag.state, main.hud.bar.faded], ["", -1], "")
	await _end(tree, main, started[2])


func test_not_onto_the_spare_slots(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	land.set_person(SAM, {"pack": land.state.people[SAM].pack + Bag.empty(4)})
	_tell(land)
	main.open_character()
	await _frames(tree, 3)
	var me: CharacterPanel = main.panel.column
	main.drag.start("bar", main.hud.bar, 0)
	t.eq(main.drag.target_at(me.pack_row.global_rect_of(10).get_center()), {}, "past the small backpack's eight")
	t.eq(main.drag.target_at(me.pack_row.global_rect_of(7).get_center()).get("slot"), 7, "")
	main.drag.settle()
	main.empty()
	t.eq([main.drag.state, main._drop_asks, main.drag.targets.size()], ["", 0, 2], "leaving clears it all: the hotbar and Off hand are left")
	await _end(tree, main, started[2])


func test_a_lost_answer_doesnt_jam_it(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	main.open_character()
	await _frames(tree, 3)
	var me: CharacterPanel = main.panel.column
	main.drag.start("bar", main.hud.bar, 1)
	main._drop_asks = 1
	Session.world = null
	main.drag._glide(me.pack_row.global_rect_of(5).get_center(), "held")
	main.drag._give_up_later()
	await tree.create_timer(SlotDrag.GIVE_UP + 0.3).timeout
	t.eq([main.drag.state, main._drop_asks, main.hud.bar.faded], ["", 0, -1], "")
	Session.world = land
	main.drag.start("bar", main.hud.bar, 1)
	t.eq(main.drag.state, "dragging", "the next one works")
	main.drag.settle()
	await _end(tree, main, started[2])


func test_f_sits_on_a_bench_beside_me(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": Plot.anywhere("bench", Plot.START + Vector2(0.9, 0.0), 0).merged({"left": 0})})
	await _frames(tree)
	t.eq(main.hands.seat_beside(), id, "beside me")
	t.eq(main._what_now().slice(0, 4), [{"key": "F"}, {"words": "Sit down"}, {"key": "Tab"}, {"words": "Backpack"}], "the hint says so")
	_key(main, KEY_F)
	await _frames(tree, 4)
	t.eq(land.state.people[SAM].get("seat", {}).get("id", 0), id, "F sits me down")
	await _end(tree, main, started[2])


func test_shift_or_ctrl_click_sends_it_across(t):
	var row := SlotRow.new(4)
	Engine.get_main_loop().root.add_child(row)
	row.slots = [{"item": "wood", "count": 3}]
	var sent := []
	var clicks := []
	row.quick_clicked.connect(func(slot): sent.append(slot))
	row.clicked.connect(func(slot, is_right): clicks.append(slot))
	for held in [["shift"], ["ctrl"], []]:
		for down in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			event.position = row.rect_of(0).get_center()
			event.shift_pressed = "shift" in held
			event.ctrl_pressed = "ctrl" in held
			row._gui_input(event)
	t.eq([sent, clicks], [[0, 0], [0]], "Shift and Ctrl send it, a plain click's a click")
	row.free()
