class_name Looks
extends RefCounted

# What people look like. Anything typed or received goes through clean() before anyone else sees it.

const NAME_LETTERS := 16
const NO_NAME := "Mate"
# The first of each is for anyone whose own choice can't be read. color is the shirt's, and it's how people tell each
# other apart. Nothing but the build depends on the gender.
const CHOICES := {
	"gender": ["male", "female"],
	"skin": ["sand", "ivory", "honey", "bronze", "brown", "deep"],
	"hair": ["short", "none", "buzz", "curly", "ponytail", "long", "bun"],
	"hair_color": ["brown", "black", "dark_brown", "red", "blonde", "grey", "pink"],
	"beard": ["none", "stubble", "mustache", "full"],
	"hat": ["none", "cap", "beanie", "bucket", "straw"],
	"top": ["work", "tee", "singlet", "flannel", "hivis", "hoodie"],
	"color": ["red", "orange", "yellow", "green", "blue", "purple", "pink", "white"],
	"pants": ["jeans", "shorts", "cargo", "track", "overalls"],
	"pants_color": ["navy", "blue", "khaki", "olive", "brown", "charcoal"],
}
# The hair each starts with, until someone picks their own.
const FIRST_HAIR := {"male": "short", "female": "ponytail"}
# Which color to offer someone whose own is taken, the easiest to tell apart first.
const CLEAREST_FIRST := ["blue", "yellow", "green", "white", "red", "purple", "orange", "pink"]
# Characters nobody can see, as first and last codes: controls, joiners, text direction, blank fillers,
# variation selectors, music and shorthand controls, and tags.
const INVISIBLE := [
	[0x00, 0x1F], [0x7F, 0x9F], [0xAD, 0xAD], [0x034F, 0x034F], [0x061C, 0x061C], [0x115F, 0x1160],
	[0x17B4, 0x17B5], [0x180B, 0x180F], [0x200B, 0x200F], [0x2028, 0x202E], [0x2060, 0x206F], [0x2800, 0x2800],
	[0x3164, 0x3164], [0xFE00, 0xFE0F], [0xFEFF, 0xFEFF], [0xFFA0, 0xFFA0], [0xFFF0, 0xFFFB],
	[0x1BCA0, 0x1BCA3], [0x1D173, 0x1D17A], [0xE0000, 0xE0FFF],
]
const WIDE_SPACES := [[0xA0, 0xA0], [0x2000, 0x200A], [0x202F, 0x202F], [0x205F, 0x205F], [0x3000, 0x3000]]


static func clean(look: Variant) -> Dictionary:
	var given := {}
	if typeof(look) == TYPE_DICTIONARY and not look.is_typed():
		given = look
	var out := {"name": _clean_name(given.get("name"))}
	for field in CHOICES:
		var choice: Variant = given.get(field)
		out[field] = choice if typeof(choice) == TYPE_STRING and choice in CHOICES[field] else CHOICES[field][0]
	return out


# Something to wear, for anyone who hasn't picked. Everything on it can still be changed.
static func surprise(gender: String) -> Dictionary:
	var out := {}
	for field in CHOICES:
		out[field] = CHOICES[field].pick_random()
	out.gender = gender
	if gender == "female":
		out.beard = "none"
	if randf() < 0.5:
		out.hat = "none"
	return out


# "Sam", then "Sam 2".
static func unused_name(wanted: String, taken: Array) -> String:
	var lower_taken := taken.map(func(name): return name.to_lower())
	var name := wanted
	var number := 2
	while name.to_lower() in lower_taken:
		var ending := " %d" % number
		name = wanted.left(NAME_LETTERS - ending.length()).strip_edges() + ending
		number += 1
	return name


# Nobody shares a shirt color until every one is taken.
static func free_color(wanted: String, taken: Array) -> String:
	var free := ([wanted] + CLEAREST_FIRST).filter(func(color): return not taken.has(color))
	return wanted if free.is_empty() else free[0]


static func _clean_name(typed: Variant) -> String:
	if typeof(typed) != TYPE_STRING:
		return NO_NAME
	var name := tidy(typed, NAME_LETTERS)
	return NO_NAME if name == "" else name


# What someone typed, without anything nobody can see and no longer than this. "" if that leaves nothing.
static func tidy(typed: Variant, longest: int) -> String:
	if typeof(typed) != TYPE_STRING:
		return ""
	var name := ""
	for letter in typed:
		var code: int = letter.unicode_at(0)
		if _is_in(code, WIDE_SPACES):
			name += " "
		elif not _is_in(code, INVISIBLE):
			name += letter
	return name.strip_edges().left(longest).strip_edges()


static func _is_in(code: int, ranges: Array) -> bool:
	return ranges.any(func(r): return code >= r[0] and code <= r[1])
