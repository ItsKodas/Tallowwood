class_name Phone
extends RefCounted

# Everyone's phone, on the host: the locals each of us has swapped numbers with, and today's calls.
#
# state.contacts is {player name: {local id: {kind, day}}}. The id is the traveller's, so their face, name and what they drive
# stay the same. kind is what they drive and day when the number was swapped.
# state.phone is today's calls: {day, swapped: {player name: true}, rang: {player name: local id}, answers: {local id: "yes" or
# "no"}, coming: {local id: when, in hours as Pages.now}}. Everything but coming only counts on its own day.

const MOST_CONTACTS := 12

const FULL := "Your phone's full."
const ONE_A_DAY := "One new number a day."
const NOT_TALKING := "Someone else is having that chat."
const NOT_A_CONTACT := "That number's not in your phone."

# Ringing back: about two in three say yes, and they turn up within this many hours.
const SAYS_YES := 2.0 / 3.0
const COMES_WITHIN := Vector2(0.25, 2.0)
# None of these use up the day's call.
const NOBODY_PICKS_UP := "Nobody picks up."
const CLOSED := "Give us a ring when you're open."
const HERE := "Already here."
# To whoever rang, when someone who said yes found nowhere to sit and nothing to buy.
const DROVE_BY := "%s drove by. Nowhere to sit."
# To whoever rang, when someone who said yes found nowhere to park.
const DROVE_BY_PARK := "%s drove by. Nowhere to park."
const ON_THE_WAY := "Already on the way."
const SAID_NO := "Already said no today."
const RANG := "You've already rung someone today."
const NO_SIGN := "Put up a Help Wanted sign first."
const AT_THE_SIGN := "Someone's already at the sign. Try after."
const WORKS_HERE := "Already works here."

const ASK := "Got a number I can ring?"
const GIVES := "Course. Here you go."
const BYE := "Good talking to you."

# Tests set it to 1 or 0 to know the answer.
var says_yes := SAYS_YES
var _land: WeakRef
var _luck := RandomNumberGenerator.new()


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_luck.randomize()


func _home() -> Homestead:
	return _land.get_ref()


# Today's calls, or a blank day if they're from another one. Whoever's still coming carries on into the next day.
static func today(state: Dictionary) -> Dictionary:
	var phone: Dictionary = state.get("phone", {})
	if phone.get("day", -1) == state.day:
		return phone
	# Whoever's still to come is still coming, and still knows who rang.
	return {"day": state.day, "swapped": {}, "rang": {}, "answers": {}, "coming": phone.get("coming", {}), "callers": phone.get("callers", {})}


static func book_of(state: Dictionary, name: String) -> Dictionary:
	return state.get("contacts", {}).get(name, {})


# Whether name could take this traveller's number now. Gives why not, or "".
static func why_no_swap(state: Dictionary, name: String, id: int) -> String:
	var book := book_of(state, name)
	if book.has(id):
		return ""
	if book.size() >= MOST_CONTACTS:
		return FULL
	if today(state).swapped.has(name):
		return ONE_A_DAY
	return ""


static func can_swap(state: Dictionary, name: String, id: int) -> bool:
	return not book_of(state, name).has(id) and why_no_swap(state, name, id) == ""


# A chat's lines, with asking for a number as the last thing I can say, if I can.
func with_swap(name: String, id: int, lines: Array) -> Array:
	if not can_swap(_home().state, name, id):
		return lines
	return lines + [{"who": Chats.ME, "choices": [
		{"mood": "happy", "says": ASK, "does": "swap", "then": [{"who": RestTalk.name_of(_home().state, id), "mood": "happy", "says": GIVES}]},
		{"mood": "plain", "says": BYE, "then": []}]}]


func swap(name: String, id: int) -> String:
	var home := _home()
	var shopper := home.traffic.shopper(id)
	# Nadine never gives hers out.
	if shopper.is_empty() or shopper.get("chatting", "") != name or shopper.has("nadine"):
		return NOT_TALKING
	var why := why_no_swap(home.state, name, id)
	if why != "" or book_of(home.state, name).has(id):
		return why
	add_contact(name, id, home.traffic._car_of(shopper).get("kind", "car"))
	return ""


# counts is whether it's today's one new number.
func add_contact(name: String, id: int, kind: String, counts := true) -> void:
	var home := _home()
	Known.remember(home, id, kind)
	home.change({"do": "contact", "by": name, "id": id, "contact": {"kind": kind, "day": home.state.day}})
	if counts:
		var phone := today(home.state).duplicate(true)
		phone.swapped[name] = true
		home.change({"do": "phone", "phone": phone})


func drop(name: String, id: int) -> String:
	if not book_of(_home().state, name).has(id):
		return NOT_A_CONTACT
	_home().change({"do": "contact", "by": name, "id": id, "contact": {}})
	return ""


# Older saves have none, and anything that isn't a proper contact goes.
static func drop_bad(state: Dictionary) -> void:
	var books: Variant = state.get("contacts", {})
	var good := {}
	if books is Dictionary:
		for name in books:
			if not name is String or not books[name] is Dictionary:
				continue
			for id in books[name]:
				var one: Variant = books[name][id]
				if id is int and one is Dictionary and one.get("kind") is String and one.get("day") is int:
					good.get_or_add(name, {})[id] = {"kind": one.kind, "day": one.day}
	state.contacts = good
	var phone: Variant = state.get("phone", {})
	var calls := {"day": -1, "swapped": {}, "rang": {}, "answers": {}, "coming": {}, "callers": {}}
	if phone is Dictionary:
		if phone.get("day") is int:
			calls.day = phone.day
		for field in ["swapped", "rang", "answers", "coming", "callers"]:
			if phone.get(field) is Dictionary:
				calls[field] = phone[field]
	state.phone = calls


# Ringing.

static func call_lines(state: Dictionary, answer: String, id: int) -> Array:
	var them := RestTalk.name_of(state, id)
	var asks: String = {"yes": "G'day, %s. Fancy dropping in today?", "later": "G'day, %s. Fancy dropping in today?", "no": "G'day, %s. Fancy dropping in today?", "work": "G'day, %s. Got some work going, if you're keen."}[answer] % Names.first_of(them)
	var says: Array = {
		"yes": ["happy", "Yeah, I could do with a feed. See you in a bit."],
		"later": ["happy", "Not in the rush, mate. I'll come by after eight."],
		"no": ["plain", "Can't today, sorry. Try us another time."],
		"work": ["happy", "Work? Too right. I'll come by the sign."],
	}[answer]
	return [{"who": Chats.ME, "mood": "happy", "says": asks}, {"who": them, "mood": says[0], "says": says[1]}]


# Whether they're here now, on the road or walking about.
func _is_here(id: int) -> bool:
	var traffic := _home().traffic
	return traffic.vehicles.any(func(one): return one.id == id) or not traffic.shopper(id).is_empty()


# Why name can't ring them at all now, whatever for, or "".
func _why_not_now(name: String, id: int) -> String:
	var state := _home().state
	if not book_of(state, name).has(id):
		return NOT_A_CONTACT
	if not Pages.is_delivering(state):
		return NOBODY_PICKS_UP
	if _is_here(id):
		return HERE
	var calls := today(state)
	if calls.coming.has(id):
		return ON_THE_WAY
	return SAID_NO if calls.answers.get(id, "") == "no" else ON_THE_WAY if calls.answers.get(id, "") == "yes" else ""


# Asking them to come by. One call a day each, and a no still counts.
func ring(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	if not book_of(state, name).has(id):
		return NOT_A_CONTACT
	# Staff come for their shift. Ringing them as well would bring two of the same person.
	if state.get("staff", {}).values().any(func(one): return one.get("look") == id):
		return WORKS_HERE
	if not Pages.is_delivering(state):
		return NOBODY_PICKS_UP
	if state.is_closed:
		return CLOSED
	if today(state).rang.has(name):
		return RANG
	var why := _why_not_now(name, id)
	if why != "":
		return why
	var calls := today(state).duplicate(true)
	var answer := "yes" if _luck.randf() < says_yes else "no"
	calls.rang[name] = id
	calls.answers[id] = answer
	var says := answer
	if answer == "yes":
		var due: float = Pages.now(state) + _luck.randf_range(COMES_WITHIN.x, COMES_WITHIN.y)
		# The dusk rush is for travellers, so they come after it, as spread out as they would have been.
		var hour := fposmod(due, 24.0)
		if hour >= Traffic.BUSY.x and hour < Traffic.BUSY.y:
			due += Traffic.BUSY.y - Traffic.BUSY.x
			says = "later"
		calls.coming[id] = due
		calls.get_or_add("callers", {})[id] = name
	home.change({"do": "phone", "phone": calls})
	home.change({"do": "call", "by": name, "id": id, "lines": call_lines(home.state, says, id)})
	return ""


# Asking them to come and see about work. They always come, to the Help Wanted sign, and it doesn't use up the day's call.
func offer_work(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	if not book_of(state, name).has(id):
		return NOT_A_CONTACT
	var why := why_no_work(state, id)
	if why != "":
		return why
	var sign := home.staff._sign()
	why = _why_not_now(name, id)
	if why != "":
		return why
	if not state.get("applicant", {}).is_empty() or home.traffic.vehicles.any(func(one): return one.has("applying") and not one.has("farmer") and not one.has("passerby")):
		return AT_THE_SIGN
	home.staff.send_applicant(sign, id, book_of(state, name)[id].kind, name)
	home.change({"do": "call", "by": name, "id": id, "lines": call_lines(home.state, "work", id)})
	return ""


# Why work can't be offered to them whatever the time, or "". The phone greys it out for these.
static func why_no_work(state: Dictionary, id: int) -> String:
	var staff: Dictionary = state.get("staff", {})
	if staff.values().any(func(one): return one.get("look") == id):
		return WORKS_HERE
	if Staff.is_full(state):
		return Staff.full_words(state)
	if not state.builds.values().any(func(build): return build.what == "help_wanted" and build.left <= 0):
		return NO_SIGN
	return ""


# Whoever said yes turns up when it's time, in what they drive.
func step(_seconds: float) -> void:
	var home := _home()
	var state := home.state
	var calls := today(state)
	var due: Array = calls.coming.keys().filter(func(id): return Pages.now(state) >= calls.coming[id])
	if due.is_empty():
		return
	calls = calls.duplicate(true)
	for id in due:
		calls.coming.erase(id)
		var by: String = calls.get("callers", {}).get(id, "")
		calls.get("callers", {}).erase(id)
		if not _is_here(id):
			home.traffic.call_in(id, _kind_of(state, id), by)
	home.change({"do": "phone", "phone": calls})


# What they drive, from whoever has their number.
static func _kind_of(state: Dictionary, id: int) -> String:
	for book in state.get("contacts", {}).values():
		if book.has(id):
			return book[id].kind
	return "car"
