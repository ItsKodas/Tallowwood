extends "res://tests/building_land.gd"

# Which plan someone's character is walking to, so friends can see it. Shared with everyone, never saved.


func head(to: Dictionary, name := SAM) -> String:
	return land.request(name, "heading", to)


func test_heading_is_shared(t):
	begin()
	draw("timber_wall", wall, wall, false, JO)
	draw("timber_floor", here, here, false, JO)
	t.eq(head({"at": here}), "", "")
	t.eq(land.state.heading, {SAM: {"at": here}}, "")
	var changes := land.take_changes()
	t.ok(changes.any(func(one): return one.do == "heading" and one.name == SAM), "sent to everyone")


func test_heading_to_a_built_piece_and_a_cell(t):
	begin()
	raise("timber_floor", here)
	t.eq(head({"at": here}), "", "a finished floor, to take down")
	land.change({"do": "soil", "cell": CELL + Vector2i(3, 0), "soil": Garden.BARE.duplicate()})
	t.eq(head({"cell": CELL + Vector2i(3, 0)}), "", "soil")
	var id := build(SAM, "crate", CELL + Vector2i(0, 3))
	t.eq(head({"id": id}), "", "a build")


func test_heading_to_nothing_is_gone(t):
	begin()
	t.eq(head({"at": here}), Homestead.GONE, "")
	t.eq(head({"id": 999}), Homestead.GONE, "")
	t.eq(head({"cell": CELL}), Homestead.GONE, "")
	t.eq(head({"at": here, "id": 3}), Homestead.NONSENSE, "only one")
	t.eq(head({"at": "here"}), Homestead.NONSENSE, "")
	t.eq(land.state.heading, {}, "")


func test_heading_is_cleared(t):
	begin()
	draw("timber_floor", here)
	head({"at": here})
	t.eq(head({}), "", "")
	t.eq(land.state.heading, {}, "")


func test_heading_never_comes_back_from_a_save(t):
	begin()
	draw("timber_floor", here)
	head({"at": here})
	var again := Homestead.new(land.state.duplicate(true), {})
	t.eq(again.state.heading, {}, "")


func test_a_quitter_loses_their_heading(t):
	begin()
	draw("timber_floor", here)
	head({"at": here}, JO)
	land.take_changes()
	land.go_away(JO)
	t.eq(land.state.heading, {}, "")
	t.ok(land.take_changes().any(func(one): return one.do == "heading" and one.name == JO and one.to == {}), "and friends hear")
