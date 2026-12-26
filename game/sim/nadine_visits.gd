class_name NadineVisits
extends RefCounted

# Nadine turning up, on the host. She takes the place of a customer who was coming for food (take), as whoever comes back does (Regulars), so the
# stop earns what it would have. She buys what they'd have had, then waits by her truck to be talked to. The rules are in Nadine, and her words
# in NadineLines.

# Real seconds she waits by her truck: with something to tell, with nothing, and to tell the last of it.
const WAITS := 240.0
const STOPS_FOR := 90.0
const WAITS_TO_END := 480.0
# And a little longer than this at least, once somebody's done talking to her.
const LINGERS := 10.0
# As long as she'll stand there for one talk, with the page to read in the middle of the last.
const LONGEST_CHAT := 300.0
# The hours she'd set out for the stop in, so nobody's called away to bed. The last of it wants more of the day left.
const COMES := Vector2(6.0, 20.0)
const ENDS_BY := 17.0
# A step waits this long, in real seconds, for friends to turn up, unless half of who's been on lately already have.
const FRIENDS_HAVE := 900.0
# With nowhere for her truck, or nothing left for her, she tries again this many hours later.
const NOT_AGAIN := 3.0
# How long the last of it is kept for whoever isn't near yet.
const HOLDS := 60.0
const HOLDING := "She's waiting for everyone. It won't be long."
const BUSY_EATING := "Let her get her food first."
const ON_HER_WAY := "Give her a minute. She'll be by her truck."
const IS_OFF := "She's off. She'll be back."
# Once it's all told she comes this many hours further apart, or her few lines would wear out.
const RESTS := 48.0
const LOOKS_EVERY := 1.0
# How far away a seat still counts as one she could have used.
const SEAT_WITHIN := 20.0

# Stands in for luck in which line she says between visits, when it isn't under 0.
var line_roll := -1

var _land: WeakRef
var _luck := RandomNumberGenerator.new()
var _until := LOOKS_EVERY
# How long since she came to tell the last of it, or -1 when she hasn't.
var _held := -1.0
# How long she's still got by her truck.
var _stays := 0.0
# How long somebody's been playing, without a gap.
var _open_for := 0.0
# Whether the last step was told this visit.
var _is_told := false
# What the talk she's in is, from talk: {who, step, lines: those that say they've been told, near: the ids of who was there as it began}, or {}.
var _telling := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_luck.randomize()


func _home() -> Homestead:
	return _land.get_ref()


func _keep(fields: Dictionary, news := {}) -> void:
	_home().change({"do": "nadine", "set": fields}.merged(news))


# A car's on its way for something to eat, and could_buy gives what it could have here now. If she's due and there's room for her truck, it's her
# instead. Whether it is.
func take(car: Dictionary, could_buy: Callable) -> bool:
	var home := _home()
	var state := home.state
	var it := Nadine.of(state)
	if state.day < Nadine.FROM_DAY or it.due > FamiliarFaces.hours(state) or not Nadine.is_new_day(state) or it.done == 0 and not Nadine.has_sold_ours(state) or awake().is_empty() \
			or home.traffic.vehicles.any(func(one): return one.id == Nadine.ID) or not car.get("hungry", []).is_empty() and not home.traffic.has_hungry_room():
		return false
	var on := home.comers.connected()
	if it.done < Nadine.LAST and _open_for < FRIENDS_HAVE and not Nadine.is_solo(state) and not Nadine.are_half_on(state, on):
		return false
	var hour := fposmod(state.hour, 24.0)
	if hour < COMES.x or hour >= COMES.y or hour >= ENDS_BY and it.done == Nadine.LAST - 1 and Nadine.may_end(state, on):
		return false
	var food: Array = could_buy.call().filter(func(item): return Trades.of_item(item) != "")
	if food.is_empty() or not home.traffic.has_room_for(car, Nadine.VEHICLE, food):
		return false
	car.merge({"id": Nadine.ID, "kind": Nadine.VEHICLE, "nadine": true}, true)
	if car.get("hungry", []).is_empty():
		car.wants = food
	else:
		car.hungry = food
	_keep({"due": FamiliarFaces.hours(state) + NOT_AGAIN})
	return true


# Up, and at the stop.
func awake() -> Array:
	var home := _home()
	return home.people_here().filter(func(name): return not home.state.people[name].get("asleep", false) and home.state.people[name].get("out", {}).is_empty())


func near(at: Vector2) -> Array:
	return awake().filter(func(name): return _home()._spots.get(name, Vector2.INF).distance_to(at) <= RestTalk.HEARS_WITHIN)


# Once a step.
func step(seconds: float) -> void:
	if _held >= 0.0:
		_held += seconds
	_stays = maxf(_stays - seconds, 0.0)
	_open_for = 0.0 if _home().connected().is_empty() else _open_for + seconds
	_until -= seconds
	if _until > 0.0:
		return
	_until = LOOKS_EVERY
	var it := Nadine.of(_home().state)
	if it.here:
		var shopper := _home().traffic.shopper(Nadine.ID)
		if shopper.is_empty() or shopper.doing in ["back", "gone"]:
			gone()


# She's off, or the day's over.
func gone() -> void:
	if Nadine.of(_home().state).here:
		_keep({"here": false, "ready": 0})
	_held = -1.0
	_stays = 0.0
	_is_told = false
	_telling = {}


# Someone's driving on for want of anywhere to park. With nothing to tell, she makes room.
func make_room() -> void:
	var shopper := _home().traffic.shopper(Nadine.ID)
	if not shopper.is_empty() and shopper.doing == "applying" and shopper.get("chatting", "") == "" and not _has_news():
		shopper.wait = 0.0


# She's paid for something, so now there's something to talk about. Whatever comes of it, she's back in a few days, and a step nobody heard is
# still to tell.
func paid(shopper: Dictionary) -> void:
	var home := _home()
	var state := home.state
	var it := Nadine.of(state)
	if it.here:
		return
	var step_now: int = it.done + 1 if it.done < Nadine.LAST else 0
	var fields := {"here": true, "due": FamiliarFaces.due_in(state, _luck) + (RESTS if it.done >= Nadine.LAST else 0.0)}
	if step_now == Nadine.LAST and not Nadine.may_end(state, home.comers.connected()):
		step_now = 0
	elif step_now in Nadine.NEEDS_OURS:
		shopper.told_of = had(shopper, it.tries >= Nadine.TRIES)
		if shopper.told_of.is_empty():
			step_now = 0
			fields.tries = it.tries + 1
	fields.ready = step_now
	_keep(fields)
	if step_now == 0:
		home.change({"do": "says", "id": Nadine.ID, "words": _between()})


# One she didn't say last time, which is kept.
func _between() -> String:
	var state := _home().state
	var it := Nadine.of(state)
	# Having just told them what Wilf did, she wouldn't say there's no news.
	var done: int = it.done - 1 if _is_told and it.done == NadineLines.DOOR else it.done
	var all := NadineLines.between(done, Nadine.is_solo(state)).filter(func(says): return says != it.said)
	var out: String = all[(line_roll if line_roll >= 0 else _luck.randi()) % all.size()]
	_keep({"said": out})
	return out


# What she had and whose, as state.nadine.took has it: a player's own work, or else a player's bread or crop in it, and with any_will_do what staff
# made, or a crop with nobody's name on it. {} for nothing she can put a name to. Between two players, it's whoever a driver named longest ago.
func had(shopper: Dictionary, any_will_do: bool) -> Dictionary:
	var home := _home()
	var state := home.state
	var all: Array = shopper.get("had", []).filter(func(one): return Whose.name_of(state, one.by) != "" and Trades.of_item(one.item) != "")
	var ours := all.filter(func(one): return not Whose.is_staff(one.by))
	for hows: Array in [["made", "grew"], ["baked_in", "grew_in"]]:
		var some := ours.filter(func(one): return one.how in hows)
		if not some.is_empty():
			var by: String = home.thanks.longest_ago(some.map(func(one): return one.by))
			return _took(shopper, some.filter(func(one): return one.by == by)[0])
	if any_will_do:
		var staffs := all.filter(func(one): return one.how in ["made", "grew"])
		if not staffs.is_empty():
			return _took(shopper, staffs[0])
		for item: String in shopper.get("got", []):
			if Trades.of_item(item) == Trades.GROWER:
				return {"item": item, "by": "", "name": "", "how": "grew", "what": item, "grade": 0, "many": shopper.get("many", 1)}
	return {}


func _took(shopper: Dictionary, one: Dictionary) -> Dictionary:
	var is_part: bool = one.how.ends_with("_in")
	var food: Array = shopper.get("got", []).filter(func(item): return Trades.of_item(item) != "")
	var item: String = food[0] if is_part and not food.is_empty() else one.item
	return {"item": item, "by": one.by, "name": Nadine.called(_home().state, one.by), "how": "grew" if one.how.begins_with("grew") else "made", "what": one.item, "grade": one.get("grade", 0), "many": one.many}


# She's by her truck now: how long for. With the last of it to tell, everyone's told she's there.
func stands() -> float:
	if Nadine.of(_home().state).ready == Nadine.LAST:
		_held = 0.0
		_keep({}, {"calls": true})
	_stays = WAITS_TO_END if _held >= 0.0 else WAITS if _has_news() else STOPS_FOR
	return _stays


# Whether she's anything to tell anyone at the stop.
func _has_news() -> bool:
	var state := _home().state
	return awake().any(func(name): return Nadine.has_news_for(state, Whose.id_of(state, name)))


# Why she can't be talked to yet, or "".
func why_not(shopper: Dictionary) -> String:
	var it := Nadine.of(_home().state)
	if shopper.has("stood") and shopper.doing != "applying":
		return IS_OFF
	if not it.here:
		return BUSY_EATING
	if not shopper.doing in ["sitting", "applying"] or it.ready == Nadine.LAST and _held < 0.0:
		return ON_HER_WAY
	if it.ready == Nadine.LAST and _held < HOLDS:
		var by_her := near(shopper.at)
		if not _home().connected().all(func(name): return name in by_her or _home().state.people[name].get("asleep", false)):
			return HOLDING
	return ""


# Name's talking to her: what's said, with everything but {me} and {place} filled in. What anyone near missed comes first, and whoever only heard
# the last step told to someone else can ask her about it.
func talk(name: String, shopper: Dictionary) -> Array:
	var state := _home().state
	var it := Nadine.of(state)
	var me := Whose.id_of(state, name)
	var out := []
	var by_her := near(shopper.at).map(func(one): return Whose.id_of(state, one))
	var is_behind := by_her.any(func(id): return it.heard.get(id, 0) < it.done) or _is_told and Whose.now(state, it.teller) != me
	if is_behind:
		out.append_array(NadineLines.caught_up(it.done, "" if Whose.now(state, it.teller) == me else Nadine.called(state, it.teller)))
	if it.ready > 0:
		out.append_array(NadineLines.scene(it.ready, _facts(shopper, it, me)))
	elif it.done >= Nadine.LAST:
		if not is_behind:
			out.append_array([NadineLines.them("happy", _between())] + NadineLines.ask_for_page())
	elif not is_behind:
		out.append(NadineLines.them("plain", _between()))
	_telling = {"who": name, "step": it.ready, "lines": [], "near": by_her}
	return out


func _facts(shopper: Dictionary, it: Dictionary, me: String) -> Dictionary:
	var state := _home().state
	var took: Dictionary = it.took if it.ready == NadineLines.DOOR else shopper.get("told_of", {})
	var by: String = Whose.now(state, took.get("by", ""))
	var name := Nadine.called(state, by)
	var out := {"maker": name if name != "" else took.get("name", ""), "is_mine": by != "" and by == me, "is_garden": not took.is_empty() and by == "", "someone": "", "someone_did": "served",
		"someone_is_me": false, "many": took.get("many", 1), "item": took.get("item", ""), "grade": took.get("grade", 0), "is_solo": Nadine.is_solo(state)}
	var served: String = shopper.get("handed_by", "")
	var other := served if served != by else ""
	if Nadine.called(state, other) == "":
		out.someone_did = "built"
		other = _built_near(shopper.at)
		if other == by:
			other = ""
	out.someone = Nadine.called(state, other)
	out.someone_is_me = other != "" and other == me
	return out


# Whichever player built the nearest seat, or "".
func _built_near(at: Vector2) -> String:
	var state := _home().state
	var out := ""
	var least := SEAT_WITHIN
	for seat: Dictionary in Rest.seats(state, true):
		var by := Whose.now(state, Whose.id_of(state, Homestead.by_of(state, seat.id)))
		if seat.at.distance_to(at) < least and by != "" and not Whose.is_staff(by):
			least = seat.at.distance_to(at)
			out = by
	return out


# The lines as they'll be read, once everything's filled in, so it's known when they get to one that counts.
func telling(lines: Array) -> void:
	_telling.lines = lines.filter(func(line): return line.get("counts", false)).map(func(line): return line.says.left(200))


# Someone's reading this line of their talk with her. Whoever's been there since it began has heard it too.
func said(name: String, words: String) -> void:
	if _telling.get("who", "") != name or not words in _telling.lines:
		return
	_telling.lines.erase(words)
	var home := _home()
	var state := home.state
	var shopper := home.traffic.shopper(Nadine.ID)
	var by_her := near(shopper.at).filter(func(one): return one != name and Whose.id_of(state, one) in _telling.near) + [name]
	var ids := by_her.map(func(one): return Whose.id_of(state, one)).filter(func(id): return id != "")
	# Who hasn't seen the page.
	var unseen := by_her.filter(func(one): return one == name or Nadine.of(state).heard.get(Whose.id_of(state, one), 0) < Nadine.LAST)
	# What they'd missed goes first when there's a step after it.
	var is_step: bool = _telling.step > 0 and _telling.lines.is_empty()
	if is_step:
		_told(_telling.step, name, ids, shopper)
	else:
		_keep({"heard": _heard_by(ids, Nadine.of(state).done)})
	if Nadine.of(state).done >= Nadine.LAST:
		show_page(unseen, is_step)


func _heard_by(ids: Array, step_told: int) -> Dictionary:
	var heard: Dictionary = Nadine.of(_home().state).heard.duplicate()
	for id: String in ids:
		heard[id] = step_told
	return heard


func _told(step_told: int, name: String, ids: Array, shopper: Dictionary) -> void:
	var home := _home()
	var state := home.state
	var fields := {"done": step_told, "ready": 0, "tries": 0, "told_on": Nadine.real_day(), "told_at": FamiliarFaces.clock.call(), "teller": Whose.id_of(state, name), "heard": _heard_by(ids, step_told),
		"due": (state.day + 1) * 24.0 + FamiliarFaces.COMES.x + (RESTS if step_told == Nadine.LAST else 0.0)}
	if step_told == NadineLines.FOR_WILF:
		fields.took = shopper.told_of
	_keep(fields)
	_is_told = true
	if step_told == NadineLines.DOOR:
		var by: String = Nadine.of(state).took.by
		# On, but not here to hear it.
		if by in home.comers.connected() and not by in ids:
			_keep({}, {"names": Whose.name_of(state, by)})
		home.comers.note_book(by, NadineLines.TELL_MAKER.replace("{maker}", Whose.name_of(state, by)))
	elif step_told == Nadine.LAST:
		for player: String in Nadine.lately(state):
			home.comers.note_book(player, NadineLines.TELL_ALL)


# The page, for these people to see now. with_news tells everyone else who's on that it's there.
func show_page(names: Array, with_news := false) -> void:
	var state := _home().state
	_keep({"page": Nadine.page_with_all(state), "heard": _heard_by(names.map(func(one): return Whose.id_of(state, one)), Nadine.LAST)}, {"shows": names, "tells": with_news})


# Someone's asked to see it: her, or their phone.
func ask_page(name: String) -> String:
	if Nadine.of(_home().state).done < Nadine.LAST:
		return ""
	show_page([name])
	return ""


# The talk's over: how much longer she stays. As long as she would have, with something still to tell or once she's told the last of it, and
# a bit more if that's nearly up.
func talk_over() -> float:
	_telling = {}
	if Nadine.of(_home().state).ready > 0:
		_stays = maxf(_stays, STOPS_FOR)
	return maxf(_stays, LINGERS) if _has_news() or _held >= 0.0 else LINGERS
