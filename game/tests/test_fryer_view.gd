extends "res://tests/build_main.gd"

# The fryer in the world: what hovering over it says, what a click or F asks the host, the fry loop by cue, one smoke alarm a
# zone, the sounds of its news, its smoke and steam, and the basket's look. Every PC works these out from the stamps and the
# cook clock.

const NOW := 100.0


# The host, keeping what it was asked.
class Recorded:
	extends Homestead
	var asked := []

	func request(name: String, action: String, args: Dictionary) -> String:
		asked.append([action, args.duplicate(true)])
		return super(name, action, args)


# As open_main, but on a host that keeps what it's asked, with the land round the start cleared.
func _open() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	land = Recorded.new(Homestead.start(7).state, Homestead._blank_day())
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(Plot.START) < 9.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	land.state.cook_clock = NOW
	Ages.set_clock(land.state)
	land.take_changes()
	_was = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	_folder_was = Session.folder
	Session.folder = TEST_FOLDER
	DirAccess.make_dir_recursive_absolute(TEST_FOLDER)
	main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	await frames(2)
	main.folks.facing = 0.0


func _close() -> void:
	close_main()
	Ages.cook_now = 0.0
	Ages.now = 0.0
	Ages.today = 0
	Clicks._at_press = 1
	land.state.zones.clear()
	Zones.changed()


# What the host changed, as the land's PCs hear it.
func _tell() -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func _asked() -> Array:
	return (land as Recorded).asked


# The cook clock, held still at this.
func _clock(at: float) -> void:
	land.state.cook_clock = at
	Ages.set_clock(land.state)


# A finished fryer right in front of me, with these fields.
func _fryer(fields := {}, cell := Vector2i(Plot.START.floor()) + Vector2i(1, 0)) -> int:
	var id := put_build("fryer", cell)
	if not fields.is_empty():
		land.set_build(id, fields)
	_tell()
	await frames(2)
	_clock(NOW)
	return id


func _fields(id: int, fields: Dictionary) -> void:
	land.set_build(id, fields)
	_tell()
	await frames(2)
	_clock(NOW)


func _hand(goods: Dictionary) -> void:
	var bar: Array = Bag.empty(land.state.people[SAM].bar.size())
	for item in goods:
		Bag.put(bar, item, goods[item])
	land.set_person(SAM, {"bar": bar, "pack": Bag.empty(land.state.people[SAM].pack.size())})
	_tell()
	main.hands.pick_slot(0)


func _down(at: float, food := "cut_chips", count := 2, more := {}) -> Dictionary:
	return {"food": food, "count": count, "in_by": [SAM], "down_at": at, "down_by": SAM}.merged(more, true)


func test_hints_follow_next(t):
	await _open()
	_hand({"cut_chips": 3})
	var fryer: int = await _fryer()
	t.eq(main.hands.usable(), fryer, "facing it")
	var put := "Click to put in %s. Shift fills the basket" % Things.some("cut_chips", 1)
	t.eq(put, "Click to put in 1 portion of cut chips. Shift fills the basket", "")
	t.eq(main._what_now(), [{"words": put}], "put in")
	await _fields(fryer, {"basket": {"food": "cut_chips", "count": 2, "in_by": [SAM]}})
	t.eq(main._what_now(), [{"words": put}, {"key": "F"}, {"words": "Lower the basket"}], "more to put in, or F lowers it")
	_hand({})
	t.eq(main._what_now(), [{"words": "Click to lower the basket"}], "lower")
	await _fields(fryer, {"basket": _down(NOW - 5.0)})
	t.eq(main._what_now(), [{"words": "Cooking. Shake it when the oil goes quiet"}], "wait for the shake")
	await _fields(fryer, {"basket": _down(NOW - 25.0)})
	t.eq(main._what_now(), [{"words": "Click to shake the basket"}], "shake")
	await _fields(fryer, {"basket": _down(NOW - 25.0, "cut_chips", 2, {"shaken_by": SAM})})
	t.eq(main._what_now(), [{"words": "Cooking. Lift it when the bubbling calms"}], "wait for the lift")
	await _fields(fryer, {"basket": _down(NOW - 50.0)})
	t.eq(main._what_now(), [{"words": "Click to lift the basket"}], "lift")
	await _fields(fryer, {"basket": {}, "hanging": {"item": "hot_chips", "count": 3, "cold_at": NOW + 60.0}})
	t.eq(main._what_now(), [{"words": "Click to take 2 bags of hot chips"}], "as many as fit")
	land.set_person(SAM, {"plates": Plates.of(["garden_salad"])})
	t.eq(main._what_now(), [{"words": "Click to take 1 bag of hot chips"}], "")
	land.set_person(SAM, {"plates": Plates.of(["garden_salad", "garden_salad"])})
	t.eq(main._what_now(), [{"words": Dishes.HANDS_FULL}], "full hands")
	land.set_person(SAM, {"plates": []})
	await _fields(fryer, {"hanging": {"item": Ages.BURNT, "count": 2, "cold_at": 0.0}})
	t.eq(main._what_now(), [{"words": "Click to take the burnt food"}], "")
	await _fields(fryer, {"hanging": {"item": Ages.ROTTEN, "count": 2, "cold_at": 0.0}})
	t.eq(main._what_now(), [{"words": "Click to take the rotten food"}], "")
	await _fields(fryer, {"hanging": {}})
	t.eq(main._what_now(), [{"words": "Put cut chips or raw wings in the basket"}], "nothing to put in")
	_close()


func test_a_click_asks_fry(t):
	await _open()
	_hand({"cut_chips": 2})
	var fryer: int = await _fryer()
	_asked().clear()
	main.open_build(fryer)
	t.eq(_asked(), [["fry", {"id": fryer, "does": "put_in", "all": false, "slot": 0, "seen": 0, "now": Ages.cook_now}]], "")
	t.eq(land.state.builds[fryer].basket.count, 1, "one goes in")
	_tell()
	await frames(2)
	_hand({"cut_chips": 6})
	_asked().clear()
	Clicks._at_press = 100
	main.open_build(fryer)
	Clicks._at_press = 1
	t.eq(_asked().size(), 1, "")
	t.eq([_asked()[0][1].does, _asked()[0][1].all, _asked()[0][1].seen], ["put_in", true, 1], "Shift fills it")
	t.eq(land.state.builds[fryer].basket.count, 4, "")
	# Two in the basket and more carried: a click puts in, and F lowers it.
	await _fields(fryer, {"basket": {"food": "cut_chips", "count": 2, "in_by": [SAM]}})
	_asked().clear()
	main._use_fryer(fryer, false, true)
	t.eq(_asked().size(), 1, "")
	t.eq(_asked()[0][1].does, "lower", "F lowers what's in")
	t.ok(Frying.is_down(land.state.builds[fryer].basket), "it's down")
	t.near(land.state.builds[fryer].basket.down_at, NOW, "on the cook clock")
	_close()


func test_a_wait_click_asks_nothing(t):
	await _open()
	_hand({})
	var fryer: int = await _fryer({"basket": _down(NOW - 5.0)})
	_asked().clear()
	main.around.news.clear()
	main.open_build(fryer)
	t.eq(_asked(), [], "nothing asked")
	t.eq(main.around.news.showing(), ["Cooking. Shake it when the oil goes quiet"], "only said")
	main.around.news.clear()
	await _fields(fryer, {"basket": {}})
	main._use_fryer(fryer, false, true)
	t.eq(_asked(), [], "")
	t.eq(main.around.news.showing(), ["Put cut chips or raw wings in the basket"], "")
	_close()


# A batch hanging gone cold: the hint drops "hot" and says it's for the bin.
func test_a_cold_batch_hint_says_bin(t):
	var person := {"plates": []}
	var cold := {"hanging": {"item": "hot_chips", "count": 2, "cold_at": NOW - 1.0}}
	t.eq(Main.fryer_words(cold, "take", person, "", NOW), [{"words": "Click to take 2 bags of chips. %s" % Hot.CANT_SERVE}], "")
	t.eq(Hot.CANT_SERVE, "Gone cold. It can't be served. Throw it in a bin.", "")
	var wings := {"hanging": {"item": "chicken_wings", "count": 1, "cold_at": NOW}}
	t.eq(Main.fryer_words(wings, "take", person, "", NOW), [{"words": "Click to take 1 box of chicken wings. %s" % Hot.CANT_SERVE}], "cold at now")
	var hot := {"hanging": {"item": "hot_chips", "count": 2, "cold_at": NOW + 1.0}}
	t.eq(Main.fryer_words(hot, "take", person, "", NOW), [{"words": "Click to take 2 bags of hot chips"}], "still hot")


# My cook clock a moment ahead of the host's: a shake click the host judges too soon is told it's still cooking.
func test_a_click_ahead_of_the_host_is_told(t):
	await _open()
	_hand({})
	var fryer: int = await _fryer({"basket": _down(NOW - 19.5)})
	Ages.cook_now = NOW + 1.0
	_asked().clear()
	main.around.news.clear()
	main.open_build(fryer)
	t.eq(_asked().size(), 1, "asked")
	t.eq(_asked()[0][1].does, "shake", "")
	t.ok(not land.state.builds[fryer].basket.has("shaken_by"), "the host says it's too soon")
	t.eq(main.around.news.showing(), [Frying.SHAKE_WORDS], "and I'm told")
	_close()


func test_fry_loop_follows_the_cue(t):
	await _open()
	var fryer: int = await _fryer()
	var sounds: Sounds = main._sounds
	var at := Plot.middle_of(land.state.builds[fryer])
	var key := "fry %d" % fryer
	var cues := {"busy": _down(NOW - 5.0), "thick": _down(NOW - 25.0), "calm": _down(NOW - 50.0), "smoking": _down(NOW - 70.0)}
	for cue in cues:
		await _fields(fryer, {"basket": cues[cue]})
		t.eq(Frying.cue(cues[cue], NOW), cue, "")
		sounds.ears = at
		main._land_sounds._hear_fryers()
		t.ok(sounds.sounding().has(key), "%s is heard" % cue)
		if sounds.sounding().has(key):
			var how: Vector2 = LandSounds.FRY_CUES[cue]
			t.near(sounds._loops[key].wants, how.x, "%s loudness" % cue)
			t.near(sounds._loops[key].player.pitch_scale, how.y, "%s pitch" % cue)
	var pairs: Array = LandSounds.FRY_CUES.values()
	for i in pairs.size():
		for j in range(i + 1, pairs.size()):
			t.ok(pairs[i] != pairs[j], "each cue sounds its own")
	await _fields(fryer, {"basket": {}})
	for i in 2:
		main._land_sounds._hear_fryers()
		sounds._process(10.0)
	t.ok(not sounds.sounding().has(key), "no cue, no loop")
	_close()


func _zone(cells: Rect2i) -> void:
	var tiles := {}
	for cell in Plot.cells(cells):
		tiles[cell] = true
	land.state.zones[1] = {"name": "Shop 1", "cells": tiles, "by": SAM, "is_auto": true, "is_painted": false}
	Zones.changed()


func _alarms() -> Array:
	return main._sounds.sounding().filter(func(key): return main._sounds._loops[key].player.stream == main._sounds._streams["smoke_alarm"])


func test_one_alarm_loop_per_zone(t):
	await _open()
	var start := Vector2i(Plot.START.floor())
	_zone(Rect2i(start - Vector2i(3, 3), Vector2i(7, 7)))
	var burning := {"basket": _down(NOW - 80.0)}
	var a: int = await _fryer(burning, start + Vector2i(1, 0))
	var b: int = await _fryer(burning, start + Vector2i(2, 2))
	var outside: int = await _fryer(burning, start + Vector2i(-1, -5))
	var quiet: int = await _fryer({"basket": _down(NOW - 5.0)}, start + Vector2i(-2, 1))
	t.eq(Zones.zone_of(land.state, outside), 0, "outside every zone")
	t.eq(main._builds.fryers.size(), 4, "every fryer is listed")
	# In the zone, a tile and a bit from the fryer outside it.
	main._sounds.ears = Vector2(start) + Vector2(0.5, -2.5)
	main._land_sounds._hear_fryers()
	t.eq(_alarms().size(), 2, "one for the zone, one for the fryer outside it: %s" % [_alarms()])
	# The zone's lowest alarming fryer stops: its alarm goes on, from the other.
	await _fields(a, {"basket": {}})
	main._sounds.ears = Vector2(start) + Vector2(0.5, -2.5)
	main._land_sounds._hear_fryers()
	t.eq(_alarms().size(), 2, "the same two")
	t.ok(_alarms().has("alarm zone 1"), "kept by zone")
	for id in [b, outside]:
		land.set_build(id, {"basket": {}})
	_tell()
	await frames(2)
	_clock(NOW)
	for i in 2:
		main._land_sounds._hear_fryers()
		main._sounds._process(10.0)
	t.eq(_alarms(), [], "nothing alarming, nothing heard")
	t.ok(quiet != 0, "")
	_close()


func test_alarm_fades_at_the_zone_edge(t):
	start()
	clear_land()
	var tiles := {}
	for cell in Plot.cells(Rect2i(20, 20, 4, 4)):
		tiles[cell] = true
	land.state.zones[1] = {"name": "Shop 1", "cells": tiles, "by": SAM, "is_auto": true, "is_painted": false}
	Zones.changed()
	var alarm := {"id": 1, "at": Vector2(21.5, 21.5), "zone": 1}
	t.near(LandSounds.alarm_loudness(land.state, alarm, Vector2(23.5, 23.5)), 1.0, "in the zone, full")
	t.near(LandSounds.alarm_loudness(land.state, alarm, Vector2(26.0, 22.0)), 0.5, "2 tiles outside, half")
	t.near(LandSounds.alarm_loudness(land.state, alarm, Vector2(29.0, 22.0)), 0.0, "5 tiles outside, silent")
	var alone := {"id": 2, "at": Vector2(40.5, 40.5), "zone": 0}
	t.near(LandSounds.alarm_loudness(land.state, alone, Vector2(40.5, 40.5)), 1.0, "outside every zone, full at the fryer")
	t.near(LandSounds.alarm_loudness(land.state, alone, Vector2(42.5, 40.5)), 0.5, "")
	t.near(LandSounds.alarm_loudness(land.state, alone, Vector2(45.5, 40.5)), 0.0, "")
	land.state.zones.clear()
	Zones.changed()


func test_news_sounds(t):
	await _open()
	var fryer: int = await _fryer()
	var at := Plot.middle_of(land.state.builds[fryer])
	var sounds: Sounds = main._sounds
	sounds.muted = false
	sounds.ears = at
	var heard := {"lower": "plunge", "shake": "basket", "lift": "lifted"}
	for did in heard:
		sounds._when.clear()
		main._land_sounds.hear({"do": "fryer", "id": fryer, "did": did, "by": SAM, "at": at, "many": 2})
		t.ok(sounds._when.has(heard[did]), "%s plays %s" % [did, heard[did]])
	sounds._when.clear()
	main._land_sounds.hear({"do": "fried", "dish": "hot_chips", "many": 2, "to_hotbox": 2, "id": fryer, "at": at})
	t.ok(sounds._when.has("put_leafy"), "the tip into the hotbox")
	sounds._when.clear()
	main._land_sounds.hear({"do": "fried", "dish": "hot_chips", "many": 2, "to_hotbox": 0, "id": fryer, "at": at})
	t.ok(not sounds._when.has("put_leafy"), "nothing tipped, nothing heard")
	_close()


func test_smoke_and_steam(t):
	var chips := _down(NOW - 70.0)
	for seconds in [5.0, 50.0, 64.0, 66.0, 90.0, 104.0, 106.0]:
		var fryer := {"what": "fryer", "left": 0, "basket": _down(NOW - seconds)}
		t.eq(FryerLook.smokes(fryer, NOW), Frying.smokes(fryer.basket, NOW), "smoke at %d s" % seconds)
	t.ok(FryerLook.smokes({"what": "fryer", "left": 0, "basket": chips}, NOW), "")
	t.ok(not FryerLook.smokes({"what": "fryer", "left": 1, "basket": chips}, NOW), "not before it's finished")
	t.ok(FryerLook.steams({"what": "fryer", "left": 0, "basket": _down(NOW - 5.0)}, NOW), "busy oil steams")
	t.ok(not FryerLook.steams({"what": "fryer", "left": 0, "basket": _down(NOW - 50.0)}, NOW), "calm oil doesn't")
	t.ok(not FryerLook.steams({"what": "fryer", "left": 0, "basket": {}}, NOW), "nor an empty fryer")
	var hanging := {"what": "fryer", "left": 0, "basket": {}, "hanging": {"item": "hot_chips", "count": 2, "cold_at": NOW + 30.0}}
	Ages.cook_now = NOW
	t.ok(FryerLook.steams(hanging, NOW), "a hot dish hanging steams")
	hanging.hanging.cold_at = NOW - 1.0
	t.ok(not FryerLook.steams(hanging, NOW), "not once it's cold")
	hanging.hanging = {"item": Ages.BURNT, "count": 2, "cold_at": 0.0}
	t.ok(not FryerLook.steams(hanging, NOW), "nor burnt food")
	Ages.now = 10.0
	var hot := {"item": "hot_chips", "count": 2, "day": 0, "hot": 12.0}
	t.ok(Builds.steams({"what": "hotbox", "left": 0, "slots": [hot] + Bag.empty(7)}), "a hotbox with a hot slot")
	t.ok(not Builds.steams({"what": "hotbox", "left": 0, "slots": [hot.merged({"hot": 9.0}, true)] + Bag.empty(7)}), "not with cold food")
	t.ok(not Builds.steams({"what": "hotbox", "left": 0, "slots": Bag.empty(8)}), "nor none")
	Ages.now = 0.0
	Ages.cook_now = 0.0
	# Drawn, from the frame's cook clock.
	await _open()
	var fryer: int = await _fryer({"basket": _down(NOW - 70.0)})
	await frames(2)
	var drawn: Dictionary = main._builds._drawn[fryer]
	t.ok(drawn.fry_smoke.emitting, "smoke while it's smoking")
	t.ok(not drawn.fry_steam.emitting, "")
	await _fields(fryer, {"basket": _down(NOW - 5.0)})
	await frames(2)
	t.ok(not drawn.fry_smoke.emitting and drawn.fry_steam.emitting, "steam off busy oil")
	_close()


func test_basket_colours(t):
	var want := {
		"cut_chips": ["f2e3b0", "e0a83a", "9a5a24", "2a2420"],
		"cut_sweet_chips": ["ffb890", "f08434", "8f4420", "2a2420"],
		"wings": ["e9a3a0", "b8642c", "7a3a1c", "2a2420"],
	}
	for food in want:
		var seen := {}
		for stage in 4:
			var colour := FryerLook.food_colour(food, stage)
			t.eq(colour, Color(want[food][stage]), "%s at %d" % [food, stage])
			seen[colour] = true
		t.eq(seen.size(), 4, "every stage of %s its own" % food)
	for food in ["cut_chips", "cut_sweet_chips", "wings"]:
		var loose := FryerLook.spread(FryerLook.pieces(food, 4, false))
		var bunched := FryerLook.spread(FryerLook.pieces(food, 4, true))
		t.ok(bunched < loose * 0.7, "%s bunch to the middle: %f against %f" % [food, bunched, loose])
		t.eq(FryerLook.pieces(food, 4, true).size(), FryerLook.pieces(food, 4, false).size(), "")
		t.ok(FryerLook.pieces(food, 1, false).size() < FryerLook.pieces(food, 4, false).size(), "more portions, more pieces")
	# Built once a state.
	var fryer := {"what": "fryer", "left": 0, "basket": _down(NOW - 25.0)}
	t.ok(FryerLook.basket(fryer, NOW) == FryerLook.basket(fryer, NOW + 1.0), "kept")
	t.ok(FryerLook.basket(fryer, NOW) != FryerLook.basket(fryer, NOW - 10.0), "thick and busy are drawn apart")
	t.ok(FryerLook.basket({"what": "fryer"}, NOW) != null, "an empty one has its basket")


func test_a_small_step_back_changes_no_cue(t):
	t.eq(FryerLook.steady(99.97, 100.0), 100.0, "a snap back of tens of ms is held")
	t.eq(FryerLook.steady(100.2, 100.0), 100.2, "forward goes on")
	t.eq(FryerLook.steady(10.0, 100.0), 10.0, "a new clock is taken")


# The cook clock, held at this: no frame creeps it on (see Ages.creep).
func _still(at: float) -> void:
	Ages.cook_now = at
	Ages._said = at - 2.0 * Homestead.CLOCK_SECONDS


# Where they're used, the fry loop and the drawn basket read the held clock: just past the shake, a snap back of 0.03 s
# leaves both thick, though the clock alone would say busy.
func test_a_snap_back_keeps_the_thick_cue_where_its_used(t):
	await _open()
	var fryer: int = await _fryer({"basket": _down(NOW - Frying.FOODS.cut_chips.shake)})
	var sounds: Sounds = main._sounds
	var key := "fry %d" % fryer
	var build: Dictionary = land.state.builds[fryer]
	_still(NOW + 0.01)
	await frames(2)
	sounds.ears = Plot.middle_of(build)
	main._land_sounds._hear_fryers()
	t.eq(Frying.cue(build.basket, Ages.cook_now), "thick", "just past the shake")
	t.near(sounds._loops[key].player.pitch_scale, LandSounds.FRY_CUES.thick.y, "thick")
	var thick := FryerLook.basket(build, NOW + 0.01)
	t.ok(main._builds._drawn[fryer].basket.mesh == thick, "drawn thick")
	_still(Ages.cook_now - 0.03)
	t.eq(Frying.cue(build.basket, Ages.cook_now), "busy", "the clock alone says busy")
	t.ok(thick != FryerLook.basket(build, Ages.cook_now), "and would draw it busy")
	main._land_sounds._hear_fryers()
	t.near(sounds._loops[key].player.pitch_scale, 0.8, "still heard thick")
	await frames(2)
	t.ok(main._builds._drawn[fryer].basket.mesh == thick, "still drawn thick")
	_close()


# Only the nearest few fryers' oil is heard, as with the road.
func test_at_most_three_fry_loops(t):
	await _open()
	var start := Vector2i(Plot.START.floor())
	var ids := []
	for off in [Vector2i(1, 0), Vector2i(0, 2), Vector2i(-3, 0), Vector2i(-4, 2), Vector2i(5, 1)]:
		ids.append(await _fryer({"basket": _down(NOW - 5.0)}, start + off))
	t.eq(main._builds.fryers.size(), 5, "")
	var sounds: Sounds = main._sounds
	for i in 2:
		sounds.ears = Plot.START
		main._land_sounds._hear_fryers()
		sounds._process(10.0)
	var heard: Array = sounds.sounding().filter(func(key): return key.begins_with("fry "))
	heard.sort()
	var nearest: Array = ids.slice(0, LandSounds.MOST_FRYERS).map(func(id): return "fry %d" % id)
	nearest.sort()
	t.eq(LandSounds.MOST_FRYERS, 3, "")
	t.eq(heard, nearest, "the nearest three")
	_close()


func test_sound_files(t):
	for name in ["fry", "smoke_alarm", "basket-1", "basket-2", "basket-3", "plunge-1", "plunge-2", "plunge-3"]:
		t.ok(FileAccess.file_exists("res://sounds/%s.ogg" % name), name)
	t.eq([Sounds.TAKES.get("basket"), Sounds.TAKES.get("plunge")], [3, 3], "")
	t.ok("fry" in Sounds.LOOPS and "smoke_alarm" in Sounds.LOOPS, "")
