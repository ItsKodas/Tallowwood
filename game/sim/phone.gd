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
const NOT_TALKING := "You're not talking to them."
const NOT_A_CONTACT := "That number's not in your phone."

const ASK := "Got a number I can ring?"
const GIVES := "Course. Here you go."
const BYE := "Good talking to you."

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# Today's calls, or a blank day if they're from another one. Whoever's still coming carries on into the next day.
static func today(state: Dictionary) -> Dictionary:
	var phone: Dictionary = state.get("phone", {})
	if phone.get("day", -1) == state.day:
		return phone
	return {"day": state.day, "swapped": {}, "rang": {}, "answers": {}, "coming": phone.get("coming", {})}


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
		{"mood": "happy", "says": ASK, "does": "swap", "then": [{"who": RestTalk.name_of(id), "mood": "happy", "says": GIVES}]},
		{"mood": "plain", "says": BYE, "then": []}]}]


func swap(name: String, id: int) -> String:
	var home := _home()
	var shopper := home.traffic.shopper(id)
	if shopper.is_empty() or shopper.get("chatting", "") != name:
		return NOT_TALKING
	var why := why_no_swap(home.state, name, id)
	if why != "" or book_of(home.state, name).has(id):
		return why
	add_contact(name, id, home.traffic._car_of(shopper).get("kind", "car"))
	return ""


# counts is whether it's today's one new number.
func add_contact(name: String, id: int, kind: String, counts := true) -> void:
	var home := _home()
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
	var calls := {"day": -1, "swapped": {}, "rang": {}, "answers": {}, "coming": {}}
	if phone is Dictionary:
		if phone.get("day") is int:
			calls.day = phone.day
		for field in ["swapped", "rang", "answers", "coming"]:
			if phone.get(field) is Dictionary:
				calls[field] = phone[field]
	state.phone = calls
