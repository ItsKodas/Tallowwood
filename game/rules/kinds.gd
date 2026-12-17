class_name Kinds
extends RefCounted

# The kinds of people who stop: locals, farmers, tradies, truckers and travellers. What someone drives says which kinds they
# could be, and their number says which they are, so every PC agrees without being told. Their kind gives them their range
# of walks and their habits. Age, build, Male and Female are spread across every kind.

# speeds: how fast they walk, in cells a second, before age. old: how many are older. pause: how many stop for a look on the
# way back. stretch: how many stretch after the drive. sits: times how long a rest visitor sits.
const ALL := {
	"local": {"speeds": Vector2(1.8, 2.35), "old": 0.35, "pause": 0.45, "stretch": 0.1, "sits": 1.2},
	"farmer": {"speeds": Vector2(2.0, 2.4), "old": 0.2, "pause": 0.3, "stretch": 0.15, "sits": 1.0},
	"tradie": {"speeds": Vector2(2.15, 2.4), "old": 0.05, "pause": 0.1, "stretch": 0.15, "sits": 0.83},
	"trucker": {"speeds": Vector2(1.85, 2.3), "old": 0.1, "pause": 0.25, "stretch": 1.0, "sits": 1.0},
	"traveller": {"speeds": Vector2(2.0, 2.4), "old": 0.35, "pause": 0.4, "stretch": 0.6, "sits": 1.0},
}

# Who comes in what, and how often. Nobody gets out of anything else, so a kind is only needed to be safe.
const IN := {
	"semi": {"trucker": 1.0},
	"ute": {"farmer": 0.5, "tradie": 0.5},
	"caravan": {"traveller": 1.0},
	"car": {"local": 0.4, "traveller": 0.3, "farmer": 0.15, "tradie": 0.15},
}
const ANYONE := "local"

# What each kind is likely to wear. Everything else comes from the same wardrobe as everyone's, as it always has.
const SIGNATURE := {
	"local": {"top": ["tee", "hoodie"], "hat": ["none"]},
	"farmer": {"top": ["work", "flannel"], "hat": ["straw"]},
	"tradie": {"top": ["work"], "pants": ["cargo", "shorts"]},
	"trucker": {"top": ["flannel", "singlet"], "hat": ["cap"]},
	"traveller": {"top": ["tee"], "hat": ["bucket"]},
}
const SIGNATURE_CHANCE := 0.8
# Our colours, and the softer shade a stranger wears instead.
const SOFT := {
	"red": "brick", "orange": "rust", "yellow": "mustard", "green": "sage", "blue": "denim", "purple": "mauve", "pink": "rose",
	"white": "stone",
}
# How many older people have gone grey.
const GREY := 0.7

# How an older person walks: slower, a slight stoop, or as briskly as anyone.
const OLD_WALKS := {"slow": 0.5, "stoop": 0.35, "brisk": 0.15}


static func _luck(id: int, salt: String) -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = hash([id, salt])
	return out


# A key from these weights, by a draw from 0 to 1.
static func _weighted(weights: Dictionary, draw: float) -> String:
	var total := 0.0
	for key: String in weights:
		total += weights[key]
		if draw < total:
			return key
	return weights.keys()[-1]


static func of(id: int, vehicle_kind: String) -> String:
	if not IN.has(vehicle_kind):
		return ANYONE
	return _weighted(IN[vehicle_kind], _luck(id, "kind").randf())


static func is_old(id: int, kind: String) -> bool:
	return _luck(id, "old").randf() < ALL.get(kind, ALL[ANYONE]).old


# Only means anything for someone older.
static func old_walk(id: int) -> String:
	var luck := _luck(id, "old")
	luck.randf()
	return _weighted(OLD_WALKS, luck.randf())


# How a stranger of this kind looks. It starts from how they'd have looked before there were kinds, so their face, hair and
# Male or Female are what they always were, then puts on what their kind wears. Today's hi-vis takes its shirt's colour, so
# nobody but us wears it.
static func look_of(id: int, kind: String) -> Dictionary:
	var look := RestTalk.look_of(id).duplicate()
	var luck := _luck(id, "dress")
	var signature: Dictionary = SIGNATURE.get(kind, {})
	for field: String in signature:
		var choices: Array = signature[field]
		var is_worn := luck.randf() < SIGNATURE_CHANCE
		var piece: String = choices[luck.randi() % choices.size()]
		if is_worn:
			look[field] = piece
	if look.top == "hivis":
		look.top = "work"
	look.color = SOFT.get(look.color, SOFT.white)
	if is_old(id, kind) and luck.randf() < GREY:
		look.hair_color = "grey"
	if look.gender == "female":
		look.beard = "none"
	return look
