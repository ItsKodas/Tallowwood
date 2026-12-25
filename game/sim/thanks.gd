class_name Thanks
extends RefCounted

# Who drivers thank, on the host. Every sale comes here: whose work it was goes on the customer (shopper.had), and when they've
# paid they may say so by name (words). Names take turns, so everyone at the stop hears theirs and nobody's is said over and over.
# It also counts who's had customers today, which says whose food goes out first of what's as fresh (first_of). Nothing here is
# saved: a new day or a loaded save starts again.

# Real seconds, on the cook clock: between any two names, before the same one again, and the longest anyone waits for someone else
# to have a turn first.
const GAP := 40.0
const AGAIN := 150.0
const LONG := 300.0

# {id: customers today who've had something they made or grew}. Serving isn't counted, so it never holds back someone's own food.
var customers := {}

var _land: WeakRef
var _luck := RandomNumberGenerator.new()
# {player's id: true}: who's done something today that a driver could thank them for.
var _did := {}
# When each id was last named, when any was, and when any staff were.
var _named := {}
var _last := -INF
var _last_staff := -INF


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_luck.randomize()


func _home() -> Homestead:
	return _land.get_ref()


func new_day() -> void:
	customers.clear()
	_did.clear()


# This customer's just paid for these: Bag.take's records, or a plate, which is one. servers are the names of whoever handed it
# over, and took the order: none at an honesty box.
func sold(who: int, item: String, took: Array, servers: Array) -> void:
	var state := _home().state
	var shopper := _home().traffic.shopper(who)
	if shopper.is_empty():
		return
	var had: Array = shopper.get_or_add("had", [])
	var how := "grew" if Things.CROPS.has(item) else "made"
	for record: Dictionary in took:
		var by := Whose.now(state, record.get("by", ""))
		if by == "":
			continue
		if not had.any(func(one): return one.by == by and one.how != "served"):
			customers[by] = customers.get(by, 0) + 1
		var many: int = record.get("count", 1)
		var same := had.find_custom(func(one): return one.by == by and one.how == how and one.item == item)
		if same >= 0:
			had[same].many += many
		else:
			had.append({"by": by, "how": how, "item": item, "many": many})
		_did[by] = true
	for name: String in servers:
		var by := Whose.now(state, Whose.id_of(state, name))
		if by != "" and not had.any(func(one): return one.by == by and one.how == "served"):
			had.append({"by": by, "how": "served", "item": item, "many": 1})
			_did[by] = true


# Whose goes out first, of makers as fresh as each other (see Bag.makers): the player who's had the fewest customers today, then
# staff, then nobody known.
func first_of(makers: Array) -> String:
	var state := _home().state
	var out := ""
	var least := INF
	for by: String in makers:
		var had: float = customers.get(Whose.now(state, by), 0) + (0.0 if by != "" and not Whose.is_staff(by) else 1e6 if by != "" else 1e9)
		if had < least:
			least = had
			out = by
	return out


# What this customer says about who made, grew or served what they've just paid for, or "" when it's nobody's turn. Staff are
# only thanked when there's no player to. Once a customer.
func words(who: int) -> String:
	var state := _home().state
	var shopper := _home().traffic.shopper(who)
	if shopper.is_empty() or shopper.get("thanked", false):
		return ""
	var had: Array = shopper.get("had", []).filter(func(one): return Whose.name_of(state, one.by) != "")
	var players := had.filter(func(one): return not Whose.is_staff(one.by))
	var from := players if not players.is_empty() else had
	var ids := []
	for one in from:
		if not one.by in ids:
			ids.append(one.by)
	# Whoever was named longest ago is first.
	ids.sort_custom(func(a, b): return _named.get(a, -INF) < _named.get(b, -INF))
	for id: String in ids:
		if turn(id):
			shopper.thanked = true
			var theirs := from.filter(func(one): return one.by == id)
			var one: Dictionary = theirs[_luck.randi() % theirs.size()]
			var name := Whose.name_of(state, id)
			return Whose.line(one.how, one.item, one.many, Names.first_of(name) if Whose.is_staff(id) else name, _luck)
	return ""


# Whether this one may be named now, and if so that's their turn taken: ask only when it's about to be said. Not too soon after
# the last name, or the last time it was theirs, or before every other player at the stop who's done something today has had one,
# unless that's been too long. All staff share one wait.
func turn(id: String) -> bool:
	var now: float = _home().state.get("cook_clock", 0.0)
	if id == "" or now - _last < GAP:
		return false
	if Whose.is_staff(id):
		if now - _last_staff < LONG:
			return false
		_last_staff = now
	else:
		var before: float = _named.get(id, -INF)
		if now - before < AGAIN or now - before < LONG and _is_owed(id, before):
			return false
	_named[id] = now
	_last = now
	return true


# The same for whoever goes by this name, who built something.
func builder_turn(name: String) -> bool:
	return turn(Whose.id_of(_home().state, name))


# Whether another player at the stop who's done something today hasn't been named since then.
func _is_owed(id: String, since: float) -> bool:
	var state := _home().state
	return _home().people_here().any(func(name):
		var other := Whose.id_of(state, name)
		return other != id and _did.has(other) and _named.get(other, -INF) < since)
