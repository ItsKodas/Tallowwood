class_name TaxiApp
extends VBoxContainer

# Wal's Cabs, to Tallowwood and back. Ring Wal from the stop, see where the cab's got to, and who's in town. It isn't a
# contact, so it never takes one of the numbers or the day's call.

signal back

const ABOUT := "To Tallowwood, $10 a cab."
# From this hour, how long there'd be in town.
const LATE_FROM := 15.0
const LATE := "You'd have about %d minutes in town."

var ring_button: ChunkyButton
# Why Ring Wal is greyed, in the request's own words.
var why := PhonePanel.words("")
var status_words := PhonePanel.words("", Brush.WORDS, Brush.LIGHT)
var late := PhonePanel.words("")
var in_town := PhonePanel.words("", Brush.WORDS - 1, Brush.LIGHT)


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(PhonePanel.head("Wal's Cabs"))
	add_child(PhonePanel.words(ABOUT, Brush.WORDS, Brush.LIGHT))
	ring_button = ChunkyButton.new([{"icon": "taxi"}, {"words": "Ring Wal"}], func(): Session.ask("ring_taxi"), true)
	ring_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(ring_button)
	for part in [why, status_words, late, in_town]:
		add_child(part)
	refresh()


# Looks every frame, while the phone's open, and only writes what's changed.
func refresh() -> void:
	if not Session.is_in():
		return
	var state := Session.state
	var reason := why_not(state, Session.me)
	ring_button.disabled = reason != ""
	ring_button.is_main = reason == ""
	_say(why, reason)
	_say(status_words, status(state))
	_say(late, late_line(state))
	_say(in_town, in_town_line(Taxi.who_is_in_town(state)))


static func _say(part: PixelLabel, text: String) -> void:
	if part.text != text:
		part.text = text
	part.visible = text != ""


# Why I can't ring Wal now, or "".
static func why_not(in_state: Dictionary, me: String) -> String:
	return Taxi.why_not_ring(in_state, me)


# Where the cab to town has got to, or "" with none.
static func status(in_state: Dictionary) -> String:
	var cab := Taxi.cab_of(in_state, "out")
	match cab.get("doing", ""):
		"coming":
			return "On its way"
		"waiting":
			return "Waiting by the road: %s" % CabStrip.countdown(cab.until, Pages.now(in_state))
		"going":
			return "On the road to town"
	return ""


# After 3 pm, while there's still a cab to ring for: the minutes from getting there, if I rang now, to the last cab home,
# rounded down to 5.
static func late_line(in_state: Dictionary) -> String:
	var hour: float = in_state.hour
	if hour < LATE_FROM or hour >= Taxi.RINGS_UNTIL or not Taxi.cab_of(in_state, "out").is_empty():
		return ""
	var arrives := hour + Taxi.COMES + Taxi.WAITS + Taxi.RIDE
	var minutes := snappedf((Taxi.LAST_HOME - arrives) * 60.0, 0.001)
	return LATE % maxi(floori(minutes / 5.0) * 5, 0)


static func in_town_line(names: Array) -> String:
	return "Nobody's in town." if names.is_empty() else "In town: %s" % CabStrip.names(names)
