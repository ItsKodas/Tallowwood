class_name Builds
extends Node3D

# Everything that's been built, or is being built, with what's really in it.

# Something's been put up, finished, moved or taken away, not only changed.
signal stands_changed
# Which cells have something to walk on: {cell: what}.
signal paths_changed(paths: Dictionary)
# Something went into one, or came out.
signal goods_moved(at: Vector2, item: String)

const POP_SECONDS := 0.25
const FIRE_FROM := 17.0
const FIRE_TO := 7.0
# How far each kind of light reaches, in tiles. Strings of lights have their own, in StringList.
const LANTERN_REACH := 5.5
# Half as far again.
const COPPER_LAMP_REACH := LANTERN_REACH * 1.5
const FIRE_REACH := 6.0
# Their colour and how bright they are, well over 1 because the grass they light is dark at night. More red than
# green, so a pool reads amber on grass too.
const LAMP_COLOR := Color(5.0, 2.4, 0.8)
const FIRE_COLOR := Color(5.6, 2.4, 0.7)
# The lamps for indoors: where each one's light comes from, how far it reaches, its colour, and how big its halo is. They reach
# no further than they need to. Those in a building I can't see into only get the places the lights on screen leave (see
# lights), so a pub full of them doesn't put out the car park's.
const INDOOR_LAMPS := {
	"hanging_lamp": {"at": BuildLook.HANGING_LAMP_AT, "reach": 5.0, "color": Color(1.6, 1.12, 0.7), "halo": 1.2},
	"wall_lamp": {"at": BuildLook.WALL_LAMP_AT, "reach": 3.6, "color": Color(1.6, 1.05, 0.6), "halo": 1.0},
	"candle": {"at": BuildLook.CANDLE_AT, "reach": 2.4, "color": Color(1.8, 1.05, 0.5), "halo": 0.7},
}
# How far a lamp on a wall goes down with it, when it drops low so I can see in.
const DROPS_BY := 1.6
# What a hanging one hangs by in first person. See _hang_from_roof.
const CORD_WIDE := 0.035
# How big one is while it's going up.
const HALF_HUNG := 0.6
# The halo round each bulb or flame, and how bright it is before the night closes in, at dusk or in a storm by day.
const HALO := Color("ff9a40") * 0.45
const HALO_DUSK := 0.3
# A fire changes this many times a second, by up to this much either way, and holds between changes.
const FLICKERS := 4.0
const FLICKER_BY := 0.08
const FLICKERING := ["campfire", "candle"]
const OPEN := {"color": Color("3f7d46"), "edge": Color("f4ecd8"), "rows": [
	".w..ww..www.w.w",
	"w.w.w.w.w...www",
	"w.w.ww..ww..www",
	"w.w.w...w...www",
	".w..w...www.w.w",
]}
const CLOSED := {"color": Color("b23a34"), "edge": Color("f4ecd8"), "rows": [
	".ww.w....w...ww.www.ww.",
	"w...w...w.w.w...w...w.w",
	"w...w...w.w..w..ww..w.w",
	"w...w...w.w...w.w...w.w",
	".ww.www..w..ww..www.ww.",
]}
# The words on the sign go no wider than this. Its first line has the room from SIGN_FOOT up to SIGN_TOP to itself, over a line
# for each thing it promotes, and the board goes up by that much (BuildLook.SIGN_LINE). Promoted ones that are dim are in faded
# ink: the paint's cut out, so it can't be see-through.
# For a name in letters the game doesn't have.
const NO_LETTERS := "Truck stop"
const SIGN_WIDE := 3.86
const SIGN_TOP := 3.15
const SIGN_FOOT := 1.77
const SIGN_INK := Color("3b2f3f")
const SIGN_DIM := Color("93858a")
# The room there is for CLOSED and REST AREA, hung between the posts under it.
const PLATE_ROOM := Vector2(2.4, 0.6)
# The meal's picture on the top of a menu board's front: how big, and how far up and out from its middle (BuildLook.BOARD_AT).
const MEAL_SIZE := 0.3
const MEAL_AT := Vector3(0.0, 0.13, -0.026)
# Hung under a sign while visitors can stop for a rest. Blue and white, like the real ones.
const REST_AREA := {"color": Color("2b4f8f"), "edge": Color("f4ecd8"), "rows": [
	"ww..www..ww.www.....w..ww..www..w.",
	"w.w.w...w....w.....w.w.w.w.w...w.w",
	"ww..ww...w...w.....www.ww..ww..www",
	"w.w.w.....w..w.....w.w.w.w.w...w.w",
	"w.w.www.ww...w.....w.w.w.w.www.w.w",
]}

# The one I'm moving, which is drawn where it's going instead.
# How far down whatever's on a window's ledge goes, while that window's dropped low. See Houses.ledge_drop().
var lowered := func(_edge: Vector2i) -> float: return 0.0
# How high the roof over a spot is, or 0 with none. See Houses.roof_over().
var roof_over := func(_spot: Vector2) -> float: return 0.0
# Where the smoke off one comes out of its chimney, or null for where it is itself. See Houses.smokes_from().
var smokes_from := func(_id: int) -> Variant: return null
# Whether I can see what's on a tile, or it's under a roof that's on. See Houses.can_point_at().
var can_see_in := func(_cell: Vector2i) -> bool: return true
# The world being drawn, for what stands on a ledge or a table: the stop's state, or the town's layout. Main sets it to its
# shown, and the builds drawn are always that world's.
var shown := func() -> Dictionary: return Session.state
var lifted := 0
# What's being carried, and where whoever's carrying it stands: {id: Vector2}. It rides along above them.
var carried := {}
const CARRIED_UP := 0.7
# Where the smoke comes off a barbecue, and out of an oven's own flue.
const SMOKE_AT := Vector3(0.0, 0.72, 0.0)
const FLUE_AT := Vector3(0.18, 1.4, 0.18)
# The beds someone's asleep in, and how long the covers take to come up.
var tucked_in := []
# Barbecues someone's cooking on.
var cooking := []
# Hand mills someone's turning the handle of: {id: 1 clockwise from above, or -1}. See turned_by().
var milling := {}
# How fast a turning mill's top stone goes, in radians a second, and how quickly it gets up to that and stops.
const MILL_SPIN := TAU * 1.2
const MILL_EASES := MILL_SPIN / 0.35
var _time := 0.0
# The material every halo shares. See Sparks.glow().
var _halo: StandardMaterial3D
# When birds come to a birdbath, and frogs sit out on a pond.
const BIRDS_FROM := 6.0
const BIRDS_TO := 10.0
const FROGS_FROM := 19.0
const FROGS_TO := 5.0
const TUCKS_IN := 0.5
# From thin.gdshaderinc: how far round someone hidden it's all gone, and where it's all there again.
const THIN_CLEAR := 0.75
const THIN_WHOLE := 2.3
# How much of a whole tree goes over someone it hides, as in thin.gdshaderinc.
const TREE_SHARE := 0.5
# How much of a radio's case may have gone see-through before its dial light goes out.
const DIAL_GONE := 0.1

var _builds := {}
# {id: {node, shape, inside, build, joins, pop, glow, lit}}
# lit is how bright it is, 0 when it's off or not finished.
var _drawn := {}
# Fences and walls by where they stand: {cell: id}.
var _joined := {}
var _paths := {}
# Which drawn builds stand on each cell, for finding what's under the pointer: {cell: {id: true}}.
var _cells := {}
# The same for all the ground each covers, which is more than its own cell for one that's off the grid.
var _covered := {}
# Every fryer's id, so nothing goes through every build each frame to find them.
var fryers: Array = []
# The cook clock as the fryers were last drawn at. See FryerLook.steady().
var _cooked := 0.0
# Every oven's id, for the same reason.
var ovens: Array = []
# And every hand mill's.
var mills: Array = []
# And every furnace's.
var furnaces: Array = []
# And every anvil's, with who's working at what, as state.hands_on, for the tool on each. Main keeps it up to date.
var anvils: Array = []
# And every forge's.
var forges: Array = []
var hands_on := {}
# Whether rain's coming down, for a full tank to spill. Main sets it.
var is_raining := false:
	set(value):
		if is_raining != value:
			is_raining = value
			for one in _drawn.values():
				if one.build.what == Water.TANK:
					_show_spill(one)


func show_all(builds: Dictionary) -> void:
	for one in _drawn.values():
		one.node.queue_free()
	_drawn.clear()
	_cells.clear()
	_covered.clear()
	_joined.clear()
	_paths.clear()
	fryers.clear()
	ovens.clear()
	mills.clear()
	furnaces.clear()
	anvils.clear()
	forges.clear()
	_cooked = 0.0
	_builds = builds
	for id in builds:
		if builds[id].what in BuildLook.JOINED:
			_joined[builds[id].cell] = id
	for id in builds:
		change(id)
	# Again, for when there are none.
	paths_changed.emit(_paths)


# One has been put up, moved, changed or taken away.
func change(id: int) -> void:
	if _builds.has(id) and _builds[id].what == "fryer":
		if not id in fryers:
			fryers.append(id)
	else:
		fryers.erase(id)
	if _builds.has(id) and _builds[id].what == "oven":
		if not id in ovens:
			ovens.append(id)
	else:
		ovens.erase(id)
	if _builds.has(id) and _builds[id].what == "hand_mill":
		if not id in mills:
			mills.append(id)
	else:
		mills.erase(id)
	if _builds.has(id) and _builds[id].what == Smelting.FURNACE:
		if not id in furnaces:
			furnaces.append(id)
	else:
		furnaces.erase(id)
	if _builds.has(id) and _builds[id].what == Sharpening.ANVIL:
		if not id in anvils:
			anvils.append(id)
	else:
		anvils.erase(id)
	if _builds.has(id) and _builds[id].what == Forging.FORGE:
		if not id in forges:
			forges.append(id)
	else:
		forges.erase(id)
	var before: Dictionary = _drawn[id].build if _drawn.has(id) else {}
	# A stockpile that's for something else now looks like that one, so it's made again as if it had moved.
	var has_moved: bool = not before.is_empty() and _builds.has(id) and (not Homestead.same_place(_builds[id], before) or _builds[id].what != before.what)
	if not _builds.has(id) or has_moved:
		if _drawn.has(id):
			_drawn[id].node.queue_free()
			_drawn.erase(id)
			_index(id, before, false)
			stands_changed.emit()
			# A pile can sit on a path, which stays.
			if before.what in BuildLook.JOINED:
				_joined.erase(before.cell)
			if before.what in BuildLook.PATHS and _paths.erase(before.cell):
				paths_changed.emit(_paths)
			_join_up_around(before)
		if not has_moved:
			return
		before = {}
	var build: Dictionary = _builds[id]
	if before.is_empty():
		if build.what in BuildLook.JOINED:
			_joined[build.cell] = id
		if build.what in BuildLook.PATHS:
			_paths[build.cell] = build.what
			paths_changed.emit(_paths)
		_drawn[id] = _make(build)
		_index(id, build, true)
		_join_up_around(build)
	var one: Dictionary = _drawn[id]
	one.build = build
	if one.has("dial"):
		_light_dial(one)
	if before.has("slots") and before.slots != build.get("slots"):
		_say_moved(before.slots, build)
	if before.is_empty() or before.left != build.left or before.get("size") != build.get("size"):
		_show_progress(one)
		if before.is_empty() or build.left <= 0:
			stands_changed.emit()
		one.pop = POP_SECONDS
	if one.has("scrap") and (before.is_empty() or before.get("scrap") != build.get("scrap")):
		one.scrap.mesh = MetalLook.scrap(Scrap.on(build))
	# What's in it: goods, or a tank's water up its level strip.
	if before.is_empty() or before.get("slots") != build.get("slots") or before.get("water") != build.get("water") or before.get("size") != build.get("size"):
		var water: int = build.get("water", 0)
		if build.what == Water.TANK:
			_show_spill(one)
		one.inside.mesh = BuildLook.contents(build.what, build.slots) if build.has("slots") else BuildLook.tank_level(water, Water.size_of(build)) if build.what == Water.TANK else null


# A full tank spills for as long as it's raining.
func _show_spill(one: Dictionary) -> void:
	var is_spilling: bool = is_raining and one.build.left <= 0 and one.build.get("water", 0) >= Water.holds(one.build)
	if not is_spilling and not one.has("spill"):
		return
	if not one.has("spill"):
		one.spill = MeshInstance3D.new()
		one.spill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.node.add_child(one.spill)
	one.spill.mesh = BuildLook.tank_spill(Water.size_of(one.build))
	one.spill.visible = is_spilling


# Every drawn build the line from the camera meets, as [id, how far], for those standing within near of where the line
# comes down between the ground and up. Parts gone thin around someone hidden are seen through.
func met_along(from: Vector3, towards: Vector3, up: float, near: float) -> Array:
	var met := []
	if towards.y >= 0.0:
		return met
	var low := from - towards * from.y / towards.y
	var high := from - towards * (from.y - up) / towards.y
	var ids := {}
	var steps := ceili(Vector2(high.x - low.x, high.z - low.z).length() / 0.5) + 1
	var reach := ceili(near)
	for i in steps + 1:
		var on := low.lerp(high, float(i) / steps)
		var cell := Vector2i(floori(on.x), floori(on.z))
		for x in range(-reach, reach + 1):
			for y in range(-reach, reach + 1):
				for id in _cells.get(cell + Vector2i(x, y), {}):
					ids[id] = true
	for id in ids:
		var far := hit(id, from, towards)
		if far < INF:
			met.append([id, far])
	return met


# The thing itself as it's drawn, without what's in it, or null.
func shape_of(id: int) -> MeshInstance3D:
	return _drawn[id].shape if _drawn.has(id) else null


# How far along the line from the camera it first meets this build as drawn, goods and stakes too, or INF.
func hit(id: int, from: Vector3, towards: Vector3) -> float:
	if not _drawn.has(id) or not _drawn[id].node.is_visible_in_tree():
		return INF
	var one: Dictionary = _drawn[id]
	var best := INF
	for part in [one.shape, one.inside, one.stakes]:
		if not part is MeshInstance3D or part.mesh == null or not part.is_visible_in_tree():
			continue
		# The mesh keeps these itself, until it changes.
		var triangles: TriangleMesh = part.mesh.generate_triangle_mesh()
		if triangles == null:
			continue
		var into: Transform3D = part.global_transform.affine_inverse()
		var met := triangles.intersect_ray(into * from, into.basis * towards)
		if met.is_empty():
			continue
		var spot: Vector3 = part.global_transform * (met.position as Vector3)
		if not is_thin_at(spot, -towards.normalized()):
			best = minf(best, spot.distance_to(from))
	# Gravel's painted on the ground, so it's wherever the line comes down on its tile. So are car parks.
	if one.build.what == "gravel_path" or Parking.is_car_park(one.build.what):
		var ground := from - towards * from.y / towards.y
		if Rect2(Plot.area(one.build)).has_point(Vector2(ground.x, ground.z)):
			best = minf(best, ground.distance_to(from))
	return best


# Whether this spot's mostly gone, because it would hide someone.
static func is_thin_at(spot: Vector3, to_camera: Vector3) -> bool:
	return gone_at(spot, to_camera) > 0.5


# How much of whatever is at this spot has gone, from 0 to 1, because it would hide someone. The same as gone_around()
# in thin.gdshaderinc.
static func gone_at(spot: Vector3, to_camera: Vector3) -> float:
	var gone := 0.0
	for hidden: Vector4 in Blocks.thin:
		var from_them := spot - Vector3(hidden.x, hidden.y, hidden.z)
		var nearer := from_them.dot(to_camera)
		var far := (from_them - to_camera * nearer).length()
		gone = maxf(gone, hidden.w * smoothstep(0.2, 0.5, nearer) * (1.0 - smoothstep(THIN_CLEAR, THIN_WHOLE, far)))
	return gone * smoothstep(0.12, 0.4, spot.y)


# How much of the whole top of a tree standing at foot goes, from 0 to 1. The same as gone_from_tree() in
# thin.gdshaderinc: low, high and wide are the tree's, and hidden is Blocks.thin.
static func tree_gone_at(foot: Vector3, to_camera: Vector3, low: float, high: float, wide: float, hidden: Array) -> float:
	var out_of := 0.0
	if wide <= 0.0:
		return out_of
	for one: Vector4 in hidden:
		var from_them := foot - Vector3(one.x, one.y, one.z)
		var across := from_them - to_camera * from_them.dot(to_camera)
		var rise := Vector3.UP - to_camera * to_camera.y
		var at := clampf(-across.dot(rise) / maxf(rise.dot(rise), 0.0001), low, high)
		var covers := (1.0 - smoothstep(wide * 0.58, wide, (across + rise * at).length())) * smoothstep(0.0, 0.5, from_them.dot(to_camera))
		out_of = maxf(out_of, one.w * covers * TREE_SHARE)
	return out_of


# Carried, it goes along above whoever's carrying it, and back home after.
func _ride(one: Dictionary, by: Variant) -> void:
	if by != null:
		if not one.has("home"):
			one.home = one.node.position
		var middle := Plot.middle_of(one.build)
		one.node.position = one.home + Vector3(by.x - middle.x, CARRIED_UP, by.y - middle.y)
	elif one.has("home"):
		one.node.position = one.home
		one.erase("home")


# Lights each radio's dial while it plays. See _light_dial.
func light_dials() -> void:
	for one: Dictionary in _drawn.values():
		if one.has("dial"):
			_light_dial(one)


# A radio's dial is lit while it plays, but goes out while the case around it is going see-through: the light shines by
# itself and doesn't thin with it.
func _light_dial(one: Dictionary) -> void:
	var dial: MeshInstance3D = one.dial
	var build: Dictionary = one.build
	var node: Node3D = one.node
	var is_on: bool = RadioDial.fields(build).is_on
	var left: int = build.left
	dial.visible = is_on and left <= 0 and gone_at(node.transform * BuildLook.dial_at(build.what), Iso.camera_basis().z) < DIAL_GONE


# Every cell under one of them as it's drawn now.
func cells_under(id: int) -> Array[Vector2i]:
	var none: Array[Vector2i] = []
	return Plot.cells_of(_drawn[id].build) if _drawn.has(id) else none


# Whether it's goods on the ground, as it's drawn now.
func is_pile(id: int) -> bool:
	return _drawn.has(id) and _drawn[id].build.what == "pile"


func on_cell(cell: Vector2i) -> Array:
	return _cells.get(cell, {}).keys()


func is_covered(cell: Vector2i) -> bool:
	return _covered.has(cell)


func _index(id: int, build: Dictionary, is_in: bool) -> void:
	_list(_cells, Plot.cells(Plot.area(build)), id, is_in)
	_list(_covered, Plot.cells_of(build), id, is_in)


static func _list(index: Dictionary, cells: Array[Vector2i], id: int, is_in: bool) -> void:
	for cell in cells:
		if is_in:
			index.get_or_add(cell, {})[id] = true
		elif index.has(cell):
			index[cell].erase(id)
			if index[cell].is_empty():
				index.erase(cell)


# The lines the road sign shows, top first: the place's name, or with none OPEN or CLOSED; what it promotes (Promotion); under
# a name, CLOSED while we're closed; then REST AREA while there's a free seat somewhere nice, open or closed.
static func sign_says(state: Dictionary) -> Array:
	return sign_rows(state).map(func(row: Dictionary) -> String: return row.text)


# The same, as {text, kind}, kind "name", "open", "promo", "promo_dim", "closed" or "rest", so a place named OPEN is still drawn
# as a name. What's promoted is all dim while we're closed.
static func sign_rows(state: Dictionary) -> Array:
	var name: String = state.get("place_name", "")
	var is_closed: bool = state.get("is_closed", false)
	var closed := {"text": "CLOSED", "kind": "closed"}
	var out := []
	if name != "":
		out.append({"text": name, "kind": "name"})
	else:
		out.append(closed if is_closed else {"text": "OPEN", "kind": "open"})
	var lit: Array = state.get("promo_lit", Promotion.NOTHING_LIT).things
	for item: String in state.get("promotes", []):
		var by := Promotion.sign_by(state, item)
		out.append({"text": Promotion.sign_words(item) if by == "" else Promotion.board_words(item, by).to_upper(), "kind": "promo" if item in lit and not is_closed else "promo_dim"})
	if name != "" and is_closed:
		out.append(closed)
	if state.get("rest_open", false):
		out.append({"text": "REST AREA", "kind": "rest"})
	return out


# How high the top of the road sign is, with the board taller for each thing promoted.
static func sign_high(state: Dictionary) -> float:
	return SIGN_TOP + 0.2 + state.get("promotes", []).size() * BuildLook.SIGN_LINE


# What each sign says, and what each menu board shows.
func show_signs(state: Dictionary) -> void:
	var lines := sign_rows(state)
	var letters := SignLettering.of(state)
	var boards: Dictionary = state.get("promo_lit", Promotion.NOTHING_LIT).boards
	for id in _drawn:
		var one: Dictionary = _drawn[id]
		if one.build.what == "menu_board":
			var shows: Dictionary = boards.get(id, {})
			var showing := [shows.get("meal", ""), shows.get("lit", false), one.build.left > 0]
			if one.says != showing:
				one.says = showing
				_paint_board(one)
			continue
		if one.build.what != "sign":
			continue
		var says := [lines, one.build.left > 0, letters, sign_dots.call(one.build)]
		if one.says != says:
			one.says = says
			_paint_sign(one)


func _say_moved(before: Array, build: Dictionary) -> void:
	for slot in before + build.slots:
		if slot != null and Bag.count(before, slot.item) != Bag.count(build.slots, slot.item):
			goods_moved.emit(Plot.middle_of(build), slot.item)
			return


func tap(id: int) -> void:
	if _drawn.has(id):
		_drawn[id].pop = POP_SECONDS


func step(seconds: float, hour: float, lamps: float, _me: Vector2, dark := 1.0) -> void:
	var is_fire_time := hour >= FIRE_FROM or hour < FIRE_TO
	for id in _drawn:
		_ride(_drawn[id], carried.get(id))
		_drawn[id].node.visible = id != lifted
		var build: Dictionary = _drawn[id].build
		if build.has("ledge"):
			_drawn[id].node.position.y = Tops.high_of(shown.call(), build, lowered)
		elif Hung.from(build.what) == "wall" and build.left <= 0:
			var gone := _gone_down(build)
			_drawn[id].shape.position.y = -DROPS_BY * gone
			_drawn[id].shape.visible = gone < 1.0
	for id in _drawn:
		var one: Dictionary = _drawn[id]
		if one.has("covers"):
			one.tucked = move_toward(one.tucked, 1.0 if id in tucked_in else 0.0, seconds / TUCKS_IN)
			one.covers.visible = one.tucked > 0.0
			one.covers.scale = Vector3(1.0, 1.0, maxf(smoothstep(0.0, 1.0, one.tucked), 0.01))
	_time += seconds
	var is_morning := hour >= BIRDS_FROM and hour < BIRDS_TO
	var is_night := hour >= FROGS_FROM or hour < FROGS_TO
	for one in _drawn.values():
		if one.has("under"):
			var many: int = mini(Christmas.of(shown.call()).get("presents", {}).size(), ChristmasLook.MOST_UNDER) if one.build.left <= 0 else 0
			if one.many_under != many:
				one.many_under = many
				one.under.mesh = null if many == 0 else ChristmasLook.heap(many)
		if one.has("frog"):
			one.frog.visible = is_night and one.build.left <= 0
		if one.has("birds"):
			for i in one.birds.size():
				var bird: MeshInstance3D = one.birds[i]
				bird.visible = is_morning and one.build.left <= 0
				# Hop now and then, and dip down for a drink.
				var beat: float = _time * 0.7 + i * 2.3
				var hop := maxf(sin(beat * 2.1), 0.0)
				bird.position.y = 0.58 + (pow(hop, 8.0) * 0.05)
				bird.rotation.x = -0.5 * pow(maxf(sin(beat * 0.9), 0.0), 6.0)
				bird.rotation.y = bird.get_meta("y") + sin(beat * 0.37) * 0.5
	light_dials()
	for id in _drawn:
		if _drawn[id].has("smoke"):
			_drawn[id].smoke.emitting = id in cooking and _drawn[id].build.left <= 0
			_vent(id, _drawn[id].smoke, SMOKE_AT)
		if _drawn[id].has("steam"):
			_drawn[id].steam.emitting = steams(_drawn[id].build)
	_cooked = FryerLook.steady(Ages.cook_now, _cooked)
	for id in fryers:
		if _drawn.has(id):
			_show_fryer(_drawn[id], _cooked)
	for id in ovens:
		if _drawn.has(id):
			_show_oven(_drawn[id], _cooked)
			_vent(id, _drawn[id].chimney, FLUE_AT)
	for id in mills:
		if _drawn.has(id):
			_turn_mill(_drawn[id], milling.get(id, 0.0), seconds)
	for id in furnaces:
		if _drawn.has(id):
			_show_furnace(_drawn[id], _cooked)
			_vent(id, _drawn[id].furnace_smoke, MetalLook.CHIMNEY)
	for id in anvils:
		if _drawn.has(id):
			var by := Homestead.hands_on_by({"hands_on": hands_on}, id)
			_show_anvil(_drawn[id], hands_on[by].get("item", "") if by != "" else "")
	for id in forges:
		if _drawn.has(id):
			_show_forge(_drawn[id], Forging.fire(_builds[id]) > 0 or shown.call().has("work") and Making.is_going(shown.call(), id))
			_vent(id, _drawn[id].furnace_smoke, MetalLook.FORGE_CHIMNEY)
	for id in _drawn:
		var one: Dictionary = _drawn[id]
		if one.pop > 0.0:
			one.pop = maxf(one.pop - seconds, 0.0)
			one.node.scale = Vector3.ONE * (1.0 + sin(one.pop / POP_SECONDS * PI) * 0.09)
		one.lit = 0.0
		# What's painted on the sign goes where the board round it goes see-through, so it's never left over whoever's behind.
		if one.build.what == "sign":
			for face: MeshInstance3D in one.faces:
				face.visible = gone_at(one.node.transform * face.position, Iso.camera_basis().z) < DIAL_GONE
		# Neon and lamps from town shine only while they count as lit, as Rest has it: the OPEN sign while we're open, by
		# day too, and the rest at night. Like a radio's dial, the lit part goes while what's round it goes see-through.
		var is_town_lit: bool = one.has("town_lit") and one.build.left <= 0 and TownStock.is_lit(shown.call(), one.build.what, hour)
		if one.has("town_lit"):
			one.town_lit.visible = is_town_lit and gone_at(one.node.transform * one.glow.position, Iso.camera_basis().z) < DIAL_GONE
		if one.glow == null or one.build.left > 0:
			continue
		var brightness := (1.0 if is_fire_time else 0.0) if one.build.what == "campfire" else lamps
		if one.has("town_lit") and not is_town_lit:
			brightness = 0.0
		for fire in one.fires:
			fire.emitting = is_fire_time
		one.glow.visible = brightness > 0.1 and _shows_halo(one)
		_keep_behind_walls(one.glow)
		if one.build.what == "hanging_lamp":
			_hang_from_roof(one)
		if brightness > 0.1:
			one.lit = brightness
		# A flame's halo flickers with its light.
		if one.build.what in FLICKERING:
			one.glow.scale = Vector3.ONE * _flicker(id)
	# Halos glow softly until the night closes in, like the pools. They all share one material.
	if _halo != null:
		var share := lerpf(HALO_DUSK, 1.0, dark)
		_halo.albedo_color = Color(HALO.r * share, HALO.g * share, HALO.b * share, HALO.a)


# The basket and food as they are on the cook clock, and smoke or steam off the oil.
static func _show_fryer(one: Dictionary, now: float) -> void:
	var build: Dictionary = one.build
	var is_done: bool = build.left <= 0
	one.basket.visible = is_done
	one.basket.mesh = FryerLook.basket(build, now) if is_done else null
	one.fry_smoke.emitting = FryerLook.smokes(build, now)
	one.fry_steam.emitting = FryerLook.steams(build, now)
	one.fry_steam.position = FryerLook.steam_at(build)


# Out of the chimney on the roof when there's one to be seen, or else off the thing itself, from here on it.
func _vent(id: int, smoke: CPUParticles3D, home: Vector3) -> void:
	if smoke.emitting:
		var out: Variant = smokes_from.call(id)
		smoke.position = home if out == null else _drawn[id].node.transform.affine_inverse() * out


# Wood smoke from its flue while a tray's in, and smoke from the mouth once it smells done or has burnt.
static func _show_oven(one: Dictionary, now: float) -> void:
	var stage := Baking.stage(one.build.get("tray", {}), now) if one.build.left <= 0 else Baking.EMPTY
	one.chimney.emitting = stage in [Baking.BAKING, Baking.DONE]
	one.oven_smoke.emitting = stage in [Baking.SMELLS, Baking.BURNT]


# The fire's in while there's something in the pot, with smoke from the chimney, and the bars go from orange to copper.
static func _show_furnace(one: Dictionary, now: float) -> void:
	var is_lit: bool = one.build.left <= 0 and not Smelting.pot(one.build).is_empty()
	one.fire.visible = is_lit
	# A halo shows through what's in front of it, so one with its back to me has none.
	_keep_behind_walls(one.fire_glow)
	one.fire_glow.visible = is_lit and (one.node.basis * Vector3.FORWARD).dot(Iso.camera_basis().z) > 0.1
	one.furnace_smoke.emitting = is_lit
	var cooling := MetalLook.cooling(one.build, now) if one.build.left <= 0 else []
	if one.cooling != cooling:
		one.cooling = cooling
		one.bars.mesh = MetalLook.bars(cooling, Smelting.bars_of(one.build))
	var casting := MetalLook.cast_steps(one.build, now) if one.build.left <= 0 else []
	if one.casting != casting:
		one.casting = casting
		one.cast.mesh = MetalLook.cast(casting)


# Its coals glow while there's a heat left in them, or something's being made on them.
static func _show_forge(one: Dictionary, is_lit: bool) -> void:
	is_lit = is_lit and one.build.left <= 0
	one.fire.visible = is_lit
	_keep_behind_walls(one.fire_glow)
	one.fire_glow.visible = is_lit
	one.furnace_smoke.emitting = is_lit


# The rough tool that whoever's at it has on it.
static func _show_anvil(one: Dictionary, item: String) -> void:
	if one.on_it != item:
		one.on_it = item
		one.tool.mesh = MetalLook.on_anvil(item)


# A mill's top stone gets up to speed the way it's being turned, and slows to a stop once nobody is. Clockwise from above
# is a turn the other way round y.
static func _turn_mill(one: Dictionary, way: float, seconds: float) -> void:
	one.spin = move_toward(one.spin, -way * MILL_SPIN, MILL_EASES * seconds)
	one.mill_top.rotation.y = fposmod(one.mill_top.rotation.y + one.spin * seconds, TAU)


# Which hand mills these people are turning, from milling() in Folks: {player: [where they stand, which of
# Messages.MILLING]}. Each turns the nearest finished mill they can reach, so two at one mill turn it the way the first does.
func turned_by(turning: Dictionary) -> Dictionary:
	var out := {}
	for player in turning:
		var at: Vector2 = turning[player][0]
		var nearest := Homestead.REACH + 0.6
		var turned := 0
		for id in mills:
			if not _builds.has(id) or _builds[id].left > 0:
				continue
			var far := Plot.far_from(at, Plot.area(_builds[id]))
			if far <= nearest:
				nearest = far
				turned = id
		if turned != 0 and not out.has(turned):
			out[turned] = 1.0 if turning[player][1] == Messages.MILLING[0] else -1.0
	return out


# A finished hotbox steams while any food in it is still hot, by the clock every PC reads.
static func steams(build: Dictionary) -> bool:
	return build.left <= 0 and build.get("slots", []).any(func(slot): return slot != null and Dishes.is_hot(slot.item) and Hot.slot_is_hot(slot))


# Of the barbecues someone's grilling at, the ones that are here and finished.
static func cooked_on(state: Dictionary, grilling: Array) -> Array:
	return grilling.filter(func(id): return state.builds.has(id) and state.builds[id].what == "bbq" and state.builds[id].left <= 0)


# Every finished light that's on, as LampList wants them. Worked out in step().
# One under a roof I can't see into only shows through the windows, so it's marked is_hidden. See LampList.nearest.
func lights() -> Array:
	var out := _all_lights()
	for light in out:
		light["is_hidden"] = not can_see_in.call(Vector2i(floori(light.at.x), floori(light.at.z)))
	return out


func _all_lights() -> Array:
	var out := []
	for id in _drawn:
		var one: Dictionary = _drawn[id]
		# One being moved is hidden, so it lights nothing.
		if one.lit <= 0.0 or id == lifted:
			continue
		var stands: Transform3D = one.node.transform
		match one.build.what:
			"lantern":
				out.append({"at": _on_its_side(stands, Vector3(0.0, 1.45, -0.3)), "reach": LANTERN_REACH, "color": LAMP_COLOR * one.lit})
			"copper_lamp":
				out.append({"at": _on_its_side(stands, BuildLook.COPPER_LAMP_AT), "reach": COPPER_LAMP_REACH, "color": LAMP_COLOR * one.lit})
			"campfire":
				var flicker := _flicker(id)
				out.append({"at": stands * Vector3(0.0, 0.5, 0.0), "reach": FIRE_REACH * flicker, "color": FIRE_COLOR * (one.lit * flicker)})
			"hanging_lamp", "wall_lamp", "candle":
				var light: Dictionary = INDOOR_LAMPS[one.build.what]
				var flicker := _flicker(id) if one.build.what in FLICKERING else 1.0
				out.append({"at": _off_sill(one, stands * (light.at as Vector3)), "reach": light.reach * flicker, "color": (light.color as Color) * (one.lit * flicker)})
			_:
				var light := TownThingsLook.light_of(one.build.what)
				if not light.is_empty():
					var at: Vector3 = stands * (light.at as Vector3)
					out.append({"at": _off_sill(one, at) if Things.BUILDS[one.build.what].get("counts_as", "") == "lantern" else at, "reach": light.reach, "color": (light.color as Color) * one.lit})
	return out


# A lamp out on an arm can reach over a wall its post is put against. Its light stays on the post's side.
func _on_its_side(stands: Transform3D, light_at: Vector3) -> Vector3:
	var at := stands * light_at
	var lands := Houses.short_of_wall(shown.call(), Vector2(stands.origin.x, stands.origin.z), Vector2(at.x, at.z))
	return Vector3(lands.x, at.y, lands.y)


# A candle or a lamp on a windowsill is right in the wall, so its light's a little way into the room, or it'd only light one side by luck.
func _off_sill(one: Dictionary, at: Vector3) -> Vector3:
	if not one.build.has("ledge"):
		return at
	var roofs: Dictionary = shown.call().get("roofs", {})
	for cell: Vector2i in Edges.sides(one.build.ledge):
		if roofs.has(cell):
			var off := (Vector2(cell) + Vector2.ONE * 0.5 - Edges.middle(one.build.ledge)) * 0.3
			return at + Vector3(off.x, 0.0, off.y)
	return at


# In first person a wall hides the halo behind it. From the camera I play with, _shows_halo says which are seen.
static func _keep_behind_walls(glow: MeshInstance3D) -> void:
	(glow.material_override as StandardMaterial3D).no_depth_test = Iso.eyes == null


# A lamp hangs as high as the walls go, which looks right from above. In first person there's a cord from there on up to the roof.
func _hang_from_roof(one: Dictionary) -> void:
	if Iso.eyes == null:
		if one.has("cord"):
			one.cord.visible = false
		return
	if not one.has("cord"):
		one.cord = MeshInstance3D.new()
		one.cord.mesh = Blocks.keep("cord", func() -> ArrayMesh: return Blocks.new().box(Vector3.UP * 0.5, Vector3(CORD_WIDE, 1.0, CORD_WIDE), Paint.ROPE).mesh(Blocks.lining()))
		one.cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.cord.position = BuildLook.HUNG_BY.hanging_lamp
		one.node.add_child(one.cord)
	var far: float = roof_over.call(Plot.middle_of(one.build)) - one.cord.position.y
	one.cord.visible = far > 0.0
	if one.cord.visible:
		one.cord.scale.y = far


# Halos draw over everything, so one under a roof only shows once I can see in, and one on a wall only from its side of it, while
# the wall's up.
# On a windowsill it shows from both sides.
func _shows_halo(one: Dictionary) -> bool:
	if one.build.has("ledge") or Iso.eyes != null:
		return true
	if not can_see_in.call(Vector2i(Plot.middle_of(one.build).floor())):
		return false
	if Hung.from(one.build.what) != "wall":
		return true
	return _gone_down(one.build) == 0.0 and not Houses.hides(Hung.edge_of(one.build), {one.build.cell: true})


# How far the wall this is on has dropped, from 0 to 1.
func _gone_down(build: Dictionary) -> float:
	return lowered.call(Hung.edge_of(build)) / (PieceLook.LEDGE - PieceLook.LOW)


# 1.0 give or take FLICKER_BY, new a few times a second and the same in between. Each fire has its own.
func _flicker(id: int) -> float:
	var tick := floori(_time * FLICKERS)
	var roll := fposmod(sin(tick * 12.9898 + id * 78.233) * 43758.5453, 1.0)
	return 1.0 + (roll * 2.0 - 1.0) * FLICKER_BY


# What's drawn on any of these, {cell: true}, as [[mesh, transform]].
func shapes_on(cells: Dictionary) -> Array:
	var out := []
	for one in _drawn.values():
		if one.shape.mesh != null and Plot.cells_of(one.build).any(func(cell): return cells.has(cell)):
			out.append([one.shape.mesh, one.node.transform * one.shape.transform])
			if one.inside.visible and one.inside.mesh != null:
				out.append([one.inside.mesh, one.node.transform])
	return out


# What could cover someone here, for Hiding.
func before(spot: Vector2) -> Array:
	var out := []
	for one in _drawn.values():
		if Hiding.could_cover(Vector2(one.node.position.x, one.node.position.z), spot):
			out.append([one.shape.mesh, one.node.transform * one.shape.transform])
			if one.inside.visible:
				out.append([one.inside.mesh, one.node.transform])
	return out


# Which of its neighbours it meets: JOINS added up, as seen from the build before it's turned.
func joins(build: Dictionary) -> int:
	var out := 0
	if build.what in BuildLook.JOINED:
		for side in BuildLook.JOINS:
			if _builds.get(_joined.get(build.cell + side, 0), {}).get("what", "") == build.what:
				out += BuildLook.JOINS[side]
	return out


func _make(build: Dictionary) -> Dictionary:
	var node := Node3D.new()
	var shape := MeshInstance3D.new()
	var inside := MeshInstance3D.new()
	var stakes := _stakes(build).node() if Things.BUILDS[build.what].hits > 0 else MeshInstance3D.new()
	node.transform = BuildLook.standing_at(build, Tops.high_of(shown.call(), build, lowered))
	for part in [shape, inside, stakes]:
		node.add_child(part)
	if stakes.mesh != null:
		var shade := MeshInstance3D.new()
		shade.mesh = Blocks.keep("string shade " + build.what, _string_shade.bind(build.what))
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stakes.add_child(shade)
	var out := {"node": node, "shape": shape, "inside": inside, "stakes": stakes, "build": build, "pop": 0.0, "glow": null, "lit": 0.0, "fires": [], "faces": [], "says": []}
	if build.what in ["campfire", "lantern", "copper_lamp"] or INDOOR_LAMPS.has(build.what):
		_add_light(out)
	if TownStock.is_town_build(build.what) and TownThingsLook.lit_mesh(build.what) != null:
		_light_town(out)
	if build.what == "birdbath":
		out.birds = []
		for i in 2:
			var bird := MeshInstance3D.new()
			bird.mesh = BuildLook.bird(["lorikeet", "miner"][i])
			var round_it := Vector2.from_angle(i * PI + 0.6) * 0.21
			bird.position = Vector3(round_it.x, 0.58, round_it.y)
			bird.rotation.y = atan2(round_it.x, round_it.y)
			bird.set_meta("y", bird.rotation.y)
			# A bit bigger than life, or they'd be a few dots.
			bird.scale = Vector3.ONE * 1.7
			bird.visible = false
			node.add_child(bird)
			out.birds.append(bird)
	if build.what == "pond":
		out.frog = MeshInstance3D.new()
		out.frog.mesh = BuildLook.frog()
		out.frog.position = Vector3(-0.3, 0.08, -0.2)
		out.frog.visible = false
		node.add_child(out.frog)
	if build.what == Christmas.TREE:
		# Whatever's still waiting for anybody, however many trees are up.
		out.under = MeshInstance3D.new()
		out.many_under = 0
		node.add_child(out.under)
	if RadioDial.is_radio(build.what):
		out.dial = MeshInstance3D.new()
		out.dial.mesh = BuildLook.dial_light(BuildLook.dial_at(build.what))
		out.dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.dial.visible = false
		node.add_child(out.dial)
	if build.what == "bbq":
		out.smoke = Sparks.smoke(0.2)
		out.smoke.position = SMOKE_AT
		node.add_child(out.smoke)
	if build.what == "fryer":
		out.basket = MeshInstance3D.new()
		node.add_child(out.basket)
		out.fry_smoke = Sparks.smoke(0.2)
		out.fry_smoke.position = Vector3(FryerLook.OVER.x, FryerLook.OIL_AT + 0.04, FryerLook.OVER.z)
		node.add_child(out.fry_smoke)
		out.fry_steam = Sparks.steam(0.25)
		node.add_child(out.fry_steam)
	if build.what == "oven":
		out.chimney = Sparks.smoke(0.08)
		out.chimney.position = FLUE_AT
		node.add_child(out.chimney)
		out.oven_smoke = Sparks.smoke(0.2)
		out.oven_smoke.position = Vector3(0.0, 0.86, -0.4)
		node.add_child(out.oven_smoke)
	if build.what == "hand_mill":
		out.mill_top = MeshInstance3D.new()
		out.mill_top.mesh = BuildLook.mill_top()
		out.spin = 0.0
		node.add_child(out.mill_top)
	if build.what == Smelting.FURNACE:
		out.fire = MeshInstance3D.new()
		out.fire.mesh = MetalLook.fire()
		out.fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.fire_glow = Sparks.glow(MetalLook.GLOW, MetalLook.GLOW_SIZE)
		out.fire_glow.position = MetalLook.MOUTH + Vector3.FORWARD * 0.1
		out.furnace_smoke = Sparks.smoke(0.12)
		out.furnace_smoke.position = MetalLook.CHIMNEY
		out.bars = MeshInstance3D.new()
		out.cooling = []
		out.cast = MeshInstance3D.new()
		out.casting = []
		for part in [out.fire, out.fire_glow, out.furnace_smoke, out.bars, out.cast]:
			node.add_child(part)
	if build.what == Forging.FORGE:
		out.fire = MeshInstance3D.new()
		out.fire.mesh = MetalLook.coals()
		out.fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.fire_glow = Sparks.glow(MetalLook.GLOW, MetalLook.GLOW_SIZE)
		out.fire_glow.position = MetalLook.BED + Vector3.UP * 0.1
		out.furnace_smoke = Sparks.smoke(0.12)
		out.furnace_smoke.position = MetalLook.FORGE_CHIMNEY
		for part in [out.fire, out.fire_glow, out.furnace_smoke]:
			node.add_child(part)
		_show_forge(out, false)
	if build.what == Sharpening.ANVIL:
		out.tool = MeshInstance3D.new()
		out.on_it = ""
		node.add_child(out.tool)
	if build.what == Scrap.BAY:
		out.scrap = MeshInstance3D.new()
		node.add_child(out.scrap)
		out.plate = MeshInstance3D.new()
		out.plate.mesh = QuadMesh.new()
		out.plate.mesh.size = MetalLook.SIGN_SIZE
		out.plate.material_override = Blocks.keep("scrap sign", _plate_paint.bind(MetalLook.SIGN))
		out.plate.position = MetalLook.SIGN_AT
		# A quad faces +z, and the front's the other way.
		out.plate.rotation.y = PI
		node.add_child(out.plate)
	if build.what == "hotbox":
		out.steam = Sparks.steam(0.25)
		out.steam.position = Vector3.UP * (BuildLook.HOTBOX_TO + 0.1)
		node.add_child(out.steam)
	if Things.BUILDS[build.what].get("is_bed", false):
		out.covers = MeshInstance3D.new()
		out.covers.mesh = BuildLook.covers(build.what)
		out.covers.position = Vector3(0.0, 0.0, 0.92)
		out.covers.visible = false
		out.tucked = 0.0
		node.add_child(out.covers)
	add_child(node)
	if build.what == "fryer" and node.is_inside_tree():
		_show_fryer(out, FryerLook.steady(Ages.cook_now, _cooked))
	if build.what == "oven":
		_show_oven(out, FryerLook.steady(Ages.cook_now, _cooked))
	if build.what == Smelting.FURNACE:
		_show_furnace(out, FryerLook.steady(Ages.cook_now, _cooked))
	return out


func _add_light(one: Dictionary) -> void:
	var is_fire: bool = one.build.what == "campfire"
	var indoor: Dictionary = INDOOR_LAMPS.get(one.build.what, {})
	var at: Vector3 = indoor.at if not indoor.is_empty() else Vector3(0.0, 0.5, 0.0) if is_fire else BuildLook.COPPER_LAMP_AT if one.build.what == "copper_lamp" else Vector3(0.0, 1.45, -0.3)
	one.glow = Sparks.glow(HALO, indoor.get("halo", 4.0))
	_halo = one.glow.material_override
	one.glow.position = at
	one.glow.visible = false
	one.node.add_child(one.glow)
	if is_fire:
		one.fires = [Sparks.flames(0.14), Sparks.embers(0.15)]
		for fire in one.fires:
			fire.position = Vector3.UP * 0.15
			one.node.add_child(fire)


# A town thing that lights up: its lit part, named Lit, shown while it's lit (see step), and a halo where its light comes from.
func _light_town(one: Dictionary) -> void:
	var lit := TownThingsLook.lit_part(one.build.what)
	one.node.add_child(lit)
	one.town_lit = lit
	var light := TownThingsLook.light_of(one.build.what)
	one.glow = Sparks.glow(light.halo, light.halo_size)
	if light.halo == HALO:
		_halo = one.glow.material_override
	one.glow.position = light.at
	one.glow.visible = false
	one.node.add_child(one.glow)


# Low at first and taller with each hit. It only looks finished once it is.
func _show_progress(one: Dictionary) -> void:
	var build: Dictionary = one.build
	var hits: int = Things.BUILDS[build.what].hits
	var is_done: bool = build.left <= 0
	one.joins = joins(build)
	# The ground has gravel and roads painted on it already.
	one.shape.mesh = null if build.what == "gravel_path" or Parking.is_car_park(build.what) else BuildLook.mill_stand() if build.what == "hand_mill" and is_done else BuildLook.mesh(build.what, Water.size_of(build) if build.what == Water.TANK else one.joins)
	# A finished mill's top stone is drawn on its own, so it can turn.
	if one.has("mill_top"):
		one.mill_top.visible = is_done
	# Nor's a bay's sign painted till it's up.
	if one.has("plate"):
		one.plate.visible = is_done
	# Joined pieces already point the right way.
	one.node.rotation.y = 0.0 if one.joins != 0 else -Plot.angle_of(build)
	if Hung.is_hung(build.what):
		# Small, up where it's fixed, with nothing on the ground under it.
		one.shape.scale = Vector3.ONE * (1.0 if is_done else HALF_HUNG)
		one.shape.position = BuildLook.HUNG_BY[build.what] * (1.0 - one.shape.scale.y)
	else:
		one.shape.scale.y = 1.0 if is_done else lerpf(0.12, 0.8, 1.0 - float(build.left) / hits)
	one.stakes.visible = not is_done and not Hung.is_hung(build.what)
	one.inside.visible = is_done


func _join_up_around(build: Dictionary) -> void:
	if not build.what in BuildLook.JOINED:
		return
	for side in BuildLook.JOINS:
		var beside: int = _joined.get(build.cell + side, 0)
		if _drawn.has(beside) and _builds.has(beside) and _drawn[beside].build.what == build.what:
			_show_progress(_drawn[beside])


# String round the corners, so it's plain that it isn't finished.
static func _stakes(build: Dictionary) -> Blocks:
	var out := Blocks.new()
	var half: Vector2 = Vector2(Things.BUILDS[build.what].size) / 2.0 - Vector2.ONE * 0.04
	for x in [-half.x, half.x]:
		out.box(Vector3(x, 0.4, 0.0), Vector3(0.03, 0.03, half.y * 2.0), Paint.ROPE)
		for z in [-half.y, half.y]:
			out.box(Vector3(x, 0.25, z), Vector3(0.08, 0.5, 0.08), Paint.SLATS)
	for z in [-half.y, half.y]:
		out.box(Vector3(0.0, 0.4, z), Vector3(half.x * 2.0, 0.03, 0.03), Paint.ROPE)
	return out


# A dark line under the string, while the grass is so pale it'd be lost. See corners.gdshader.
static func _string_shade(what: String) -> Mesh:
	var blocks := Blocks.new()
	var half: Vector2 = Vector2(Things.BUILDS[what].size) / 2.0 - Vector2.ONE * 0.04
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(half.x * side, 0.33, 0.0), Vector3(0.03, 0.1, half.y * 2.0), Color.BLACK)
		blocks.box(Vector3(0.0, 0.33, half.y * side), Vector3(half.x * 2.0, 0.1, 0.03), Color.BLACK)
	return blocks.mesh(Blocks.keep("string shade", Hands.corner_paint.bind(Color.WHITE)))


# The first line has most of the board, with what's promoted under it. A name is as big as that leaves room for, over as many
# lines as it takes. CLOSED under a name hangs between the posts, and REST AREA under that. Every dot of all of it is a whole
# number of the screen's, or strokes would go missing.
func _paint_sign(one: Dictionary) -> void:
	for face in one.faces:
		face.queue_free()
	one.faces = []
	var lines: Array = one.says[0]
	var is_unfinished: bool = one.says[1]
	if is_unfinished:
		return
	var dots: Vector2 = one.says[3]
	var promoted: int = lines.filter(func(row): return row.kind in ["promo", "promo_dim"]).size()
	one.shape.mesh = BuildLook.mesh("sign", promoted)
	var promos := 0
	for i in lines.size():
		var row: Dictionary = lines[i]
		if row.kind in ["promo", "promo_dim"]:
			var middle := SIGN_FOOT + (promoted - promos - 0.5) * BuildLook.SIGN_LINE
			_put_on_sign(one, _promo_picture(row.text, row.kind == "promo"), Vector2(SIGN_WIDE, BuildLook.SIGN_LINE), dots, Vector2(middle, -0.13))
			promos += 1
		elif row.kind == "rest":
			_put_on_sign(one, Blocks.keep("sign rest area", _plate_paint.bind(REST_AREA)), PLATE_ROOM, dots, Vector2(0.9, -0.1))
		elif i > 0:
			_put_on_sign(one, Blocks.keep("sign closed", _plate_paint.bind(CLOSED)), PLATE_ROOM, dots, Vector2(1.36, -0.1))
		else:
			var room := Vector2(SIGN_WIDE, SIGN_TOP - SIGN_FOOT)
			var paint: StandardMaterial3D = _name_picture(row.text, one.says[2], (room * dots).floor()) if row.kind == "name" \
				else Blocks.keep("sign %s" % row.kind, _plate_paint.bind(OPEN if row.kind == "open" else CLOSED))
			_put_on_sign(one, paint, room, dots, Vector2((SIGN_TOP + SIGN_FOOT) / 2.0 + promoted * BuildLook.SIGN_LINE, -0.13))


# A picture on the sign, as big as room has space for, with its middle this high and this far out from the posts.
func _put_on_sign(one: Dictionary, paint: StandardMaterial3D, room: Vector2, dots: Vector2, at: Vector2) -> void:
	var face := MeshInstance3D.new()
	face.mesh = QuadMesh.new()
	face.mesh.size = sign_size(Vector2(paint.albedo_texture.get_size()), room, dots)
	face.material_override = paint
	face.position = Vector3(0.0, at.x, at.y)
	# A quad faces +z. The road's the other way.
	face.rotation.y = PI
	one.node.add_child(face)
	one.faces.append(face)


# How big a picture this many dots each way is in this much room, where a unit's this many of the screen's dots.
static func sign_size(picture: Vector2, room: Vector2, dots: Vector2) -> Vector2:
	# A hair over, as plates and lines are made to only just fit.
	var by := floorf(minf(room.x * dots.x / picture.x, room.y * dots.y / picture.y) + 0.001)
	return picture * by / dots if by > 0.0 else picture * minf(room.x / picture.x, room.y / picture.y)


# The meal it shows over the top of its front, faded while it's dim, with chalk under it. Blank, there's only the chalk.
func _paint_board(one: Dictionary) -> void:
	for face in one.faces:
		face.queue_free()
	one.faces = []
	var meal: String = one.says[0]
	if meal == "" or one.says[2]:
		return
	var is_lit: bool = one.says[1]
	var face := MeshInstance3D.new()
	face.mesh = QuadMesh.new()
	face.material_override = Blocks.keep("board %s %s" % [meal, is_lit], func(): return _flat(Icons.texture(meal) if is_lit else Icons.faded(meal)))
	var wide := Vector2(face.material_override.albedo_texture.get_size())
	face.mesh.size = wide * MEAL_SIZE / maxf(wide.x, wide.y)
	var leaning := Basis(Vector3.RIGHT, BuildLook.BOARD_LEAN)
	# A quad faces +z, and the front's the other way.
	face.transform = Transform3D(leaning * Basis(Vector3.UP, PI), BuildLook.BOARD_AT + leaning * MEAL_AT)
	var front := MeshInstance3D.new()
	front.mesh = BuildLook.board_front()
	for part in [front, face]:
		one.node.add_child(part)
		one.faces.append(part)


# How many of the screen's dots a unit of this sign is across and up, for the camera as it is now. Main sets it.
var sign_dots := func(_build: Dictionary) -> Vector2: return Vector2(23.0, 28.0)

# The place's name as painted, kept only while it's painted that way: {[words, style, room]: material}. See SignPainter.fit.
static var _names := {}


static func _name_picture(words: String, style: String, room: Vector2) -> StandardMaterial3D:
	if not SignPainter.can_write(words):
		words = NO_LETTERS
	var key := [words, style, room]
	if not _names.has(key):
		var fits := SignPainter.fit(words, style, room)
		_names = {key: _flat(ImageTexture.create_from_image(SignPainter.picture(fits.lines, fits.style, style)))}
	return _names[key]


# A line for something promoted, lit or dim, in the game's own letters.
static func _promo_picture(words: String, is_lit: bool) -> StandardMaterial3D:
	return Blocks.keep("sign promo %s %s" % [is_lit, words],
		func() -> StandardMaterial3D: return _flat(ImageTexture.create_from_image(SignPainter.picture([words], SignPainter.SMALL, SignPainter.SMALL, SIGN_INK if is_lit else SIGN_DIM))))


# w is the writing and everything else is the plate. around is how much plate there is round the writing, its edge included.
static func _plate_paint(plate: Dictionary) -> StandardMaterial3D:
	var rows: Array = plate.rows
	var around: Vector2i = plate.get("around", Vector2i(2, 2))
	var image := Image.create_empty(rows[0].length() + around.x * 2, rows.size() + around.y * 2, false, Image.FORMAT_RGBA8)
	image.fill(plate.edge)
	image.fill_rect(Rect2i(Vector2i.ONE, image.get_size() - Vector2i.ONE * 2), plate.color)
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "w":
				image.set_pixel(x + around.x, y + around.y, Paint.CHINA)
	return _flat(ImageTexture.create_from_image(image))


static func _flat(picture: Texture2D) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_texture = picture
	out.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return out
