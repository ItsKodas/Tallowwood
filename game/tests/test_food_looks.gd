extends RefCounted

# What a food slot shows: a tint and spots as it ages, and words about how long it has left.


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


func _row(slot: Variant, in_fridge := false) -> SlotRow:
	var row := SlotRow.new(4)
	row.slots = [slot]
	row.place = "fridge" if in_fridge else ""
	return row


func _tip(slot: Variant, in_fridge := false) -> String:
	var row := _row(slot, in_fridge)
	row._look_at(0)
	var text := row.tooltip_text
	row.free()
	return text


func test_tints_darken_with_age(t):
	t.eq(SlotRow.tint_of(0), Color.WHITE, "fresh")
	t.eq(SlotRow.tint_of(1), Color(0.86, 0.84, 0.72), "dull")
	t.eq(SlotRow.tint_of(2), Color(0.72, 0.62, 0.48), "browned")
	t.eq(SlotRow.tint_of(3), Color.WHITE, "rotten food has its own picture")


func test_a_tomato_on_the_turn_says_so(t):
	Ages.today = 0
	Ages.now = 10.0
	var slot := {"item": "tomatoes", "count": 1, "off": 15.0, "at": "shelf", "day": 0}
	t.ok("On the turn. Use it soon." in _tip(slot), "words")
	t.ok(_tip(slot).begins_with("Tomatoes\n"), "the name comes first: %s" % _tip(slot))
	_reset()


func test_an_unstamped_tomato_reads_fresh(t):
	var tip := _tip({"item": "tomatoes", "count": 1})
	t.ok("Good for about 4 more days." in tip, tip)


func test_rotten_food_says_so(t):
	t.ok("Rotten. Throw it in a bin." in _tip({"item": "rotten_food", "count": 1}), "words")


func test_a_fridge_row_reads_a_fridge(t):
	var slot := {"item": "garden_salad", "count": 1, "day": 0}
	t.ok(_tip(slot, true) != _tip(slot, false), "a fridge changes the words")


func test_other_things_keep_their_tip(t):
	t.eq(_tip({"item": "planks", "count": 3}), Things.ITEMS.planks.name, "planks")
	t.eq(_tip(null), "", "empty")


func test_spots_stay_put_and_differ_by_item(t):
	var a := SlotRow.spots_of("tomatoes")
	t.eq(a.size(), 3, "three")
	t.eq(a, SlotRow.spots_of("tomatoes"), "steady")
	t.ok(a != SlotRow.spots_of("lettuces"), "different item, different spots")
	for spot in a:
		t.ok(spot.x >= 0 and spot.x < SlotRow.ICON and spot.y >= 0 and spot.y < SlotRow.ICON, "inside the picture: %s" % spot)


func test_the_picture_is_drawn_with_the_stage_tint(t):
	Ages.today = 0
	Ages.now = 10.0
	var row := _row(null)
	t.eq(row.colour_for({"item": "tomatoes", "count": 1, "off": 15.0, "at": "shelf", "day": 0}), SlotRow.tint_of(2), "on the turn")
	t.eq(row.colour_for({"item": "tomatoes", "count": 1, "off": 30.0, "at": "shelf", "day": 0}), SlotRow.tint_of(1), "today")
	t.eq(row.colour_for({"item": "planks", "count": 1}), Color.WHITE, "planks")
	t.eq(row.colour_for({"item": "rotten_food", "count": 1}), Color.WHITE, "rotten")
	row.free()
	_reset()


func test_draw_uses_the_stage(t):
	var source := FileAccess.get_file_as_string("res://view/screen/slot_row.gd")
	var draw := source.substr(source.find("func _draw()"), 1400)
	t.ok("colour_for(" in draw and "_draw_spots(" in draw, "_draw tints and spots")


func test_the_tip_follows_a_changed_slot(t):
	Ages.today = 0
	Ages.now = 10.0
	var row := _row({"item": "tomatoes", "count": 1})
	row._look_at(0)
	var before := row.tooltip_text
	row.slots = [{"item": "tomatoes", "count": 1, "off": 15.0, "at": "shelf", "day": 0}]
	t.ok(row.tooltip_text != before and "On the turn" in row.tooltip_text, row.tooltip_text)
	row.free()
	_reset()
