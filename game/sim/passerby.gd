class_name Passerby
extends RefCounted

# Passersby nudging the stop along towards metal: out to the old mine, then to research Copper, then to a scrap bay. Each of the first two starts
# with someone pulling in for a proper chat, as the farmer does (Farmer), so it's noticed. After that it's only a line now and then from a
# customer who's near one of us, gently at first, more often once it's been a while, then hardly at all: a stop that wants nothing to do with metal
# is left alone, mostly. A nudge stops as soon as it's been done.
#
# state.passerby is {} with nothing to nudge about, {done: true} for good once a scrap bay's stood, or {about, since, tries, met, last, many, said, id}:
#   about: MINE, SCRAP or BAY, and since the day that began.
#   tries: how many have set off for a chat, one a day at most, and met the day the chat was over with or given up on, or 0.
#   last: the day of the last visit or line, many how many lines that day, and said the ones used, so none comes round again before the rest.
#   id: who's here waiting to be talked to, or 0. Nobody still is when a save's opened.

const MINE := "mine"
const SCRAP := "scrap"
const BAY := "bay"
const FROM_CHAPTER := 2
# Days from when each could start till it does.
const AFTER := {MINE: 3, SCRAP: 2, BAY: 2}
# After this many nobody talked to, or with nowhere to pull in, it's only lines.
const TRIES := 2
const KIND := "ute"
# Real seconds they wait to be talked to, and between calling out.
const WAITS := 150.0
const ASKS_EVERY := 25.0
# What they call out, turn about.
const ASKS := {
	MINE: ["Anyone here been out to the old mine?", "Anyone got a minute?"],
	SCRAP: ["Anywhere here to drop off some good scrap?", "Anyone got a minute?"],
}
# How often a customer says something: from this many days after the chat, a day in every so many, and how many times on it.
const PACE := [[0, 2, 1], [4, 1, 1], [10, 1, 2], [EASES, 3, 1]]
# Lines are blunter from this many days after the chat.
const BLUNT_FROM := 6
# And from this many on they've heard it, so it's all of them mixed, and seldom.
const EASES := 14
# The hour of a day's first line, and how many hours between two.
const FIRST := Vector2(8.0, 13.0)
const APART := Vector2(3.0, 6.0)
# Customers standing or sitting about, so there's time to read it.
const STILL: Array[String] = ["shopping", "at_box", "queued", "awaiting", "eating", "sitting"]
const LOOKS_EVERY := 1.0

# What customers say. One with free is only for while the first cab to the mine is, and one with named only for once Copper can be
# researched, as till then nobody knows what's in it.
const LINES := {
	MINE: [
		{"says": "There's an old copper mine out at Hollow Hill, you know. Shut for decades."},
		{"says": "Ever been out to Hollow Hill? There's an old mine there."},
		{"says": "Wal's cab goes out to that old mine. Might be worth a look."},
		{"says": "I hear Wal does the first cab out to the old mine for free.", "free": true},
	],
	SCRAP: [
		{"says": "Don't suppose there's anywhere here to drop off scrap metal?"},
		{"says": "I've got some good copper pipe in the back. Shame to tip it."},
		{"says": "Anyone round here take old metal? It's too good for the tip."},
		{"says": "If you had a scrap bay, I'd leave you all my old copper.", "named": true},
	],
	BAY: [
		{"says": "I hear you've been looking into copper. Where do I leave my scrap?"},
		{"says": "Build a scrap bay and I'll drop my old metal off next time."},
	],
}
const BLUNT := {
	MINE: [
		{"says": "You still haven't been out to the old mine? Grab a cab and have a look."},
		{"says": "First cab out to Hollow Hill's free. I'd be ringing Wal today.", "free": true},
		{"says": "If I lived this close to a copper mine, I'd have been out there by now."},
		{"says": "Get Wal to show you the old mine. He loves talking about it."},
	],
	SCRAP: [
		{"says": "Still nowhere to leave scrap? You should look into copper."},
		{"says": "I tipped a whole load of good copper last week. You could've had it."},
		{"says": "You could melt old copper down for better tools. Worth looking into."},
		{"says": "Research copper and build a scrap bay. You'd have better tools in no time.", "named": true},
	],
}

var _land: WeakRef
var _luck := RandomNumberGenerator.new()
var _until := LOOKS_EVERY
var _until_ask := 0.0
var _asked := 0
# The day the next line's hour was picked for, and that hour.
var _day := 0
var _next_hour := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_luck.randomize()


func _home() -> Homestead:
	return _land.get_ref()


# On opening a save. One from before there were any starts counting its days from now.
static func fill_in(state: Dictionary) -> void:
	var was: Variant = state.get("passerby")
	state.passerby = {}
	if not was is Dictionary:
		return
	if was.get("done") is bool and was.done:
		state.passerby = {"done": true}
	elif was.get("about") is String and AFTER.has(was.about) and ["since", "tries", "met", "last", "many"].all(func(field: String) -> bool: return was.get(field) is int):
		state.passerby = was.duplicate(true)
		state.passerby.id = 0
		if not was.get("said") is Array:
			state.passerby.said = []


# Who's here waiting to be talked to, or 0.
static func waiting_id(state: Dictionary) -> int:
	return state.get("passerby", {}).get("id", 0)


# What the stop wants nudging about now, or "". Not in the first-days guide, but for its last step, which is only waiting for a crop.
static func wants(state: Dictionary) -> String:
	if not Unlocks.is_on(state) or int(state.get("chapter", 1)) < FROM_CHAPTER or state.get("passerby", {}).get("done", false):
		return ""
	if Tutorial.is_on(state) and Tutorial.step_of(state) < Tutorial.STEPS.size():
		return ""
	# One on its way is as good as one that's there.
	if state.builds.values().any(func(build: Dictionary) -> bool: return build.get("what", "") == Scrap.BAY):
		return ""
	if state.nodes.has(NextSteps.COPPER):
		return BAY
	return SCRAP if MineState.has_heard(state) else MINE


# Once a step on the host.
func step(seconds: float) -> void:
	_until -= seconds
	if _until > 0.0:
		return
	_until = LOOKS_EVERY
	var home := _home()
	var state := home.state
	if waiting_id(state) != 0:
		_wait_with(home.traffic.shopper(waiting_id(state)))
		return
	var it: Dictionary = state.get("passerby", {})
	if it.get("done", false):
		return
	if Unlocks.is_on(state) and state.builds.values().any(func(build: Dictionary) -> bool: return Scrap.is_bay(build)):
		home.change({"do": "passerby", "passerby": {"done": true}})
		return
	var about := wants(state)
	if about != it.get("about", ""):
		var fresh := {"about": about, "since": state.day, "tries": 0, "met": 0, "last": 0, "many": 0, "said": [], "id": 0}
		home.change({"do": "passerby", "passerby": {} if about == "" else fresh})
		return
	if about == "" or state.day < it.since + AFTER[about]:
		return
	if about == MINE and _is_someone_going():
		return
	if ASKS.has(about) and it.met == 0:
		if it.last == state.day:
			return
		if it.tries >= TRIES:
			_keep({"met": state.day})
		else:
			_send(about)
	else:
		_chatter(it)


# In a cab on the way out to the mine, or there already.
func _is_someone_going() -> bool:
	var state := _home().state
	var cab := Taxi.cab_of(state, "out")
	return not cab.is_empty() and Taxi.goes_to(cab) == Mine.IN_MINE or not Taxi.who_is_at(state, Mine.IN_MINE).is_empty()


func _keep(fields: Dictionary, news := {}) -> void:
	_home().change({"do": "passerby", "passerby": _home().state.passerby.merged(fields, true)}.merged(news))


# Someone pulling in for a chat, while one of us is here and up to have it.
func _send(about: String) -> void:
	var home := _home()
	if not Farmer.is_about(home.state.hour) or _awake().is_empty() or home.traffic.vehicles.any(func(one): return one.has("applying")):
		return
	_keep({"tries": home.state.passerby.tries + 1, "last": home.state.day})
	var stands := home.farmer.stands()
	if stands.is_empty():
		return
	var car := home.traffic.add(true, KIND)
	car.merge({"applying": stands[0], "passerby": about, "rests": false, "wants": []}, true)
	home.staff._be_new(car)


# They're there now.
func waiting(shopper: Dictionary) -> void:
	var home := _home()
	var it: Dictionary = home.state.get("passerby", {})
	# It's been done while they were driving.
	if wants(home.state) != shopper.passerby or it.get("about", "") != shopper.passerby:
		home.traffic.head_back(shopper)
		return
	_until_ask = 0.0
	_asked = 0
	_keep({"id": shopper.id}, {"name": RestTalk.name_of(home.state, shopper.id)})


func _wait_with(shopper: Dictionary) -> void:
	var state := _home().state
	if shopper.is_empty() or shopper.doing != "applying":
		_keep({"id": 0, "met": state.day if state.passerby.met == 0 and state.passerby.tries >= TRIES else state.passerby.met})
	elif shopper.get("chatting", "") == "" and state.passerby.met == 0:
		_until_ask -= LOOKS_EVERY
		if _until_ask <= 0.0:
			_until_ask = ASKS_EVERY
			var asks: Array = ASKS[state.passerby.about]
			_home().change({"do": "says", "id": shopper.id, "words": asks[_asked % asks.size()]})
			_asked += 1


# One of us is talking to them: gives what's said.
func talk(shopper: Dictionary) -> Array:
	_keep({"met": _home().state.day})
	return lines(_home().state, shopper.passerby)


static func lines(state: Dictionary, about: String) -> Array:
	if about == MINE:
		return [
			{"who": "them", "mood": "happy", "says": "G'day, I'm {name}. Have you been out to the old mine yet?"},
			{"who": "them", "mood": "thinking", "says": "It's at Hollow Hill. They used to dig copper there, but it's been shut for decades."},
			{"who": "me", "choices": [
				{"mood": "surprised", "says": "There's a mine out here?", "then": [
					{"who": "them", "mood": "laugh", "says": "Too right. It's not far, either."}]},
				{"mood": "thinking", "says": "Is there anything left in it?", "then": [
					{"who": "them", "mood": "thinking", "says": "Couldn't tell you. Wal would know. He drives the cab."}]}]},
			{"who": "them", "mood": "happy", "says": "Ring Wal's Cabs on your phone and he'll take you out there. %s" % ("The first ride's free." if _is_free(state) else "He knows all about it.")},
			{"who": "them", "mood": "happy", "says": "Worth a look, I reckon. See you round!"},
		]
	return [
		{"who": "them", "mood": "happy", "says": "G'day, I'm {name}. Is there anywhere here I can drop off some scrap?"},
		{"who": "them", "mood": "plain", "says": "It's good stuff, old copper pipe mostly. Seems a shame to tip it."},
		{"who": "me", "choices": [
			{"mood": "unsure", "says": "Not yet, sorry.", "then": [
				{"who": "them", "mood": "plain", "says": "No worries. Plenty of us would leave it here if you had a spot."}]},
			{"mood": "thinking", "says": "What would we do with it?", "then": [
				{"who": "them", "mood": "happy", "says": "Melt it down! You'd get better tools out of it."}]}]},
		{"who": "them", "mood": "thinking", "says": "You should research copper. Then you could build a scrap bay, and we'd all drop our old metal there." if _is_named(state) \
			else "You should look into copper, once your research gets that far. It'd be worth it."},
		{"who": "them", "mood": "happy", "says": "I'll hang on to this lot for now. See you round!"},
	]


static func _is_free(state: Dictionary) -> bool:
	return Taxi.fare(state, Mine.IN_MINE) == 0


# Whether what's in Copper shows on the Research page.
static func _is_named(state: Dictionary) -> bool:
	return not Unlocks.is_secret(state, NextSteps.COPPER, {})


# A line from a customer near one of us, if today's still got one in it.
func _chatter(it: Dictionary) -> void:
	var home := _home()
	var state := home.state
	if _day != state.day:
		_day = state.day
		_next_hour = _luck.randf_range(FIRST.x, FIRST.y)
	# A chat's enough for one day.
	if state.hour < _next_hour or it.met == state.day:
		return
	# Nobody hurries them over the bay.
	var days: int = state.day - (it.met if it.met > 0 else it.since)
	if it.met == 0 and days < EASES:
		days = 0
	var pace: Array = PACE.filter(func(one: Array) -> bool: return days >= one[0])[-1]
	if it.last == state.day and it.many >= pace[2] or it.last != state.day and state.day - it.last < pace[1]:
		return
	var who := _someone_near()
	if who == 0:
		return
	var said: Array = it.said.duplicate()
	var words := _line(it.about, days, said)
	var many: int = it.many + 1 if it.last == state.day else 1
	_next_hour = state.hour + _luck.randf_range(APART.x, APART.y)
	home.change({"do": "says", "id": who, "words": words})
	_keep({"last": state.day, "many": many, "said": said})


# One that hasn't been said, or with all of them said, any but the last. It goes in said.
func _line(about: String, days: int, said: Array) -> String:
	var state := _home().state
	var blunt: Array = BLUNT.get(about, [])
	var all: Array = LINES[about] + blunt if days >= EASES else blunt if days >= BLUNT_FROM and not blunt.is_empty() else LINES[about]
	var fitting := all.filter(func(one: Dictionary) -> bool: return (not one.has("free") or _is_free(state)) and (not one.has("named") or _is_named(state))) \
		.map(func(one: Dictionary) -> String: return one.says)
	var left := fitting.filter(func(says: String) -> bool: return not says in said)
	if left.is_empty():
		said.assign(said.slice(-1))
		left = fitting.filter(func(says: String) -> bool: return not says in said)
	var words: String = left[_luck.randi() % left.size()]
	said.append(words)
	return words


# Any customer with a moment who one of us would hear, or 0.
func _someone_near() -> int:
	var home := _home()
	var awake := _awake()
	for shopper in home.traffic.shoppers:
		if shopper.doing in STILL and shopper.get("chatting", "") == "" and not shopper.get("put_off", false) and not shopper.has("nadine") \
				and awake.any(func(name: String) -> bool: return home._spots.get(name, Vector2.INF).distance_to(shopper.at) <= RestTalk.HEARS_WITHIN):
			return shopper.id
	return 0


# Who's at the stop and up.
func _awake() -> Array:
	var home := _home()
	return home.people_here().filter(func(name: String) -> bool: return not home.state.people[name].get("asleep", false) and home.state.people[name].get("out", {}).is_empty())
