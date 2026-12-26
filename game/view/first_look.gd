class_name FirstLook
extends RefCounted

# One of everything that can turn up on the land, drawn behind the loading screen by day, at dusk and by night, so nothing
# has to stop for it later. Main empties it all again afterwards.

const NOON := 12.0
const MORNING := 9.0
# Fires are lit while the sun's still up.
const DUSK := 18.0
const NIGHT := 21.0
# In front of the camera, and clear of each other.
const ACROSS := 6


static func steps(screen: PixelScreen, sky: SkyLight, wild: WildLand, fields: Fields, builds: Builds, houses: Houses, highway: Highway, folks: Folks, hands: Hands, wanted_turn := Callable(), leaves: BlownLeaves = null, turf: Turf = null) -> Array:
	var corner := Vector2i(Plot.START) - Vector2i.ONE * 3
	var plants := {}
	var built := {}
	for what in Things.WILD:
		plants[corner + Vector2i(plants.size() % ACROSS, plants.size() / ACROSS)] = what
	for what in Things.BUILDS:
		built[built.size()] = _build(what, corner + Vector2i(built.size() % ACROSS, built.size() / ACROSS))
	var traffic := _traffic(Plot.START)
	var spark := Sparks.still()
	var light := func(hour: float):
		sky.clear()
		sky.show_hour(hour)
		sky.step(0.0)
		builds.step(0.0, hour, sky.light.lamps, Plot.START)
		highway.step(0.0, sky.light.lamps)
	var parts := [wild, builds, houses, highway, folks, hands]
	# It's all laid out for the camera at turn 0, and turned back afterwards to what the player wanted, which isn't
	# always what it was when this began, if loading was cut short before.
	var kept := [Iso.turn]
	var out := [func():
		kept[0] = wanted_turn.call() if wanted_turn.is_valid() else Iso.turn
		screen.turn_to(0)
		for part in parts:
			part.visible = false
		screen.look_at_spot(Vector3(Plot.START.x, 0.0, Plot.START.y))
		light.call(NOON)]
	out.append(func():
		fields.show_all(_fields(), 2)
		fields.step(2)
		wild.show_all(plants)
		wild.visible = true
		spark.position = Vector3(Plot.START.x, 1.0, Plot.START.y)
		screen.world.add_child(spark))
	out.append(func():
		builds.show_all(built)
		builds.shape_of(0).material_overlay = ServePulse.paint(true)
		builds.visible = true
		houses.show_all(_house())
		houses.rain = Vector2.ONE
		houses.step(0.0, Plot.START, [])
		houses.visible = true)
	out.append(func():
		highway.hear(traffic)
		highway.visible = true)
	out.append(func():
		if leaves != null:
			leaves.show_paints(Vector3(Plot.START.x, 1.0, Plot.START.y))
		if turf != null:
			turf.show_paint(Vector2i(Plot.START))
		folks.visible = true
		hands.visible = true
		hands.show_paints(true))
	# Indoors, for the sunbeams, the walls that drop and the serving windows that go see-through.
	out.append(func():
		light.call(MORNING)
		houses.show_all(_room())
		# Long enough for the walls nearest to have dropped, or the low ones wouldn't be drawn.
		for i in 2:
			houses.step(Houses.DARKENS_IN, Vector2(Plot.START) + Vector2.ONE * 0.5, [], sky.daylight())
		screen.show_through(houses.seen_through, 1.0))
	out.append(func():
		houses.show_all(_house())
		houses.step(0.0, Plot.START, [])
		screen.show_through(houses.seen_through, 0.0))
	for hour in [DUSK, NIGHT]:
		out.append(func():
			light.call(hour)
			return Loading.one_by_one(parts))
	out.append(func():
		hands.show_paints(false)
		houses.rain = Vector2.ZERO
		spark.queue_free()
		highway.clear()
		builds.show_all({})
		houses.show_all({"floors": {}, "walls": {}, "plans": {}, "roofs": {}})
		houses.step(0.0, Plot.START, [])
		fields.show_all({}, 1)
		wild.show_all({})
		screen.turn_to(kept[0]))
	return out


# One of each crop, ripe.
static func _fields() -> Dictionary:
	var out := {}
	for what in Things.CROPS:
		out[Vector2i(Plot.START) + Vector2i(out.size() - 3, 4)] = Garden.plant(what, 0).merged({"ready": 1}, true)
	return out


# Each piece finished and planned, around me so that some walls are low.
static func _house() -> Dictionary:
	var out := {"floors": {}, "walls": {}, "plans": {}, "roofs": {Vector2i(Plot.START) + Vector2i(0, 1): {"what": "gable", "of": "planks", "turn": 0}}}
	var cell := Vector2i(Plot.START)
	# Joined to a tank, for a gutter and the water in it.
	out.builds = {1: {"what": Water.TANK, "cell": cell + Vector2i(1, 1), "turn": 0, "left": 0}}
	out.pipes = {cell + Vector2i(0, 2): true}
	for what in Things.PIECES:
		if Things.PIECES[what].is_floor:
			out.floors[cell + Vector2i(out.floors.size(), 0)] = {"what": what}
			out.plans[Edges.of_cell(cell + Vector2i(out.plans.size(), 2))] = {"what": what}
		else:
			var along := Vector2i(out.walls.size(), 0) / 2
			out.walls[Edges.between(cell + along, cell + along + Vector2i.UP)] = {"what": what}
			out.walls[Edges.between(cell + along, cell + along + Vector2i.DOWN)] = {"what": what}
			out.plans[Edges.between(cell + Vector2i(out.plans.size(), 2), cell + Vector2i(out.plans.size(), 3))] = {"what": what}
	return out


# A little closed-in one with a roof on, and a wall, a door and windows on every side.
static func _room() -> Dictionary:
	var out := {"floors": {}, "walls": {}, "plans": {}, "roofs": {}}
	var tiles := Rect2i(Vector2i(Plot.START) - Vector2i.ONE, Vector2i.ONE * 3)
	for cell in Plot.cells(tiles):
		out.floors[cell] = {"what": "timber_floor"}
		out.roofs[cell] = {"what": "gable", "of": "planks", "turn": 0}
		for side in Plot.SIDES:
			if not tiles.has_point(cell + side):
				out.walls[Edges.between(cell, cell + side)] = {"what": ["timber_wall", "door", "timber_glass_window"][out.walls.size() % 3]}
	return out


static func _build(what: String, cell: Vector2i) -> Dictionary:
	var out := {"what": what, "cell": cell, "turn": 0, "left": 0}
	if Things.BUILDS[what].has("slots"):
		out.slots = Bag.empty(Things.BUILDS[what].slots)
	return out


# One of each, with someone shopping behind them.
static func _traffic(middle: Vector2) -> Dictionary:
	var vehicles := PackedFloat32Array()
	for kind in Traffic.LENGTHS.size():
		vehicles.append_array(PackedFloat32Array([-1 - kind, kind, middle.x + kind * 2.0 - 4.0, middle.y - 1.0, 0.0, 1.0, Traffic.DRIVING, 0.0, 0.0, 0.0, -1.0, 0.0]))
	return {"vehicles": vehicles, "people": PackedFloat32Array([-1, middle.x, middle.y, 0.0, 0, -1.0])}
