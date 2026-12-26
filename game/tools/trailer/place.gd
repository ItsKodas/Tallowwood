extends RefCounted

# What the scenes share: running the game on so travellers are about, mates walking and working, and the little building that goes up a
# wall at a time and is a bakery in the next shot.

# The game's own steps while it's run on before a shot.
const FRAME := 1.0 / 20.0


# Runs the game on for this long, up to this hour, so the road's busy and people are where they'd be. Its dice are seeded, so every
# take is much the same. One more hungry driver comes every so many seconds, on top of the game's own. before, if given, is called
# each step with how many seconds are left.
static func run_on(stage, hour: float, seconds: float, luck: int, hungry_every := 0.0, before := Callable()) -> void:
	var traffic: Traffic = Session.world.traffic
	seed(luck)
	traffic._luck.seed = luck
	# Well clear of the numbers the preset's staff have: anyone sharing one is drawn in two places.
	traffic._next_id = 100000 + luck * 1000
	Session.state.hour = hour - seconds / Day.SECONDS_AN_HOUR
	var ran := 0.0
	var hungry_at := 0.0
	while ran < seconds:
		if hungry_every > 0.0 and ran >= hungry_at:
			hungry_at += hungry_every
			traffic.add_hungry()
		if before.is_valid():
			before.call(seconds - ran)
		Session.world.tick(FRAME)
		ran += FRAME
	light(stage, hour)
	# What the run did reaches the screen on the first frame.
	Session.traffic_moved.emit(traffic.packed())


# The hour, with the light straight there.
static func light(stage, hour: float) -> void:
	Session.state.hour = hour
	stage.main._sky.clear()


# How fast they walk, in tiles a second: a little under a player's own speed.
const WALKS := 3.0


# A mate going about it, `into` seconds into the shot. does is [[when, spot, facing, held, work], ...] in order: from each one's time
# they walk there, holding that, and once they're there they face that way and get to work.
static func act(stage, name: String, does: Array, into: float) -> void:
	var now: Array = does[0]
	var from: Vector2 = now[1]
	for next: Array in does:
		if into < next[0]:
			break
		from = now[1]
		now = next
	var spot := from.move_toward(now[1], maxf(into - now[0], 0.0) * WALKS)
	if spot == now[1]:
		stage.mate(name, spot, now[2], now[3], now[4])
	else:
		stage.mate(name, spot, (now[1] - spot).angle(), now[3], "")


# The builds of this kind, in the order they were put.
static func all_of(what: String) -> Array:
	return Session.state.builds.keys().filter(func(id: int) -> bool: return Session.state.builds[id].what == what)


static func at(what: String, cell: Vector2i) -> int:
	for id: int in all_of(what):
		if Session.state.builds[id].cell == cell:
			return id
	push_error("The trailer looked for a %s at %s, and there's none." % [what, cell])
	return 0


# Whoever's behind this counter hands over what's been ordered, or what's been picked up, as the game's own staff do.
static func hand_over(name: String, counter: int) -> void:
	var ticket: Variant = Session.state.builds[counter].get("ticket")
	if ticket == null:
		return
	if ticket.has("item"):
		Session.world.kitchen.hand_over_goods(name, counter)
	else:
		var fresh := {"cold_at": Hot.in_hands()} if Dishes.is_hot(ticket.dish) else {}
		Session.world.kitchen.hand_over(name, counter, Plates.of([ticket.dish], fresh)[0])


# A tray in an oven, this many seconds ago.
static func bake(oven: int, food: String, ago := 5.0) -> void:
	Session.world.set_build(oven, {"tray": {"food": food, "count": 4, "in_at": Session.state.cook_clock - ago, "in_by": Session.me}})


# A basket of chips, down in the oil for this many seconds.
static func fry(fryer: int, ago := 5.0) -> void:
	Session.world.set_build(fryer, {"basket": {"food": "cut_chips", "count": Frying.BASKET, "in_by": Session.me, "down_at": Session.state.cook_clock - ago, "down_by": Session.me}})


# Storage with these in it.
static func store(stage, what: String, cell: Vector2i, goods: Dictionary, turn := 0) -> int:
	var id: int = stage.put(what, cell, turn)
	var slots: Array = Session.state.builds[id].slots.duplicate(true)
	for item: String in goods:
		Bag.put(slots, item, goods[item], {"day": Ages.today})
	Session.world.set_build(id, {"slots": slots})
	return id


static func wild(cell: Vector2i, what: String) -> void:
	Session.world.change({"do": "wild", "cell": cell, "what": what})
	# Full grown, as if it's always been there.
	Session.state.get("sprouted", {}).erase(cell)


# No trees, rocks or scrub here, with whatever's low and soft left in.
static func clear(area: Rect2i, all := false) -> void:
	for cell in Plot.cells(area):
		if Session.state.wild.has(cell) and (all or not Session.state.wild[cell] in Things.TRAMPLED):
			wild(cell, "")


# The little building. Its front faces the road.
const SHOP := Rect2i(46, 3, 7, 5)
const SHOP_ROOF := {"what": "gable", "of": "planks", "turn": 0}
# Just inside the serving windows.
const COUNTERS: Array[Vector2i] = [Vector2i(48, 3), Vector2i(50, 3)]
const OVENS: Array[Vector2i] = [Vector2i(47, 7), Vector2i(48, 7)]
# Cleared round it, out to the road.
const YARD := Rect2i(40, 0, 18, 11)


static func _edge(x: int, y: int, side: Vector2i) -> Vector2i:
	return Edges.between(Vector2i(x, y), Vector2i(x, y) + side)


# Its walls, windows and doors, as [edge, piece], in the order they go up: the back first, then the sides, then the front.
static func shop_walls() -> Array:
	var instead := {_edge(46, 3, Vector2i.UP): "door", _edge(47, 3, Vector2i.UP): "timber_glass_window", _edge(48, 3, Vector2i.UP): "serving_window",
		_edge(50, 3, Vector2i.UP): "serving_window", _edge(52, 3, Vector2i.UP): "timber_glass_window",
		_edge(52, 5, Vector2i.RIGHT): "timber_glass_window", _edge(50, 7, Vector2i.DOWN): "timber_glass_window"}
	var out := []
	for x in range(SHOP.position.x, SHOP.end.x):
		out.append(_edge(x, SHOP.end.y - 1, Vector2i.DOWN))
	for y in range(SHOP.end.y - 1, SHOP.position.y - 1, -1):
		out.append(_edge(SHOP.position.x, y, Vector2i.LEFT))
		out.append(_edge(SHOP.end.x - 1, y, Vector2i.RIGHT))
	for x in range(SHOP.position.x, SHOP.end.x):
		out.append(_edge(x, SHOP.position.y, Vector2i.UP))
	return out.map(func(edge: Vector2i) -> Array: return [edge, instead.get(edge, "timber_wall")])


static func shop_floor() -> Array:
	return Plot.cells(SHOP).map(func(cell: Vector2i) -> Vector2i: return Edges.of_cell(cell))


static func roof_shop() -> void:
	Session.world.change({"do": "roof", "at": SHOP.position, "cells": Plot.cells(SHOP), "what": SHOP_ROOF.what, "of": SHOP_ROOF.of, "turn": SHOP_ROOF.turn, "by": Session.me, "gives": {}})


# What's on its floor: ovens at the back, somewhere to roll out the dough, a mill and shelves of what's been baked.
static func fit_out(stage) -> void:
	for cell in OVENS:
		stage.put("oven", cell, 2)
	stage.put("hand_mill", Vector2i(49, 7))
	stage.put("prep_table", Vector2i(50, 7))
	stage.put("shelves", Vector2i(46, 5), 1)
	for cell in COUNTERS:
		stage.put("counter", cell)
