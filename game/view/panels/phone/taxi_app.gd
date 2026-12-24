class_name TaxiApp
extends VBoxContainer

# Wal's Cabs: a map of everywhere he goes. Click a place and ring him from the stop to go there, see where the cab's got to, and
# who's away. Till the mine's open, it says what to do about the rocks across the way in (see NextSteps). It isn't a contact, so it never takes one of the numbers or the
# day's call.

signal back

const ABOUT := "$%d a cab. Click where to."
const GOES := {Town.IN_TOWN: "To Tallowwood, for the shops.", Mine.IN_MINE: "To the old mine at Hollow Hill."}
const NEXT := "Next: %s."
const FREE := "Your stop's first ride out there is free."
const DARK := "It's pitch black in there, and you've no flashlight. Make one at a workbench first."
const BRONZE := "It takes a bronze pickaxe to dig there. Anyone can help split the ore."
const RED := "Go about %d m in and there's red ore too." % Layers.IRON_FROM
# How to get back, for the phone in town or at the mine.
const HOME := {Town.IN_TOWN: "Wal's cab home waits in the main street till you're ready.",
	Mine.IN_MINE: "Wal's cab home waits in the yard till you're ready."}
# From this hour, how long there'd be in town before the shops shut.
const LATE_FROM := 15.0
const LATE := "You'd have about %d minutes before the shops shut."
const STOP_NAME := "The stop"

var map := TaxiMap.new()
var ring_button: ChunkyButton
var where_to := PhonePanel.words("", Brush.WORDS, Brush.LIGHT)
# Why the button's greyed, in the request's own words.
var why := PhonePanel.words("")
var status_words := PhonePanel.words("", Brush.WORDS, Brush.LIGHT)
var late := PhonePanel.words("")
var away := PhonePanel.words("", Brush.WORDS - 1, Brush.LIGHT)
# What's next for getting into the mine: its heading, then a row for each step and the last, by which it is.
var steps := VBoxContainer.new()
var rows := {}
# The same for getting through the red rock, once it's open (see IronSteps).
var iron_steps := VBoxContainer.new()
var iron_rows := {}
var _to := Town.IN_TOWN


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(PhonePanel.head("Wal's Cabs"))
	add_child(PhonePanel.words(ABOUT % Taxi.FARE))
	map.picked.connect(pick)
	add_child(map)
	add_child(where_to)
	ring_button = ChunkyButton.new([{"icon": "taxi"}, {"words": "Ring Wal"}], func(): Session.ask("ring_taxi", {"to": _to}), true)
	ring_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(ring_button)
	for part in [why, status_words, late, steps, iron_steps, away]:
		add_child(part)
	_list(steps, NextSteps.HEAD, NextSteps.ALL + [""], rows)
	_list(iron_steps, IronSteps.HEAD, IronSteps.ALL, iron_rows)
	# At the mine that's what it's opened for.
	if Session.is_in() and Homestead.where_of(Session.state, Session.me) == Mine.IN_MINE:
		_to = Mine.IN_MINE
	refresh()


static func _list(box: VBoxContainer, head: String, all: Array, into: Dictionary) -> void:
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 5)
	box.add_child(PhonePanel.words(head, Brush.WORDS, Brush.LIGHT))
	for step in all:
		into[step] = GuideCard.TaskRow.new({"words": ""})
		box.add_child(into[step])


# The steps are as wide as the screen's pixels say, which nothing knows till it's on it.
func _ready() -> void:
	refresh()


# Which place is picked, for the phone to bring back.
func where() -> Variant:
	return _to


func go_to(page: Variant) -> void:
	if page is String and Taxi.RANKS.has(page):
		pick(page)


func pick(place: String) -> void:
	_to = place
	refresh()


# Looks every frame, while the phone's open, and only writes what's changed.
func refresh() -> void:
	if not Session.is_in():
		return
	var state := Session.state
	var reason := why_not(state, Session.me, _to)
	var here := Homestead.where_of(state, Session.me)
	ring_button.visible = not HOME.has(here)
	ring_button.disabled = reason != ""
	ring_button.is_main = reason == ""
	map.picked_place = _to
	map.places = places(state)
	map.cabs = TaxiMap.cabs_at(state, Pages.now(state))
	_say(where_to, HOME[here] if HOME.has(here) else (GOES[_to] + " " + about_mine(state, Session.me) if _to == Mine.IN_MINE else GOES[_to]).strip_edges())
	_say(why, reason if ring_button.visible else "")
	_say(status_words, status(state))
	_say(late, late_line(state, Session.me, _to) + dark_line(state, Session.me, _to))
	_say(away, away_line(state))
	_show_steps(state)


# The steps, once there's any reason to ask: for opening the mine till it is, and then for iron.
func _show_steps(state: Dictionary) -> void:
	steps.visible = _to == Mine.IN_MINE and shows_steps(state)
	iron_steps.visible = _to == Mine.IN_MINE and IronSteps.shows(state, Session.me)
	if not is_inside_tree():
		return
	if steps.visible:
		_fill(rows, func(step: String) -> String: return NextSteps.words(state, step), NextSteps.done(state), NextSteps.next(state))
	if iron_steps.visible:
		_fill(iron_rows, func(step: String) -> String: return IronSteps.words(state, step), IronSteps.done(state, Session.me), IronSteps.next(state, Session.me))


static func _fill(into: Dictionary, say: Callable, done: Dictionary, next: String) -> void:
	for step: String in into:
		into[step].say(say.call(step))
		into[step].widen(PhonePanel.SCREEN_WIDTH)
		into[step].show_as(done.has(step), step == next, false)


# Before anyone's been out there, or done any of it, nobody knows about the rocks.
static func shows_steps(in_state: Dictionary) -> bool:
	return not MineState.is_open(in_state) and (in_state.get("mine", {}).get("has_been", false) or not NextSteps.done(in_state).is_empty() \
		or not Taxi.who_is_at(in_state, Mine.IN_MINE).is_empty())


# What else there is to say about the mine: what the ride costs the first time, what to do next about the rocks, as the list can go on past the
# foot of the screen, and what to bring once it's open.
static func about_mine(in_state: Dictionary, me := "") -> String:
	if Taxi.fare(in_state, Mine.IN_MINE) == 0:
		return FREE
	if IronSteps.shows(in_state, me):
		return NEXT % IronSteps.words(in_state, IronSteps.next(in_state, me))
	if MineState.is_open(in_state):
		return BRONZE if Metals.is_home(in_state) else BRONZE + " " + RED
	return NEXT % NextSteps.words(in_state, NextSteps.next(in_state)) if shows_steps(in_state) else ""


static func _say(part: PixelLabel, text: String) -> void:
	if part.text != text:
		part.text = text
	part.visible = text != ""


# What the map says about each place.
static func places(in_state: Dictionary) -> Dictionary:
	var stop: String = in_state.get("place_name", "")
	var out := {Town.STOP: {"name": stop if stop != "" else STOP_NAME, "tip": ""}}
	for place in Taxi.RANKS:
		var there := Taxi.who_is_at(in_state, place)
		var tip: String = GOES[place]
		out[place] = {"name": Taxi.RANKS[place].name, "tip": tip if there.is_empty() else "%s\n%s" % [tip, TownWords.names(there)]}
	return out


# Why I can't ring Wal now, or "".
static func why_not(in_state: Dictionary, me: String, to := Town.IN_TOWN) -> String:
	return Taxi.why_not_ring(in_state, me, to)


# Where the cab from the stop has got to, or "" with none.
static func status(in_state: Dictionary) -> String:
	var cab := Taxi.cab_of(in_state, "out")
	var there: String = TownWords.THERE[Taxi.goes_to(cab)]
	match cab.get("doing", ""):
		"coming":
			return "On its way, to go to %s" % there
		"waiting":
			return "Waiting by the highway for %s: %s" % [there, CabStrip.countdown(cab.until, Pages.now(in_state))]
		"going":
			return "On the road to %s" % there
	return ""


# After LATE_FROM, while I could ring for a cab to town: the minutes from getting there, if I rang now, to when the shops shut,
# rounded down to 5. The mine never shuts.
static func late_line(in_state: Dictionary, me: String, to := Town.IN_TOWN) -> String:
	var hour: float = in_state.hour
	if to != Town.IN_TOWN or hour < LATE_FROM or why_not(in_state, me, to) != "":
		return ""
	var arrives := hour + Taxi.COMES + Taxi.WAITS + Taxi.RIDE
	var minutes := snappedf((Town.SHUTS - arrives) * 60.0, 0.001)
	return LATE % maxi(floori(minutes / 5.0) * 5, 0)


# Before I go to an open mine from here with no flashlight on me, or "".
static func dark_line(in_state: Dictionary, me: String, to: String) -> String:
	var person: Dictionary = in_state.people[me]
	if to != Mine.IN_MINE or not MineState.is_open(in_state) or HOME.has(Homestead.where_of(in_state, me)) \
			or Homestead.has_flashlight(person) or Carry.count(person, "flashlight") > 0:
		return ""
	return DARK


# "In town: Sam. At the mine: Jo and Kim.", or that nobody is.
static func away_line(in_state: Dictionary) -> String:
	var out := []
	for place in Taxi.RANKS:
		var there := Taxi.who_is_at(in_state, place)
		if not there.is_empty():
			out.append("%s: %s." % ["In town" if place == Town.IN_TOWN else "At the mine", TownWords.names(there)])
	return "Everyone's at the stop." if out.is_empty() else " ".join(out)
