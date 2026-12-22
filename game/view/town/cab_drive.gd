class_name CabDrive
extends RefCounted

# How Wal's cab drives, worked out from how far it's gone, so a frame can be drawn at any time (see CabLook). Its back axle goes
# along the road, eases over to where it stops, and back again, and the car points the way that's going, as a car does: so it
# never slides sideways, and never turns on the spot. Pulling in is pulling out backwards, so both are one shape.
#
# A pose is {at, facing, steer}: the middle of the car, the way its nose points, and how far its front wheels are turned from that.

# How far its wheels are from its middle, front and back.
const AXLE := 0.58 * Highway.SCALE
# Pulling in it's in line this far before it stops, and pulling out it goes this far straight ahead first.
const IN_LINE := 0.6
const AHEAD_FIRST := 0.3
# Real seconds slowing from the road's speed to a stop, and getting back up to it.
const SLOWS_OVER := 3.8
const SPEEDS_UP := 2.5
# How many pieces an ease across is measured in, for how long it really is.
const PIECES := 40

# {[how far across, over how far along]: how long the ease is up to each piece of it}
static var _longs := {}


# How far it's gone, this many real seconds after it moves off: up to the road's speed, then holding it.
static func driven(gone: float) -> float:
	if gone <= 0.0:
		return 0.0
	if gone < SPEEDS_UP:
		return Traffic.CRUISE / SPEEDS_UP * gone * gone / 2.0
	return Traffic.CRUISE * (gone - SPEEDS_UP / 2.0)


# How far it still has to go, this many real seconds before it stops: along at the road's speed, then slowing evenly over the
# last slows_over.
static func still_to_go(left: float, slows_over := SLOWS_OVER) -> float:
	if left <= 0.0:
		return 0.0
	if left < slows_over:
		return Traffic.CRUISE / slows_over * left * left / 2.0
	return Traffic.CRUISE * (left - slows_over / 2.0)


# Pulling in to stop at to, way being 1 for east and -1 for west, with this far still to go. It comes along lane, where that is
# across the road, and eases over within long along.
static func pulling_in(to: Vector2, way: float, lane: float, long: float, to_go: float) -> Dictionary:
	if to_go <= 0.0:
		return straight(to, way)
	var over := _over(lane - to.y, IN_LINE, long, to_go)
	return _pose(to, way, -over.along, over.across, -over.slope, over.bend)


# Pulled out from from, having gone this far, and along lane from then on.
static func pulled_out(from: Vector2, way: float, lane: float, long: float, gone: float) -> Dictionary:
	var over := _over(lane - from.y, AHEAD_FIRST, long, gone)
	return _pose(from, way, over.along, over.across, over.slope, over.bend)


# Going straight on, or standing, in line with the road.
static func straight(at: Vector2, way: float) -> Dictionary:
	return {"at": at, "facing": 0.0 if way > 0.0 else PI, "steer": 0.0}


# The road the car takes up at a pose.
static func box(pose: Dictionary) -> Box:
	return Box.of(pose.at, Taxi.SIZE, pose.facing)


# From where the back axle is and which way it's going to the car: stopped is where its middle is when it's stopped.
static func _pose(stopped: Vector2, way: float, along: float, across: float, slope: float, bend: float) -> Dictionary:
	var ahead := Vector2(way, slope).normalized()
	var back := stopped + Vector2(way * (along - AXLE), across)
	return {"at": back + ahead * AXLE, "facing": (0.0 if way > 0.0 else PI) + way * atan(slope), "steer": way * atan(bend * AXLE * 2.0)}


# This far on from stopped: straight for a bit, then across by across within long along, then straight on. How far along and
# across that is, how steep, and how tightly it's bending. It starts and ends the ease with the wheels straight.
static func _over(across: float, first: float, long: float, gone: float) -> Dictionary:
	if gone <= first or across == 0.0:
		return {"along": gone, "across": 0.0, "slope": 0.0, "bend": 0.0}
	var longs := _measured(across, long)
	var into := gone - first
	if into >= longs[PIECES]:
		return {"along": first + long + into - longs[PIECES], "across": across, "slope": 0.0, "bend": 0.0}
	var piece := longs.bsearch(into, false) - 1
	var t := (piece + inverse_lerp(longs[piece], longs[piece + 1], into)) / PIECES
	var slope := across / long * 30.0 * t * t * (1.0 - t) * (1.0 - t)
	var bends := across / (long * long) * 60.0 * t * (1.0 - t) * (1.0 - 2.0 * t)
	return {"along": first + long * t, "across": across * Traffic._ease(t), "slope": slope, "bend": bends / pow(1.0 + slope * slope, 1.5)}


# How long an ease is up to each of its pieces, as it's longer than the road it's along.
static func _measured(across: float, long: float) -> PackedFloat32Array:
	var key := [across, long]
	if not _longs.has(key):
		var out := PackedFloat32Array([0.0])
		for i in PIECES:
			var step := Vector2(long / PIECES, across * (Traffic._ease((i + 1.0) / PIECES) - Traffic._ease(float(i) / PIECES)))
			out.append(out[i] + step.length())
		_longs[key] = out
	return _longs[key]
