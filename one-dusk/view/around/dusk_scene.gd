class_name DuskScene
extends RefCounted

# The stop at dusk with nobody working in it, behind the opening and the lobby. It's a view like the host's, so Place
# draws it like any other.

# So the light is at its best, with the lamps on.
const CLOCK := 108.0
const BURNING := {"heat": "flame", "seconds_left": 60.0, "by": []}
# Far from any number the real ones get.
const VISITORS := [
	{"id": 600, "kind": "semi", "squares": 3, "square": 8},
	{"id": 602, "kind": "ute", "squares": 1, "square": 4},
]


static func view() -> Dictionary:
	var out := World.start(1, {}).view_for_players()
	out.merge({"phase": "dusk", "clock": CLOCK}, true)
	for pot in out.pots.values():
		pot.fire = BURNING.duplicate()
	for visitor in VISITORS:
		out.yard.vehicles.append(visitor.merged({"col": false, "loose": false, "seconds_left": 60.0}))
	return out
