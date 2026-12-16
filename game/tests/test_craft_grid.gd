extends RefCounted

# What C opens: a picture for everything that can be made, the picked one big beside them with what it needs, and one
# button that makes as many as asked. In the whole scene, as it's played.

const SAM := "Sam"
const SMALLEST := Vector2i(1090, 617)
const BENCH_AT := Vector2i(23, 5)
# Beside the bench, and well away from it.
const BESIDE := Vector2(22.4, 4.4)
const AWAY := Vector2(16.5, 9.5)


func _start(tree: SceneTree, bar: Array, spot := BESIDE, with_bench := true) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, spot)
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(Plot.START) < 10.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	var bench := 0
	if with_bench:
		bench = land.state.next_id
		land.change({"do": "build", "id": bench, "build": {"what": "workbench", "cell": BENCH_AT, "turn": 0, "left": 0}})
	land.set_person(SAM, {"bar": bar + Bag.empty(Things.BAR - bar.size()), "pack": Bag.empty(8)})
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(spot, 0.0)
	main.get_window().size = Vector2i(1280, 720)
	await _frames(tree)
	return [land, main, was, bench]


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


func _frames(tree: SceneTree, many := 3) -> void:
	for i in many:
		await tree.process_frame


func _open(tree: SceneTree, main: Main) -> CraftPanel:
	main.open_crafting()
	await _frames(tree)
	return main.panel


func _words(button: ChunkyButton) -> String:
	return " ".join(button.parts.filter(func(part): return part.has("words")).map(func(part): return part.words))


func test_every_recipe_has_a_square(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 12}])
	var panel := await _open(tree, started[1])
	var items: Array = panel.squares.keys()
	items.sort()
	var recipes: Array = Things.RECIPES.keys()
	recipes.sort()
	t.eq(items, recipes, "one square each")
	for item in panel.squares:
		var square: CraftPanel.Square = panel.squares[item]
		t.ok(square.is_visible_in_tree() and square.size.x > 10.0, "%s shows" % item)
	t.eq(panel.squares.keys().slice(0, 2), ["sticks", "gravel"], "what's made by hand comes first")
	await _end(tree, started[1], started[2])


func test_the_first_pick_is_something_i_can_make(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "stone", "count": 4}], AWAY)
	var panel := await _open(tree, started[1])
	t.eq(panel.picked, "gravel", "sticks need wood, which I haven't got")
	panel.pick("hoe")
	panel.refresh()
	t.eq(panel.picked, "hoe", "and what I pick stays")
	await _end(tree, started[1], started[2])
	started = await _start(tree, [], AWAY)
	panel = await _open(tree, started[1])
	t.eq(panel.picked, panel.squares.keys()[0], "with nothing to make anything, the first")
	await _end(tree, started[1], started[2])


func test_bench_squares_are_greyed_away_from_a_bench(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 12}, {"item": "stone", "count": 4}], AWAY)
	var panel := await _open(tree, started[1])
	for item in Things.RECIPES:
		t.eq(panel.squares[item].is_greyed, not Making.is_by_hand(item), "%s away from the bench" % item)
	panel.pick("planks")
	await _frames(tree)
	t.eq([panel.note.text, panel.note.is_visible_in_tree()], ["Stand by a workbench to make this", true], "")
	t.ok(panel.make_button.disabled and not panel.make_button.is_visible_in_tree(), "can't make it here")
	var queue_at := panel.my_queue.get_global_rect()
	panel.pick("sticks")
	await _frames(tree)
	t.ok(not panel.make_button.disabled and panel.make_button.is_visible_in_tree(), "but sticks, yes")
	t.ok(not panel.note.visible, "and no note")
	t.eq(panel.my_queue.get_global_rect(), queue_at, "and what's under it stays put")
	await _end(tree, started[1], started[2])
	started = await _start(tree, [{"item": "wood", "count": 12}, {"item": "stone", "count": 4}], BESIDE)
	panel = await _open(tree, started[1])
	for item in Things.RECIPES:
		t.eq(panel.squares[item].is_greyed, item == "wood", "%s beside it, and there aren't any planks for wood" % item)
	await _end(tree, started[1], started[2])


func test_short_of_something_greys_it(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 1}, {"item": "stone", "count": 1}])
	var land: Homestead = started[0]
	var panel := await _open(tree, started[1])
	t.eq([panel.squares.gravel.is_greyed, panel.squares.hoe.is_greyed, panel.squares.sticks.is_greyed], [true, true, false], "gravel takes 2 stone, a hoe 2 wood")
	panel.pick("gravel")
	t.ok(panel.make_button.disabled, "")
	land.set_person(SAM, {"bar": [{"item": "wood", "count": 2}, {"item": "stone", "count": 2}] + Bag.empty(Things.BAR - 2)})
	_tell(land)
	panel.refresh()
	t.eq([panel.squares.gravel.is_greyed, panel.squares.hoe.is_greyed], [false, false], "and with enough, they aren't")
	t.ok(not panel.make_button.disabled, "")
	await _end(tree, started[1], started[2])


func test_the_needs_counts(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 12}, {"item": "stone", "count": 1}, {"item": "planks", "count": 7}])
	var panel := await _open(tree, started[1])
	panel.pick("hoe")
	t.eq(panel.name_label.text, "Hoe", "")
	t.eq(panel.have.text, "You have 0", "")
	t.eq(panel.shown_needs(), [["2 wood", "12 here", true], ["1 stone", "1 here", true]], "each, and how many are here")
	t.eq(panel.makes.text, "Makes 1 hoe", "")
	panel.pick("gravel")
	t.eq(panel.shown_needs(), [["2 stone", "1 here", false]], "not enough for one")
	t.eq(panel.need_rows[0].here.color, CraftPanel.SHORT, "so it's red")
	t.eq(panel.makes.text, "Makes 3 gravel", "")
	panel.pick("planks")
	t.eq(panel.have.text, "You have 7", "")
	t.eq(panel.need_rows[0].here.color, CraftPanel.ENOUGH, "green with enough")
	await _end(tree, started[1], started[2])


func test_most_sets_the_amount(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 13}, {"item": "stone", "count": 30}])
	var panel := await _open(tree, started[1])
	panel.pick("planks")
	panel.most_button.pressed.emit()
	t.eq(panel.many, 13, "one lot for each wood")
	panel.pick("hoe")
	panel.most_button.pressed.emit()
	t.eq(panel.many, 6, "the wood runs out first")
	panel.pick("wood")
	panel.most_button.pressed.emit()
	t.eq(panel.many, 1, "no planks, so 1")
	panel.pick("gravel")
	panel.most_button.pressed.emit()
	t.eq(panel.many, 15, "")
	panel.pick("sticks")
	panel.most_button.pressed.emit()
	t.eq(panel.many, 13, "")
	await _end(tree, started[1], started[2])


func test_most_is_no_more_than_the_queue_takes(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 99}, {"item": "wood", "count": 99}], AWAY)
	var land: Homestead = started[0]
	var panel := await _open(tree, started[1])
	panel.pick("sticks")
	panel.most_button.pressed.emit()
	t.eq(panel.many, Making.HANDS_HOLD, "your hands only hold so many lots")
	panel.make_button.pressed.emit()
	_tell(land)
	panel.refresh()
	panel.most_button.pressed.emit()
	t.eq(panel.many, 1, "full, so 1")
	await _end(tree, started[1], started[2])


func test_minus_and_plus(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 12}])
	var panel := await _open(tree, started[1])
	t.eq(panel.many, 1, "starts at 1")
	panel.minus.pressed.emit()
	panel.minus.pressed.emit()
	t.eq(panel.many, 1, "never below 1")
	for i in 3:
		panel.plus.pressed.emit()
	t.eq([panel.many, panel.many_label.text], [4, "4"], "")
	panel.minus.pressed.emit()
	t.eq(panel.many, 3, "")
	t.ok(panel.plus.tooltip_text.contains("Ctrl"), "the tip says how to go faster")
	panel.pick("hoe")
	t.eq(panel.many, 3, "the amount stays when the pick changes")
	await _end(tree, started[1], started[2])


func test_the_make_buttons_words(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 12}])
	var panel := await _open(tree, started[1])
	panel.pick("planks")
	t.eq(_words(panel.make_button), "Make 2 planks", "")
	for i in 9:
		panel.plus.pressed.emit()
	t.eq(_words(panel.make_button), "Make 20 planks", "the total it gives")
	panel.pick("hoe")
	panel.many = 1
	panel.refresh()
	t.eq(_words(panel.make_button), "Make 1 hoe", "")
	await _end(tree, started[1], started[2])


func test_make_asks_the_host(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 12}])
	var land: Homestead = started[0]
	var bench: int = started[3]
	var panel := await _open(tree, started[1])
	panel.pick("sticks")
	panel.plus.pressed.emit()
	panel.plus.pressed.emit()
	panel.make_button.pressed.emit()
	t.eq(land.state.work.get(SAM, {}).get("jobs"), [{"item": "sticks", "many": 3, "by": SAM}], "by hand, 3 lots")
	panel.pick("planks")
	panel.minus.pressed.emit()
	panel.make_button.pressed.emit()
	t.eq(land.state.work.get(bench, {}).get("jobs"), [{"item": "planks", "many": 2, "by": SAM}], "at the bench")
	_tell(land)
	await _frames(tree)
	panel.refresh()
	t.eq(Bag.count(land.state.people[SAM].bar, "wood"), 7, "it all went in")
	await _end(tree, started[1], started[2])


func test_what_is_being_made_shows_along_the_bottom(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 12}], AWAY)
	var land: Homestead = started[0]
	var panel := await _open(tree, started[1])
	t.ok(not panel.bench_queue.visible, "no bench, no bench queue")
	t.ok(not panel.plans.visible, "nor plans")
	panel.pick("sticks")
	panel.make_button.pressed.emit()
	_tell(land)
	await _frames(tree)
	t.ok(panel.my_queue.get_global_rect().position.y > panel.make_button.get_global_rect().end.y, "under the rest")
	var crosses := panel.my_queue.find_children("*", "IconButton", true, false).filter(func(one): return one.picture == "cross" and one.is_visible_in_tree())
	t.eq(crosses.size(), 1, "with a cross to stop it")
	await _end(tree, started[1], started[2])


# Nothing under the mouse moves as the counts change, or as the pick does.
func test_nothing_moves(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 3}])
	var land: Homestead = started[0]
	var panel := await _open(tree, started[1])
	var spots := func() -> Array:
		var out := []
		for one in panel.squares.values() + [panel.minus, panel.plus, panel.most_button, panel.make_button]:
			out.append(one.get_global_rect())
		return out
	var before: Array = spots.call()
	land.set_person(SAM, {"bar": [{"item": "wood", "count": 99}, {"item": "planks", "count": 99}, {"item": "stone", "count": 99}] + Bag.empty(Things.BAR - 3)})
	_tell(land)
	panel.refresh()
	for item in ["hoe", "gravel", "planks"]:
		panel.pick(item)
		panel.most_button.pressed.emit()
		await _frames(tree, 2)
		t.eq(spots.call(), before, "after picking %s, %d of them" % [item, panel.many])
	await _end(tree, started[1], started[2])


func test_fits_the_smallest_window(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 99}, {"item": "stone", "count": 99}])
	var land: Homestead = started[0]
	var main: Main = started[1]
	main.get_window().size = SMALLEST
	for plan in [["timber_floor", Vector2i(26, 8), Vector2i(31, 11)], ["stone_floor", Vector2i(18, 10), Vector2i(19, 10)]]:
		t.eq(land.request(SAM, "plan", {"what": plan[0], "from": Edges.of_cell(plan[1]), "to": Edges.of_cell(plan[2]), "is_area": true}), "", "planned")
	_tell(land)
	t.eq(Carpentry.still_needed(land.state).size(), 2, "")
	var panel := await _open(tree, main)
	t.eq(panel.plans.get_child_count(), 2, "two plans still need things")
	t.ok(panel.plans.is_visible_in_tree(), "")
	var make_all: Array = panel.plans.get_children().map(func(row): return row.find_children("*", "ChunkyButton", true, false)[0])
	t.eq(make_all.map(func(button): return [button.disabled, button.modulate.a]), [[false, 1.0], [false, 1.0]], "each with a button to make it all")
	var queue_at := panel.my_queue.get_global_rect().position
	make_all[0].pressed.emit()
	_tell(land)
	panel.refresh()
	await _frames(tree)
	make_all = panel.plans.get_children().map(func(row): return row.find_children("*", "ChunkyButton", true, false)[0])
	t.eq([make_all[0].disabled, make_all[0].modulate.a], [true, 0.0], "all on the way, so it goes")
	t.eq(panel.my_queue.get_global_rect().position, queue_at, "but the line's as high")
	# Everything there can be: both queues full, and both plans' lines.
	panel.many = 2
	for item in ["sticks", "gravel", "sticks", "planks", "bricks", "planks", "bricks", "hoe", "planks"]:
		panel.pick(item)
		panel.make_button.pressed.emit()
	t.eq([land.state.work[SAM].jobs.size(), land.state.work[started[3]].jobs.size()], [Making.HAND_JOBS, Making.BENCH_JOBS], "both queues full")
	_tell(land)
	await _frames(tree, 4)
	panel.refresh()
	await _frames(tree, 4)
	var room := Rect2(Vector2.ZERO, Vector2(main.get_viewport_rect().size.x, main.hud.top_of_bar()))
	t.ok(room.encloses(panel.get_global_rect()), "above the hotbar: %s in %s" % [panel.get_global_rect(), room])
	for label in panel.find_children("*", "PixelLabel", true, false):
		if label.is_visible_in_tree():
			t.ok(panel.get_global_rect().encloses(label.get_global_rect()), "%s is inside" % label.text)
	await _end(tree, started[1], started[2])
