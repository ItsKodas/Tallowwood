extends "res://tests/helper.gd"

# Ray, Col and Dot remember the last order from their shop, a phone order once it's delivered or a buy in person, and say
# who placed it once to each of us, as their hello.

const KIM := "Kim"
const JOS_RADIO := "Your mate Jo got the radio off me."


# names on their own land with $500 at 10 am on day 3, no traffic coming.
func open_up(names := [SAM, JO]) -> void:
	start(names)
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.state.day = 3
	land.state.hour = 10.0
	land.change({"do": "money", "money": 500})
	for name in names:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
	land.take_changes()


# name in town, standing in front of the display.
func at(name: String, display: int) -> void:
	var build: Dictionary = Town.layout().builds[display]
	land.send_to(name, Town.IN_TOWN, Town.to_sim(Vector2(Town.front_cells(build)[0]) + Vector2.ONE * 0.5))


# The first display in shop showing item.
func shown_at(shop: String, item: String) -> int:
	for id: int in Town.displays(shop):
		if Town.layout().builds[id].get("shows", "") == item:
			return id
	return -1


func buy(name: String, display: int) -> String:
	return land.request(name, "buy", {"display": display, "deliver": false, "many": 1})


# JO rings Ray's for a radio, and it's delivered on day 3.
func jos_radio_comes() -> void:
	land.request(JO, "order", {"from": "radio", "goods": {"wireless": 1}, "way": Pages.EXPRESS})
	var id: int = land.state.orders.keys()[0]
	land.orders.unload(id, 24.0)


func test_a_delivered_phone_order_is_remembered(t):
	open_up()
	t.eq(land.request(JO, "order", {"from": "radio", "goods": {"wireless": 1}, "way": Pages.EXPRESS}), "", "")
	t.eq(land.state.town.remembers, {}, "not till it's here")
	var id: int = land.state.orders.keys()[0]
	land.orders.unload(id, 24.0)
	t.eq(land.state.orders, {}, "it came")
	t.eq(land.state.town.remembers, {"rays": {"by": JO, "item": "wireless", "day": 3}}, "")
	t.eq(TownWords.remembers(land.state, "rays", SAM), JOS_RADIO)
	t.eq(TownWords.remembers(land.state, "rays", JO), "You got the radio off me. All good with it?")
	t.eq(TownWords.remembers(land.state, "cols", SAM), "")


func test_other_deliveries_are_not_remembered(t):
	open_up()
	t.eq(land.request(SAM, "order", {"from": "garden", "goods": {"flowers": 5}, "way": Pages.STANDARD}), "", "")
	var id: int = land.state.orders.keys()[0]
	land.orders.unload(id, 24.0)
	t.eq(land.state.orders, {}, "it came")
	t.eq(land.state.town.remembers, {}, "nobody in town sold it")


func test_the_dearest_thing_is_named(t):
	t.eq(TownTrade.main_item("seeds", {"radish_seeds": 10, "tomato_seeds": 2}), "radish_seeds")  # $10 against $8
	t.eq(TownTrade.main_item("seeds", {"tomato_seeds": 1, "pineapple_tops": 1}), "tomato_seeds")  # $4 each: sells order
	t.eq(TownTrade.main_item("seeds", {"pineapple_tops": 1, "tomato_seeds": 1}), "tomato_seeds", "whatever order it's in")
	t.eq(TownTrade.main_item("camping", {"day_pack": 1, "hiking_pack": 1}), "hiking_pack")
	t.eq(TownTrade.main_item("camping", {"day_pack": 3, "hiking_pack": 1}), "day_pack", "$120 against $100")


func test_a_cancelled_order_is_forgotten(t):
	open_up()
	t.eq(land.request(JO, "order", {"from": "seeds", "goods": {"tomato_seeds": 5}, "way": Pages.STANDARD}), "", "")
	var id: int = land.state.orders.keys()[0]
	t.eq(land.request(JO, "cancel_order", {"id": id}), "", "")
	t.eq(land.state.town.remembers, {}, "")
	t.eq(TownWords.remembers(land.state, "dots", SAM), "")


func test_buying_in_person_is_remembered_in_one_change(t):
	open_up()
	var valve := shown_at("rays", "valve_radio")
	at(SAM, valve)
	land.take_changes()
	t.eq(buy(SAM, valve), "")
	var towns: Array = land.take_changes().filter(func(change): return change.do == "town")
	t.eq(towns.size(), 1, "one town change")
	if towns.size() == 1:
		t.eq(towns[0].town.remembers.get("rays"), {"by": SAM, "item": "valve_radio", "day": 3}, "")
	t.eq(TownWords.remembers(land.state, "rays", JO), "Your mate Sam got the valve radio off me.")
	t.eq(TownWords.remembers(land.state, "rays", SAM), "You got the valve radio off me. All good with it?")
	# Lorna and Bert don't say.
	var star := shown_at("lornas", "neon_star")
	at(SAM, star)
	t.eq(buy(SAM, star), "")
	var town: Dictionary = land.state.town.duplicate(true)
	town.shown[0] = "old_milk_crate"
	land.change({"do": "town", "town": town})
	var crate: int = Town.displays("berts")[0]
	at(SAM, crate)
	t.eq(buy(SAM, crate), "")
	t.eq(land.state.town.remembers.keys(), ["rays"], "no lornas or berts")
	# A refused buy isn't remembered.
	var tomato := shown_at("dots", "tomato_seeds")
	at(JO, tomato)
	land.state.hour = 8.0
	t.eq(buy(JO, tomato), "Dot's is shut. Opens at 9.")
	t.eq(land.state.town.remembers.keys(), ["rays"], "")


func test_keeper_names_the_new_name(t):  # Review Focus 4
	open_up()
	jos_radio_comes()
	People.rename(land.state, JO, "Joanne")
	t.eq(land.state.town.remembers.rays.by, "Joanne")
	t.eq(TownWords.remembers(land.state, "rays", SAM), "Your mate Joanne got the radio off me.")
	t.eq(TownWords.remembers(land.state, "rays", "Joanne"), "You got the radio off me. All good with it?")


var _luck := RandomNumberGenerator.new()


# One of their ordinary hellos.
func is_hello(shop: String, words: String) -> bool:
	return TownTalk.HELLOS[shop].values().any(func(lines): return words in lines)


func test_keeper_forgets(t):  # Review Focus 4
	open_up()
	land.state.town.remembers = {"rays": {"by": "Zed", "item": "wireless", "day": 3}}
	t.eq(TownWords.remembers(land.state, "rays", SAM), "", "Zed's not one of us")
	t.ok(is_hello("rays", TownFolk.hello_for(land.state, "rays", SAM, _luck, [])), "an ordinary hello")
	land.state.town.remembers = {"rays": {"by": JO, "item": "wireless", "day": 1}}
	land.state.day = 8
	t.eq(TownWords.remembers(land.state, "rays", SAM), JOS_RADIO, "7 days on")
	land.state.day = 9
	t.eq(TownWords.remembers(land.state, "rays", SAM), "", "8 days on")
	for i in 3:
		t.ok(is_hello("rays", TownFolk.hello_for(land.state, "rays", SAM, _luck, [])), "")
	# Jo's gone home.
	land.state.day = 2
	t.eq(TownWords.remembers(land.state, "rays", SAM), JOS_RADIO, "")
	land.state.people.erase(JO)
	t.eq(TownWords.remembers(land.state, "rays", SAM), "", "")
	t.ok(is_hello("rays", TownFolk.hello_for(land.state, "rays", SAM, _luck, [])), "never an empty name")


func test_a_memory_is_said_once(t):
	open_up([SAM, JO, KIM])
	jos_radio_comes()
	var heard := []
	t.eq(TownFolk.hello_for(land.state, "rays", SAM, _luck, heard), JOS_RADIO)
	t.ok(is_hello("rays", TownFolk.hello_for(land.state, "rays", SAM, _luck, heard)), "said once")
	t.ok(is_hello("rays", TownFolk.hello_for(land.state, "rays", SAM, _luck, heard)), "")
	# Jo's PC keeps its own.
	var jos := []
	t.eq(TownFolk.hello_for(land.state, "rays", JO, _luck, jos), "You got the radio off me. All good with it?")
	t.ok(is_hello("rays", TownFolk.hello_for(land.state, "rays", JO, _luck, jos)), "")
	# Each shop's said once too.
	t.ok(is_hello("cols", TownFolk.hello_for(land.state, "cols", SAM, _luck, heard)), "Col's nothing to say")
	# KIM buys a valve radio: a newer memory, said once again.
	var valve := shown_at("rays", "valve_radio")
	at(KIM, valve)
	t.eq(buy(KIM, valve), "")
	t.eq(TownFolk.hello_for(land.state, "rays", SAM, _luck, heard), "Your mate Kim got the valve radio off me.")
	t.ok(is_hello("rays", TownFolk.hello_for(land.state, "rays", SAM, _luck, heard)), "said once")


# Every memory a keeper could say, with names of 16 of the widest letters, in a bubble on the smallest window, as
# test_every_town_line_fits measures: never wider than a bubble goes, and over a head it never runs off the top. Said to whoever
# placed it, it's at most three lines. Said to a mate, with a name that long and the longest things, it's four, as tall as the
# tallest bubble a driver says already, "{by} built the fire? Tell {by} it's a beauty." with the same name.
func test_the_line_fits_a_bubble(t):
	var root: Window = Engine.get_main_loop().root
	var was := [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	var long := "WWWWWWWWWWWWWWWA"
	var me := "WWWWWWWWWWWWWWWB"
	var items: Array = TownStock.RAYS + TownStock.COLS + TownStock.DOTS
	for shop in TownStock.BUSINESSES:
		items.append_array(Pages.BUSINESSES[TownStock.BUSINESSES[shop]].sells.keys())
	var state := {"day": 1, "people": {long: {}, me: {}}, "town": {"remembers": {}}}
	var one_line := Brush.words_size("W").y
	var lines := []
	for item: String in items:
		var shop := TownStock.shop_of(item)
		state.town.remembers = {shop: {"by": long, "item": item, "day": 1}}
		lines.append(TownWords.remembers(state, shop, me))
		lines.append(TownWords.remembers(state, shop, long))
	t.ok(lines.has("Your mate %s got the strawberry runners off me." % long), "")
	var fire := Brush.note_size("{by} built the fire? Tell {by} it's a beauty.".replace("{by}", long), Overlay.SAYS_WIDTH)
	for line: String in lines:
		t.ok(line != "", "")
		var size := Brush.note_size(line, Overlay.SAYS_WIDTH)
		var most := 3.0 if line.begins_with("You got") else 4.0
		t.ok(size.y <= one_line * most + Brush.PAD.y * 2.0, "%s is %s high" % [line, size.y])
		t.ok(size.y <= fire.y, "")
		t.ok(size.x <= Overlay.SAYS_WIDTH + Brush.PAD.x * 2.0 + 1.0, "%s is %s wide" % [line, size.x])
		t.ok(size.y + 18.0 <= UiSize.LEAST_ROOM.y / 3.0, "")
	# With a short name, every one's at most three lines.
	state.people = {SAM: {}, JO: {}}
	for item: String in items:
		var shop := TownStock.shop_of(item)
		state.town.remembers = {shop: {"by": JO, "item": item, "day": 1}}
		var size := Brush.note_size(TownWords.remembers(state, shop, SAM), Overlay.SAYS_WIDTH)
		t.ok(size.y <= one_line * 3.0 + Brush.PAD.y * 2.0, "%s: %s high" % [item, size.y])
	root.size = was[0]
	root.content_scale_size = was[1]
	await Engine.get_main_loop().process_frame


func test_an_old_town_gets_an_empty_memory(t):
	var rng := RandomNumberGenerator.new()
	var shown := ["find_cooler", "", "find_servo_clock", "old_kero_tin", "find_bowser", "find_mile_post"]
	var state := {"day": 5, "town": {"shown": shown.duplicate(), "since": [1, 1, 1, 1, 1, 1], "found": {"find_kero_lamp": {"by": SAM, "day": 2}}}}
	TownTrade.fill_in(state, rng)
	t.eq(state.town.remembers, {}, "")
	t.eq([state.town.shown, state.town.since, state.town.found], [shown, [1, 1, 1, 1, 1, 1], {"find_kero_lamp": {"by": SAM, "day": 2}}], "the rest unchanged")
	state.town.remembers = {"rays": {"by": JO, "item": "wireless", "day": 2}, "lornas": {"by": JO, "item": "neon_star", "day": 2},
		"cols": {"by": 5, "item": "day_pack", "day": 2}, "dots": {"by": JO, "item": "nonsense", "day": 1}}
	TownTrade.fill_in(state, rng)
	t.eq(state.town.remembers, {"rays": {"by": JO, "item": "wireless", "day": 2}}, "")
	for bad in [[], "rays", 3, null]:
		state.town.remembers = bad
		TownTrade.fill_in(state, rng)
		t.eq(state.town.remembers, {}, "%s" % [bad])
	state.town.remembers = {"rays": {"by": JO, "item": "wireless", "day": 2.0}, "cols": "day_pack", 4: {"by": JO, "item": "wireless", "day": 2},
		"dots": {"by": JO, "item": "tomato_seeds"}}
	TownTrade.fill_in(state, rng)
	t.eq(state.town.remembers, {}, "a day that isn't whole, a memory that isn't one, a shop that isn't one, no day")
