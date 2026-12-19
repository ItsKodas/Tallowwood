extends RefCounted

# The corner mark: a tiny fridge on food that keeps best in one, bright when it's in a storage slot that isn't that.


class Spy extends SlotRow:
	var marked := []

	func _draw_mark(rect: Rect2, each: float, level: int, best: String) -> void:
		marked.append(level)
		super(rect, each, level, best)


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


func test_best_place(t):
	t.eq(Ages.best_place("lettuces"), "fridge", "lettuces")
	t.eq(Ages.best_place("pumpkins"), "", "a tie")
	t.eq(Ages.best_place("garden_salad"), "fridge", "a dish")
	t.eq(Ages.best_place("rotten_food"), "", "rotten")
	t.eq(Ages.best_place("planks"), "", "not food")


func test_mark_is_bright_out_of_place(t):
	t.eq(SlotRow.mark_of({"item": "lettuces", "count": 1}, "shelf"), 2, "lettuces on a shelf")
	t.eq(SlotRow.mark_of({"item": "garden_salad", "count": 1}, "shelf"), 2, "a dish on a shelf")


func test_mark_is_faint_in_place_and_in_hands(t):
	t.eq(SlotRow.mark_of({"item": "lettuces", "count": 1}, "fridge"), 1, "in a fridge")
	t.eq(SlotRow.mark_of({"item": "lettuces", "count": 1}, ""), 1, "in hands")


func test_no_mark_without_a_best_place(t):
	t.eq(SlotRow.mark_of({"item": "pumpkins", "count": 1}, "shelf"), 0, "pumpkins")
	t.eq(SlotRow.mark_of({"item": "rotten_food", "count": 1}, "shelf"), 0, "rotten")
	t.eq(SlotRow.mark_of({"item": "planks", "count": 1}, ""), 0, "planks")


func test_words_name_the_place(t):
	_reset()
	var slot := {"item": "lettuces", "count": 1}
	t.ok(Ages.words(slot, "shelf").begins_with("Keep it in a fridge. "), "on a shelf: %s" % Ages.words(slot, "shelf"))
	t.ok(not Ages.words(slot, "fridge").begins_with("Keep it in a fridge."), "in a fridge")
	t.ok(not Ages.words(slot, "").begins_with("Keep it in a fridge."), "in hands")
	var salad := Ages.words({"item": "garden_salad", "day": 0}, "shelf")
	t.ok(not salad.begins_with("Keep it in a fridge."), "a dish says the fridge once: %s" % salad)
	t.ok(not Ages.words({"item": "pumpkins", "count": 1}, "shelf").begins_with("Keep it"), "pumpkins have no best place")


func test_in_fridge_is_the_fridge_place(t):
	var row := SlotRow.new(4)
	row.place = "fridge"
	t.ok(row.in_fridge, "get")
	row.place = ""
	t.ok(not row.in_fridge, "hands aren't a fridge")
	row.place = "shelf"
	t.ok(not row.in_fridge, "a shelf isn't a fridge")
	row.free()


func test_storage_panel_sets_the_place(t):
	var land := Homestead.start(7)
	var me := "Sam"
	land.arrive(me, Looks.clean({"name": me}))
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = me
	Session.world = land
	var got := {}
	var shop_flags := {}
	for what in ["crate", "fridge"]:
		var id: int = land.state.next_id
		land.change({"do": "build", "id": id, "build": {"what": what, "cell": Vector2i(Plot.START) + Vector2i(1, 0), "turn": 0, "left": 0, "slots": Bag.empty(Things.BUILDS[what].slots)}})
		var panel := StoragePanel.new(id)
		got[what] = panel._slots.place
		shop_flags[what] = panel._slots.in_shop
		panel.free()
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
	t.eq(got, {"crate": "shelf", "fridge": "fridge"}, "a crate keeps on a shelf")
	t.eq(shop_flags, {"crate": false, "fridge": false}, "in no zone, the back store")
	t.eq(SlotRow.new(4).place, "", "the hotbar's")


func test_draw_draws_the_mark(t):
	var tree: SceneTree = Engine.get_main_loop()
	var view := SubViewport.new()
	view.size = Vector2i(200, 100)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var row := Spy.new(4)
	row.place = "shelf"
	row.slots = [{"item": "lettuces", "count": 2}, {"item": "pumpkins", "count": 2}, null, {"item": "lettuces", "count": 1}]
	view.add_child(row)
	tree.root.add_child(view)
	for i in 3:
		await tree.process_frame
	row.marked.clear()
	row.queue_redraw()
	await tree.process_frame
	await tree.process_frame
	t.ok(not row.marked.is_empty(), "it drew")
	t.eq(row.marked.slice(0, 2), [2, 2], "bright on the lettuce slots only, none for pumpkins or empty")
	t.eq(row.marked.size() % 2, 0, "two a draw")
	view.queue_free()
	await tree.process_frame


func test_the_mark_shouts_only_in_the_back_store(t):
	_reset()
	var lettuce := {"item": "lettuces", "count": 1}
	t.eq(SlotRow.mark_of(lettuce, "shelf", true), 1, "a shop crate: faint")
	t.eq(SlotRow.mark_of(lettuce, "shelf", false), 2, "a back-store crate: bright")
	t.eq(SlotRow.mark_of(lettuce, "shelf"), 2, "back store by default")
	t.ok(not Ages.words(lettuce, "shelf", true).begins_with("Keep it in a fridge."), "no prefix in a shop crate")
	t.ok(Ages.words(lettuce, "shelf", false).begins_with("Keep it in a fridge. "), "the prefix in the back store")
	t.ok(SlotRow.BRIGHT_MARK != StorageMap.STRAY, "its own cold colour")
	var row := SlotRow.new(4)
	row.place = "shelf"
	row.slots = [lettuce]
	row.in_shop = true
	row._look_at(0)
	t.ok(not row.tooltip_text.contains("Keep it in a fridge."), "the row's hover follows: %s" % row.tooltip_text)
	row.in_shop = false
	row._look_at(0)
	t.ok(row.tooltip_text.contains("Keep it in a fridge."), "and in the back store: %s" % row.tooltip_text)
	row.free()
