class_name CabStrip
extends MarginContainer

# One small strip over the hotbar while Wal's cab waits, for whoever's in the cab's place: everyone at the stop while the cab to
# town waits by the road, and everyone in town while a cab home waits at the rank. Not in it: Coming!, to hold it for me. In
# it: Let's go, for whoever got in first, and Hop out. The countdown is worked out on each PC from Pages.now and the cab's until.

# Words wider than this go onto another line, so the strip never runs off the smallest window.
const WORDS_WIDE := 520.0
const WORDS_SIZE := Brush.WORDS - 1

var words := Chunky.label("", WORDS_SIZE)
var coming_button := ChunkyButton.new([{"words": "Coming!"}], func(): Session.ask("taxi_coming"))
var go_button := ChunkyButton.new([{"words": "Let's go"}], func(): Session.ask("taxi_go"), true)
var out_button := ChunkyButton.new([{"words": "Hop out"}], func(): Session.ask("taxi_hop_out"))


func _init() -> void:
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# In a box of its own: the box's colour is called line, as the words here are.
	add_child(ChunkyPanel.new([Chunky.row([words, coming_button, go_button, out_button], 10)], 8.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


# Shows what's what for me, or hides itself when there's no cab waiting where I am.
func show_for(in_state: Dictionary, me: String) -> void:
	var key := cab_for(in_state, me)
	visible = key != ""
	if not visible:
		return
	var cab := Taxi.cab_of(in_state, key)
	var is_in: bool = me in cab.get("riders", [])
	var now := Pages.now(in_state)
	var text := line(cab, me, now, key)
	if words.text != text:
		words.wraps_at = WORDS_WIDE if Brush.words_size(text, -1.0, WORDS_SIZE).x > WORDS_WIDE else -1.0
		words.text = text
	coming_button.visible = not is_in and shows_coming(cab, me, now, Taxi.today_at(in_state, Taxi.LEAVES_BY if key == "out" else Taxi.LAST_HOME))
	go_button.visible = shows_go(cab, me)
	out_button.visible = is_in


# Which cab waits where I am: "out" at the stop or in it, "home" in town or in it, or "".
static func cab_for(in_state: Dictionary, me: String) -> String:
	var where := Homestead.where_of(in_state, me)
	for key in ["out", "home"]:
		var cab := Taxi.cab_of(in_state, key)
		if cab.get("doing", "") != "waiting":
			continue
		if me in cab.get("riders", []) or where == (Town.STOP if key == "out" else Town.IN_TOWN):
			return key
	return ""


# Coming! shows while pressing it would do something: say I'm coming when I haven't, or my hold's run out, or hold the cab a
# good few seconds longer than it would wait now. A press holds it Taxi.HOLDS from now, but never past HOLDS_AT_MOST after
# it pulled up, nor cap, the latest that cab ever leaves.
const LONGER := 3.0 / Day.SECONDS_AN_HOUR


static func shows_coming(cab: Dictionary, me: String, now: float, cap: float) -> bool:
	var holds := holding(cab, now)
	if not holds.has(me):
		return true
	var hold := minf(now + Taxi.HOLDS, minf(cab.get("at", now) + Taxi.HOLDS_AT_MOST, cap))
	return hold > holds[me] + LONGER and hold > cab.get("until", now) + LONGER


# Who's said they're coming and hasn't run out yet: {name: until when}.
static func holding(cab: Dictionary, now: float) -> Dictionary:
	var holds: Dictionary = cab.get("holds", {})
	var out := {}
	for name in holds:
		if holds[name] > now:
			out[name] = holds[name]
	return out


# What the strip says to me about a waiting cab, at now.
static func line(cab: Dictionary, me: String, now: float, key := "out") -> String:
	var left := countdown(cab.get("until", now), now)
	var riders: Array = cab.get("riders", [])
	var holds := holding(cab, now)
	if not me in riders:
		var here := "Wal's cab is here for town." if key == "out" else "Wal's cab home is at the rank."
		var start := "You're coming." if holds.has(me) else here
		return "%s %s" % [start, "Leaving in %s…" % left if cab.get("warned", false) else left]
	if cab.get("warned", false):
		return "Leaving in %s…" % left
	var coming: Array = holds.keys().filter(func(name): return not name in riders)
	var out := "In Wal's cab: %s." % names(riders)
	if not coming.is_empty():
		out += (" %s's coming." if coming.size() == 1 else " %s are coming.") % names(coming)
	return "%s %s" % [out, left]


# Let's go is only for whoever says when to go, once they're in, and only until they've said it.
static func shows_go(cab: Dictionary, me: String) -> bool:
	return cab.get("by", "") == me and me in cab.get("riders", []) and not cab.get("warned", false)


# The time left until then, in whole seconds rounded up, as m:ss.
static func countdown(until: float, now: float) -> String:
	var seconds := maxi(ceili(snappedf((until - now) * Day.SECONDS_AN_HOUR, 0.001)), 0)
	return "%d:%02d" % [seconds / 60, seconds % 60]


# Up to three names, then how many others: "Sam", "Sam and Jo", "Sam, Jo and Kim", "Sam, Jo, Kim and 7 others". The rule
# TownWords.names will have; it moves there when TownWords comes.
static func names(list: Array) -> String:
	if list.is_empty():
		return ""
	if list.size() == 1:
		return list[0]
	if list.size() <= 3:
		return "%s and %s" % [", ".join(list.slice(0, -1)), list[-1]]
	var others := list.size() - 3
	return "%s and %d %s" % [", ".join(list.slice(0, 3)), others, "other" if others == 1 else "others"]
