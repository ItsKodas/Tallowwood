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
# A none in a list halves the piece beside it.
const SIGNATURE := {
	"local": {"top": ["cardigan", "button"], "hat": ["none"]},
	"farmer": {"top": ["longsleeve", "flannel"], "hat": ["widebrim", "straw"]},
	"tradie": {"top": ["hivis", "hivis_polo"], "pants": ["cargo", "shorts"]},
	"trucker": {"top": ["flannel", "singlet"], "hat": ["cap"]},
	"traveller": {"glasses": ["sunnies", "none"], "hat": ["bucket", "none"]},
}
const SIGNATURE_CHANCE := 0.8
# Kinds who work outdoors keep their work boots on, whatever else they wear.
const IN_BOOTS := ["farmer", "tradie"]
# Our colours, and the softer shade a stranger wears instead.
const SOFT := {
	"red": "brick", "orange": "rust", "yellow": "mustard", "green": "sage", "blue": "denim", "purple": "mauve", "pink": "rose",
	"white": "stone",
}
# Only age brings these, so grey or white hair, or thinning, always means someone older.
const OLD_ONLY := {"hair_color": ["grey", "white"], "hair": ["thinning"]}
# An older person's hair is grey or white this often, or else stays as it was. A man's is thinning this often.
const OLD_HAIR := {"grey": 0.4, "white": 0.35}
const THINNING := 0.3
# How often an older person without them wears plain glasses, and takes off a hat that isn't a cap so their hair shows.
const OLD_GLASSES := 0.6
const OLD_HAT_OFF := 0.5
# How often the wardrobe's sunnies are swapped for something else, so only travellers often wear them.
const FEWER_SUNNIES := 0.5

# How an older person walks: slower, a slight stoop, or as briskly as anyone.
const OLD_WALKS := {"slow": 0.5, "stoop": 0.35, "brisk": 0.15}


static func _luck(id: int, salt: String) -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = hash([id, salt])
	return out


# A key from these weights, by a draw from 0 to 1.
static func weighted(weights: Dictionary, draw: float) -> String:
	var total := 0.0
	for key: String in weights:
		total += weights[key]
		if draw < total:
			return key
	return weights.keys()[-1]


static func of(id: int, vehicle_kind: String) -> String:
	if not IN.has(vehicle_kind):
		return ANYONE
	return weighted(IN[vehicle_kind], _luck(id, "kind").randf())


static func is_old(id: int, kind: String) -> bool:
	return _luck(id, "old").randf() < ALL.get(kind, ALL[ANYONE]).old


# Only means anything for someone older.
static func old_walk(id: int) -> String:
	var luck := _luck(id, "old")
	luck.randf()
	return weighted(OLD_WALKS, luck.randf())


# How a stranger of this kind looks. Their Male or Female is what it always was. The rest comes from the whole wardrobe, by
# their number, without hi-vis, without what only age brings and with fewer sunnies. Then they put on what their kind
# wears, and age shows on whoever's older. Only tradies wear hi-vis, in fluoro; everyone else wears a softer shade than ours.
static func look_of(id: int, kind: String) -> Dictionary:
	var wardrobe := _luck(id, "wardrobe")
	var look := Looks.surprise(RestTalk.look_of(id).gender, wardrobe)
	var leave_out := OLD_ONLY.merged({"top": Looks.HIVIS})
	for field: String in leave_out:
		if look[field] in leave_out[field]:
			look[field] = _other(field, leave_out[field], wardrobe)
	if look.glasses == "sunnies" and wardrobe.randf() < FEWER_SUNNIES:
		look.glasses = _other("glasses", ["sunnies"], wardrobe)
	var luck := _luck(id, "dress")
	var signature: Dictionary = SIGNATURE.get(kind, {})
	for field: String in signature:
		var choices: Array = signature[field]
		var is_worn := luck.randf() < SIGNATURE_CHANCE
		var piece: String = choices[luck.randi() % choices.size()]
		if is_worn:
			look[field] = piece
	if kind in IN_BOOTS:
		look.shoes = "boots"
	look.color = "fluoro" if look.top in Looks.HIVIS else SOFT.get(look.color, SOFT.white)
	if is_old(id, kind):
		_show_age(look, luck)
	return look


# Grey or white hair, a man's thinning, a hat off so it shows, and reading glasses. Every draw is made whatever comes of it,
# so one never moves the next.
static func _show_age(look: Dictionary, luck: RandomNumberGenerator) -> void:
	var hair := luck.randf()
	if hair < OLD_HAIR.grey:
		look.hair_color = "grey"
	elif hair < OLD_HAIR.grey + OLD_HAIR.white:
		look.hair_color = "white"
	if luck.randf() < THINNING and look.gender == "male":
		look.hair = "thinning"
	if luck.randf() < OLD_HAT_OFF and not look.hat in ["none", "cap"]:
		look.hat = "none"
	if luck.randf() < OLD_GLASSES:
		look.glasses = "plain"


# Another of a field's choices, leaving these out.
static func _other(field: String, leave_out: Array, luck: RandomNumberGenerator) -> String:
	var rest: Array = Looks.CHOICES[field].filter(func(choice): return not choice in leave_out)
	return rest[luck.randi() % rest.size()]
