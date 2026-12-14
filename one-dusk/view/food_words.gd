class_name FoodWords
extends RefCounted

# What food is called, and how it looks and tastes, in words. Tastes are never numbers.

const NAMES := {"tomato": "%s tomatoes", "beef": "raw beef", "chicken": "crumbed chicken", "cheese": "cheese", "bread": "bread", "pickle": "pickles"}
const COOKED := {"tomato": "%s tomato sauce", "beef": "cooked beef"}
const CUT := {"fine": "chopped fine", "chunky": "chopped chunky"}
const CUT_SAUCE := {"fine": "smooth", "chunky": "chunky"}
const NO_TASTE := "Doesn't taste of much."
const BARELY := 0.75


static func name_of(crate: Dictionary) -> String:
	var called: String = COOKED.get(crate.kind, NAMES[crate.kind]) if crate.cooked else NAMES[crate.kind]
	return called % crate.bed if called.contains("%s") else called


# cold is the word for cooked food that isn't hot.
static func looks(crate: Dictionary, now: float, cold := "cold") -> String:
	var out := [name_of(crate)]
	if crate.cut != "":
		out.append((CUT_SAUCE if crate.cooked else CUT)[crate.cut])
	if crate.cooked:
		out.append("hot" if Carry.is_hot(crate, now) else cold)
	return ", ".join(out)


static func taste(crate: Dictionary) -> String:
	var words := Food.words(crate)
	return NO_TASTE if words == "" else sentence(words)


static func cooked_so_far(crate: Dictionary) -> String:
	if not crate.cooked:
		return "Not cooking yet."
	if crate.kg <= Tuning.MIN_KG + Tuning.TOLERANCE:
		return "Cooked right down."
	var whole: float = Tuning.TOMATO_KG[crate.bed] if crate.kind == "tomato" else Tuning.STOCK_KG[crate.kind]
	return "Only just started cooking down." if crate.kg > lerpf(Tuning.MIN_KG, whole, BARELY) else "Cooking down."


static func how_much(crate: Dictionary) -> String:
	return "Enough for one plate." if crate.portions == 1 else "Enough for %d plates." % crate.portions


# For the corner of the screen. "" with empty hands.
static func holding(view: Dictionary, me: String) -> String:
	var held: Variant = view.players.get(me, {}).get("holding")
	if held == null:
		return ""
	if held.what == "crate" and view.crates.has(held.id):
		return _capital(looks(view.crates[held.id], view.now))
	if held.what == "plate" and view.plates.has(held.id):
		return _plate(view.plates[held.id], view.now)
	return ""


static func held_crate(view: Dictionary, me: String) -> Variant:
	var held: Variant = view.players.get(me, {}).get("holding")
	return view.crates.get(held.id) if held != null and held.what == "crate" else null


static func sentence(words: String) -> String:
	return _capital(words) + "."


static func _plate(plate: Dictionary, now: float) -> String:
	var out: String = "A " + plate.dish
	if plate.splash != null:
		out += " with pickle"
	return out if not Food.COLD_KIND.has(plate.dish) else "%s, %s" % [out, "hot" if Carry.is_plate_hot(plate, now) else "cold"]


# Only the first letter. String.capitalize changes the others too.
static func _capital(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)
