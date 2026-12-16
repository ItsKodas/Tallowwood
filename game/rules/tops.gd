class_name Tops
extends RefCounted

# What a radio can stand on besides the ground: the top of a table, or the ledge of a window. A radio on a top remembers
# which build it's on (on), and one on a ledge which wall edge (ledge). Either way it has at and angle, like anything that
# can go anywhere. The host keeps it in step when its table moves or its table or window goes.

# The top faces as BuildLook draws them: how high, and how big before turning.
const TOPS := {
	"picnic_table": {"high": 0.75, "size": Vector2(1.8, 0.8)},
	"prep_table": {"high": 0.9, "size": Vector2(1.86, 0.72)},
	"counter": {"high": 1.06, "size": Vector2(1.0, 0.66)},
	"crate": {"high": 0.56, "size": Vector2(0.92, 0.92)},
}
# How high each window's ledge is: PieceLook's LEDGE and HATCH_LEDGE, and half the ledge board. Glass has no gap.
const LEDGES := {"timber_window": 0.755, "stone_window": 0.755, "serving_window": 1.05}
# Only these ride.
const RIDERS := ["wireless"]

const OVER_EDGE := "That would hang over the edge."
const NO_LEDGE := "There's no ledge there."


static func rides(build: Dictionary) -> bool:
	return build.has("on") or build.has("ledge")


static func top_box(table: Dictionary) -> Box:
	var top: Dictionary = TOPS[table.what]
	return Box.of(Plot.middle_of(table), top.size, Plot.angle_of(table))


# Lined up with the wall, facing one way out of it or the other.
static func ledge_angles(edge: Vector2i) -> Array[int]:
	return [0, 180] if edge.x & 1 == 1 else [90, 270]


# As a build, from Plot.anywhere. top is {on, at} or {ledge}. On a ledge it's in the middle of the piece, facing whichever
# way out is nearest angle.
static func riding(what: String, top: Dictionary, angle: int) -> Dictionary:
	if top.has("ledge"):
		var edge: Vector2i = top.ledge
		var best := -1
		for one in ledge_angles(edge):
			if best < 0 or _apart(one, angle) < _apart(best, angle):
				best = one
		return Plot.anywhere(what, Edges.middle(edge), best).merged({"ledge": edge})
	var at: Vector2 = top.at
	var on: int = top.on
	return Plot.anywhere(what, at, angle).merged({"on": on})


static func _apart(one: int, other: int) -> int:
	var turned := posmod(one - other, 360)
	return mini(turned, 360 - turned)


# Where a radio goes when its table goes from was to now: {at, angle, cell, turn}. It keeps its place on the top and turns
# with it.
static func carried(radio: Dictionary, was: Dictionary, now: Dictionary) -> Dictionary:
	var turned := Plot.angle_of(now) - Plot.angle_of(was)
	var at: Vector2 = radio.at
	var angle: int = radio.angle
	var out := Plot.anywhere(radio.what, Plot.middle_of(now) + (at - Plot.middle_of(was)).rotated(turned), posmod(angle + roundi(rad_to_deg(turned)), 360))
	out.erase("what")
	return out


# How far off the ground it stands. 0 if what it was on has gone.
static func high_of(state: Dictionary, build: Dictionary) -> float:
	if build.has("on"):
		var table: Dictionary = state.builds.get(build.on, {})
		var what: String = table.get("what", "")
		return TOPS[what].high if TOPS.has(what) else 0.0
	if build.has("ledge"):
		var piece: Dictionary = state.walls.get(build.ledge, {})
		return LEDGES.get(piece.get("what", ""), 0.0)
	return 0.0


# What's on this table.
static func riders_on(state: Dictionary, id: int) -> Array[int]:
	var out: Array[int] = []
	for one in state.builds:
		if state.builds[one].get("on") is int and state.builds[one].on == id:
			out.append(one)
	return out


# What's on this window's ledge.
static func riders_at(state: Dictionary, edge: Vector2i) -> Array[int]:
	var out: Array[int] = []
	for one in state.builds:
		if state.builds[one].get("ledge") is Vector2i and state.builds[one].ledge == edge:
			out.append(one)
	return out


# For a save: anything that says it's on something that isn't there, or isn't a top or a ledge, is on the ground. Only a
# radio rides, and it always has at and angle. One that says both keeps its table. A ledge holds one, the first.
static func drop_bad(state: Dictionary) -> void:
	var ledges := {}
	var ids: Array = state.builds.keys()
	ids.sort()
	for id in ids:
		var build: Dictionary = state.builds[id]
		if not build.get("what") in RIDERS or not build.has("at"):
			build.erase("on")
			build.erase("ledge")
			continue
		if build.has("on"):
			var on: Variant = build.on
			if not on is int or not state.builds.has(on) or not TOPS.has(state.builds[on].get("what")):
				build.erase("on")
		if build.has("ledge"):
			var edge: Variant = build.ledge
			if not edge is Vector2i or not LEDGES.has(state.walls.get(edge, {}).get("what")) or build.has("on") or ledges.has(edge):
				build.erase("ledge")
			else:
				ledges[edge] = true
