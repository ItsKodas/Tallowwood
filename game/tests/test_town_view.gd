extends "res://tests/build_main.gd"

# The town on screen: a PC whose player is in town draws Tallowwood's main street through the stop's own Houses and Builds,
# blanks everything from the stop while away, and Folks is the one boundary between what's drawn and what's sent.

const RAY := "Ray"


# Changes as Session hands them on.
func tell() -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


# Sam goes to town, as the cab will send them, and the screen follows.
func to_town(spot := Town.ARRIVES[0]) -> void:
	land.send_to(SAM, Town.RIDING, Town.RIDING_SPOT)
	tell()
	land.send_to(SAM, Town.IN_TOWN, Town.to_sim(spot))
	tell()
	await frames()


func home(spot := Plot.START) -> void:
	land.send_to(SAM, Town.RIDING, Town.RIDING_SPOT)
	tell()
	land.send_to(SAM, Town.STOP, spot)
	tell()
	await frames()


# Until the town's people have come into view, one shape a frame: the keepers, and every townsperson who's out.
func town_folk_dressed() -> void:
	for i in 900:
		if main._town_folk.keepers().size() == 5 and main._town_folk.townsfolk().size() >= Townsfolk.HOW_MANY - townsfolk_away():
			return
		await frames(1)


# How many of the townsfolk are away for the night just now.
func townsfolk_away() -> int:
	var now := CabLook.view_now(land.state, main._since_clock)
	return range(Townsfolk.HOW_MANY).filter(func(who: int) -> bool:
		return Townsfolk.pose(who, Townsfolk.day_of(who, floori(now / 24.0), land.state.number, Weather.forced_in(land.state)),
			fposmod(now, 24.0)).is_away).size()


# An honesty box at the stop, finished, so a zone grows round it. Gives its zone.
func box_zone(cell: Vector2i) -> int:
	var id: int = land.state.next_id
	var build := {"what": Tills.BOX, "cell": cell, "turn": 0, "left": 0, "by": SAM}
	build.merge({"till": Tills.fresh(Tills.BOX), "coins": 0, "notes": []})
	land.change({"do": "build", "id": id, "build": build})
	return Zones.zone_of(land.state, id)


static func dressed(state: Dictionary) -> void:
	for name in state.people:
		var look: Dictionary = Looks.filled(state.people[name].look)
		for i in 60:
			if PersonLook.is_ready(look):
				break
			PersonLook.make_one(look)


func test_folks_sends_town_spots_far_off(t):
	var folks := Folks.new()
	folks.place = Town.IN_TOWN
	t.eq(folks.to_sent(Vector2(20.0, 17.0)), Town.to_sim(Vector2(20.0, 17.0)))
	t.eq(folks.to_drawn(Town.to_sim(Vector2(20.0, 17.0))), Vector2(20.0, 17.0))
	folks.place = Town.STOP
	t.eq(folks.to_sent(Vector2(20.0, 17.0)), Vector2(20.0, 17.0), "at the stop it's as it is")
	t.eq(folks.to_drawn(Vector2(20.0, 17.0)), Vector2(20.0, 17.0), "")
	folks.free()


# JO in town, SAM at the stop: a Folks in town draws JO, and one at the stop draws SAM. A rider is drawn by neither.
func test_folks_draws_only_my_place(t):
	var was := [Session.state, Session.me]
	var one := Homestead.start(7)
	for name in [SAM, JO, RAY]:
		one.arrive(name, Looks.clean({"name": name}))
	one.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]))
	one.send_to(RAY, Town.RIDING, Town.RIDING_SPOT)
	Session.state = one.state
	dressed(one.state)
	var tree: SceneTree = Engine.get_main_loop()
	# Sam's PC, at the stop.
	Session.me = SAM
	var at_stop := Folks.new()
	tree.root.add_child(at_stop)
	at_stop.enter(Plot.START, 0.0)
	t.eq(at_stop.place, Town.STOP, "")
	t.ok(at_stop.person_of(SAM) != null, "the stop draws Sam")
	t.ok(at_stop.person_of(JO) == null, "but not Jo, in town")
	t.ok(at_stop.person_of(RAY) == null, "nor Ray, in the cab")
	# Jo's PC, in town.
	Session.me = JO
	var in_town := Folks.new()
	tree.root.add_child(in_town)
	in_town.enter(Plot.START, 0.0)
	in_town.go_to_place(Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]), one.state.people[JO].moves)
	t.eq([in_town.place, in_town.spot, in_town.moves], [Town.IN_TOWN, Town.ARRIVES[1], 1], "Jo's put down at once where they landed")
	t.ok(in_town.person_of(JO) != null, "town draws Jo")
	t.ok(in_town.person_of(SAM) == null, "but not Sam, at the stop")
	t.ok(in_town.person_of(RAY) == null, "nor Ray")
	# Ray lands in town: Jo's PC snaps them to where they landed, never gliding from the stop.
	one.send_to(RAY, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[2]))
	in_town.change(RAY)
	t.ok(in_town.person_of(RAY) != null, "Ray's drawn once in town")
	t.eq(in_town._walks[RAY].latest(), Town.ARRIVES[2], "where Ray landed, in the town's own cells")
	# A place heard from the stop is nothing to town, and one in town is drawn in the town's own cells.
	in_town.hear(RAY, {"position": Vector2(30.0, 3.0), "facing": 0.0, "held": "", "work": ""})
	in_town.hear(RAY, {"position": Town.to_sim(Vector2(20.5, 20.5)), "facing": 0.0, "held": "", "work": ""})
	t.eq(in_town._walks[RAY].latest(), Vector2(20.5, 20.5), "")
	one.send_to(RAY, Town.RIDING, Town.RIDING_SPOT)
	in_town.change(RAY)
	t.ok(in_town.person_of(RAY) == null, "riding again, Ray's drawn nowhere")
	# What I send is far off, and Folks only walks the town.
	t.eq(in_town.to_sent(in_town.spot), Town.to_sim(Town.ARRIVES[1]), "")
	t.ok(in_town.blocked() == Town.blocked(), "town's own walls and gums")
	at_stop.free()
	in_town.free()
	Session.state = was[0]
	Session.me = was[1]


func test_walking_stays_in_town(t):
	var was := [Session.state, Session.me]
	var one := Homestead.start(7)
	one.arrive(SAM, Looks.clean({"name": SAM}))
	one.send_to(SAM, Town.IN_TOWN, Town.to_sim(Vector2(62.5, 21.0)))
	Session.state = one.state
	Session.me = SAM
	var folks := Folks.new()
	folks.enter(Plot.START, 0.0)
	folks.go_to_place(Town.IN_TOWN, Town.to_sim(Vector2(62.5, 21.0)), 1)
	var spot := folks.spot
	for i in 40:
		spot = Walking.step(spot, Vector2.RIGHT, 0.1, folks.blocked())
	t.ok(Town.can_walk(spot) and spot.x < Town.SIZE.x, "the east end of the street is as far as anyone goes: %s" % spot)
	spot = Vector2(20.5, 30.5)
	for i in 80:
		spot = Walking.step(spot, Vector2.DOWN, 0.1, folks.blocked())
	t.ok(Town.can_walk(spot) and spot.y < Town.SIZE.y, "and the back of the park: %s" % spot)
	folks.free()
	Session.state = was[0]
	Session.me = was[1]


# A swing or a build key in town asks nothing of the session.
func test_hands_stand_down_in_town(t):
	await open_main()
	var asked := []
	var said := []
	Session.answered.connect(func(action, _why): asked.append(action))
	main.hands.said.connect(func(text): said.append(text))
	await to_town()
	t.eq(main.folks.place, Town.IN_TOWN, "")
	t.ok(not main.is_at_stop(), "")
	asked.clear()
	# An axe in hand, and a tree at the stop on the very cell in front of me in town.
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[0] = {"item": "axe", "count": 1}
	land.set_person(SAM, {"bar": bar})
	land.change({"do": "wild", "cell": Vector2i(main.folks.spot.floor()) + Vector2i(1, 0), "what": "gum"})
	tell()
	main.hands.pick_slot(0)
	main.folks.facing = 0.0
	main.hands.press(true)
	await frames(30)
	main.hands.press(false)
	await frames()
	t.eq(main.hands.usable(), 0, "nothing at the stop to use from town")
	t.eq(main.hands.seat_beside(), 0, "")
	t.eq(main.hands.bell_behind(), 0, "")
	for key in [KEY_B, KEY_C]:
		press(key)
	await frames()
	t.eq(asked, [], "nothing asked of the session")
	t.ok(not main.build_mode.is_on and main.crafting() == null, "no build mode or crafting")
	t.ok(said.count(Homestead.AWAY) >= 2, "each key says why: %s" % [said])
	# The map, the phone, the backpack and Y still work.
	press(KEY_M)
	t.ok(main.map.visible and main.map.place == Town.IN_TOWN, "town's map")
	press(KEY_M)
	t.ok(not main.map.visible, "and shut again")
	press(KEY_I)
	t.ok(main.panel is CharacterPanel, "the backpack")
	press(KEY_I)
	press(KEY_Y)
	t.ok(main.panel is BusinessPanel, "Y")
	t.eq(main._what_now(), [], "no zone hint from the stop's cells")
	press(KEY_Y)
	close_main()


# In town, leave the game, then host a new one: Folks.place is STOP and the town is hidden.
func test_leaving_in_town_shows_the_stop_next_game(t):
	await open_main()
	await to_town()
	t.ok(main._town.visible and main._town_folk.visible, "the town's shown")
	t.eq(main.shown, Town.layout(), "")
	t.ok(not main._land.visible and not main._highway.visible and not main._wild.visible, "and nothing from the stop")
	# A new game, as hosting again would bring.
	land = Homestead.start(8)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.take_changes()
	Session.state = land.state
	Session.world = land
	main._on_joined(Plot.START, 0.0)
	await frames()
	t.eq(main.folks.place, Town.STOP, "")
	t.ok(not main._town.visible and not main._town_folk.visible, "the town's hidden")
	t.ok(main.shown == Session.state, "the stop's drawn")
	t.ok(main._land.visible and main._highway.visible and main._wild.visible, "")
	t.ok(main.is_at_stop(), "")
	close_main()


# In town, a wall built at the stop changes Session.state but not the roof map; back at the stop, the wall is drawn.
func test_stop_changes_wait_while_in_town(t):
	await open_main()
	await to_town()
	var cell := Vector2i(60, 30)
	var edge := Edges.between(cell, cell + Vector2i.DOWN)
	land.change({"do": "piece", "at": edge, "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	land.change({"do": "roof", "cells": [cell], "what": "gable", "of": "planks", "turn": 0, "by": SAM, "at": cell, "gives": {}})
	tell()
	await frames()
	t.ok(Session.state.walls.has(edge) and Session.state.roofs.has(cell), "the stop has it")
	t.ok(not main._houses._state.walls.has(edge), "town's drawn, not the stop")
	t.eq(main._houses._roofed.get_pixelv(cell).r, 0.0, "the roof map is the town's")
	var town_roof: Vector2i = Town.SHOPS.lornas.rect.position
	t.eq(main._houses._roofed.get_pixelv(town_roof).r, 1.0, "with Lorna's roof on it")
	# The clock goes on while I'm in town.
	var clock: float = Session.state.hour
	land.state.awaits_start = false
	land.tick(120.0)
	tell()
	await frames()
	t.ok(Session.state.hour > clock + 1.9, "two hours on: %s to %s" % [clock, Session.state.hour])
	await home()
	t.eq(main.folks.place, Town.STOP, "")
	t.ok(main._houses._state.walls.has(edge), "back at the stop, the wall is drawn")
	t.eq(main._houses._roofed.get_pixelv(cell).r, 1.0, "and its roof")
	t.eq(main._houses._roofed.get_pixelv(town_roof).r, 0.0, "")
	t.ok(main.folks.spot == Plot.START, "home where I landed")
	await frames()
	t.ok(absf(main._sky._target - fposmod(Session.state.hour, 24.0)) < 0.01, "and the sky's at the hour it is now")
	close_main()


# Riding: my figure's hidden and stays put, the stop stays on screen, and only the phone, the backpack, Y and Esc work.
func test_riding_keeps_the_stop_on_screen(t):
	await open_main()
	var said := []
	main.hands.said.connect(func(text): said.append(text))
	land.send_to(SAM, Town.RIDING, Town.RIDING_SPOT)
	tell()
	await frames()
	t.eq(main.folks.place, Town.STOP, "")
	t.ok(main.is_at_stop() and main._land.visible, "")
	t.ok(not main.folks.person_of(SAM).visible, "my figure's in the cab")
	var spot := main.folks.spot
	Input.action_press("move_right")
	await frames(10)
	Input.action_release("move_right")
	t.eq(main.folks.spot, spot, "and doesn't move")
	press(KEY_F)
	press(KEY_B)
	t.ok(said.count(Homestead.IN_THE_CAB) >= 2, "%s" % [said])
	# Clicking the hotbar or the wheel picks nothing in the cab either.
	var slot: int = main.hands.slot
	main._on_slot_clicked((slot + 2) % 9, false)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	main._hear_mouse(wheel)
	t.eq(main.hands.slot, slot, "")
	t.ok(said.count(Homestead.IN_THE_CAB) >= 4, "%s" % [said])
	press(KEY_TAB)
	t.ok(main.panel is PhonePanel, "the phone")
	close_main()


# The keepers say hello once a visit, as I walk into their shop.
func test_keepers_say_hello(t):
	await open_main()
	land.state.hour = 10.0
	await to_town()
	await town_folk_dressed()
	var lorna: Vector2 = Town.keeper_spot("lornas")
	t.ok(main._town_folk.keepers().size() == 5, "Lorna, Bert, Ray, Col and Dot")
	t.ok(main._town_folk.townsfolk().size() >= Townsfolk.HOW_MANY - townsfolk_away(), "and every townsperson who's out")
	main.folks.spot = Vector2(21.5, 14.5)
	await frames(3)
	var says: Dictionary = main._overlay._sayings
	t.eq(says.keys(), [TownFolk.LORNA], "Lorna says hello")
	t.ok(TownTalk.HELLOS.lornas.values().any(func(lines): return says[TownFolk.LORNA].words in lines), "")
	t.ok(main.above_speaker(TownFolk.LORNA).distance_to(Vector3(lorna.x, 1.5, lorna.y)) < 0.5, "over her head")
	says.clear()
	main.folks.spot = Vector2(21.5, 17.5)
	await frames(3)
	main.folks.spot = Vector2(21.5, 14.5)
	await frames(3)
	t.eq(says.keys(), [], "once a visit")
	# Into Dot's: Dot says hello, once a visit, over her head.
	var dot: Vector2 = Town.keeper_spot("dots")
	main.folks.spot = Vector2(54.5, 14.5)
	await frames(3)
	t.eq(says.keys(), [TownFolk.DOT], "Dot says hello")
	if says.has(TownFolk.DOT):
		t.ok(TownTalk.HELLOS.dots.values().any(func(lines): return says[TownFolk.DOT].words in lines), "%s" % says[TownFolk.DOT].words)
	t.ok(main.above_speaker(TownFolk.DOT).distance_to(Vector3(dot.x, 1.4, dot.y)) < 0.5, "over her head")
	says.clear()
	main.folks.spot = Vector2(54.5, 17.5)
	await frames(3)
	main.folks.spot = Vector2(54.5, 14.5)
	await frames(3)
	t.eq(says.keys(), [], "once a visit")
	# Jo's radio's been delivered: walking into Ray's, Ray says so, once.
	land.arrive(JO, Looks.clean({"name": JO}))
	land.town_trade.remember("rays", JO, "wireless")
	tell()
	main.folks.spot = Vector2(45.5, 14.5)
	await frames(3)
	t.eq(says.keys(), [TownFolk.RAY], "Ray says hello")
	if says.has(TownFolk.RAY):
		t.eq(says[TownFolk.RAY].words, "Your mate Jo got the radio off me.", "")
	says.clear()
	# Next visit, one of his ordinary hellos.
	await home()
	await to_town()
	main.folks.spot = Vector2(45.5, 17.5)
	await frames(3)
	says.clear()
	main.folks.spot = Vector2(45.5, 14.5)
	await frames(3)
	t.eq(says.keys(), [TownFolk.RAY], "Ray says hello again")
	if says.has(TownFolk.RAY):
		t.ok(TownTalk.HELLOS.rays.values().any(func(lines): return says[TownFolk.RAY].words in lines), "%s" % says[TownFolk.RAY].words)
	close_main()


# Ray, Col and Dot stand behind their own counters, in their own looks.
func test_ray_col_and_dot_keep_shop(t):
	t.eq(TownFolk.KEEPERS, {TownFolk.LORNA: "lornas", TownFolk.BERT: "berts", TownFolk.RAY: "rays", TownFolk.COL: "cols", TownFolk.DOT: "dots"})
	t.eq([TownFolk.RAY, TownFolk.COL, TownFolk.DOT], ["town:ray", "town:col", "town:dot"])
	for id in [TownFolk.RAY, TownFolk.COL, TownFolk.DOT]:
		t.ok(Looks.filled(TownFolk.LOOKS[id]).gender in ["male", "female"], id)
	t.eq(TownFolk.LOOKS[TownFolk.DOT].hat, "widebrim", "")
	t.eq(TownFolk.LOOKS[TownFolk.COL].beard, "mustache", "")
	t.eq(TownFolk.LOOKS[TownFolk.RAY].glasses, "plain", "")
	await open_main()
	land.state.hour = 10.0
	await to_town()
	await town_folk_dressed()
	for id in [TownFolk.RAY, TownFolk.COL, TownFolk.DOT]:
		var spot := Town.keeper_spot(TownFolk.KEEPERS[id])
		var head: Vector3 = main._town_folk.above(id)
		t.ok(Vector2(head.x, head.z).distance_to(spot) < 0.3, "%s stands behind the counter" % id)
	# Each shop's wares stand on its displays, with a price tag over each.
	for shop in ["rays", "cols", "dots"]:
		var tags: Array = main._town_folk.tags_in(shop)
		t.eq(tags.map(func(tag): return tag.words), Town.SHOWS[shop].map(func(item): return "$%d" % TownStock.price(item)), shop)
	close_main()


# The neon kookaburra's on Ray's false front. From the footpath at night it glows and lights the footpath; inside Ray's it
# goes with the front, glow, light and all.
func test_the_kookaburra_hides_inside_rays(t):
	await open_main()
	land.state.hour = 22.0
	# Straight to night, not gliding there from the morning.
	main._sky.clear()
	await to_town(Vector2(44.5, 17.3))
	await frames(10)
	t.ok(main._sky.lamps() > 0.1, "the lamps are on")
	var ground: TownGround = main._town
	t.ok(ground._glow.is_visible_in_tree(), "it glows from the footpath")
	var lights: Array = ground.lights()
	t.eq(lights.size(), 1, "and lights it")
	if lights.size() == 1:
		var wall := float(Town.SHOPS.rays.rect.end.y)
		t.ok(lights[0].at.distance_to(Vector3(44.0, 0.4, wall + TownGround.FRONT_OUT + 0.3 + 1.2)) < 0.01, "%s" % lights[0].at)
	main.folks.spot = Vector2(44.5, 13.5)
	await frames(3)
	t.ok(not ground._glow.is_visible_in_tree(), "inside Ray's it's hidden with the front")
	t.eq(ground.lights(), [], "and throws no light")
	main.folks.spot = Vector2(44.5, 17.3)
	await frames(3)
	t.ok(ground._glow.is_visible_in_tree(), "out again, it's back")
	t.eq(ground.lights().size(), 1, "")
	close_main()


# Every kind of change that only draws the stop, and a sale, all at the stop cell that's the same as my town spot: in town,
# none of it is drawn, floats up or pleases anyone, and the town stays as it was.
func test_stop_changes_draw_nothing_in_town(t):
	await open_main()
	await to_town(Vector2(21.5, 20.5))
	var spot: Vector2 = main.folks.spot
	var cell := Vector2i(spot.floor())
	# A real build at the stop, on that cell.
	var id := put_build("crate", cell)
	var edge := Edges.between(cell, cell + Vector2i.DOWN)
	var changes := [
		{"do": "wild", "cell": cell, "what": "gum"},
		{"do": "soil", "cell": cell},
		{"do": "garden", "soil": {cell: {}}, "tanks": {}},
		{"do": "no_parking"},
		{"do": "in_space", "space": 0, "car": {}},
		{"do": "string", "id": id},
		{"do": "piece", "at": edge},
		{"do": "plans", "what": "", "by": JO, "list": []},
		{"do": "wanted", "id": id, "want": null},
		{"do": "roof", "cells": [cell], "by": JO, "at": cell, "gives": {"planks": 1}},
		{"do": "unroof", "cells": [cell], "by": JO, "at": cell, "gives": {"planks": 1}},
		{"do": "hit", "by": SAM, "cell": cell, "what": "gum", "is_last": true, "is_first": false, "gives": {"logs": 2}},
		{"do": "tap", "by": JO, "id": id, "is_last": false},
		{"do": "says", "id": id, "words": "G'day"},
		{"do": "chat_line", "by": JO, "id": id, "is_me": false, "words": "Hello"},
		{"do": "sale", "item": "logs", "many": 1, "paid": 5, "at": spot, "by": JO},
		{"do": "removed", "by": SAM, "what": "crate", "cell": cell, "turn": 0, "gives": {"logs": 1}},
	]
	tell()
	for change in changes:
		Session.changed.emit(change)
	await frames()
	t.eq(main._overlay._floating, [], "nothing floats up")
	t.ok(not main._overlay._sayings.has(id), "nobody at the stop speaks over the town")
	t.eq(main.folks.person_of(SAM).manner._pleased, 0.0, "a sale at the stop pleases nobody in town")
	t.ok(main._builds._drawn.keys().all(func(drawn): return drawn >= Town.FIRST_ID), "only the town's builds")
	t.ok(main.shown == Town.layout() and main._houses._state == Town.layout(), "the town's still drawn")
	t.ok(not main._wild.visible and not main._fields.visible, "")
	close_main()


# Y in town opens on the first zone, not the one under my town spot, draws no outlines, and Show me where is refused.
func test_business_away(t):
	await open_main()
	var first := box_zone(Vector2i(20, 6))
	var mine := box_zone(Vector2i(60, 30))
	tell()
	t.ok(first != mine and first < mine, "two zones: %s %s" % [first, mine])
	await to_town(Vector2(60.5, 30.5))
	t.eq(BusinessPanel.zone_for(Session.state, main.folks.spot), mine, "at the stop, that spot is in my zone")
	var said := []
	main.hands.said.connect(func(text): said.append(text))
	press(KEY_Y)
	t.ok(main.panel is BusinessPanel, "")
	t.eq(main.panel.zone, first, "it opens on the first zone")
	main.panel.outline.emit(Session.state.builds.keys())
	t.eq(main.hands.outlined, [], "no outlines on the town")
	main.panel.pick.emit(SAM)
	t.eq(main._picking_post, "", "")
	t.ok(main.panel is BusinessPanel and said.has(Homestead.AWAY), "%s" % [said])
	close_main()


# The road's queue rings are the stop's: from town there are none, though the queue's still there.
func test_no_queue_rings_in_town(t):
	await open_main()
	await to_town()
	main._highway.rings = {77: ["coffee", 1.0, 2.0]}
	t.eq(Overlay.out_of(main.queue_rings()).size(), 1, "")
	t.eq(main._overlay.ring_marks(), [], "")
	t.eq(main._storage_spots(), [], "nobody on the stop's Storage map from town")
	close_main()


# My boots are heard on the town's ground, and the Sleep button's gone.
func test_footsteps_in_town(t):
	await open_main()
	land.state.hour = 21.0
	await to_town(Vector2(30.5, 20.5))
	t.ok(not main.hud._sleep.visible, "no Sleep in town")
	main._sounds._last.clear()
	Input.action_press("move_right")
	await frames(60)
	Input.action_release("move_right")
	var heard: Array = main._sounds._last.keys()
	t.ok(heard.any(func(name): return name.begins_with("step_")), "my boots: %s" % [heard])
	t.ok(not heard.has("chirp") and not heard.has("marsh_frog"), "")
	await home()
	await frames()
	t.ok(main.hud._sleep.visible, "Sleep's back at the stop")
	close_main()
