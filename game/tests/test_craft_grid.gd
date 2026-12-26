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
	main.uses_discord = false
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
	return main.crafting()


# Every word and button that's seen is inside the menu, and the menu's above the hotbar. What scrolls may be further down.
func _all_inside(t, panel: CraftPanel) -> void:
	var main := _main_of(panel)
	var room := Rect2(Vector2.ZERO, Vector2(panel.get_viewport_rect().size.x, main.hud.top_of_bar()))
	var menu: Rect2 = main.panel.get_global_rect()
	t.ok(room.encloses(menu), "above the hotbar: %s in %s" % [menu, room])
	for part in panel.find_children("*", "PixelLabel", true, false) + panel.find_children("*", "BaseButton", true, false):
		if part.is_visible_in_tree() and not panel._under.is_ancestor_of(part):
			t.ok(panel.get_global_rect().encloses(part.get_global_rect()), "%s is inside" % part.get("text") if part is PixelLabel else part.get_class())


func _main_of(panel: CraftPanel) -> Main:
	var node: Node = panel
	while node != null and not node is Main:
		node = node.get_parent()
	return node as Main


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
		var is_here: bool = Making.is_by_hand(item) or Things.RECIPES[item].get("at", "workbench") == "workbench"
		t.ok(square.is_visible_in_tree() and square.size.x > 10.0, "%s keeps its room" % item)
		t.eq(square.is_here, is_here, "%s shows only if it's made here" % item)
	t.eq(panel.squares.keys().slice(0, 2), ["sticks", "mine_lantern"], "what's made by hand comes first")
	await _end(tree, started[1], started[2])


func test_the_first_pick_is_something_i_can_make(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "stone", "count": 4}])
	var panel := await _open(tree, started[1])
	t.eq(panel.picked, "gravel", "sticks need wood, which I haven't got")
	panel.pick("sticks")
	panel.refresh()
	t.eq(panel.picked, "sticks", "and what I pick stays, if it's made here")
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
		t.eq(panel.squares[item].is_here, Making.is_by_hand(item), "%s away from the bench shows only if made by hand" % item)
	t.ok(Making.is_by_hand(panel.picked), "and what's picked is something shown")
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
		if not Making.is_by_hand(item) and Things.made_at(item) != "workbench":
			t.ok(not panel.squares[item].is_here, "%s is made at something else" % item)
			continue
		t.ok(panel.squares[item].is_here, "%s beside it" % item)
		t.eq(panel.squares[item].is_greyed, item in ["wood", "flashlight", "water_bottle", "copper_sheets", "mine_lantern"], "%s beside it, and there aren't any planks for wood, glass for a flashlight, a bottle or a lantern, or copper" % item)
	await _end(tree, started[1], started[2])


func test_short_of_something_greys_it(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 1}, {"item": "stone", "count": 1}])
	var land: Homestead = started[0]
	var panel := await _open(tree, started[1])
	t.eq([panel.squares.gravel.is_greyed, panel.squares.sticks.is_greyed], [true, false], "gravel takes 2 stone")
	panel.pick("gravel")
	t.ok(panel.make_button.disabled, "")
	land.set_person(SAM, {"bar": [{"item": "wood", "count": 2}, {"item": "stone", "count": 2}] + Bag.empty(Things.BAR - 2)})
	_tell(land)
	panel.refresh()
	t.ok(not panel.squares.gravel.is_greyed, "and with enough, it isn't")
	t.ok(not panel.make_button.disabled, "")
	await _end(tree, started[1], started[2])


func test_the_needs_counts(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 12}, {"item": "stone", "count": 1}, {"item": "planks", "count": 7}])
	var panel := await _open(tree, started[1])
	panel.pick("mine_lantern")
	t.eq(panel.name_label.text, "Mine lantern", "")
	t.eq(panel.have.text, "0 nearby", "")
	t.eq(panel.shown_needs(), [["1 wood", "12 here", true], ["1 pane of glass", "0 here", false]], "each, and how many are here")
	t.eq(panel.makes.text, "Makes 1 mine lantern", "")
	panel.pick("gravel")
	t.eq(panel.shown_needs(), [["2 stone", "1 here", false]], "not enough for one")
	t.eq(panel.need_rows[0].here.color, CraftPanel.SHORT, "so it's red")
	t.eq(panel.makes.text, "Makes 3 gravel", "")
	panel.pick("planks")
	t.eq(panel.have.text, "7 nearby", "")
	t.eq(panel.need_rows[0].here.color, CraftPanel.ENOUGH, "green with enough")
	await _end(tree, started[1], started[2])


func test_most_sets_the_amount(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 13}, {"item": "stone", "count": 30}])
	var panel := await _open(tree, started[1])
	panel.pick("planks")
	panel.most_button.pressed.emit()
	t.eq(panel.many, 13, "one lot for each wood")
	panel.pick("bricks")
	panel.most_button.pressed.emit()
	t.eq(panel.many, 30, "and for each stone")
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
	panel.pick("planks")
	t.eq(panel.many, 3, "the amount stays when the pick changes, if there's enough")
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
	panel.pick("flashlight")
	panel.many = 1
	panel.refresh()
	t.eq(_words(panel.make_button), "Make 1 flashlight", "")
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
	for item in ["bricks", "gravel", "planks"]:
		panel.pick(item)
		panel.most_button.pressed.emit()
		await _frames(tree, 2)
		t.eq(spots.call(), before, "after picking %s, %d of them" % [item, panel.many])
	await _end(tree, started[1], started[2])


func test_fits_the_smallest_window(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 99}, {"item": "stone", "count": 99}, {"item": "planks", "count": 2}, {"item": "glass", "count": 2}])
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
	for item in ["sticks", "mine_lantern", "sticks", "planks", "bricks", "planks", "bricks", "wood", "planks"]:
		panel.pick(item)
		panel.make_button.pressed.emit()
	t.eq([land.state.work[SAM].jobs.size(), land.state.work[started[3]].jobs.size()], [Making.HAND_JOBS, Making.BENCH_JOBS], "both queues full")
	_tell(land)
	await _frames(tree, 4)
	panel.refresh()
	await _frames(tree, 4)
	_all_inside(t, panel)
	await _end(tree, started[1], started[2])


func test_a_new_pick_cuts_the_amount_to_what_there_is(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 40}, {"item": "stone", "count": 11}])
	var land: Homestead = started[0]
	var panel := await _open(tree, started[1])
	panel.pick("sticks")
	panel.most_button.pressed.emit()
	t.eq(panel.many, Making.HANDS_HOLD, "")
	panel.pick("bricks")
	t.eq([panel.many, _words(panel.make_button)], [11, "Make 33 bricks"], "only enough stone for 11")
	panel.pick("planks")
	t.eq(panel.many, 11, "and enough wood for 11 planks, so it stays")
	t.eq(panel.many_label.color, Brush.LIGHT, "")
	land.set_person(SAM, {"bar": [{"item": "wood", "count": 3}] + Bag.empty(Things.BAR - 1)})
	_tell(land)
	panel.refresh()
	t.eq([panel.many_label.color, panel.many_label.tooltip_text], [CraftPanel.SHORT, "Only enough here for 3"], "some went, so it says")
	t.ok(not panel.make_button.disabled, "3 can still be made")
	panel.minus.pressed.emit()
	for i in 7:
		panel.minus.pressed.emit()
	t.eq([panel.many, panel.many_label.color, panel.many_label.tooltip_text], [3, Brush.LIGHT, ""], "down to what there is")
	await _end(tree, started[1], started[2])


func test_a_full_queue(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 99}], AWAY)
	var land: Homestead = started[0]
	var panel := await _open(tree, started[1])
	panel.pick("sticks")
	panel.most_button.pressed.emit()
	panel.make_button.pressed.emit()
	_tell(land)
	panel.refresh()
	t.ok(panel.make_button.disabled, "nothing more goes in")
	t.eq(panel.make_button.tooltip_text, "The queue's full", "and it says why")
	t.ok(panel.make_button.is_visible_in_tree(), "")
	await _end(tree, started[1], started[2])


func test_a_plan_short_of_glass(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "planks", "count": 99}, {"item": "planks", "count": 99}])
	var land: Homestead = started[0]
	for plan in [["timber_floor", Vector2i(26, 8), Vector2i(28, 9)], ["timber_glass_window", Vector2i(26, 8), Vector2i(28, 9)]]:
		land.request(SAM, "plan", {"what": plan[0], "from": Edges.of_cell(plan[1]), "to": Edges.of_cell(plan[2]), "is_area": true})
	_tell(land)
	var needs: Dictionary = Carpentry.still_needed(land.state)[0].needs
	t.ok(needs.get("glass", 0) > 0 and needs.get("planks", 0) <= 198, "the plan needs glass: %s" % needs)
	var panel := await _open(tree, started[1])
	var line: Control = panel.plans.get_child(0)
	var words: PixelLabel = line.find_children("*", "PixelLabel", true, false)[0]
	var button: ChunkyButton = line.find_children("*", "ChunkyButton", true, false)[0]
	t.ok(words.text.contains("still needs") and words.text.contains("glass"), words.text)
	t.ok(button.disabled and button.modulate.a == 0.0, "nothing here makes glass")
	await _end(tree, started[1], started[2])


func test_walking_away_from_the_bench(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 12}])
	var land: Homestead = started[0]
	var main: Main = started[1]
	var panel := await _open(tree, main)
	panel.pick("planks")
	await _frames(tree)
	t.ok(panel.make_button.is_visible_in_tree() and panel.bench_queue.is_visible_in_tree(), "by the bench")
	var queue_at := panel.my_queue.get_global_rect().position
	var grid_at: Rect2 = panel.squares.planks.get_parent().get_global_rect()
	main.folks.spot = AWAY
	land.stand(SAM, AWAY)
	await tree.create_timer(CraftPanel.LOOKS_EVERY * 3.0).timeout
	t.eq(main.crafting(), panel, "still open")
	t.ok(not panel.squares.planks.is_here, "planks aren't shown away from the bench")
	t.ok(Making.is_by_hand(panel.picked), "and something made by hand is picked instead")
	t.ok(not panel.bench_queue.is_visible_in_tree() and not panel.plans.is_visible_in_tree(), "the bench's queue and plans go")
	t.eq(panel.my_queue.get_global_rect().position, queue_at, "mine stays put")
	t.eq(panel.squares.planks.get_parent().get_global_rect(), grid_at, "and the squares keep their room")
	await _end(tree, started[1], started[2])


func test_a_window_resized_while_its_open(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 99}, {"item": "stone", "count": 99}])
	var main: Main = started[1]
	var panel := await _open(tree, main)
	panel.pick("bricks")
	panel.most_button.pressed.emit()
	await _frames(tree)
	var was := [panel.size, panel.make_button.get_global_rect()]
	main.get_window().size = SMALLEST
	await _frames(tree, 4)
	_all_inside(t, panel)
	main.get_window().size = Vector2i(1600, 900)
	await _frames(tree, 4)
	_all_inside(t, panel)
	main.get_window().size = Vector2i(1280, 720)
	await _frames(tree, 4)
	t.eq([panel.size, panel.make_button.get_global_rect()], was, "back as it was")
	await _end(tree, started[1], started[2])


# Some made up, so there are far more than now, and the busiest it can be still fits the smallest window.
func test_more_recipes_still_fit(t):
	var was: Dictionary = CraftPanel.recipes
	var more := {}
	# Up to 14 in all, two rows of seven at the smallest window.
	t.ok(Things.RECIPES.size() <= 14, "the real recipes alone fit two rows")
	for item in ["axe", "pickaxe", "scythe", "glass", "loaves", "wraps", "radishes", "lettuces"].slice(0, maxi(0, 14 - Things.RECIPES.size())):
		more[item] = {"takes": {"wood": 1, "stone": 1}, "gives": 1, "seconds": 1.0}
	CraftPanel.recipes = Things.RECIPES.merged(more)
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, [{"item": "wood", "count": 99}, {"item": "stone", "count": 99}, {"item": "planks", "count": 99}, {"item": "glass", "count": 2}])
	var land: Homestead = started[0]
	var main: Main = started[1]
	main.get_window().size = SMALLEST
	for plan in [["timber_floor", Vector2i(26, 8), Vector2i(31, 11)], ["stone_floor", Vector2i(18, 10), Vector2i(19, 10)]]:
		land.request(SAM, "plan", {"what": plan[0], "from": Edges.of_cell(plan[1]), "to": Edges.of_cell(plan[2]), "is_area": true})
	_tell(land)
	var panel := await _open(tree, main)
	t.eq(panel.squares.size(), 14, "")
	panel.many = 2
	for item in ["sticks", "mine_lantern", "sticks", "planks", "bricks", "planks", "bricks", "wood", "planks"]:
		panel.pick(item)
		panel.make_button.pressed.emit()
	_tell(land)
	await _frames(tree, 4)
	panel.refresh()
	await _frames(tree, 4)
	_all_inside(t, panel)
	var last: String = more.keys().back() if not more.is_empty() else Things.RECIPES.keys().back()
	t.ok((panel.squares[last] as Control).get_global_rect().position.y < panel.squares.sticks.get_global_rect().end.y + panel.squares.sticks.size.y, "still two rows")
	main.close_panel()
	CraftPanel.recipes = was
	await _end(tree, started[1], started[2])
