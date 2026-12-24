class_name WindowGlow
extends RefCounted

# The light that falls on the ground outside the windows of a lit room: one for each run of windows side by side. They only ever get
# what's left of LampList.MOST, so they never dim or replace a lamp, and they ease in and out as what's left changes.

const MOST := 12
const EASES_IN := 1.0
const COLOR := Color(2.1, 1.15, 0.5)
# How far out from the wall it's from, how high, how far it reaches, and how much further for each window after the first.
const OUT := 0.6
const HIGH := 0.5
const REACH := 1.9
const WIDER := 0.4
const FURTHEST := 3.5

# As runs() has them, and how much of each is showing, by where it is.
var _runs := []
var _shares := {}


# {at, reach, room} for each run that opens out from under a roof to where there isn't one. room_of is Houses.rooms().
static func runs(state: Dictionary, room_of: Dictionary) -> Array:
	var faces := {}
	var walls: Dictionary = state.get("walls", {})
	for edge: Vector2i in walls:
		if walls[edge].what.ends_with("_window"):
			var both := Edges.sides(edge)
			if room_of.has(both[0]) != room_of.has(both[1]):
				var inside: Vector2i = both[0] if room_of.has(both[0]) else both[1]
				faces[edge] = {"room": room_of[inside], "out": both[0] + both[1] - inside * 2}
	var out := []
	for edge: Vector2i in faces:
		var next: Vector2i = PieceLook.ends_of(edge)[1] - PieceLook.ends_of(edge)[0]
		if faces.get(edge - next, {}) == faces[edge]:
			continue
		var many := 1
		while faces.get(edge + next * many, {}) == faces[edge]:
			many += 1
		var middle := (Edges.middle(edge) + Edges.middle(edge + next * (many - 1))) / 2.0 + Vector2(faces[edge].out) * OUT
		out.append({"at": Vector3(middle.x, HIGH, middle.y), "reach": minf(REACH + WIDER * (many - 1), FURTHEST), "room": faces[edge].room})
	return out


func change(state: Dictionary, room_of: Dictionary) -> void:
	_runs = runs(state, room_of)


# The ones to add to the lamps, for LampList. lit is {room: how bright, to 1}, and spare is how many more lights there can be.
func lights(lit: Dictionary, spare: int, middle: Vector3, seconds: float) -> Array:
	var wanted := _runs.filter(func(run): return lit.get(run.room, 0.0) > 0.0)
	if wanted.size() > mini(spare, MOST):
		wanted.sort_custom(func(a, b): return a.at.distance_squared_to(middle) < b.at.distance_squared_to(middle))
		wanted = wanted.slice(0, clampi(spare, 0, MOST))
	var shares := {}
	var out := []
	for run in _runs:
		var share := move_toward(_shares.get(run.at, 0.0), 1.0 if run in wanted else 0.0, seconds / EASES_IN)
		if share > 0.0:
			shares[run.at] = share
			out.append({"at": run.at, "reach": run.reach, "color": COLOR * (lit.get(run.room, 0.0) * share)})
	_shares = shares
	return out
