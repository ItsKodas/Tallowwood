class_name TaxiApp
extends VBoxContainer

# Wal's Cabs: a map of everywhere he goes. Click a place and ring him from the stop to go there, see where the cab's got to, and
# who's away. The mine needs a lease first, which is paid for here. It isn't a contact, so it never takes one of the numbers or the
# day's call.

signal back

const ABOUT := "$%d a cab. Click where to."
const GOES := {Town.IN_TOWN: "To Tallowwood, for the shops.", Mine.IN_MINE: "To the old mine at Hollow Hill."}
const PICKAXE := "Bring your pickaxe."
# How to get back, for the phone in town or at the mine.
const HOME := {Town.IN_TOWN: "Wal's cab home waits by the taxi sign in the main street. The last one's at five.",
	Mine.IN_MINE: "Wal's cab home waits by the taxi sign in the yard. The last one's at five."}
# From this hour, how long there'd be there. Digging takes longer than shopping, so it's said sooner for the mine, and in slabs.
const LATE_FROM := {Town.IN_TOWN: 15.0, Mine.IN_MINE: 13.0}
const LATE := "You'd have about %d minutes there."
const FEW_SLABS := "Time for a few slabs before the last cab home."
const ONE_SLAB := "Time for a slab or two before the last cab home."
const FEW_FROM := 90.0
const LEASE := "Lease it for $%d, paid once for the whole stop. Then you can dig copper there."
const LEASE_BUTTON := "Lease the mine"
const SURE := "Yes, $%d"
# How long it waits for the second click.
const SURE_SECONDS := 4.0
const STOP_NAME := "The stop"

var map := TaxiMap.new()
var ring_button: ChunkyButton
var lease_button: ChunkyButton
var where_to := PhonePanel.words("", Brush.WORDS, Brush.LIGHT)
# Why the button's greyed, in the request's own words.
var why := PhonePanel.words("")
var status_words := PhonePanel.words("", Brush.WORDS, Brush.LIGHT)
var late := PhonePanel.words("")
var away := PhonePanel.words("", Brush.WORDS - 1, Brush.LIGHT)
var _to := Town.IN_TOWN
var _sure_left := 0.0


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(PhonePanel.head("Wal's Cabs"))
	add_child(PhonePanel.words(ABOUT % Taxi.FARE))
	map.picked.connect(pick)
	add_child(map)
	add_child(where_to)
	ring_button = ChunkyButton.new([{"icon": "taxi"}, {"words": "Ring Wal"}], func(): Session.ask("ring_taxi", {"to": _to}), true)
	lease_button = ChunkyButton.new([{"words": LEASE_BUTTON}], _press_lease, true)
	for button in [ring_button, lease_button]:
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		add_child(button)
	for part in [why, status_words, late, away]:
		add_child(part)
	refresh()


# Which place is picked, for the phone to bring back.
func where() -> Variant:
	return _to


func go_to(page: Variant) -> void:
	if page is String and Taxi.RANKS.has(page):
		pick(page)


func pick(place: String) -> void:
	_to = place
	_sure_left = 0.0
	refresh()


func _process(delta: float) -> void:
	_sure_left = maxf(_sure_left - delta, 0.0)


func _press_lease() -> void:
	if _sure_left > 0.0:
		_sure_left = 0.0
		Session.ask("mine_lease", {"cost": Lease.cost(Session.state)})
	else:
		_sure_left = SURE_SECONDS
	refresh()


# Looks every frame, while the phone's open, and only writes what's changed.
func refresh() -> void:
	if not Session.is_in():
		return
	var state := Session.state
	var is_leasing := _to == Mine.IN_MINE and not Lease.is_held(state)
	var reason := Lease.why_not(state) if is_leasing else why_not(state, Session.me, _to)
	var here := Homestead.where_of(state, Session.me)
	ring_button.visible = not is_leasing and not HOME.has(here)
	lease_button.visible = is_leasing
	var button := lease_button if is_leasing else ring_button
	button.disabled = reason != ""
	button.is_main = reason == ""
	var words: String = SURE % Lease.cost(state) if _sure_left > 0.0 and reason == "" else LEASE_BUTTON
	if lease_button.parts[0].words != words:
		lease_button.parts = [{"words": words}]
	map.picked_place = _to
	map.places = places(state)
	map.cabs = TaxiMap.cabs_at(state, Pages.now(state))
	var more: String = LEASE % Lease.cost(state) if is_leasing else PICKAXE if _to == Mine.IN_MINE else ""
	_say(where_to, HOME[here] if HOME.has(here) and not is_leasing else (GOES[_to] + " " + more).strip_edges())
	_say(why, reason if button.visible else "")
	_say(status_words, status(state))
	_say(late, late_line(state, Session.me, _to))
	_say(away, away_line(state))


static func _say(part: PixelLabel, text: String) -> void:
	if part.text != text:
		part.text = text
	part.visible = text != ""


# What the map says about each place.
static func places(in_state: Dictionary) -> Dictionary:
	var stop: String = in_state.get("place_name", "")
	var out := {Town.STOP: {"name": stop if stop != "" else STOP_NAME, "tip": "", "is_shut": false}}
	for place in Taxi.RANKS:
		var there := Taxi.who_is_at(in_state, place)
		var is_shut: bool = place == Mine.IN_MINE and not Lease.is_held(in_state)
		var tip: String = Lease.NEEDS if is_shut else GOES[place]
		out[place] = {"name": Taxi.RANKS[place].name, "is_shut": is_shut, "tip": tip if there.is_empty() else "%s\n%s" % [tip, TownWords.names(there)]}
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
			return "Waiting by the road for %s: %s" % [there, CabStrip.countdown(cab.until, Pages.now(in_state))]
		"going":
			return "On the road to %s" % there
	return ""


# After LATE_FROM, while I could ring for a cab: the time from getting there, if I rang now, to the last cab home. For town, in
# minutes, rounded down to 5.
static func late_line(in_state: Dictionary, me: String, to := Town.IN_TOWN) -> String:
	var hour: float = in_state.hour
	if hour < LATE_FROM[to] or why_not(in_state, me, to) != "":
		return ""
	var arrives := hour + Taxi.COMES + Taxi.WAITS + Taxi.RIDE
	var minutes := snappedf((Taxi.LAST_HOME - arrives) * 60.0, 0.001)
	if to == Mine.IN_MINE:
		return FEW_SLABS if minutes >= FEW_FROM else ONE_SLAB
	return LATE % maxi(floori(minutes / 5.0) * 5, 0)


# "In town: Sam. At the mine: Jo and Kim.", or that nobody is.
static func away_line(in_state: Dictionary) -> String:
	var out := []
	for place in Taxi.RANKS:
		var there := Taxi.who_is_at(in_state, place)
		if not there.is_empty():
			out.append("%s: %s." % ["In town" if place == Town.IN_TOWN else "At the mine", TownWords.names(there)])
	return "Everyone's at the stop." if out.is_empty() else " ".join(out)
