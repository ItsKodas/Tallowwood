class_name Farmer
extends RefCounted

# A farmer from up the road who drops by once, soon after a new stop's first fridge is built, with enough lettuces, tomatoes and radishes to make and
# sell salads while our own crops are still growing. They pull in, walk up and wait to be talked to, as someone after work does (Staff), so they go
# through Traffic as one who's applying, with farmer on their car and on them. If nobody talks to them they go, and try again a little later.
#
# state.farmer is {} till they've been, {id} while they're here waiting, and {been: true} for good. Only land that earns what it builds has one, and
# a save from before this only if it's still waiting on its first salad: see fill_in.

const KIND := "ute"
const BRINGS := ["lettuces", "tomatoes", "radishes"]
# How many of each for one of us, how many more for each friend who's here, and the most.
const EACH := 4
const MORE := 1
const MOST := 8
# Real seconds from when there's a fridge till they set off, till they try again, how long they wait, and between asking if anyone's about.
const COMES_IN := 15.0
const AGAIN := 60.0
const WAITS := 240.0
const ASKS_EVERY := 25.0
const ASKS := "Anyone about?"
const TRIES := 80
const GONE := "They've gone. They'll be back."

var _land: WeakRef
var _until := COMES_IN
var _until_ask := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# Nobody's still waiting when a save's opened. One from before there was a farmer has had its start, unless it's got no fridge yet or its guide's
# still on the way to the first salad.
static func fill_in(state: Dictionary) -> void:
	if not state.has("open"):
		state.erase("farmer")
	elif state.get("farmer") is Dictionary:
		state.farmer = {"been": true} if state.farmer.get("been") is bool and state.farmer.been else {}
	else:
		var guide: Dictionary = state.tutorial if Tutorial.is_on(state) else {}
		var is_early: bool = not guide.is_empty() and not guide.get("made_salad", false) and not guide.get("sold_salad", false)
		state.farmer = {} if is_early or not _has_fridge(state) else {"been": true}


static func has_been(state: Dictionary) -> bool:
	return state.get("farmer", {}).get("been", false)


# Who's here waiting to be talked to, or 0.
static func waiting_id(state: Dictionary) -> int:
	return state.get("farmer", {}).get("id", 0)


static func _has_fridge(state: Dictionary) -> bool:
	return state.builds.values().any(func(build): return build.get("what", "") == "fridge" and build.get("left", 0) <= 0)


static func is_about(hour: float) -> bool:
	return hour >= Staff.APPLIES_FROM.x and hour < Staff.APPLIES_FROM.y


# Once a step on the host.
func step(seconds: float) -> void:
	var home := _home()
	var state := home.state
	if not state.has("farmer") or has_been(state):
		return
	var id := waiting_id(state)
	if id != 0:
		var shopper := home.traffic.shopper(id)
		if shopper.is_empty() or shopper.doing != "applying":
			_until = AGAIN
			home.change({"do": "farmer", "farmer": {}})
		elif shopper.get("chatting", "") == "":
			_until_ask -= seconds
			if _until_ask <= 0.0:
				_until_ask = ASKS_EVERY
				home.change({"do": "says", "id": id, "words": ASKS})
		return
	if not is_about(state.hour) or not _has_fridge(state) or home.traffic.vehicles.any(func(one): return one.has("applying")):
		return
	_until -= seconds
	if _until <= 0.0:
		_until = AGAIN
		_send()


func _send() -> void:
	var traffic := _home().traffic
	var car := traffic.add(true, KIND)
	car.merge({"applying": stands()[0], "farmer": true, "rests": false, "wants": []}, true)
	# Someone we've never met, who's a farmer to look at, with a name nobody here has.
	var taken := _home().staff._names_taken()
	for i in TRIES:
		if Kinds.of(car.id, KIND) == "farmer" and not _home().state.get("known", {}).has(car.id) and not taken.has(RestTalk.name_of(_home().state, car.id)):
			return
		car.id = traffic.new_id()


# What they might walk up to and wait beside, the best first: where we serve, then what drivers see from the road, then the fridge itself.
func stands() -> Array:
	var state := _home().state
	var built: Array = state.builds.keys().filter(func(id): return state.builds[id].left <= 0)
	var out: Array = Dishes.serving_spots(state)
	for what: String in [Tills.BOX, "sign", "fridge"]:
		out.append_array(built.filter(func(id): return state.builds[id].what == what and not id in out))
	return out


# They're there now.
func waiting(shopper: Dictionary) -> void:
	_until_ask = 0.0
	if has_been(_home().state):
		return
	_home().change({"do": "farmer", "farmer": {"id": shopper.id}, "name": RestTalk.name_of(_home().state, shopper.id)})


func lines() -> Array:
	return [
		{"who": "them", "mood": "happy", "says": "G'day! I'm {name}. We've got the farm up the road."},
		{"who": "them", "mood": "plain", "says": "Good to see someone at this old place again. And you've got a fridge going, so I won't be wasting these."},
		{"who": "them", "mood": "happy", "says": "Lettuces, tomatoes and radishes, picked this morning. We've grown too many, and there's a good few salads in that lot."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "That's really kind. Thank you!", "does": "take_produce", "then": [
				{"who": "them", "mood": "happy", "says": "No worries. It'll keep you going till your own come up."}]},
			{"mood": "surprised", "says": "What do we owe you?", "does": "take_produce", "then": [
				{"who": "them", "mood": "laugh", "says": "Not a cent. Just this once, mind. After that you're growing your own!"}]}]},
	]


func gives() -> Dictionary:
	var many := mini(EACH + MORE * maxi(_home().connected().size() - 1, 0), MOST)
	var out := {}
	for item: String in BRINGS:
		out[item] = many
	return out


# Into the hands of whoever took it, then any storage at the stop with room.
func give(by: String, id: int) -> String:
	var home := _home()
	if id == 0 or waiting_id(home.state) != id or home.traffic.shopper(id).get("chatting", "") != by:
		return GONE
	var goods := gives()
	var pockets := Pockets.new(home, by)
	pockets.reach_everywhere()
	if not pockets.give(goods):
		return home.no_room()
	pockets.keep()
	home.change({"do": "farmer", "farmer": {"been": true}, "by": by, "gives": goods})
	return ""
