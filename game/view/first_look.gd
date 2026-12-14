class_name FirstLook
extends RefCounted

# One of everything that can turn up on the land, drawn behind the loading screen by day, at dusk and by night, so nothing
# has to stop for it later. Main empties it all again afterwards.

const NOON := 12.0
# Fires are lit while the sun's still up.
const DUSK := 18.0
const NIGHT := 21.0
# In front of the camera, and clear of each other.
const ACROSS := 6


static func steps(screen: PixelScreen, sky: SkyLight, wild: WildLand, builds: Builds, highway: Highway, folks: Folks, hands: Hands) -> Array:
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
	var parts := [wild, builds, highway, folks, hands]
	var out := [func():
		for part in parts:
			part.visible = false
		screen.look_at_spot(Vector3(Plot.START.x, 0.0, Plot.START.y))
		light.call(NOON)]
	out.append(func():
		wild.show_all(plants)
		wild.visible = true
		spark.position = Vector3(Plot.START.x, 1.0, Plot.START.y)
		screen.world.add_child(spark))
	out.append(func():
		builds.show_all(built)
		builds.visible = true)
	out.append(func():
		highway.hear(traffic)
		highway.visible = true)
	out.append(func():
		folks.visible = true
		hands.visible = true
		hands.show_paints(true))
	for hour in [DUSK, NIGHT]:
		out.append(func():
			light.call(hour)
			return Loading.one_by_one(parts))
	out.append(func():
		hands.show_paints(false)
		spark.queue_free()
		highway.clear()
		builds.show_all({})
		wild.show_all({}))
	return out


static func _build(what: String, cell: Vector2i) -> Dictionary:
	var out := {"what": what, "cell": cell, "turn": 0, "left": 0}
	if Things.BUILDS[what].has("slots"):
		out.slots = Bag.empty(Things.BUILDS[what].slots)
	if what == "sign":
		out.sells = [Things.GOODS[0]]
	return out


# One of each, with someone shopping behind them.
static func _traffic(middle: Vector2) -> Dictionary:
	var vehicles := PackedFloat32Array()
	for kind in Traffic.LENGTHS.size():
		vehicles.append_array(PackedFloat32Array([-1 - kind, kind, middle.x + kind * 2.0 - 4.0, middle.y - 1.0, 0.0, 1.0, Traffic.DRIVING, 0.0]))
	return {"vehicles": vehicles, "people": PackedFloat32Array([-1, middle.x, middle.y, 0.0, 0])}
