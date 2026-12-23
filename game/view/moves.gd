class_name Moves
extends RefCounted

# How people hold things and what each swing looks like, as a few still poses that Person goes between. Everything's from the
# person's own side: 0, 0 is the ground under them, they face z, and their right hand is at -x.
#
# lean is how far they bend forward, twist how far their chest turns to the left, and drop how far their knees give.
# at is where the tool is held, along is which way its handle points, from the butt to the head, and edge is the way it cuts.
# slide is how far up the handle the right hand is. left is where the left hand goes, if it isn't on the tool.

# When a swing lands. Hands does the work then.
const LANDS := 0.45
# How far up the handle the left hand is, when it's on it.
const BUTT := 0.1
const TWO_HANDED := ["axe", "pickaxe", "scythe", "hoe"]
# How far down the scythe's shaft the other hand's handle is. The hand stays on it the whole swing.
const SCYTHE_HAND := 0.36

# {when: pose} for each swing, going round from 0 to 1. fast is how suddenly it gets there.
const SWINGS := {
	# Over the right shoulder and down across to the left. The right hand slides down to meet the left.
	"axe": {
		0.2: {"lean": -0.14, "twist": -0.62, "drop": 0.0, "at": Vector3(-0.06, 0.86, 0.2), "along": Vector3(-0.42, 0.72, -0.55), "edge": Vector3(0.1, 0.5, 0.85), "slide": 0.44},
		0.45: {"lean": 0.36, "twist": 0.4, "drop": 0.07, "at": Vector3(0.04, 0.68, 0.29), "along": Vector3(-0.1, 0.28, 1.0), "edge": Vector3(0.75, -0.6, 0.2), "slide": 0.24, "fast": 3.0},
		0.56: {"lean": 0.39, "twist": 0.45, "drop": 0.08, "at": Vector3(0.05, 0.66, 0.29), "along": Vector3(-0.08, 0.23, 1.0), "edge": Vector3(0.75, -0.6, 0.2), "slide": 0.24},
		0.8: {"lean": 0.12, "twist": -0.1, "drop": 0.03, "at": Vector3(-0.02, 0.7, 0.24), "along": Vector3(-0.3, 0.5, 0.75), "edge": Vector3(0.3, -0.5, 0.4), "slide": 0.36},
	},
	# Up over the right shoulder, and straight down with all their weight.
	"pickaxe": {
		0.2: {"lean": -0.16, "twist": -0.42, "drop": 0.0, "at": Vector3(-0.14, 0.92, 0.24), "along": Vector3(-0.4, 0.8, -0.45), "edge": Vector3(0.0, 0.68, 0.72), "slide": 0.46},
		0.45: {"lean": 0.55, "twist": 0.08, "drop": 0.12, "at": Vector3(0.0, 0.6, 0.2), "along": Vector3(-0.04, 0.02, 1.0), "edge": Vector3(0.0, -1.0, 0.02), "slide": 0.26, "fast": 3.4},
		0.58: {"lean": 0.6, "twist": 0.08, "drop": 0.14, "at": Vector3(0.0, 0.57, 0.2), "along": Vector3(-0.04, -0.04, 1.0), "edge": Vector3(0.0, -1.0, -0.04), "slide": 0.26},
		0.8: {"lean": 0.2, "twist": -0.05, "drop": 0.05, "at": Vector3(0.0, 0.74, 0.26), "along": Vector3(-0.1, 0.5, 0.85), "edge": Vector3(0.0, -0.85, 0.5), "slide": 0.36},
	},
	# Up to the shoulder, down into the ground well out in front, then dragged back.
	"hoe": {
		0.2: {"lean": -0.04, "twist": -0.3, "drop": 0.0, "at": Vector3(-0.1, 0.86, 0.26), "along": Vector3(-0.2, 0.85, 0.3), "edge": Vector3(0.0, -0.3, 0.9), "slide": 0.42},
		0.45: {"lean": 0.4, "twist": 0.05, "drop": 0.08, "at": Vector3(-0.02, 0.62, 0.22), "along": Vector3(-0.04, -0.3, 1.0), "edge": Vector3(0.0, -1.0, -0.3), "slide": 0.3, "fast": 2.6},
		0.7: {"lean": 0.28, "twist": -0.1, "drop": 0.07, "at": Vector3(-0.04, 0.62, 0.08), "along": Vector3(-0.06, -0.42, 0.9), "edge": Vector3(0.0, -0.9, -0.42), "slide": 0.36},
		0.88: {"lean": 0.12, "twist": -0.15, "drop": 0.03, "at": Vector3(-0.06, 0.7, 0.14), "along": Vector3(-0.1, 0.2, 0.95), "edge": Vector3(0.0, -0.95, 0.2), "slide": 0.38},
	},
	# Knees bent and back straight, the long shaft sloping down in front with the blade flat on the grass. The whole body
	# turns from far round to the right to far round to the left, the blade skimming along the ground the whole way, then
	# lifts it a little to carry it back round. The hands stay on their handles.
	"scythe": {
		0.1: {"lean": 0.14, "twist": -1.0, "drop": 0.1, "at": Vector3(-0.062, 0.667, 0.101), "along": Vector3(-0.3, -0.45, 0.84), "edge": Vector3(1.0, 0.0, 0.35), "slide": SCYTHE_HAND},
		0.45: {"lean": 0.13, "twist": 0.1, "drop": 0.1, "at": Vector3(-0.089, 0.658, 0.1), "along": Vector3(-0.12, -0.45, 0.88), "edge": Vector3(1.0, 0.0, 0.15), "slide": SCYTHE_HAND, "fast": 1.6},
		0.62: {"lean": 0.14, "twist": 0.95, "drop": 0.1, "at": Vector3(-0.113, 0.668, 0.089), "along": Vector3(0.05, -0.45, 0.88), "edge": Vector3(1.0, 0.0, -0.05), "slide": SCYTHE_HAND},
		0.85: {"lean": 0.08, "twist": -0.2, "drop": 0.07, "at": Vector3(-0.078, 0.674, 0.063), "along": Vector3(-0.2, -0.36, 0.91), "edge": Vector3(1.0, 0.0, 0.2), "slide": SCYTHE_HAND},
	},
	# One hand. The left steadies what's being hit, and gets out of the way a little.
	"hammer": {
		0.2: {"lean": 0.08, "twist": -0.35, "drop": 0.03, "at": Vector3(-0.3, 1.0, 0.1), "along": Vector3(0.05, 0.85, -0.5), "edge": Vector3(0.0, 0.5, 0.85), "slide": 0.1, "left": Vector3(0.14, 0.62, 0.32)},
		0.45: {"lean": 0.34, "twist": 0.2, "drop": 0.08, "at": Vector3(-0.14, 0.66, 0.36), "along": Vector3(0.12, 0.05, 1.0), "edge": Vector3(0.0, -1.0, 0.05), "slide": 0.1, "left": Vector3(0.18, 0.58, 0.32), "fast": 3.0},
		0.55: {"lean": 0.36, "twist": 0.22, "drop": 0.09, "at": Vector3(-0.14, 0.64, 0.36), "along": Vector3(0.12, 0.0, 1.0), "edge": Vector3(0.0, -1.0, 0.0), "slide": 0.1, "left": Vector3(0.18, 0.57, 0.32)},
		0.75: {"lean": 0.2, "twist": -0.05, "drop": 0.05, "at": Vector3(-0.22, 0.8, 0.28), "along": Vector3(0.08, 0.6, 0.6), "edge": Vector3(0.0, -0.6, 0.6), "slide": 0.1, "left": Vector3(0.15, 0.6, 0.33)},
	},
	# Turning the food on a barbecue: down onto the hotplate, then up to the shoulder with the wrist flipped and the elbow out,
	# a moment there, and down again. The other hand rests on the side of it.
	"tongs": {
		0.0: {"lean": 0.22, "twist": 0.05, "drop": 0.03, "at": Vector3(-0.12, 0.6, 0.3), "along": Vector3(0.0, -0.8, 0.6), "edge": Vector3(0.0, -0.6, -0.8), "slide": 0.04, "left": Vector3(0.2, 0.62, 0.26)},
		0.3: {"lean": 0.08, "twist": -0.3, "drop": 0.0, "at": Vector3(-0.24, 0.76, 0.2), "along": Vector3(-0.05, 0.35, 0.94), "edge": Vector3(0.0, -0.94, 0.35), "slide": 0.04, "left": Vector3(0.2, 0.62, 0.26)},
		0.5: {"lean": 0.1, "twist": -0.26, "drop": 0.0, "at": Vector3(-0.22, 0.74, 0.22), "along": Vector3(-0.03, 0.3, 0.95), "edge": Vector3(0.0, -0.95, 0.3), "slide": 0.04, "left": Vector3(0.2, 0.62, 0.26)},
	},
	# Flipping something over on a barbecue: the tongs slide in under it, a quick flick of the wrist, and down again.
	"flip": {
		0.0: {"lean": 0.22, "twist": 0.05, "drop": 0.03, "at": Vector3(-0.12, 0.6, 0.3), "along": Vector3(0.0, -0.8, 0.6), "edge": Vector3(0.0, -0.6, -0.8), "slide": 0.04, "left": Vector3(0.2, 0.62, 0.26)},
		0.3: {"lean": 0.28, "twist": 0.1, "drop": 0.04, "at": Vector3(-0.1, 0.58, 0.36), "along": Vector3(0.0, -0.5, 0.86), "edge": Vector3(0.0, -0.86, -0.5), "slide": 0.04, "left": Vector3(0.2, 0.62, 0.26)},
		0.45: {"lean": 0.18, "twist": -0.12, "drop": 0.02, "at": Vector3(-0.16, 0.7, 0.3), "along": Vector3(-0.3, 0.1, 0.95), "edge": Vector3(0.95, 0.0, 0.3), "slide": 0.04, "left": Vector3(0.2, 0.62, 0.26), "fast": 0.5},
		0.7: {"lean": 0.22, "twist": 0.0, "drop": 0.03, "at": Vector3(-0.12, 0.62, 0.3), "along": Vector3(0.0, -0.75, 0.66), "edge": Vector3(0.0, -0.66, -0.75), "slide": 0.04, "left": Vector3(0.2, 0.62, 0.26)},
	},
	# Chopping on the prep table: a short lift and a quick chop down onto the board, the other hand holding what's cut.
	"knife": {
		0.0: {"lean": 0.24, "twist": 0.04, "drop": 0.03, "at": Vector3(-0.12, 0.64, 0.3), "along": Vector3(0.0, -0.35, 0.94), "edge": Vector3(0.0, -0.94, -0.35), "slide": 0.02, "left": Vector3(0.16, 0.6, 0.3)},
		0.35: {"lean": 0.2, "twist": 0.0, "drop": 0.02, "at": Vector3(-0.12, 0.74, 0.28), "along": Vector3(0.0, -0.05, 1.0), "edge": Vector3(0.0, -1.0, -0.05), "slide": 0.02, "left": Vector3(0.16, 0.6, 0.3)},
		0.5: {"lean": 0.26, "twist": 0.06, "drop": 0.04, "at": Vector3(-0.12, 0.6, 0.31), "along": Vector3(0.0, -0.5, 0.86), "edge": Vector3(0.0, -0.86, -0.5), "slide": 0.02, "left": Vector3(0.16, 0.6, 0.3), "fast": 3.0},
	},
	# Bent over some scrap, hauling a spanner round towards them, the other hand holding it still.
	"spanner": {
		0.0: {"lean": 0.34, "twist": 0.16, "drop": 0.05, "at": Vector3(-0.06, 0.6, 0.32), "along": Vector3(0.5, -0.25, 0.8), "edge": Vector3(0.8, 0.0, -0.5), "slide": 0.03, "left": Vector3(0.18, 0.56, 0.32)},
		0.45: {"lean": 0.3, "twist": -0.18, "drop": 0.05, "at": Vector3(-0.2, 0.6, 0.26), "along": Vector3(0.75, -0.25, 0.5), "edge": Vector3(0.5, 0.0, -0.75), "slide": 0.03, "left": Vector3(0.18, 0.56, 0.32)},
		0.7: {"lean": 0.3, "twist": 0.0, "drop": 0.04, "at": Vector3(-0.13, 0.66, 0.28), "along": Vector3(0.6, -0.15, 0.7), "edge": Vector3(0.7, 0.0, -0.6), "slide": 0.03, "left": Vector3(0.18, 0.56, 0.32)},
	},
	# Working a furnace's bellows: both hands down on them, then up again.
	"bellows": {
		0.0: {"lean": 0.14, "twist": 0.0, "drop": 0.02, "at": Vector3(-0.12, 0.78, 0.28), "along": Vector3(0.3, 0.0, 0.95), "edge": Vector3(0.0, -1.0, 0.0), "slide": 0.0, "left": Vector3(0.12, 0.78, 0.28)},
		0.45: {"lean": 0.36, "twist": 0.0, "drop": 0.08, "at": Vector3(-0.12, 0.54, 0.32), "along": Vector3(0.3, 0.0, 0.95), "edge": Vector3(0.0, -1.0, 0.0), "slide": 0.0, "left": Vector3(0.12, 0.54, 0.32), "fast": 1.6},
	},
	# Tapping along an edge on an anvil: short strokes from the elbow, the other hand holding the tool still.
	"mallet": {
		0.1: {"lean": 0.24, "twist": -0.08, "drop": 0.04, "at": Vector3(-0.18, 0.86, 0.22), "along": Vector3(0.1, 0.55, 0.75), "edge": Vector3(0.0, -0.75, 0.55), "slide": 0.08, "left": Vector3(0.16, 0.6, 0.34)},
		0.45: {"lean": 0.32, "twist": 0.1, "drop": 0.05, "at": Vector3(-0.12, 0.68, 0.32), "along": Vector3(0.15, 0.0, 1.0), "edge": Vector3(0.0, -1.0, 0.0), "slide": 0.08, "left": Vector3(0.16, 0.58, 0.34), "fast": 2.6},
		0.6: {"lean": 0.3, "twist": 0.06, "drop": 0.05, "at": Vector3(-0.13, 0.72, 0.31), "along": Vector3(0.15, 0.15, 0.95), "edge": Vector3(0.0, -0.95, 0.15), "slide": 0.08, "left": Vector3(0.16, 0.58, 0.34)},
	},
	# Back and forth, leaning on the plank with the other hand.
	"saw": {
		0.0: {"lean": 0.38, "twist": -0.22, "drop": 0.05, "at": Vector3(-0.2, 0.78, 0.12), "along": Vector3(0.06, -0.3, 1.0), "edge": Vector3(0.0, -1.0, -0.3), "slide": 0.06, "left": Vector3(0.2, 0.64, 0.3)},
		0.5: {"lean": 0.46, "twist": 0.12, "drop": 0.07, "at": Vector3(-0.14, 0.68, 0.36), "along": Vector3(0.06, -0.3, 1.0), "edge": Vector3(0.0, -1.0, -0.3), "slide": 0.06, "left": Vector3(0.2, 0.62, 0.3)},
	},
}

# With nothing going on. An axe hangs from near its head, and a scythe stands up beside them, blade high, so nothing drags
# along the ground.
const AT_REST := {
	"axe": {"at": Vector3(-0.27, 0.47, 0.06), "along": Vector3(0.0, 0.12, 1.0), "edge": Vector3(0.0, -1.0, 0.12), "slide": 0.56},
	"pickaxe": {"at": Vector3(-0.27, 0.47, 0.06), "along": Vector3(0.0, 0.12, 1.0), "edge": Vector3(0.0, -1.0, 0.12), "slide": 0.56},
	"hoe": {"at": Vector3(-0.27, 0.47, 0.06), "along": Vector3(0.0, 0.12, 1.0), "edge": Vector3(0.0, -1.0, 0.12), "slide": 0.5},
	"scythe": {"at": Vector3(-0.3, 0.62, 0.14), "along": Vector3(0.0, 1.0, -0.08), "edge": Vector3(-0.6, 0.0, 0.8), "slide": SCYTHE_HAND},
	"hammer": {"at": Vector3(-0.26, 0.48, 0.06), "along": Vector3(0.0, -0.35, 1.0), "edge": Vector3(0.0, -1.0, -0.35), "slide": 0.1},
}
# Standing at a barbecue between turns, tongs in hand: watching the food, with the tongs just over the hotplate, or
# straightened up with them lowered, looking about. The other hand rests on the side of it.
const TONGS_HELD := {
	"watch": {"lean": 0.16, "twist": 0.02, "drop": 0.02, "at": Vector3(-0.13, 0.63, 0.28), "along": Vector3(0.0, -0.7, 0.7), "edge": Vector3(0.0, -0.7, -0.7), "slide": 0.04, "left": Vector3(0.2, 0.62, 0.26)},
	"look": {"lean": 0.03, "twist": 0.0, "drop": 0.0, "at": Vector3(-0.2, 0.58, 0.18), "along": Vector3(0.0, -0.5, 0.86), "edge": Vector3(0.0, -0.86, -0.5), "slide": 0.04, "left": Vector3(0.2, 0.6, 0.24)},
}
const STANDING := {"lean": 0.0, "twist": 0.0, "drop": 0.0, "at": Vector3(-0.25, 0.46, 0.04), "along": Vector3(0.0, 0.0, 1.0), "edge": Vector3(0.0, -1.0, 0.0), "slide": 0.0}


static func resting(tool: String) -> Dictionary:
	return STANDING.merged(AT_REST.get(tool, {}), true)


# This far through a swing.
static func swinging(work: String, through: float) -> Dictionary:
	var frames: Dictionary = SWINGS[work]
	var whens := frames.keys()
	var next := 0
	while next < whens.size() and whens[next] <= through:
		next += 1
	var from: float = whens[next - 1]
	var to: float = whens[next % whens.size()]
	var gone := fposmod(through - from, 1.0) / fposmod(to - from, 1.0)
	var pose: Dictionary = frames[to]
	return between(frames[from], pose, pow(gone, pose.fast) if pose.has("fast") else smoothstep(0.0, 1.0, gone))


static func between(a: Dictionary, b: Dictionary, part: float) -> Dictionary:
	var out := {}
	for field in b:
		if b[field] is Array:
			out[field] = range(b[field].size()).map(func(i): return lerp(a[field][i], b[field][i], part))
		else:
			out[field] = lerp(a.get(field, b[field]), b[field], part)
	return out
