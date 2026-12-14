class_name FireWords
extends RefCounted

# Logs and fires in words: what each burns like, and what that does to a pot.

const HEATS := {"flame": "Tall flame.", "coals": "Glowing coals.", "smoke": "Thick smoke."}
const LOGS := {"dry_gum": "Dry gum", "dry_pine": "Dry pine", "green_gum": "Green gum"}
const LOG_DOES := {
	"dry_gum": "Glowing coals. A steady heat that won't burn anything.",
	"dry_pine": "A tall flame. Cooks fast, but sauce catches if nobody stirs it.",
	"green_gum": "Thick smoke. Cooks slowly, and meat takes on the taste.",
}
const LAID := {"coals": "Four dry gum", "flame": "Four dry pine", "smoke": "Two dry pine, two green gum"}
const LAID_DOES := {
	"coals": "Glowing coals, and plenty of them. Steady heat.",
	"flame": "A tall flame. Fast, but the first to burn out.",
	"smoke": "Thick smoke. Slow, and the last to burn out.",
}
const NEARLY_OUT := "Nearly out."


static func fire(fire: Dictionary) -> String:
	if fire.heat == "":
		return "No fire under it."
	return HEATS[fire.heat] + (" " + NEARLY_OUT if is_nearly_out(fire) else "")


# It's drawn sinking from the same moment.
static func is_nearly_out(fire: Dictionary) -> bool:
	return fire.heat != "" and fire.seconds_left < Hearth.DYING_SECONDS


# "Tall flame", for telling fires apart.
static func burns(heat: String) -> String:
	return HEATS[heat].trim_suffix(".")


# A fire on the rack. Bots leave notes on theirs.
static func laid(bundle: Dictionary) -> String:
	return ("" if bundle.label == "" else "Marked \"%s\". " % bundle.label) + LAID_DOES[bundle.heat]


static func has_wood(view: Dictionary, heat: String) -> bool:
	var logs: Dictionary = Tuning.LAID_FIRE_WOOD[heat]
	return logs.keys().all(func(log): return view.wood[log] >= logs[log])


# The four logs, as lay_fire takes them.
static func logs_for(heat: String) -> Array:
	var out := []
	for log in Tuning.LAID_FIRE_WOOD[heat]:
		for i in Tuning.LAID_FIRE_WOOD[heat][log]:
			out.append(log)
	return out
