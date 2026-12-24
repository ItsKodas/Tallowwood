class_name CarParkRoute
extends RefCounted

# Car parks: how a car drives in from the road to a space, and backs out and drives away again. Worked out from the lane
# map alone, the same on every PC whatever order things were built in, so the grey lines and the phone agree everywhere.
#
# Two searches over (tile, heading) find the cheapest ways: one from the ways in, one back from them. A route keeps to a
# line a quarter of the lane's width left of its middle, with an arc at each corner, then turns or S-bends into the space.
# It's made of pieces, straights and arcs, each sampled every STEP. It fits when a ute's four corners are always on lane,
# on the space itself or on the road. A space with no way in or no way out that fits isn't used, and says why.
#
# A route also says which tiles a car's body is on at each point, and which stretches of it are moves: driven whole, so
# a car that books its way never stops halfway round a turn or on the wrong side of a lane.
#
# Checking every point of every route is slow on a big car park, so the check works on the pieces instead: a straight by
# counting bad tiles along the rows its corners run down, an arc by the tiles its shape covers, worked out once for each
# shape and kept. Pieces and points are kept to 1/SNAP of a tile, so the check and the points agree to the last bit.

const NO_WAY_OUT := "No way out"
const STEP := 0.25
# The largest corner radius, and the smallest allowed.
const TURNS := 2.5
const TIGHTEST := 1.2
# How far along the near lane a way out runs after its turn onto it.
const RUN_OUT := 8.0
# How far short of the road's edge a car waiting to leave keeps its nose: just behind the give way or stop line.
const HOLDS_BACK := 0.6
# A turn into a space ends at least this far before its mouth. Backing out goes on until the nose is this far past it.
const STRAIGHT_IN := 1.5
const CLEARS := 0.1
# How far along the road a way in starts before its turn off it.
const LEAD := 1.0
# A corner this close short of a tile's edge counts as on the tile past it, so float noise can't change an answer.
const NUDGE := 0.001
const SNAP := 4096.0
# How much bigger than a car's body the tiles it's on are worked out for, all round.
const PAD := 0.1
# A move goes on this far past the end of a turn, so a car that's turned is straight again before it can be held up.
const SETTLES: float = Traffic.LENGTHS["ute"]

const _META := "car_park_routes"
const _BIG := 1 << 30
# The ways of Plot.SIDES (up, down, left, right) as angles.
const _ANGLES: Array[float] = [-PI / 2.0, PI / 2.0, PI, 0.0]
const _LEFT := 2
# A piece's last sample is left out when it's this close to the piece's end, where the next piece starts.
const _CLOSE := 0.001
# The grid corners are checked on: the strip and land, with room either side and the road above.
const _PAD := 16
const _ROAD_ROWS := 8
const _PAD_BELOW := 4

# The tiles each arc's corners are on, from the tile the arc starts on: the same whatever the map, so kept for them all.
static var _shapes := {}
static var _half_long: float = Traffic.LENGTHS.ute / 2.0


# Where a car parked in the space at this cell stands: its middle, nose in.
static func parked_at(map: LaneMap, cell: Vector2i) -> Dictionary:
	if not map.spaces.has(cell):
		return {}
	var faces: Vector2i = map.spaces[cell].faces
	return {"position": Plot.middle_of(_space_build(cell, faces)), "facing": Vector2(-faces).angle()}


# Every tile a car's body, made pad bigger all round, overlaps by more than NUDGE, standing at at and facing facing. Sorted
# by y, then x.
static func body_cells(at: Vector2, facing: float, kind: String, pad := PAD) -> Array[Vector2i]:
	var long: float = Traffic.LENGTHS[kind] / 2.0 + pad
	return _under(PackedFloat64Array([at.x, at.y, facing]), long, Traffic.HALF_WIDE + pad, -_BIG)


# The tiles from row lowest on that a body, half_long by half_wide each way from its middle, overlaps by more than NUDGE
# standing at any of the poses (x, y, facing each), sorted by y, then x. Exact: each tile round them is tested against
# the body on the four axes that could part them.
static func _under(poses: PackedFloat64Array, half_long: float, half_wide: float, lowest: int) -> Array[Vector2i]:
	var long := half_long - NUDGE
	var wide := half_wide - NUDGE
	# For each pose: x, y, its way's x and y, how far it reaches along x and y, and half a tile measured along its
	# length or across it.
	var at := PackedFloat64Array()
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in range(0, poses.size(), 3):
		var fx := cos(poses[p + 2])
		var fy := sin(poses[p + 2])
		var ex := long * absf(fx) + wide * absf(fy)
		var ey := long * absf(fy) + wide * absf(fx)
		at.append_array([poses[p], poses[p + 1], fx, fy, ex, ey, 0.5 * (absf(fx) + absf(fy))])
		lo = lo.min(Vector2(poses[p] - ex, poses[p + 1] - ey))
		hi = hi.max(Vector2(poses[p] + ex, poses[p + 1] + ey))
	var out: Array[Vector2i] = []
	for y in range(maxi(floori(lo.y), lowest), floori(hi.y) + 1):
		for x in range(floori(lo.x), floori(hi.x) + 1):
			for q in range(0, at.size(), 7):
				var dx := x + 0.5 - at[q]
				var dy := y + 0.5 - at[q + 1]
				var fx := at[q + 2]
				var fy := at[q + 3]
				var tile := at[q + 6]
				if absf(dx) < at[q + 4] + 0.5 and absf(dy) < at[q + 5] + 0.5 and absf(dx * fx + dy * fy) < long + tile \
						and absf(dy * fx - dx * fy) < wide + tile:
					out.append(Vector2i(x, y))
					break
	return out


static func is_routable(map: LaneMap, cell: Vector2i) -> bool:
	return why_not(map, cell) == ""


# Why cars won't use the space at this cell, or "" when a car can drive in and back out. Worked out once for each space
# and kept on the map. While placing, a preview map gives step 1's reason, or else the built map's answer for a space
# that's built there: no routes are worked out for ghosts.
static func why_not(map: LaneMap, cell: Vector2i) -> String:
	var space: Dictionary = map.spaces.get(cell, {})
	if space.is_empty():
		return LaneMap.NO_WAY_IN
	if space.why != "":
		return space.why
	if map.base != null:
		return why_not(map.base, cell) if _is_built(map, cell) else ""
	return _routes_of(map).why(cell)


# "4 spaces unused: no way in", as LaneMap.unused_words() but with the routes' reasons too.
static func unused_words(map: LaneMap) -> Array[String]:
	return LaneMap.words_for(map.spaces.keys().map(func(cell: Vector2i) -> String: return why_not(map, cell)))


# The way from the road into the space: {points, facings, along (the distance to each point), starts (the road x it
# starts at, LEAD before its turn), cells, moves}, or {} if the space isn't used.
#
# cells has, for each point, the tiles on the strip or land (y -2 or more) under a ute's body made PAD bigger, standing
# there or halfway to the next point, sorted. moves is pairs of point numbers, [from, to] with both included, sorted and
# apart: the stretches driven whole. Every turn is in one, carried on SETTLES past its end; so is getting off the road
# and the strip, and the last stretch, from before the body first reaches the far half of the lane it turns in from.
static func way_in(map: LaneMap, cell: Vector2i) -> Dictionary:
	if why_not(map, cell) != "":
		return {}
	if map.base != null:
		return way_in(map.base, cell)
	return _given(_routes_of(map).way_in(cell))


# The way from the space back out to the road: {points, facings, along, backs, holds, joins, cells, moves}, or {} if
# there's none. Points up to backs are driven in reverse. holds is the last point where this kind's nose is still
# HOLDS_BACK short of the road's edge, and joins the road x where it reaches the near lane. Worked out for a ute, the
# longest, so cells are a ute's whatever the kind. Backing out and swinging round is the first move.
static func way_out(map: LaneMap, cell: Vector2i, kind: String) -> Dictionary:
	if not map.spaces.has(cell):
		return {}
	if map.base != null:
		return way_out(map.base, cell, kind) if _is_built(map, cell) else {}
	var route := _routes_of(map).way_out(cell)
	if route.is_empty():
		return {}
	var out := _given(route)
	out.holds = _holds(route, Traffic.LENGTHS[kind] / 2.0)
	return out


# Every way in and out tried for the space at this cell, in the order they're tried, each as its points or {} where its
# joins don't fit their legs (or a way in that keeps left has no room to). The first whose ute fits is the one used. For
# tests.
static func tries(map: LaneMap, cell: Vector2i) -> Dictionary:
	var routes := _routes_of(map)
	return {"in": routes.tries_in(cell), "out": routes.tries_out(cell)}


# A kept route, handed out: a copy the caller may change, except cells and moves. Those are the kept ones, shared, since
# a car waiting to go asks for its route every frame. Callers mustn't change them.
static func _given(route: Dictionary) -> Dictionary:
	if route.is_empty():
		return {}
	var out := {}
	for key: String in route:
		if key != "cells" and key != "moves":
			out[key] = route[key]
	out = out.duplicate(true)
	out.cells = route.cells
	out.moves = route.moves
	return out


static func _routes_of(map: LaneMap) -> _Routes:
	if map.has_meta(_META):
		return map.get_meta(_META)
	var out := _Routes.new(map)
	map.set_meta(_META, out)
	return out


static func _is_built(map: LaneMap, cell: Vector2i) -> bool:
	var built: Dictionary = map.base.spaces.get(cell, {})
	return not built.is_empty() and built.faces == map.spaces[cell].faces and built.why == ""


static func _space_build(cell: Vector2i, faces: Vector2i) -> Dictionary:
	var turn := 0
	while turn < 3 and Plot.side_way("front", turn) != faces:
		turn += 1
	return {"what": Parking.SPACE, "cell": cell, "turn": turn}


static func _holds(route: Dictionary, half: float) -> int:
	var line := Plot.ROAD_EDGE + HOLDS_BACK
	var points: PackedVector2Array = route.points
	var facings: PackedFloat32Array = route.facings
	for i in points.size():
		if (points[i] + Vector2.from_angle(facings[i]) * half).y < line:
			return i - 1
	return points.size() - 1


static func _snap(value: float) -> float:
	return roundf(value * SNAP) / SNAP


# Where a piece is after going t along it: [x, y, facing], kept to SNAP, with the facing as a 32-bit float, as the points.
# A piece is 7 numbers: 0 for a straight or 1 for an arc, x, y, the way it travels (an angle), its length, its radius
# (signed: more than 0 turns towards bigger angles), and 1 if it's driven in reverse.
static func _pose(pieces: PackedFloat64Array, o: int, t: float) -> PackedFloat64Array:
	var x := pieces[o + 1]
	var y := pieces[o + 2]
	var psi := pieces[o + 3]
	var radius := pieces[o + 5]
	var heading := psi
	var px: float
	var py: float
	if radius == 0.0:
		px = x + roundf(cos(psi)) * t
		py = y + roundf(sin(psi)) * t
	else:
		heading = psi + t / radius
		px = x - sin(psi) * radius + sin(heading) * radius
		py = y + cos(psi) * radius - cos(heading) * radius
	var facing := wrapf(heading + (PI if pieces[o + 6] > 0.5 else 0.0), -PI, PI)
	py = _snap(py)
	# Along the road, exactly on the near lane, as road traffic is. Nothing on the road needs checking, so it's no matter
	# that it's off the grid.
	if radius == 0.0 and py == _snap(Plot.TURNS_FROM) and absf(cos(psi)) > 0.5:
		py = Plot.TURNS_FROM
	return PackedFloat64Array([_snap(px), py, Vector2(facing, 0.0).x])


# The tiles a ute's four corners are on, standing here.
static func _corners(px: float, py: float, facing: float) -> Array[Vector2i]:
	var long := _half_long
	var wide := Traffic.HALF_WIDE
	var fx := cos(facing)
	var fy := sin(facing)
	var out: Array[Vector2i] = []
	for a in [1.0, -1.0]:
		for b in [1.0, -1.0]:
			var qx: float = px + fx * long * a - fy * wide * b
			var qy: float = py + fy * long * a + fx * wide * b
			out.append(Vector2i(floori(qx + NUDGE), floori(qy + NUDGE)))
	return out


# For each point of a route, the tiles on the strip or land under a ute's padded body there and halfway to the next point
# (as a car between them is put, so a corner sweeping round a tight arc is covered), sorted by y, then x.
static func _cells_along(points: PackedVector2Array, facings: PackedFloat32Array) -> Array:
	var out := []
	var n := points.size()
	for i in n:
		var poses := PackedFloat64Array([points[i].x, points[i].y, facings[i]])
		if i + 1 < n:
			var halfway := points[i].lerp(points[i + 1], 0.5)
			poses.append_array([halfway.x, halfway.y, lerp_angle(facings[i], facings[i + 1], 0.5)])
		out.append(_under(poses, _half_long + PAD, Traffic.HALF_WIDE + PAD, -2))
	return out


# Pairs [from, to] of point numbers, sorted, with any that overlap or touch made one.
static func _merged(pairs: PackedInt32Array) -> PackedInt32Array:
	var order: Array[Vector2i] = []
	for p in range(0, pairs.size(), 2):
		order.append(Vector2i(pairs[p], pairs[p + 1]))
	order.sort()
	var out := PackedInt32Array()
	for one in order:
		if not out.is_empty() and one.x <= out[-1] + 1:
			out[-1] = maxi(out[-1], one.y)
		else:
			out.append_array([one.x, one.y])
	return out


# The points of a route: each piece sampled every STEP from its own start, and the last one's end.
static func _sampled(pieces: PackedFloat64Array) -> Dictionary:
	var points := PackedVector2Array()
	var facings := PackedFloat32Array()
	var along := PackedFloat32Array()
	var backs := 0
	var was_back := false
	var gone := 0.0
	var count := pieces.size() / 7
	for n in count:
		var o := n * 7
		var length := pieces[o + 4]
		var is_back := pieces[o + 6] > 0.5
		if was_back and not is_back:
			backs = points.size()
		was_back = is_back
		var ts := PackedFloat64Array()
		var j := 0
		while j * STEP < length - _CLOSE:
			ts.append(j * STEP)
			j += 1
		if n == count - 1:
			ts.append(length)
		for t in ts:
			var pose := _pose(pieces, o, t)
			points.append(Vector2(pose[0], pose[1]))
			facings.append(pose[2])
			along.append(gone + t)
		gone += length
	return {"points": points, "facings": facings, "along": along, "backs": backs}


# The tiles an arc's corners are on, from the tile it starts on, as flat steps on the corner grid and as [x, y] pairs, with
# how far they reach each way.
static func _shape_of(pieces: PackedFloat64Array, o: int, bx: int, by: int, grid_wide: int) -> Array:
	var seen := {}
	var length := pieces[o + 4]
	var ts := PackedFloat64Array()
	var j := 0
	while j * STEP < length - _CLOSE:
		ts.append(j * STEP)
		j += 1
	ts.append(length)
	for t in ts:
		var pose := _pose(pieces, o, t)
		for cell in _corners(pose[0], pose[1], pose[2]):
			seen[cell - Vector2i(bx, by)] = true
	var flat := PackedInt32Array()
	var pairs := PackedInt32Array()
	var low := Vector2i(_BIG, _BIG)
	var high := -low
	for step: Vector2i in seen:
		flat.append(step.y * grid_wide + step.x)
		pairs.append_array([step.x, step.y])
		low = low.min(step)
		high = high.max(step)
	return [flat, pairs, low.x, high.x + 1, low.y, high.y + 1]


# Drives a route, laying its pieces. Stops (failed) when a join won't fit its leg.
class _Turtle:
	extends RefCounted

	var x := 0.0
	var y := 0.0
	# Which of Plot.SIDES it's travelling.
	var way := 0
	var pieces := PackedFloat64Array()
	var failed := false

	func _init(at: Vector2, heading: int) -> void:
		x = CarParkRoute._snap(at.x)
		y = CarParkRoute._snap(at.y)
		way = heading

	# Straight on to a point dead ahead (or behind, when reversing: the way travelled is still way).
	func go_to(to: Vector2, is_back := false) -> void:
		if failed:
			return
		var tx := CarParkRoute._snap(to.x)
		var ty := CarParkRoute._snap(to.y)
		var d: Vector2i = Plot.SIDES[way]
		var ahead := (tx - x) * d.x + (ty - y) * d.y
		var aside := (tx - x) * d.y - (ty - y) * d.x
		if absf(aside) > 0.001 or ahead < -0.001:
			failed = true
			return
		straight(ahead, is_back)
		x = tx
		y = ty

	func straight(length: float, is_back := false) -> void:
		var long := CarParkRoute._snap(length)
		if failed or long <= 0.0:
			return
		var d: Vector2i = Plot.SIDES[way]
		var back := 1.0 if is_back else 0.0
		var n := pieces.size()
		if n > 0 and pieces[n - 7] == 0.0 and pieces[n - 4] == CarParkRoute._ANGLES[way] and pieces[n - 1] == back \
				and pieces[n - 6] + d.x * pieces[n - 3] == x and pieces[n - 5] + d.y * pieces[n - 3] == y:
			pieces[n - 3] += long
		else:
			pieces.append_array([0.0, x, y, CarParkRoute._ANGLES[way], long, 0.0, back])
		x += d.x * long
		y += d.y * long

	# A quarter turn onto another way.
	func corner(radius: float, to_way: int, is_back := false) -> void:
		var r := CarParkRoute._snap(radius)
		var a: Vector2i = Plot.SIDES[way]
		var b: Vector2i = Plot.SIDES[to_way]
		var turn := a.x * b.y - a.y * b.x
		if failed or r < CarParkRoute.TIGHTEST - 0.001 or turn == 0:
			failed = true
			return
		pieces.append_array([1.0, x, y, CarParkRoute._ANGLES[way], r * PI / 2.0, turn * r, 1.0 if is_back else 0.0])
		x += (a.x + b.x) * r
		y += (a.y + b.y) * r
		way = to_way

	# Where backing out stops and driving forward starts: now facing the way it was backing from.
	func turn_round() -> void:
		way = way ^ 1

	# Two arcs, over long tiles along the way it's going, moving it aside across the way (in tiles of x or y).
	func s_bend(long_in: float, aside_in: float) -> void:
		var long := CarParkRoute._snap(long_in)
		var aside := CarParkRoute._snap(aside_in)
		if failed:
			return
		if absf(aside) < 0.0001:
			straight(long)
			return
		var d: Vector2i = Plot.SIDES[way]
		var across := Vector2i(1, 0) if d.x == 0 else Vector2i(0, 1)
		var side := 1.0 if aside * (across.x * -d.y + across.y * d.x) > 0.0 else -1.0
		var radius := (long * long + aside * aside) / (4.0 * absf(aside))
		var angle := 2.0 * atan2(absf(aside), long)
		if radius < CarParkRoute.TIGHTEST - 0.001:
			failed = true
			return
		var psi: float = CarParkRoute._ANGLES[way]
		pieces.append_array([1.0, x, y, psi, radius * angle, side * radius, 0.0])
		pieces.append_array([1.0, x + d.x * long / 2.0 + across.x * aside / 2.0, y + d.y * long / 2.0 + across.y * aside / 2.0,
				psi + side * angle, radius * angle, -side * radius, 0.0])
		x += d.x * long + across.x * aside
		y += d.y * long + across.y * aside


# Everything worked out for one map: the two searches, the grid corners are checked on, and each space's answer and routes.
class _Routes:
	extends RefCounted

	var w := LaneMap.GRID.size.x
	var tiles := 0
	var width := PackedInt32Array()
	var joins := PackedByteArray()
	var spaces := {}
	# For each (tile, heading) as tile * 4 + heading: the cheapest cost from a way in to it, the state before it, and the
	# first state of the straight run it's on. Out is the same back from the ways in: the cost to leave, the state after,
	# and the last state of the run.
	var cost_in := PackedInt32Array()
	var link_in := PackedInt32Array()
	var run_in := PackedInt32Array()
	var cost_out := PackedInt32Array()
	var link_out := PackedInt32Array()
	var run_out := PackedInt32Array()
	# Where a ute's corner may be, on a grid with room round the land: lane (its width), the road (1), and while a space's
	# routes are being checked, that space (1). Plain is the same without the space.
	var ok := PackedInt32Array()
	var plain := PackedInt32Array()
	var gx0 := 0
	var gy0 := 0
	var gw := 0
	var gh := 0
	# Counts of bad tiles along rows and columns of the plain grid, from its left or top: worked out when first wanted.
	var bad_rows := {}
	var bad_columns := {}
	# The space being checked.
	var own := Rect2i()
	# Each drivable tile's cross-sections, the run of drivable tiles across it, as tile numbers: tile * 2 for a run along
	# x, tile * 2 + 1 along y. _BIG until worked out.
	var across_from := PackedInt32Array()
	var across_to := PackedInt32Array()
	# The narrowest tile from each (tile, heading) on along its lane, plus 1, or 0 until it's worked out.
	var narrowest := PackedInt32Array()
	var geo := {}
	var whys := {}
	var ins := {}
	var outs := {}
	var routes_in := {}
	var routes_out := {}
	# The legs every way in whose last run starts at a state has before it, and every way out whose first run ends at a
	# state has after it. And whether what's driven along them fits, by [state, line, radius] of the corner between.
	var in_legs := {}
	var out_legs := {}
	var shared_ok := {}
	var shared_out_ok := {}

	func _init(map: LaneMap) -> void:
		tiles = w * LaneMap.GRID.size.y
		width = map._width
		joins = map._joined
		if width.size() != tiles:
			width = PackedInt32Array()
			width.resize(tiles)
			joins = PackedByteArray()
			joins.resize(tiles)
		spaces = map.spaces
		_make_grid()
		across_from.resize(tiles * 2)
		across_from.fill(CarParkRoute._BIG)
		across_to.resize(tiles * 2)
		narrowest.resize(tiles * 4)
		_search(map.openings, false)
		_search(map.openings, true)

	func why(cell: Vector2i) -> String:
		if whys.has(cell):
			return whys[cell]
		var out: String = spaces[cell].why
		if out == "":
			if fit_in(cell).is_empty():
				out = LaneMap.NO_WAY_IN
			elif fit_out(cell).is_empty():
				out = CarParkRoute.NO_WAY_OUT
		whys[cell] = out
		return out

	func way_in(cell: Vector2i) -> Dictionary:
		if not routes_in.has(cell):
			var route := {}
			var chosen := fit_in(cell)
			if not chosen.is_empty():
				var k: int = chosen[1]
				route = CarParkRoute._sampled(_build_in(cell, k, chosen[2], chosen[3]))
				route.erase("backs")
				route.starts = route.points[0].x
				route.cells = CarParkRoute._cells_along(route.points, route.facings)
				route.moves = _moves(route, true, run_in[chosen[2] * 4 + k] >> 2, k)
			routes_in[cell] = route
		return routes_in[cell]

	func way_out(cell: Vector2i) -> Dictionary:
		if not routes_out.has(cell):
			var route := {}
			var chosen := fit_out(cell)
			if not chosen.is_empty():
				var pieces := _build_out(cell, chosen[0], chosen[1], chosen[2])
				route = CarParkRoute._sampled(pieces)
				route.joins = pieces[pieces.size() - 6]
				route.cells = CarParkRoute._cells_along(route.points, route.facings)
				route.moves = _moves(route, false, -1, -1)
			routes_out[cell] = route
		return routes_out[cell]

	func tries_in(cell: Vector2i) -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		for one: Array in _in_tries(cell):
			var pieces := _build_in(cell, one[1], one[2], one[3])
			out.append({} if pieces.is_empty() else CarParkRoute._sampled(pieces))
		return out

	func tries_out(cell: Vector2i) -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		for one: Array in _out_tries(cell):
			var pieces := _build_out(cell, one[0], one[1], one[2])
			out.append({} if pieces.is_empty() else CarParkRoute._sampled(pieces))
		return out

	# The first way in tried that fits, or none.
	func fit_in(cell: Vector2i) -> Array:
		if not ins.has(cell):
			var got := []
			_mark(cell, true)
			for one: Array in _in_tries(cell):
				if _in_fits(cell, one[1], one[2], one[3]):
					got = one
					break
			_mark(cell, false)
			ins[cell] = got
		return ins[cell]

	func fit_out(cell: Vector2i) -> Array:
		if not outs.has(cell):
			var got := []
			_mark(cell, true)
			for one: Array in _out_tries(cell):
				if _out_fits(cell, one[0], one[1], one[2], one[3]):
					got = one
					break
			_mark(cell, false)
			outs[cell] = got
		return outs[cell]

	# Moves.

	# The stretches of a route driven whole, as CarParkRoute.way_in says. For a way in, last_tile is the first tile of its
	# last straight run and k that run's heading: the lane it turns in from.
	func _moves(route: Dictionary, is_in: bool, last_tile: int, k: int) -> PackedInt32Array:
		var points: PackedVector2Array = route.points
		var facings: PackedFloat32Array = route.facings
		var along: PackedFloat32Array = route.along
		var n := points.size()
		var pairs := PackedInt32Array()
		var i := 1
		while i < n:
			if absf(angle_difference(facings[i - 1], facings[i])) <= 0.001:
				i += 1
				continue
			var from := i - 1
			while i < n and absf(angle_difference(facings[i - 1], facings[i])) > 0.001:
				i += 1
			var turned := i - 1
			var to := turned
			while to + 1 < n and along[to + 1] - along[turned] <= CarParkRoute.SETTLES + 0.000001:
				to += 1
			pairs.append_array([from, to])
		if not is_in:
			pairs.append_array([0, route.backs])
			return CarParkRoute._merged(pairs)
		var off := 0
		while off < n - 1 and not _off_strip(points[off], facings[off]):
			off += 1
		pairs.append_array([0, off])
		var last_from := CarParkRoute._merged(pairs)[-2]
		pairs.append_array([mini(last_from, _before_far_half(route.cells, last_tile, k)), n - 1])
		return CarParkRoute._merged(pairs)

	# Whether all four of a ute's corners are off the road and the strip.
	func _off_strip(at: Vector2, facing: float) -> bool:
		var f := Vector2.from_angle(facing) * CarParkRoute._half_long
		var side := Vector2(-f.y, f.x).normalized() * Traffic.HALF_WIDE
		return minf(minf((at + f + side).y, (at + f - side).y), minf((at - f + side).y, (at - f - side).y)) >= 0.0

	# The last point before the first whose cells have a tile on the far half of the lane heading k through tile i: the
	# half the other way keeps to, measured on line_of's cross-section, without keeping left. Only tiles along the
	# drivable stretch through tile i count, so another lane in the same rows elsewhere doesn't. The last point if none.
	func _before_far_half(cells: Array, i: int, k: int) -> int:
		var slot := _section(_narrowest(i, k), k)
		var from := across_from[slot]
		var to := across_to[slot]
		var middle := (from + to + 1) / 2.0
		var left := LaneMap.keep_left(Plot.SIDES[k])
		var side := left.x if k < 2 else left.y
		var ends := PackedInt32Array()
		for way in [k, k ^ 1]:
			var j := i
			var next := _next(j, way)
			while next >= 0 and _drivable(next):
				j = next
				next = _next(j, way)
			ends.append(j % w if k >= 2 else j / w + LaneMap.GRID.position.y)
		var first := mini(ends[0], ends[1])
		var last := maxi(ends[0], ends[1])
		for j in cells.size():
			for tile: Vector2i in cells[j]:
				var at := tile.x if k < 2 else tile.y
				var along := tile.y if k < 2 else tile.x
				if at >= from and at <= to and along >= first and along <= last and (at + 0.5 - middle) * side < 0.0 \
						and LaneMap.GRID.has_point(tile) and width[LaneMap._index(tile)] > 0:
					return maxi(j - 1, 0)
		return cells.size() - 1

	# The searches.

	# Over (tile, heading). A step goes to a neighbour the lane map joins, costs 10, and 5 more if it turns; nothing turns
	# back on itself. In goes from every usable way-in tile heading +y; out goes back from them heading -y, giving the cost
	# to leave from each (tile, heading). The queue is four buckets of first-in lists (a step costs 2 or 3 fives), so
	# equal costs go in the order they were found, which is Plot.SIDES order.
	func _search(openings: Array[Dictionary], is_back: bool) -> void:
		var n := tiles * 4
		var cost := PackedInt32Array()
		cost.resize(n)
		cost.fill(CarParkRoute._BIG)
		var link := PackedInt32Array()
		link.resize(n)
		link.fill(-1)
		var run := PackedInt32Array()
		run.resize(n)
		# The queue: states, and after each the next one in its bucket.
		var item := PackedInt32Array()
		item.resize(n)
		var after := PackedInt32Array()
		after.resize(n)
		var used := 0
		var head := PackedInt32Array([-1, -1, -1, -1])
		var tail := PackedInt32Array([-1, -1, -1, -1])
		var steps := PackedInt32Array([-w, w, -1, 1])
		# Which ways a car may go from each tile, one bit for each of Plot.SIDES, or 16 until worked out.
		var moves := PackedByteArray()
		moves.resize(tiles)
		moves.fill(16)
		var heading := 0 if is_back else 1
		for opening in openings:
			if opening.why != "":
				continue
			for x in range(opening.from, opening.to):
				if width[x] < LaneMap.TWO_WAY or width[x] >= LaneMap.TOO_WIDE:
					continue
				cost[x * 4 + heading] = 0
				if tail[0] >= 0:
					after[tail[0]] = used
				else:
					head[0] = used
				tail[0] = used
				item[used] = x * 4 + heading
				after[used] = -1
				used += 1
		var waiting := used
		var level := 0
		while waiting > 0:
			var bucket := level & 3
			var node := head[bucket]
			head[bucket] = -1
			tail[bucket] = -1
			var at_cost := level * 5
			while node >= 0:
				var s := item[node]
				node = after[node]
				waiting -= 1
				if cost[s] != at_cost:
					continue
				var k := s & 3
				var before := link[s]
				run[s] = run[before] if before >= 0 and before & 3 == k else s
				var i := s >> 2
				var can := moves[i]
				if can == 16:
					var bits := joins[i]
					can = (2 if bits & 2 else 0) | (8 if bits & 1 else 0)
					if i >= w and joins[i - w] & 2:
						can |= 1
					if i >= 1 and joins[i - 1] & 1:
						can |= 4
					moves[i] = can
				var back := k ^ 1
				# Forward, to each neighbour but straight back. Back, from the tile behind, heading any way but straight back.
				var from := i - steps[k]
				if is_back and not can & (1 << back):
					continue
				for m in 4:
					if m == back or not is_back and not can & (1 << m):
						continue
					var next_cost := at_cost + (10 if m == k else 15)
					var t := from * 4 + m if is_back else (i + steps[m]) * 4 + m
					if next_cost < cost[t]:
						cost[t] = next_cost
						link[t] = s
						if used == item.size():
							item.resize(used * 2)
							after.resize(used * 2)
						var b := (next_cost / 5) & 3
						if tail[b] >= 0:
							after[tail[b]] = used
						else:
							head[b] = used
						tail[b] = used
						item[used] = t
						after[used] = -1
						used += 1
						waiting += 1
			level += 1
		if is_back:
			cost_out = cost
			link_out = link
			run_out = run
		else:
			cost_in = cost
			link_in = link
			run_in = run

	# The straight runs of the way in to a state, from the road: [heading, first tile, last tile] each.
	func runs_in(s: int) -> PackedInt32Array:
		var back := PackedInt32Array()
		while s >= 0:
			var first := run_in[s]
			back.append_array([s & 3, first >> 2, s >> 2])
			s = link_in[first]
		var out := PackedInt32Array()
		for r in range(back.size() - 3, -1, -3):
			out.append_array(back.slice(r, r + 3))
		return out

	# The straight runs of the way out from a state to the road.
	func runs_out(s: int) -> PackedInt32Array:
		var out := PackedInt32Array()
		while s >= 0:
			var last := run_out[s]
			out.append_array([s & 3, s >> 2, last >> 2])
			s = link_out[last]
		return out

	# Lines.

	func _drivable(i: int) -> bool:
		return width[i] >= LaneMap.TWO_WAY and width[i] < LaneMap.TOO_WIDE

	# The run of drivable tiles across tile i, for a car heading k: its slot in across_from and across_to.
	func _section(i: int, k: int) -> int:
		var slot := i * 2 + (0 if k < 2 else 1)
		if across_from[slot] == CarParkRoute._BIG:
			var step := 1 if k < 2 else w
			var lo := i
			while (lo % w > 0 if step == 1 else lo >= w) and _drivable(lo - step):
				lo -= step
			var hi := i
			while (hi % w < w - 1 if step == 1 else hi + w < tiles) and _drivable(hi + step):
				hi += step
			var from := lo % w if step == 1 else lo / w + LaneMap.GRID.position.y
			var to := hi % w if step == 1 else hi / w + LaneMap.GRID.position.y
			for j in range(lo, hi + 1, step):
				across_from[j * 2 + (0 if k < 2 else 1)] = from
				across_to[j * 2 + (0 if k < 2 else 1)] = to
		return slot

	func _wide(i: int, k: int) -> int:
		var slot := _section(i, k)
		return across_to[slot] - across_from[slot] + 1

	func _next(i: int, k: int) -> int:
		match k:
			0:
				return i - w if i >= w else -1
			1:
				return i + w if i + w < tiles else -1
			2:
				return i - 1 if i % w > 0 else -1
		return i + 1 if i % w < w - 1 else -1

	# The narrowest tile across, from tile i on along heading k for as long as it's drivable: the first, if several are.
	func _narrowest(i: int, k: int) -> int:
		var got := narrowest[i * 4 + k]
		if got > 0:
			return got - 1
		var path := PackedInt32Array()
		var j := i
		var best := -1
		while true:
			path.append(j)
			var next := _next(j, k)
			if next < 0 or not _drivable(next):
				break
			if narrowest[next * 4 + k] > 0:
				best = narrowest[next * 4 + k] - 1
				break
			j = next
		for p in range(path.size() - 1, -1, -1):
			var c := path[p]
			if best < 0 or _wide(c, k) <= _wide(best, k):
				best = c
			narrowest[c * 4 + k] = best + 1
		return best

	# The line a car keeps to along a run heading k from tile i: through the middle of the narrowest cross-section from
	# there on, carried on for as long as the lane goes, and a quarter of its width to the left. So a run inside a junction
	# is measured on the lane it leads into.
	func line_of(i: int, k: int) -> float:
		var slot := _section(_narrowest(i, k), k)
		var from := across_from[slot]
		var to := across_to[slot]
		var left := LaneMap.keep_left(Plot.SIDES[k])
		return (from + to + 1) / 2.0 + (left.x if k < 2 else left.y) * (to - from + 1) / 4.0

	# Legs and joins.

	# Adds a leg for each run, each joined to the one before by a corner, or by an S-bend where a run of one or two tiles
	# at right angles sits between two going the same way: a lane meeting a crossing off-centre. bends has INF for a corner,
	# or how far along the S-bend's middle is.
	func _add_legs(runs: PackedInt32Array, heads: Array[int], lines: Array[float], bends: Array[float]) -> void:
		var count := runs.size() / 3
		var r := 0
		while r < count:
			var k := runs[r * 3]
			if r >= 1 and r + 1 < count and runs[r * 3 + 3] == runs[r * 3 - 3] and _run_long(runs, r) <= 2:
				var way := runs[r * 3 - 3]
				bends.append(_middle_of(runs[r * 3 - 1]).dot(Vector2(Plot.SIDES[way])))
				heads.append(way)
				lines.append(line_of(runs[r * 3 + 4], way))
				r += 2
				continue
			if not heads.is_empty():
				bends.append(INF)
			heads.append(k)
			lines.append(line_of(runs[r * 3 + 1], k))
			r += 1

	func _run_long(runs: PackedInt32Array, r: int) -> int:
		var apart := absi(runs[r * 3 + 2] - runs[r * 3 + 1])
		return (apart if runs[r * 3] >= 2 else apart / w) + 1

	func _middle_of(i: int) -> Vector2:
		return Vector2(i % w + 0.5, i / w + LaneMap.GRID.position.y + 0.5)

	# Where leg j meets leg j + 1, at right angles.
	func _vertex(heads: Array[int], lines: Array[float], j: int) -> Vector2:
		return Vector2(lines[j + 1], lines[j]) if heads[j] >= 2 else Vector2(lines[j], lines[j + 1])

	func _bend_long(lines: Array[float], j: int) -> float:
		return maxf(3.0, 2.0 * absf(lines[j + 1] - lines[j]))

	# Each corner's radius, or 0 for an S-bend. None if one would be tighter than TIGHTEST. starts and ends are how far
	# along the first and last legs go.
	func _radii(heads: Array[int], lines: Array[float], bends: Array[float], starts: float, ends: float) -> Array[float]:
		var out: Array[float] = []
		for j in heads.size() - 1:
			if not is_inf(bends[j]):
				out.append(0.0)
				continue
			var radius := _corner_radius(heads, lines, bends, j, starts, ends)
			if radius < CarParkRoute.TIGHTEST - 0.001:
				return []
			out.append(radius)
		return out

	# The radius of the corner after leg j: TURNS, or less if a leg beside it is short. A leg between two corners is shared
	# half and half; one beside an S-bend, a turn in or out of a space or the road gives the corner all of what's left.
	# The quick checks use it too, so they always agree with what's built.
	func _corner_radius(heads: Array[int], lines: Array[float], bends: Array[float], j: int, starts: float, ends: float) -> float:
		var m := heads.size() - 1
		var before := _leg_to(heads, lines, bends, j, ends) - _leg_from(heads, lines, bends, j, starts)
		if j > 0 and is_inf(bends[j - 1]):
			before /= 2.0
		var after := _leg_to(heads, lines, bends, j + 1, ends) - _leg_from(heads, lines, bends, j + 1, starts)
		if j + 1 < m and is_inf(bends[j + 1]):
			after /= 2.0
		return CarParkRoute._snap(minf(CarParkRoute.TURNS, minf(before, after)))

	func _drive(turtle: _Turtle, heads: Array[int], lines: Array[float], bends: Array[float], radii: Array[float]) -> void:
		for j in heads.size() - 1:
			var d := Vector2(Plot.SIDES[heads[j]])
			if is_inf(bends[j]):
				turtle.go_to(_vertex(heads, lines, j) - d * radii[j])
				turtle.corner(radii[j], heads[j + 1])
			else:
				var long := _bend_long(lines, j)
				turtle.go_to(_on_line(heads[j], lines[j], bends[j] - long / 2.0))
				turtle.s_bend(long, lines[j + 1] - lines[j])

	func _across(p: Vector2, k: int) -> float:
		return p.x if k < 2 else p.y

	func _on_line(k: int, line: float, along: float) -> Vector2:
		var d: Vector2i = Plot.SIDES[k]
		return Vector2(line, along * d.y) if k < 2 else Vector2(along * d.x, line)

	# A space's facts: which way it faces (and its Plot.SIDES index), its middle and tiles, the middle of its mouth line,
	# and how deep the lane in front of it is: lane tiles straight out from the mouth, the fewer of the two, at most 8.
	func _space(cell: Vector2i) -> Dictionary:
		if not geo.has(cell):
			var faces: Vector2i = spaces[cell].faces
			var build := CarParkRoute._space_build(cell, faces)
			var middle := Plot.middle_of(build)
			var deep := 8
			for tile: Vector2i in spaces[cell].mouth:
				var n := 0
				var at := tile
				while n < deep and LaneMap.GRID.has_point(at) and width[LaneMap._index(at)] > 0:
					n += 1
					at += faces
				deep = n
			geo[cell] = {"faces": faces, "way": Plot.SIDES.find(faces), "middle": middle, "mouth": middle + Vector2(faces) * 2.0,
					"rect": Plot.area(build), "deep": deep}
		return geo[cell]

	# Ways in.

	# The ways tried, cheapest first, as [cost, heading, mouth tile, keeps left]: a turn in from either way along the lane,
	# and straight in. For each, the cheaper mouth tile, the first if they cost the same; equal costs go in Plot.SIDES
	# order. A turn in is tried keeping left until just before it first, then on the far line all the way.
	func _in_tries(cell: Vector2i) -> Array:
		var sp := _space(cell)
		var way: int = sp.way
		var out := []
		for one: Array in _cheapest(cell, [2, 3, way ^ 1] if way < 2 else [0, 1, way ^ 1], cost_in):
			if one[1] != way ^ 1:
				out.append(one + [true])
			out.append(one + [false])
		return out

	func _cheapest(cell: Vector2i, ways: Array, cost: PackedInt32Array) -> Array:
		var out := []
		for k: int in ways:
			var best := -1
			var best_cost := CarParkRoute._BIG
			for tile: Vector2i in spaces[cell].mouth:
				if LaneMap.GRID.has_point(tile) and cost[LaneMap._index(tile) * 4 + k] < best_cost:
					best_cost = cost[LaneMap._index(tile) * 4 + k]
					best = LaneMap._index(tile)
			if best >= 0:
				out.append([best_cost, k, best])
		out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
		return out

	# A way in reaching the mouth tile heading k. Along the lane it turns in: it turns from the far line, at three quarters
	# of the lane's depth, so it ends facing in STRAIGHT_IN or more before the mouth. Keeping left, it keeps to its own
	# line until an S-bend onto the far line just before the turn; otherwise it runs on the far line all along its last
	# leg. Straight at the space, it S-bends onto the space's middle line, ending STRAIGHT_IN before the mouth. Then it
	# drives in to the middle.
	func _build_in(cell: Vector2i, k: int, mouth_tile: int, keeps: bool) -> PackedFloat64Array:
		var heads: Array[int] = [CarParkRoute._LEFT]
		var lines: Array[float] = [Plot.TURNS_FROM]
		var bends: Array[float] = []
		_add_legs(runs_in(mouth_tile * 4 + k), heads, lines, bends)
		var ending := _ending(cell, k, heads, lines, bends, keeps)
		if ending.is_empty():
			return PackedFloat64Array()
		var radii := _radii(heads, lines, bends, -INF, _ends(ending, k))
		if radii.is_empty():
			return PackedFloat64Array()
		var turtle := _Turtle.new(Vector2(_vertex(heads, lines, 0).x + radii[0] + CarParkRoute.LEAD, Plot.TURNS_FROM), CarParkRoute._LEFT)
		_drive(turtle, heads, lines, bends, radii)
		_go_in(turtle, cell, k, ending)
		return PackedFloat64Array() if turtle.failed else turtle.pieces

	# Where a way in's turn or S-bend into the space starts and how it gets in from there: [where, the turn's radius (0 for
	# straight in), the S-bend's length, the length of the S-bend onto the far line before it (0 for none)]. For a turn in
	# not keeping left, the last leg moves to the far line. None if the turn's too tight, or when keeping left, if the
	# lines are the same or the leg has no room for the S-bend and a TIGHTEST corner before it (as _drive_off).
	func _ending(cell: Vector2i, k: int, heads: Array[int], lines: Array[float], bends: Array[float], keeps: bool) -> Array:
		var sp := _space(cell)
		var f := Vector2(sp.faces)
		var mouth: Vector2 = sp.mouth
		var last := heads.size() - 1
		var d := Vector2(Plot.SIDES[k])
		if k == sp.way ^ 1:
			var long := maxf(3.0, 2.0 * absf(_across(sp.middle, k) - lines[last]))
			return [_on_line(k, lines[last], (mouth + f * (CarParkRoute.STRAIGHT_IN + long)).dot(d)), 0.0, long, 0.0]
		var depth: float = 3.0 * sp.deep / 4.0
		var far := _across(mouth + f * depth, k)
		var r_in := minf(CarParkRoute.TURNS, depth - CarParkRoute.STRAIGHT_IN)
		# Beside a crossing there's little room across for the corner before and the turn in: they share it.
		if last >= 1 and is_inf(bends[last - 1]):
			var room := absf(_across(sp.middle, heads[last - 1]) - lines[last - 1])
			if room < r_in + minf(CarParkRoute.TURNS, r_in):
				r_in = minf(r_in, room / 2.0)
		r_in = CarParkRoute._snap(r_in)
		if r_in < CarParkRoute.TIGHTEST - 0.001:
			return []
		var where := mouth + f * depth - d * r_in
		if not keeps:
			lines[last] = far
			return [where, r_in, 0.0, 0.0]
		var aside := absf(far - lines[last])
		var bend := maxf(3.0, 2.0 * aside)
		if aside < 0.0001 or where.dot(d) - _leg_from(heads, lines, bends, last, -INF) < bend + CarParkRoute.TIGHTEST:
			return []
		return [where, r_in, 0.0, bend]

	# How far along its way a way in's last leg goes, before what ending says comes after it.
	func _ends(ending: Array, k: int) -> float:
		return ending[0].dot(Vector2(Plot.SIDES[k])) - ending[3]

	func _go_in(turtle: _Turtle, cell: Vector2i, k: int, ending: Array) -> void:
		var sp := _space(cell)
		if ending[3] > 0.0:
			var keep := _across(Vector2(turtle.x, turtle.y), k)
			turtle.go_to(_on_line(k, keep, _ends(ending, k)))
			turtle.s_bend(ending[3], _across(ending[0], k) - keep)
		turtle.go_to(ending[0])
		if ending[1] > 0.0:
			turtle.corner(ending[1], sp.way ^ 1)
		else:
			turtle.s_bend(ending[2], _across(sp.middle, k) - _across(ending[0], k))
		turtle.go_to(sp.middle)

	# Whether a way in fits, quickly. Every way in whose last straight run starts at the same state has the same legs
	# before that run, so what it drives up to the end of its last corner is the same whenever that corner is too: that's
	# checked once (without this space, so it holds for every space) and kept. Only the rest is checked for each space.
	func _in_fits(cell: Vector2i, k: int, mouth_tile: int, keeps: bool) -> bool:
		var first := run_in[mouth_tile * 4 + k]
		if not in_legs.has(first):
			var start_heads: Array[int] = [CarParkRoute._LEFT]
			var start_lines: Array[float] = [Plot.TURNS_FROM]
			var start_bends: Array[float] = []
			_add_legs(runs_in(first), start_heads, start_lines, start_bends)
			in_legs[first] = [start_heads, start_lines, start_bends]
		var legs: Array = in_legs[first]
		var heads: Array[int] = legs[0]
		var lines: Array[float] = legs[1].duplicate()
		var bends: Array[float] = legs[2]
		var ending := _ending(cell, k, heads, lines, bends, keeps)
		if ending.is_empty():
			return false
		var last := heads.size() - 1
		var d := Vector2(Plot.SIDES[k])
		var ends := _ends(ending, k)
		var start: Vector2
		var radius := 0.0
		if is_inf(bends[last - 1]):
			radius = _corner_radius(heads, lines, bends, last - 1, -INF, ends)
			if radius < CarParkRoute.TIGHTEST - 0.001:
				return false
			start = _vertex(heads, lines, last - 1) + d * radius
		else:
			start = _on_line(k, lines[last], bends[last - 1] + _bend_long(lines, last - 1) / 2.0)
		var key := Vector3i(first, roundi(lines[last] * CarParkRoute.SNAP), roundi(radius * CarParkRoute.SNAP))
		if not shared_ok.has(key):
			var radii := _radii(heads, lines, bends, -INF, ends)
			var is_ok := not radii.is_empty()
			if is_ok:
				var head := _Turtle.new(Vector2(_vertex(heads, lines, 0).x + radii[0] + CarParkRoute.LEAD, Plot.TURNS_FROM), CarParkRoute._LEFT)
				_drive(head, heads, lines, bends, radii)
				is_ok = not head.failed and _fits_alone(head.pieces)
			shared_ok[key] = is_ok
		if not shared_ok[key]:
			var whole := _build_in(cell, k, mouth_tile, keeps)
			return not whole.is_empty() and fits(whole)
		var turtle := _Turtle.new(start, k)
		_go_in(turtle, cell, k, ending)
		return not turtle.failed and fits(turtle.pieces)

	# Where leg j starts along its way, after the join before it (or starts, for the first).
	func _leg_from(heads: Array[int], lines: Array[float], bends: Array[float], j: int, starts: float) -> float:
		if j == 0:
			return starts
		if is_inf(bends[j - 1]):
			return _vertex(heads, lines, j - 1).dot(Vector2(Plot.SIDES[heads[j]]))
		return bends[j - 1] + _bend_long(lines, j - 1) / 2.0

	# Where leg j ends along its way, before the join after it (or ends, for the last).
	func _leg_to(heads: Array[int], lines: Array[float], bends: Array[float], j: int, ends: float) -> float:
		if j == heads.size() - 1:
			return ends
		if is_inf(bends[j]):
			return _vertex(heads, lines, j).dot(Vector2(Plot.SIDES[heads[j]]))
		return bends[j] - _bend_long(lines, j) / 2.0

	# Ways out.

	# The ways tried, cheapest first, as [heading, mouth tile, radius, line]: backing round to drive off either way along
	# the lane, the cheaper to leave first (equal costs in Plot.SIDES order), each with a radius that ends it on its line,
	# if that isn't too tight, and then TIGHTEST.
	func _out_tries(cell: Vector2i) -> Array:
		var sp := _space(cell)
		var way: int = sp.way
		var f: Vector2i = sp.faces
		var out := []
		for one: Array in _cheapest(cell, [2, 3] if way < 2 else [0, 1], cost_out):
			var b: int = one[1]
			var line := line_of(one[2], b)
			var depth := (line - _across(sp.mouth, b)) * (f.x + f.y)
			var r := CarParkRoute._snap(minf(CarParkRoute.TURNS, depth - CarParkRoute._half_long - CarParkRoute.CLEARS))
			if r >= CarParkRoute.TIGHTEST - 0.001:
				out.append([b, one[2], r, line])
			if absf(r - CarParkRoute.TIGHTEST) > 0.001:
				out.append([b, one[2], CarParkRoute.TIGHTEST, line])
		return out

	# Backs straight out until the nose is CLEARS past the mouth, then round a quarter circle to face b, then drives off,
	# S-bending onto its line unless that leaves no room before the next corner, and on to the road and RUN_OUT along it.
	func _build_out(cell: Vector2i, b: int, mouth_tile: int, r: float) -> PackedFloat64Array:
		var turtle := _back_out(cell, b, r)
		var heads: Array[int] = []
		var lines: Array[float] = []
		var bends: Array[float] = []
		_add_legs(runs_out(mouth_tile * 4 + b), heads, lines, bends)
		heads.append(CarParkRoute._LEFT)
		lines.append(Plot.TURNS_FROM)
		bends.append(INF)
		_drive_off(turtle, b, heads, lines, bends)
		var radii := _radii(heads, lines, bends, Vector2(turtle.x, turtle.y).dot(Vector2(Plot.SIDES[b])), INF)
		if radii.is_empty() or turtle.failed:
			return PackedFloat64Array()
		_drive(turtle, heads, lines, bends, radii)
		turtle.straight(CarParkRoute.RUN_OUT)
		return PackedFloat64Array() if turtle.failed else turtle.pieces

	func _back_out(cell: Vector2i, b: int, r: float) -> _Turtle:
		var sp := _space(cell)
		var turtle := _Turtle.new(sp.middle, sp.way)
		turtle.go_to(sp.mouth + Vector2(sp.faces) * (CarParkRoute._half_long + CarParkRoute.CLEARS), true)
		turtle.corner(r, b ^ 1, true)
		turtle.turn_round()
		return turtle

	# Driving off facing b: an S-bend onto the first leg's line, or if there's no room for it and a corner after, staying
	# on its own line (which becomes the first leg's).
	func _drive_off(turtle: _Turtle, b: int, heads: Array[int], lines: Array[float], bends: Array[float]) -> void:
		var db := Vector2(Plot.SIDES[b])
		var here := Vector2(turtle.x, turtle.y)
		var aside := lines[0] - _across(here, b)
		if absf(aside) > 0.0001:
			var long := maxf(3.0, 2.0 * absf(aside))
			if _leg_to(heads, lines, bends, 0, INF) - here.dot(db) < long + CarParkRoute.TIGHTEST:
				lines[0] = _across(here, b)
			else:
				turtle.s_bend(long, aside)

	# Whether a way out fits, quickly. Every way out whose first straight run ends at the same state has the same legs
	# after it, so what it drives from the start of its first corner on is the same whenever that corner and the first
	# leg's line are too: that's checked once (without this space) and kept. Only the rest is checked for each space.
	func _out_fits(cell: Vector2i, b: int, mouth_tile: int, r: float, line: float) -> bool:
		var last := run_out[mouth_tile * 4 + b]
		if not out_legs.has(last):
			var tail_heads: Array[int] = []
			var tail_lines: Array[float] = []
			var tail_bends: Array[float] = []
			_add_legs(runs_out(last), tail_heads, tail_lines, tail_bends)
			tail_heads.append(CarParkRoute._LEFT)
			tail_lines.append(Plot.TURNS_FROM)
			tail_bends.append(INF)
			out_legs[last] = [tail_heads, tail_lines, tail_bends]
		var legs: Array = out_legs[last]
		var heads: Array[int] = legs[0]
		var lines: Array[float] = legs[1].duplicate()
		var bends: Array[float] = legs[2]
		lines[0] = line
		var db := Vector2(Plot.SIDES[b])
		var turtle := _back_out(cell, b, r)
		_drive_off(turtle, b, heads, lines, bends)
		var starts := Vector2(turtle.x, turtle.y).dot(db)
		var radius := 0.0
		var start: Vector2
		if is_inf(bends[0]):
			radius = _corner_radius(heads, lines, bends, 0, starts, INF)
			if radius < CarParkRoute.TIGHTEST - 0.001:
				return false
			start = _vertex(heads, lines, 0) - db * radius
		else:
			start = _on_line(b, lines[0], bends[0] - _bend_long(lines, 0) / 2.0)
		turtle.go_to(start)
		var key := Vector3i(last, roundi(lines[0] * CarParkRoute.SNAP), roundi(radius * CarParkRoute.SNAP))
		if not shared_out_ok.has(key):
			var radii := _radii(heads, lines, bends, starts, INF)
			var is_ok := not radii.is_empty()
			if is_ok:
				var tail := _Turtle.new(start, b)
				_drive(tail, heads, lines, bends, radii)
				tail.straight(CarParkRoute.RUN_OUT)
				is_ok = not tail.failed and _fits_alone(tail.pieces)
			shared_out_ok[key] = is_ok
		if not shared_out_ok[key]:
			var whole := _build_out(cell, b, mouth_tile, r)
			return not whole.is_empty() and fits(whole)
		return not turtle.failed and fits(turtle.pieces)

	# The check.

	# While a space's routes are checked, its own tiles are fine to be on.
	func _mark(cell: Vector2i, is_on: bool) -> void:
		var rect: Rect2i = _space(cell).rect
		own = rect if is_on else Rect2i()
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var at := (y - gy0) * gw + x - gx0
				ok[at] = 1 if is_on else plain[at]

	func _make_grid() -> void:
		gx0 = -CarParkRoute._PAD
		gy0 = LaneMap.GRID.position.y - CarParkRoute._ROAD_ROWS
		gw = w + 2 * CarParkRoute._PAD
		gh = LaneMap.GRID.size.y + CarParkRoute._ROAD_ROWS + CarParkRoute._PAD_BELOW
		var grid := PackedInt32Array()
		grid.resize(gw * CarParkRoute._ROAD_ROWS)
		grid.fill(1)
		var side := PackedInt32Array()
		side.resize(CarParkRoute._PAD)
		for row in LaneMap.GRID.size.y:
			grid.append_array(side)
			grid.append_array(width.slice(row * w, row * w + w))
			grid.append_array(side)
		var below := PackedInt32Array()
		below.resize(gw * CarParkRoute._PAD_BELOW)
		grid.append_array(below)
		ok = grid
		plain = grid.duplicate()

	# Whether pieces fit with no space of their own: true then means they fit for any space.
	func _fits_alone(pieces: PackedFloat64Array) -> bool:
		var kept := own
		if kept.has_area():
			_mark(kept.position, false)
		var out := fits(pieces)
		if kept.has_area():
			_mark(kept.position, true)
		return out

	func fits(pieces: PackedFloat64Array) -> bool:
		for o in range(0, pieces.size(), 7):
			if pieces[o] == 0.0:
				if not _straight_fits(pieces[o + 1], pieces[o + 2], pieces[o + 3], pieces[o + 4]):
					return false
			elif not _arc_fits(pieces, o):
				return false
		return true

	# A straight's corners run down two rows (or columns) each side. The tiles they're on there are every tile between the
	# ones at its two ends, since the samples are less than a tile apart.
	func _straight_fits(x: float, y: float, psi: float, length: float) -> bool:
		var dx := roundi(cos(psi))
		var dy := roundi(sin(psi))
		var long := CarParkRoute._half_long
		var wide := Traffic.HALF_WIDE
		var nudge := CarParkRoute.NUDGE
		var along := x if dy == 0 else y
		var line := y if dy == 0 else x
		var lo := minf(along, along + (dx + dy) * length)
		var hi := maxf(along, along + (dx + dy) * length)
		var back_from := floori(lo - long + nudge)
		var back_to := floori(hi - long + nudge)
		var front_from := floori(lo + long + nudge)
		var front_to := floori(hi + long + nudge)
		for side in [floori(line - wide + nudge), floori(line + wide + nudge)]:
			var bad := 0
			if front_from <= back_to + 1:
				bad = _bad_along(side, back_from, front_to, dy == 0)
			else:
				bad = _bad_along(side, back_from, back_to, dy == 0) + _bad_along(side, front_from, front_to, dy == 0)
			if bad > 0:
				return false
		return true

	# How many tiles a corner may not be on, from a to b along row (or column) at.
	func _bad_along(at: int, a: int, b: int, is_row: bool) -> int:
		if is_row:
			if at <= -3:
				return 0
			if at - gy0 >= gh or a < gx0 or b >= gx0 + gw:
				return 1
			if not bad_rows.has(at):
				bad_rows[at] = _count_bad((at - gy0) * gw, 1, gw)
			var row: PackedInt32Array = bad_rows[at]
			var count := row[b - gx0 + 1] - row[a - gx0]
			if at >= own.position.y and at < own.end.y:
				count -= maxi(0, mini(b, own.end.x - 1) - maxi(a, own.position.x) + 1)
			return count
		a = maxi(a, -2)
		if a > b:
			return 0
		if at < gx0 or at >= gx0 + gw or b - gy0 >= gh:
			return 1
		if not bad_columns.has(at):
			bad_columns[at] = _count_bad(at - gx0, gw, gh)
		var column: PackedInt32Array = bad_columns[at]
		var count := column[b - gy0 + 1] - column[a - gy0]
		if at >= own.position.x and at < own.end.x:
			count -= maxi(0, mini(b, own.end.y - 1) - maxi(a, own.position.y) + 1)
		return count

	func _count_bad(start: int, step: int, many: int) -> PackedInt32Array:
		var out := PackedInt32Array()
		out.resize(many + 1)
		var count := 0
		for c in many:
			if plain[start + c * step] <= 0:
				count += 1
			out[c + 1] = count
		return out

	# An arc's corners are on the tiles of its shape, kept by where in its tile it starts, which way, how tight and how far.
	func _arc_fits(pieces: PackedFloat64Array, o: int) -> bool:
		var x := pieces[o + 1]
		var y := pieces[o + 2]
		var bx := floori(x)
		var by := floori(y)
		var key := Vector4i(roundi((x - bx) * CarParkRoute.SNAP) * 8192 + roundi((y - by) * CarParkRoute.SNAP),
				roundi(wrapf(pieces[o + 3], -PI, PI) * 65536.0) * 2 + int(pieces[o + 6]), roundi(pieces[o + 5] * 65536.0),
				roundi(pieces[o + 4] * 65536.0))
		var shape: Array = CarParkRoute._shapes.get(key, [])
		if shape.is_empty():
			shape = CarParkRoute._shape_of(pieces, o, bx, by, gw)
			CarParkRoute._shapes[key] = shape
		if bx + shape[2] >= gx0 and bx + shape[3] <= gx0 + gw and by + shape[4] >= gy0 and by + shape[5] <= gy0 + gh:
			var at := (by - gy0) * gw + bx - gx0
			for step: int in shape[0]:
				if ok[at + step] <= 0:
					return false
			return true
		var pairs: PackedInt32Array = shape[1]
		for p in range(0, pairs.size(), 2):
			var cx := bx + pairs[p]
			var cy := by + pairs[p + 1]
			if cy > -3 and (cx < gx0 or cx >= gx0 + gw or cy - gy0 >= gh or ok[(cy - gy0) * gw + cx - gx0] <= 0):
				return false
		return true
