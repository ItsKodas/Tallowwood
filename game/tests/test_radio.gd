extends "res://tests/helper.gd"

# The radio on the land: building it, ordering it, setting it down, taking it down and tuning it.

const HERE := Vector2i(23, 5)


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
		land.stand(name, Vector2(22.5, 4.5))


func put(left := 0, cell := HERE) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "wireless", "cell": cell, "turn": 0, "left": left}.merged(RadioDial.fields({}))})
	return id


func tune(id: int, who := SAM, is_on := true, station := "jazz", volume := 3) -> String:
	return land.request(who, "tune", {"id": id, "is_on": is_on, "station": station, "volume": volume})


func set_down(slot: int, cell := HERE, who := SAM, more := {}) -> String:
	return land.request(who, "set_down", {"what": "wireless", "cell": cell, "turn": 0, "slot": slot}.merged(more))


func test_dial(t):
	t.eq(RadioDial.STATIONS.size(), 11, "")
	t.eq(RadioDial.STATIONS.map(func(one): return one.key), RadioDial.KEYS, "")
	t.eq(RadioDial.KEYS.size(), 11, "")
	t.eq(RadioDial.name_of("sunshine"), "104.9 Sunshine FM", "")
	t.eq(RadioDial.fields({}), {"is_on": false, "station": "triplej", "volume": 6, "track": ""}, "")
	var odd := RadioDial.fields({"station": "nope", "volume": 99})
	t.eq([odd.station, odd.volume], ["triplej", 10], "")
	t.eq(RadioDial.fields({"is_on": 1, "station": 4, "volume": -3, "track": 2}), {"is_on": false, "station": "triplej", "volume": 0, "track": ""}, "")
	t.eq([RadioDial.fields({"track": "nope"}).track, RadioDial.fields({"track": "night"}).track], ["", "night"], "")


# Every song the music has, by name, in a fixed order, each with a name a player can read.
func test_songs(t):
	var songs := RadioDial.songs()
	var keys := Music.SONGS.keys()
	keys.sort()
	var sorted := songs.duplicate()
	sorted.sort()
	t.eq(sorted, keys, "all of them")
	t.eq(songs, RadioDial.songs(), "the same order every time")
	var names := songs.map(func(key: String) -> String: return RadioDial.song_name(key))
	var by_name := names.duplicate()
	by_name.sort()
	t.eq(names, by_name, "in the order of their names")
	var titles := names.duplicate()
	for name in titles:
		t.ok(name != "" and titles.count(name) == 1 and name.length() <= 12, "short and its own: %s" % name)
	t.eq([RadioDial.song_name(Music.NIGHT), RadioDial.song_name("2am-truck-stop"), RadioDial.song_name("nope")], ["Night Shift", "Small Hours", ""], "")


func skip(id: int, track: Variant, who := SAM, station := "game") -> String:
	return land.request(who, "tune", {"id": id, "is_on": true, "station": station, "volume": 3, "track": track})


# The song picked on Game music belongs to the radio: the host checks it and tells everyone, with who picked it.
func test_picking_a_song(t):
	begin()
	var id: int = put()
	t.eq(land.state.builds[id].get("track"), "", "a new radio plays in step with the music")
	t.eq(skip(id, "night", JO), "", "")
	var radio: Dictionary = land.state.builds[id]
	t.eq([radio.station, radio.track, radio.tuned_by], ["game", "night", JO], "")
	t.eq(skip(id, "nope"), Homestead.NONSENSE, "not a song")
	t.eq(skip(id, 3), Homestead.NONSENSE, "")
	t.eq(land.state.builds[id].track, "night", "and nothing changed")
	t.eq(tune(id, SAM, true, "game", 5), "", "a press without a song")
	t.eq([land.state.builds[id].track, land.state.builds[id].volume], ["night", 5], "keeps the one it has")
	t.eq(skip(id, ""), "", "")
	t.eq(land.state.builds[id].track, "", "back in step with the music")
	skip(id, "day")
	t.eq(skip(id, "day", SAM, "jazz"), "", "")
	t.eq([land.state.builds[id].station, land.state.builds[id].track], ["jazz", ""], "tuning away lets go of the song")
	land.stand(JO, Vector2(2.5, 2.5))
	t.eq(skip(id, "night", JO), Homestead.TOO_FAR, "")
	# An old save's radio has no song, and plays in step.
	var old := {"what": "wireless", "cell": HERE + Vector2i(2, 0), "turn": 0, "left": 0, "is_on": true, "station": "game", "volume": 6}
	land.state.builds[50] = old
	var loaded := Homestead.new(bytes_to_var(var_to_bytes(land.state)), {})
	t.eq(loaded.state.builds[50].get("track"), "", "")
	skip(id, "night")
	var theirs := Homestead.new(bytes_to_var(var_to_bytes(land.state)), {})
	t.eq(theirs.state.builds[id].track, "night", "someone joining hears the song it's on")


func test_tune(t):
	begin()
	var id: int = put()
	t.eq(tune(id), "", "")
	var radio: Dictionary = land.state.builds[id]
	t.eq([radio.is_on, radio.station, radio.volume, radio.tuned_by], [true, "jazz", 3, SAM], "")
	var building: int = put(2, HERE + Vector2i(2, 0))
	t.eq(tune(building), Homestead.GONE, "still being built")
	t.eq(tune(id, SAM, true, "jazz", 11), Homestead.NONSENSE, "")
	t.eq(tune(id, SAM, true, "jazz", -1), Homestead.NONSENSE, "")
	t.eq(tune(id, SAM, true, "nope"), Homestead.NONSENSE, "")
	t.eq(land.state.builds[id].volume, 3, "and nothing changed")
	land.stand(JO, Vector2(2.5, 2.5))
	t.eq(tune(id, JO), Homestead.TOO_FAR, "")
	var crate: int = on_a_crate()
	t.eq(tune(crate), Homestead.GONE, "not a radio")
	t.eq(tune(999), Homestead.GONE, "")


func test_build_then_take_down_gives_a_radio(t):
	begin()
	give(SAM, {"planks": 4, "glass": 1})
	t.eq(land.request(SAM, "place", {"what": "wireless", "cell": HERE, "turn": 0}), "", "")
	var id: int = land.state.next_id - 1
	t.eq([land.state.builds[id].left, land.state.builds[id].station], [2, "triplej"], "fields from the start")
	t.eq([bar_count(SAM, "planks"), bar_count(SAM, "glass")], [0, 0], "")
	t.eq(land.request(SAM, "take_down", {"id": id}), "", "even half built")
	t.eq([bar_count(SAM, "wireless"), bar_count(SAM, "planks"), bar_count(SAM, "glass"), land.state.builds.has(id)], [1, 0, 0, false], "")
	var done: int = build(SAM, "wireless", HERE)
	t.eq(land.state.builds[done].left, 0, "")
	t.eq(land.request(SAM, "take_down", {"id": done}), "", "")
	t.eq([bar_count(SAM, "wireless"), bar_count(SAM, "planks"), bar_count(SAM, "glass")], [2, 0, 0], "")


func test_set_down(t):
	begin()
	give(SAM, {"wireless": 1})
	land.request(SAM, "shift", {"from": 0, "to": 2})
	t.eq(land.state.people[SAM].bar[2].item, "wireless", "in slot 2")
	t.eq(set_down(2, HERE + Vector2i(30, 0)), Homestead.TOO_FAR, "")
	t.eq(set_down(0), Homestead.NONSENSE, "an empty slot")
	t.eq(set_down(99), Homestead.NONSENSE, "")
	on_a_crate()
	t.eq(set_down(2, HERE + Vector2i(0, 3)), Homestead.NOT_CLEAR, "on another build")
	t.eq(bar_count(SAM, "wireless"), 1, "kept")
	t.eq(set_down(2), "", "")
	var radio: Dictionary = land.state.builds[land.state.next_id - 1]
	t.eq([radio.what, radio.left, radio.is_on, radio.station, radio.volume, radio.by], ["wireless", 0, false, "triplej", 6, SAM], "")
	t.eq(land.state.people[SAM].bar[2], null, "slot 2 empty")
	# Anything can go on a path.
	give(SAM, {"wireless": 1})
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "gravel_path", "cell": HERE + Vector2i(1, 0), "turn": 0, "left": 0}})
	t.eq(set_down(0, HERE + Vector2i(1, 0)), "", "")
	# Off the grid.
	give(SAM, {"wireless": 1})
	t.eq(set_down(0, HERE, SAM, {"at": Vector2(26.4, 7.3), "angle": 40}), "", "")
	var free: Dictionary = land.state.builds[land.state.next_id - 1]
	t.eq([free.at, free.angle], [Vector2(26.4, 7.3), 40], "")
	t.eq(set_down(0, HERE, SAM, {"at": Vector2(26.4, 7.3), "angle": 400}), Homestead.NONSENSE, "")


# The radio set down is the one in the slot asked for, not another one further along.
func test_set_down_takes_from_its_own_slot(t):
	begin()
	var bar: Array = Bag.empty(Things.BAR)
	bar[2] = {"item": "wireless", "count": 1}
	bar[7] = {"item": "wireless", "count": 1}
	land.set_person(SAM, {"bar": bar})
	t.eq(set_down(2), "", "")
	var now: Array = land.state.people[SAM].bar
	t.eq(now[2], null, "slot 2 empty")
	t.eq(now[7], {"item": "wireless", "count": 1}, "slot 7 keeps its radio")


func on_a_crate() -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": HERE + Vector2i(0, 3), "turn": 0, "left": 0, "slots": Bag.empty(4)}})
	return id


func test_take_down_with_full_hands(t):
	begin()
	var id: int = put()
	land.set_person(SAM, {"bar": range(Things.BAR).map(func(_i): return {"item": "flowers", "count": Things.STACK})})
	fill_pack(SAM)
	t.eq(land.request(SAM, "take_down", {"id": id}), Homestead.NO_ROOM_YET, "no storage yet")
	t.eq(land.state.builds.has(id), true, "the radio stays")
	var crate: int = on_a_crate()
	land.set_build(crate, {"slots": range(4).map(func(_i): return {"item": "grass", "count": Things.STACK})})
	t.eq(land.request(SAM, "take_down", {"id": id}), Homestead.NO_ROOM, "storage full too")
	t.eq(land.state.builds.has(id), true, "")


func test_order_a_radio(t):
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.state.money = 1000
	land.state.hour = 10.0
	var order := func(many: int) -> String: return land.request(SAM, "order", {"from": "radio", "goods": {"wireless": many}, "way": Pages.STANDARD})
	t.eq(Pages.BUSINESSES.radio.sells, {"wireless": 40}, "")
	t.eq(Pages.stacks({"wireless": 9}), 9, "")
	t.eq(order.call(9), Orders.TOO_MUCH % [9, 8], "9 stacks over 8")
	t.eq(order.call(161), Homestead.NONSENSE, "")
	t.eq(land.state.money, 1000, "nothing was taken")
	t.eq(order.call(2), "", "")
	t.eq(land.state.money, 1000 - 80 - 15, "")
	land.state.day += 1
	land.state.hour = 10.1
	for i in 1200:
		land.orders.step(0.05)
		land.traffic.step(0.05)
	var pallets: Array = land.state.builds.values().filter(func(one): return one.what == "pallet")
	t.eq(pallets.size(), 1, "")
	var slots: Array = pallets[0].slots.filter(func(slot): return slot != null)
	t.eq(slots, [{"item": "wireless", "count": 1}, {"item": "wireless", "count": 1}], "two slots of one radio each")


func test_fields_survive_the_join_state(t):
	begin()
	var id: int = put()
	tune(id, SAM, true, "country", 8)
	# A friend joining is sent the whole state; it comes through the wire and is read the way a save is.
	var sent: Dictionary = bytes_to_var(var_to_bytes(land.state))
	var theirs := Homestead.new(sent, {})
	var radio: Dictionary = theirs.state.builds[id]
	t.eq([radio.is_on, radio.station, radio.volume, radio.tuned_by], [true, "country", 8, SAM], "")


func test_the_valve_radio_plays(t):
	# SAM sets a valve_radio down from the hotbar: the build has RadioDial.fields({}) and by "".
	begin()
	var bar: Array = Bag.empty(Things.BAR)
	bar[0] = {"item": "valve_radio", "count": 1}
	land.set_person(SAM, {"bar": bar})
	t.eq(set_down(0), "", "")
	var radio: int = land.state.next_id - 1
	var build: Dictionary = land.state.builds[radio]
	t.eq([build.what, build.left, build.by], ["valve_radio", 0, ""], "")
	t.eq(RadioDial.fields(build), RadioDial.fields({}), "")
	t.eq(land.request(SAM, "tune", {"id": radio, "is_on": true, "station": "jazz", "volume": 4}), "")
	t.eq([land.state.builds[radio].is_on, land.state.builds[radio].station], [true, "jazz"])
	t.ok(RadioDial.is_radio("valve_radio") and RadioDial.is_radio("wireless") and not RadioDial.is_radio("bell"))
	t.eq(RadioDial.KINDS, ["wireless", "valve_radio"])
	# A save's valve radio with odd fields is put right as it opens, as the wireless is.
	var opened := land.state.duplicate(true)
	opened.builds[radio].volume = 99
	t.eq(Homestead.new(opened, land.today.duplicate(true)).state.builds[radio].volume, RadioDial.MOST_VOLUME, "")
