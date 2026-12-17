extends "res://tests/helper.gd"

# What storage takes: setting it up on the host, keeping it in saves, and what a request can carry.

const HERE := Vector2i(23, 5)


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
		land.stand(name, Vector2(22.5, 5.5))


func put(what: String, cell := HERE) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	land.change({"do": "build", "id": id, "build": build})
	return id


func set_tag(name: String, ids: Array, tag: String, is_on := true) -> String:
	return land.request(name, "takes", {"ids": ids, "tag": tag, "item": "", "is_on": is_on})


func test_one_tag_on_many_crates(t):
	begin()
	var a := put("crate", HERE)
	var b := put("crate", HERE + Vector2i(2, 0))
	var fridge := put("fridge", HERE + Vector2i(4, 0))
	t.eq(set_tag(SAM, [a, b, fridge], "Food"), "", "")
	for id in [a, b]:
		t.eq(land.state.builds[id].get("takes"), {"tags": ["Food"], "items": [], "by": SAM}, "crate %d" % id)
	t.ok(not land.state.builds[fridge].has("takes"), "the fridge can't be set up")


func test_two_friends_tags_both_stay(t):
	begin()
	var id := put("crate")
	set_tag(SAM, [id], "Food")
	set_tag(JO, [id], "Wood")
	var takes: Dictionary = land.state.builds[id].takes
	t.eq([takes.tags.has("Food"), takes.tags.has("Wood"), takes.by], [true, true, JO], "")


func test_paste_replaces_and_anything_clears(t):
	begin()
	var id := put("crate")
	set_tag(SAM, [id], "Food")
	t.eq(land.request(JO, "paste_takes", {"ids": [id], "takes": {"tags": ["Wood"], "items": []}}), "", "")
	t.eq(land.state.builds[id].takes, {"tags": ["Wood"], "items": [], "by": JO}, "replaced, not added to")
	t.eq(land.request(SAM, "paste_takes", {"ids": [id], "takes": null}), "", "")
	t.ok(not land.state.builds[id].has("takes"), "Anything erases it")
	t.eq(land.request(SAM, "paste_takes", {"ids": [id], "takes": null}), "", "again is fine")


func test_takes_follows_a_moved_crate_and_goes_with_it(t):
	begin()
	var id := put("crate")
	set_tag(SAM, [id], "Food")
	t.eq(land.request(SAM, "move", {"id": id, "cell": Vector2i(25, 7), "turn": 0}), "", "")
	t.eq([land.state.builds[id].cell, land.state.builds[id].takes.tags], [Vector2i(25, 7), ["Food"]], "")
	land.change({"do": "build", "id": id, "build": null})
	t.ok(not land.state.builds.has(id), "taken down")
	t.eq(set_tag(SAM, [id], "Wood"), "", "a gone one is skipped")


func test_bad_takes_requests_are_refused(t):
	begin()
	var id := put("crate")
	var wall := put("wall", HERE + Vector2i(3, 0))
	var pile := put("pile", HERE + Vector2i(5, 0))
	var before: Dictionary = land.state.builds.duplicate(true)
	t.eq(set_tag(SAM, [id], "Nope"), Homestead.NONSENSE, "no such tag")
	t.eq(land.request(SAM, "takes", {"ids": [id], "tag": "", "item": "axe", "is_on": true}), "", "an axe can't go in a crate")
	var many := []
	for i in Storing.MOST_AT_ONCE + 1:
		many.append(id)
	t.eq(set_tag(SAM, many, "Food"), Homestead.NONSENSE, "121 ids")
	t.eq(land.request(SAM, "takes", {"ids": [id], "tag": "Food", "item": "", "is_on": "yes"}), Homestead.NONSENSE, "is_on a string")
	t.eq(land.request(SAM, "takes", {"ids": [id, "x"], "tag": "Food", "item": "", "is_on": true}), Homestead.NONSENSE, "an id that isn't a number")
	t.eq(land.request(SAM, "paste_takes", {"ids": [id], "takes": "Food"}), Homestead.NONSENSE, "a paste that isn't a setup")
	t.eq(set_tag(SAM, [wall, pile], "Food"), "", "walls and piles are skipped")
	t.eq(land.state.builds, before, "nothing changed")
	land.request(SAM, "paste_takes", {"ids": [id], "takes": {"tags": ["Wood"], "items": [], "by": JO}})
	t.eq(land.state.builds[id].takes.by, SAM, "the pasted by is the asker's")


func test_the_largest_paste_fits_a_request(t):
	var ids := []
	for i in Storing.MOST_AT_ONCE:
		ids.append(1000000 + i)
	var takes := {"tags": Storing.TAGS.duplicate(), "items": Things.STORABLE.duplicate()}
	t.ok(Messages.fits("request", {"action": "paste_takes", "args": {"ids": ids, "takes": takes}, "tag": ""}), "paste")
	t.ok(Messages.fits("request", {"action": "takes", "args": {"ids": ids, "tag": "Building", "item": "", "is_on": true}, "tag": ""}), "one tag")


func test_a_save_with_takes_loads_and_checks(t):
	begin()
	var id := put("crate")
	set_tag(SAM, [id], "Food")
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	var found := {"format": Session.SAVE_FORMAT, "saved_at": 0.0, "state": save.state, "today": save.today, "places": {SAM: {}, JO: {}}, "tokens": {SAM: "a", JO: "b"}}
	t.ok(Session._is_usable(found), "a setup passes")
	save.state.builds[id].takes.tags = ["Nope"]
	t.ok(not Session._is_usable(found), "a tag that doesn't exist fails")
	save.state.builds[id].takes = {"tags": "Food", "items": []}
	t.ok(not Session._is_usable(found), "a tag list that isn't a list fails")
	save.state.builds[id].erase("takes")
	t.ok(Session._is_usable(found), "an old save with none loads")
