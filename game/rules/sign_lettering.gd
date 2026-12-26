class_name SignLettering
extends RefCounted

# How the place's name is painted on the road sign: one of these, picked on Y's Sign tab. SignPainter has the letters.

const STYLES := {
	"bold": "Bold",
	"tall": "Tall",
	"roadhouse": "Roadhouse",
	"sunset": "Sunset",
	"neat": "Neat",
}
# What a sign has till someone picks, and any from before there was a choice.
const FIRST := "bold"


static func of(state: Dictionary) -> String:
	var style: Variant = state.get("sign_letters")
	return style if is_one(style) else FIRST


static func is_one(style: Variant) -> bool:
	return style is String and STYLES.has(style)


# From a broken save, or a later version's.
static func drop_bad(state: Dictionary) -> void:
	if state.has("sign_letters") and not is_one(state.sign_letters):
		state.erase("sign_letters")
