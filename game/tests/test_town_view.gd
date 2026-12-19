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
	for key in [KEY_B, KEY_M, KEY_C]:
		press(key)
	await frames()
	t.eq(asked, [], "nothing asked of the session")
	t.ok(not main.build_mode.is_on and not main.map.visible and not main.panel is CraftPanel, "no build mode, map or crafting")
	t.ok(said.count(Homestead.AWAY) >= 3, "each key says why: %s" % [said])
	# The phone, the backpack and Y still work.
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
	var clock: float = Session.state.hour
	await home()
	t.eq(main.folks.place, Town.STOP, "")
	t.ok(main._houses._state.walls.has(edge), "back at the stop, the wall is drawn")
	t.eq(main._houses._roofed.get_pixelv(cell).r, 1.0, "and its roof")
	t.eq(main._houses._roofed.get_pixelv(town_roof).r, 0.0, "")
	t.ok(main.folks.spot == Plot.START, "home where I landed")
	t.ok(Session.state.hour >= clock, "")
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
	press(KEY_TAB)
	t.ok(main.panel is PhonePanel, "the phone")
	close_main()


# The keepers say hello once a visit, as I walk into their shop.
func test_keepers_say_hello(t):
	await open_main()
	land.state.hour = 10.0
	await to_town()
	var lorna: Vector2 = Town.keeper_spot("lornas")
	t.ok(main._town_folk.keepers().size() == 2, "Lorna and Bert")
	t.eq(main._town_folk.locals().size(), 3, "and three locals")
	main.folks.spot = Vector2(21.5, 14.5)
	await frames(3)
	var says: Dictionary = main._overlay._sayings
	t.eq(says.keys(), [TownFolk.LORNA], "Lorna says hello")
	t.ok(Town.SHOPS.lornas.hellos.has(says[TownFolk.LORNA].words), "")
	t.ok(main.above_speaker(TownFolk.LORNA).distance_to(Vector3(lorna.x, 1.5, lorna.y)) < 0.5, "over her head")
	says.clear()
	main.folks.spot = Vector2(21.5, 17.5)
	await frames(3)
	main.folks.spot = Vector2(21.5, 14.5)
	await frames(3)
	t.eq(says.keys(), [], "once a visit")
	close_main()
