class_name Voices
extends RefCounted

# Who says what, on the host. What anyone says over their head is picked here (one_of): one that's true right now (TrueNow)
# and that nobody's said lately (Said). Only the farmer's errand and what people let on about the mine and scrap aren't: those keep
# their own time (Farmer, Passerby), and Nadine only says her own (NadineLines). It's also where people talk without being asked: a customer passing by, staff at their
# work, two people waiting beside each other, and the townsfolk. Only ever near one of us who's up to hear it.

# Real seconds between customers' comments, staff's, chats between two people, and what's said in town, from and to.
const PASSING := Vector2(130.0, 210.0)
const STAFF := Vector2(200.0, 320.0)
const OVERHEARD := Vector2(240.0, 400.0)
const IN_TOWN := Vector2(35.0, 60.0)
# With nobody to say it, it's looked for again this soon.
const LOOKS_EVERY := 2.0
# How near one of us has to be to hear each, in tiles, and how near each other two people chatting are.
const HEARS := 6.0
const HEARS_IN_TOWN := 5.5
const TOGETHER := 3.2
# Nobody speaks again this soon after their last words, so there's time to read them.
const BREATH := 7.0
# Two chatting who get this far apart have stopped.
const APART := 5.0
# How long each line of a chat between two people is up before the next.
const REPLIES_AFTER := 4.2
const QUIET := 2
const BUSY := 6
# What each customer's doing, as TrueNow has it. Anyone doing something else is left in peace.
const DOINGS := {"in": "arriving", "shopping": "shopping", "to_queue": "queueing", "queued": "queueing", "to_wait": "waiting", "awaiting": "waiting", "sitting": "sitting", "eating": "eating", "back": "leaving"}
# Standing or sitting still for long enough to have a chat.
const SETTLED := ["queued", "awaiting", "sitting"]
const FOLK := "town:folk%d"
# What each pair in Townsfolk.PAIRS is to each other, by the one who leads.
const PAIR_ARE := {0: "couple", 2: "mates"}

var _land: WeakRef
var _luck := RandomNumberGenerator.new()
var _until := {"passing": 60.0, "staff": 90.0, "overheard": 120.0, "town": 8.0}
# {who: the cook clock when they last said something}
var _spoke := {}
# The chat going on between two people: {who: [id, id], lines, next, left}, or {}.
var _chat := {}
# {who: {day, weather, legs}}, as TownFolk has them, for each of the townsfolk who's nobody's follower.
var _plans := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_luck.randomize()


func _home() -> Homestead:
	return _land.get_ref()


# One of these lines that's true, and now it's been said. "" with none. lines are as Said.choose takes them, and are is what's true
# (TrueNow.facts), or an Array of those for a line that has to be true for more than one of them.
func one_of(lines: Variant, are: Variant = {}, or_else: Variant = null) -> String:
	var line: Variant = pick(lines, are, or_else)
	return line if line is String else ""


# The same for a whole piece: whatever it is, or null.
func pick(lines: Variant, are: Variant = {}, or_else: Variant = null) -> Variant:
	var state := _home().state
	var line: Variant = Said.choose(state.get("said", {}), Said.now(state), lines, are if are is Array else [are], _luck, or_else)
	if line != null:
		_home().change({"do": "said", "lines": [Said.key_of(line)], "at": Said.now(state)})
	return line


# Over their head: a customer's or staff member's id, or one of the town's.
func say(who: Variant, words: String) -> void:
	if words == "":
		return
	_spoke[who] = _clock()
	_home().change({"do": "says", "id": who, "words": words})


# What's true for a customer, later game hours from now.
func facts_of(shopper: Dictionary, later := 0.0) -> Dictionary:
	var home := _home()
	return TrueNow.facts(home.state, shopper.at, how_busy() + [home.traffic.kind_of(shopper), home.traffic.car_kind(shopper), _doing(shopper), "back" if _has_been(shopper) else "first"] \
		+ _more_about(shopper), Town.STOP, later)


func _more_about(shopper: Dictionary) -> Array:
	var out := []
	if Kinds.is_old(shopper.id, _home().traffic.kind_of(shopper)):
		out.append("old")
	if shopper.has("awaits") or shopper.get("ordered", "") != "" or Dishes.is_dish(shopper.get("item", "")):
		out.append("food")
	return out


# Settled the first time it's asked, as whoever we get to know today is still new here till they've gone.
func _has_been(shopper: Dictionary) -> bool:
	if not shopper.has("has_been"):
		var state := _home().state
		shopper.has_been = not FamiliarFaces.of(state, shopper.id).is_empty() or state.get("known", {}).has(shopper.id) or state.get("regulars", {}).has(shopper.id)
	return shopper.has_been


# And for as long as a talk goes on.
func talk_facts(shopper: Dictionary) -> Array:
	return [facts_of(shopper), facts_of(shopper, TrueNow.TALKS_FOR)]


# What's true at a spot at the stop, for nobody in particular.
func facts_at(at: Variant) -> Dictionary:
	return TrueNow.facts(_home().state, at, how_busy())


func step(seconds: float) -> void:
	if not _chat.is_empty():
		_carry_on(seconds)
	for what: String in _until:
		_until[what] -= seconds
	if _until.passing <= 0.0:
		_until.passing = _wait(PASSING) if _comment() else LOOKS_EVERY
	if _until.staff <= 0.0:
		_until.staff = _wait(STAFF) if _staff_comment() else LOOKS_EVERY
	if _until.overheard <= 0.0 and _chat.is_empty():
		_until.overheard = _wait(OVERHEARD) if _start_chat() else LOOKS_EVERY
	if _until.town <= 0.0:
		_until.town = _wait(IN_TOWN) if _in_town() else LOOKS_EVERY


# What Wal says as his cab sets off with this many of us in it. to is Town.IN_TOWN, Mine.IN_MINE or "" for home.
func from_wal(to: String, riders: int) -> String:
	var where: String = {Town.IN_TOWN: "to_town", Mine.IN_MINE: "to_mine"}.get(to, "to_home")
	return one_of(CabLines.WAL, TrueNow.facts(_home().state, null, [where, "crew" if riders > 1 else "alone"], "cab"))


# Someone near one of us, with a word about whatever comes to mind.
func _comment() -> bool:
	var near := _customers(DOINGS.keys())
	if near.is_empty():
		return false
	var one: Dictionary = near[_luck.randi() % near.size()]
	say(one.id, one_of(CustomerLines.PASSING, facts_of(one)))
	return true


func _staff_comment() -> bool:
	var home := _home()
	var near := home.staff.walkers.filter(func(one): return one.doing != "gone" and may_speak(one.id) and _is_heard(one.at))
	if near.is_empty():
		return false
	var one: Dictionary = near[_luck.randi() % near.size()]
	say(one.id, one_of(StaffLines.WORKING, _facts_of_staff(one)))
	return true


func _facts_of_staff(walker: Dictionary) -> Dictionary:
	var state := _home().state
	var doing := Doings._busy_with(state, state.staff.get(walker.name, {}), walker)
	doing = "cooking" if doing.begins_with("make ") else {"bringing": "serving", "telling": "serving", "seeds": "", "storing": "picking", "filling": "", "table": "nothing", "": "nothing"}.get(doing, doing)
	return TrueNow.facts(state, walker.at, how_busy() + [doing])


# Two people beside each other get talking: customers, or else staff.
func _start_chat() -> bool:
	var home := _home()
	var two := _two_of(_customers(SETTLED))
	var lines: Dictionary = CustomerLines.CHATS
	var are := []
	if not two.is_empty():
		are = two.map(facts_of)
	else:
		two = _two_of(home.staff.walkers.filter(func(one): return one.doing != "gone" and may_speak(one.id) and _is_heard(one.at)))
		if two.is_empty():
			return false
		lines = StaffLines.CHATS
		are = two.map(_facts_of_staff)
	return _begin(two.map(func(one): return one.id), pick(lines, are))


# The first two of these who are near enough to each other to chat, or [].
func _two_of(near: Array) -> Array:
	for i in near.size():
		for j in range(i + 1, near.size()):
			if near[i].at.distance_to(near[j].at) <= TOGETHER:
				return [near[i], near[j]]
	return []


func _begin(who: Array, lines: Variant) -> bool:
	if lines == null:
		return false
	_chat = {"who": who, "lines": lines, "next": 0, "left": 0.0}
	_carry_on(0.0)
	return true


# The next line of the chat, each in turn. If either's got up, gone, walked off or started talking to one of us, that's the end of it.
func _carry_on(seconds: float) -> void:
	_chat.left -= seconds
	if _chat.left > 0.0:
		return
	if _chat.next >= _chat.lines.size() or not _are_still_there():
		_chat = {}
		return
	say(_chat.who[_chat.next % 2], _chat.lines[_chat.next])
	_chat.next += 1
	_chat.left = REPLIES_AFTER


func _are_still_there() -> bool:
	# The town's own always finish.
	if _chat.who[0] is String:
		return true
	var home := _home()
	var two := []
	for who: int in _chat.who:
		var shopper := home.traffic.shopper(who)
		two.append_array([shopper] if not shopper.is_empty() else home.staff.walkers.filter(func(one): return one.id == who))
		if two.is_empty() or not shopper.is_empty() and (not shopper.doing in SETTLED or shopper.get("chatting", "") != "") or two[-1].doing == "gone":
			return false
	return two.size() == 2 and two[0].at.distance_to(two[1].at) <= APART


# One of the townsfolk near one of us, or a pair who've stopped for a chat.
func _in_town() -> bool:
	var home := _home()
	var state := home.state
	var here := home.connected().filter(func(name): return Homestead.where_of(state, name) == Town.IN_TOWN and home.has_spot(name)) \
		.map(func(name): return Town.to_local(home.spot_of(name)))
	if here.is_empty() or not _chat.is_empty():
		return false
	var near := []
	for who in Townsfolk.HOW_MANY:
		var pose := Townsfolk.pose(who, _day_of(Townsfolk.lead_of(who)), fposmod(state.hour, 24.0))
		if not pose.is_away and may_speak(FOLK % who) and here.any(func(at): return at.distance_to(pose.at) <= HEARS_IN_TOWN and Town.shop_at(at) == Town.shop_at(pose.at)):
			near.append({"who": who, "at": pose.at, "is_walking": pose.is_walking, "is_sitting": pose.high >= 0.0})
	if near.is_empty():
		return false
	var one: Dictionary = near[_luck.randi() % near.size()]
	var lead := Townsfolk.lead_of(one.who)
	var are := TrueNow.facts(state, one.at, [Townsfolk.kind_of(one.who), PAIR_ARE.get(lead, ""), "sitting" if one.is_sitting else ""], Town.IN_TOWN)
	if Townsfolk.PAIRS.has(lead) and not one.is_walking and _luck.randf() < 0.7:
		return _begin([FOLK % lead, FOLK % Townsfolk.PAIRS[lead]], pick(TownTalk.CHATS, are))
	say(FOLK % one.who, one_of(TownTalk.FOLK, are))
	return true


func _day_of(lead: int) -> Array:
	var state := _home().state
	# After midnight the shops have long shut, and there's nobody about.
	var weather := [state.day, state.number, Weather.forced_in(state)]
	var plan: Dictionary = _plans.get(lead, {})
	if plan.is_empty() or plan.weather != weather:
		plan = {"weather": weather.duplicate(true), "legs": Townsfolk.day_of(lead, state.day, state.number, weather[2])}
		_plans[lead] = plan
	return plan.legs


# Customers at one of these who one of us would hear, but for anyone going off without what they came for.
func _customers(doings: Array) -> Array:
	return _home().traffic.shoppers.filter(func(one):
		return one.doing in doings and one.get("chatting", "") == "" and not one.get("farmer", false) and not one.has("passerby") and not one.has("nadine") and not one.get("put_off", false) and _is_happy(one) and may_speak(one.id) and _is_heard(one.at))


# On the way out, only someone who got something out of stopping says how good it was.
func _is_happy(shopper: Dictionary) -> bool:
	return shopper.doing != "back" or shopper.get("bought", false) or shopper.get("sat", 0.0) > 0.0


func _doing(shopper: Dictionary) -> String:
	if shopper.doing == "sitting":
		return "waiting" if shopper.has("awaits") else "eating" if shopper.get("eats", false) else "sitting"
	return DOINGS.get(shopper.doing, "")


# "busy" or "quiet", in an Array, or neither.
func how_busy() -> Array:
	var many := _home().traffic.shoppers.filter(func(one): return one.doing != "gone").size()
	return ["busy"] if many >= BUSY else ["quiet"] if many <= QUIET else []


# Not right after their last words, or while they're chatting to someone.
func may_speak(who: Variant) -> bool:
	return not who in _chat.get("who", []) and _clock() - _spoke.get(who, -INF) >= BREATH


func _is_heard(at: Vector2) -> bool:
	var home := _home()
	return home.people_here().any(func(name):
		var person: Dictionary = home.state.people[name]
		return home.has_spot(name) and not person.get("asleep", false) and not Rescue.is_out(person) and home.spot_of(name).distance_to(at) <= HEARS)


func _wait(between: Vector2) -> float:
	return _luck.randf_range(between.x, between.y)


func _clock() -> float:
	return _home().state.get("cook_clock", 0.0)
