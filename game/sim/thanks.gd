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
# A line isn't said again until this many others have been, when there's another to say.
const LINES_APART := 6
# What somebody can have done to have a hand in what a customer had, which isn't handing it over.
const WORK := ["made", "grew", "baked_in", "grew_in"]

# {item: {id: customers today who've had one they made or grew}}. Serving isn't counted, and nor is anything else of theirs, so
# somebody who gardens as well as baking has their loaves go out as often as anyone's.
var customers := {}

var _land: WeakRef
var _luck := RandomNumberGenerator.new()
# {player's id: true}: who's done something today that a driver could thank them for.
var _did := {}
# When each id was last named, when any was, and when any staff were.
var _named := {}
var _last := -INF
var _last_staff := -INF
# The last lines said, the newest last.
var _lines := []


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_luck.randomize()


func _home() -> Homestead:
	return _land.get_ref()


func new_day() -> void:
	customers.clear()
	_did.clear()


# This customer's just paid for these: Bag.take's records, or a plate, which is one. servers are the names of whoever handed it
# over, and then whoever took the order: none at an honesty box. What each did goes in shopper.had, as {by, how, item, many,
# is_fresh, grade}, how being made, grew, served or took, is_fresh made or picked today, and grade how good (Trades), if anything says so.
# Whoever baked or grew what's in it goes in too, how being baked_in or grew_in and item the bread or the crop.
# shopper.handed_by is who they're talking to.
func sold(who: int, item: String, took: Array, servers: Array) -> void:
	var state := _home().state
	# Its wheat comes off the count whoever they are.
	var wheat := _home().ingredients.sheaves_sold(item, took)
	# And so does a thunder egg.
	var egg := _home().miners.egg_sold(item) if Miners.counts(item) else {}
	var shopper := _home().traffic.shopper(who)
	if shopper.is_empty():
		return
	var got: Array = shopper.get_or_add("got", [])
	if not item in got:
		got.append(item)
	var had: Array = shopper.get_or_add("had", [])
	var how := "grew" if Things.CROPS.has(item) else "made"
	for record: Dictionary in took:
		var by := Whose.now(state, record.get("by", ""))
		if by == "":
			continue
		var many: int = record.get("count", 1)
		var is_fresh := Ages.day_of(record) == Ages.today
		var grade := Trades.grade_of(record)
		var same := had.find_custom(func(one): return one.by == by and one.how == how and one.item == item)
		if same >= 0:
			had[same].many += many
			had[same].is_fresh = had[same].is_fresh and is_fresh
			if grade > had[same].get("grade", 0):
				had[same].grade = grade
		else:
			if not had.any(func(one): return one.by == by and (one.how in WORK or one.how == "dug")):
				_home().comers.note_missed(by, 1)
			had.append({"by": by, "how": how, "item": item, "many": many, "is_fresh": is_fresh}.merged({"grade": grade} if grade > 0 else {}))
			var of: Dictionary = customers.get_or_add(item, {})
			of[by] = of.get(by, 0) + 1
		_did[by] = true
		for part: String in Trades.PARTS:
			_note_part(had, part + "_in", Trades.part_of(record, part))
	if not wheat.is_empty():
		_note_part(had, "grew_in", wheat)
	if not egg.is_empty():
		_note_part(had, "dug", egg)
	_home().learning.sold(who, item, took, wheat)
	shopper.handed_by = Whose.now(state, Whose.id_of(state, servers[0])) if not servers.is_empty() else ""
	for i in servers.size():
		var by := Whose.now(state, Whose.id_of(state, servers[i]))
		var did := "served" if i == 0 else "took"
		if by != "" and not (i > 0 and by == shopper.handed_by) and not had.any(func(one): return one.by == by and one.how == did):
			had.append({"by": by, "how": did, "item": item, "many": 1, "is_fresh": false})
			_did[by] = true


# Whose bread, crop or wheat was in what they had: {by, what, grade}, or {} for nobody's.
func _note_part(had: Array, how: String, one: Dictionary) -> void:
	var by := Whose.now(_home().state, one.get("by", ""))
	if by == "" or had.any(func(other): return other.by == by and other.how == how and other.item == one.what):
		return
	if not had.any(func(other): return other.by == by and (other.how in WORK or other.how == "dug")):
		_home().comers.note_missed(by, 1)
	had.append({"by": by, "how": how, "item": one.what, "many": 1, "is_fresh": false, "grade": one.grade})
	_did[by] = true


# Whose of an item goes out first, of makers as fresh as each other (see Bag.makers): the player who's had the fewest customers for
# it today, or for anything if that's the same, then staff, then nobody known. But if it's for someone who comes back (who), theirs is
# whoever's they know best, if there's any.
func first_of(makers: Array, item: String, who := 0) -> String:
	var state := _home().state
	var face := FamiliarFaces.of(state, who)
	if not face.is_empty():
		var best := FamiliarFaces.best(state, face)
		var known := makers.filter(func(by): return by != "" and Whose.now(state, by) in best)
		if not known.is_empty():
			makers = known
	var out := ""
	var least := INF
	var of: Dictionary = customers.get(item, {})
	for by: String in makers:
		var id := Whose.now(state, by)
		var in_all: int = customers.values().reduce(func(sum, one): return sum + one.get(id, 0), 0)
		var had: float = of.get(id, 0) + in_all / 1e4 + (0.0 if by != "" and not Whose.is_staff(by) else 1e6 if by != "" else 1e9)
		if had < least:
			least = had
			out = by
	return out


# What this customer says about who made, grew or served what they've just paid for, or "" when it's nobody's turn. Staff are
# only thanked when there's no player to. Once a customer. It's said to whoever handed it over, so only they're thanked for that.
func words(who: int) -> String:
	var state := _home().state
	var shopper := _home().traffic.shopper(who)
	if shopper.is_empty() or shopper.get("thanked", false):
		return ""
	var back := _words_from_a_face(shopper)
	if back != "":
		shopper.thanked = true
		return back
	var had: Array = shopper.get("had", []).filter(func(one): return Whose.name_of(state, one.by) != "" and (one.how != "served" or one.by == shopper.get("handed_by", "")))
	var players := had.filter(func(one): return not Whose.is_staff(one.by))
	var from := players if not players.is_empty() else had
	var ids := []
	for one in from:
		if not one.by in ids:
			ids.append(one.by)
	# Someone at the stop, who'd hear it, is before anyone who isn't, and then whoever was named longest ago.
	var here := _home().people_here().map(func(name): return Whose.id_of(state, name))
	ids.sort_custom(func(a, b): return _named.get(a, -INF) < _named.get(b, -INF) if (a in here) == (b in here) else a in here)
	for id: String in ids:
		if turn(id):
			shopper.thanked = true
			var theirs := from.filter(func(one): return one.by == id)
			var one: Dictionary = theirs[_luck.randi() % theirs.size()]
			var name := Whose.name_of(state, id)
			var is_one: bool = one.many == 1 and not Dishes.is_hot(one.item)
			var says: String = Whose.part_words(pick(Whose.lines_for(one, id == shopper.get("handed_by", ""), Promotion.is_signed(state, one.item, name))), one.item) \
				.replace("{by}", Names.first_of(name) if Whose.is_staff(id) else name).replace("{these}", "this is" if is_one else "these are").replace("{dish}", Things.some(one.item, 1).trim_prefix("1 ") if is_one and one.how == "grew" else Promotion.one_words(one.item) if is_one else Promotion.said_words(one.item))
			_home().comers.note_missed(id, 0, who, says)
			return says
	return ""


# What somebody who comes back says instead, or "". They're on their next visit: what FamiliarFaces has is from before it. First that a friend
# they know isn't playing, then hello to whoever serves them, then about whose it is, or only that they're back.
func _words_from_a_face(shopper: Dictionary) -> String:
	var state := _home().state
	var face := FamiliarFaces.of(state, shopper.id)
	if face.is_empty():
		return ""
	var server: String = shopper.get("handed_by", "")
	var all: Array = shopper.get("had", []).filter(func(one): return one.how in WORK and not Whose.is_staff(one.by) and Whose.name_of(state, one.by) != "")
	var had := all.filter(func(one): return one.how in ["made", "grew"])
	var is_known := func(id: String, did: String) -> bool: return FamiliarFaces.knows(face, id)[did] > 0 and FamiliarFaces.knows(face, id).n + 1 >= FamiliarFaces.NAMES_AT and Whose.name_of(state, id) != ""
	var here := _home().comers.connected()
	for best: String in FamiliarFaces.best(state, face):
		if best in here or not is_known.call(best, "made") or had.is_empty() or all.any(func(one): return one.by == best):
			continue
		var one: Dictionary = had[0]
		# Not that somebody else has filled in, when they never did this.
		if not FamiliarFaces.has_had_like(face, best, one.item):
			continue
		if turn(one.by, true):
			var says: String = pick(Whose.LINES["off_self" if one.by == server else "off_lots" if one.many > 1 else "off"]) \
				.replace("{when}", "tonight" if fposmod(state.hour, 24.0) >= 18.0 or fposmod(state.hour, 24.0) < 5.0 else "today") \
				.replace("{best}", Whose.name_of(state, best)).replace("{by}", Whose.name_of(state, one.by))
			for id: String in [best, one.by]:
				_home().comers.note_missed(id, 0, shopper.id, says)
			return says
	# At a box there's nobody to order from. The first time it's their usual, and every second time after, they say so.
	var has_usual: bool = server == "" and shopper.get("got", []).any(func(item): return _home().comers.is_usual(shopper.id, item))
	if has_usual and face.visits % 2 == 0:
		return pick(Whose.LINES.usual_box)
	if server != "" and is_known.call(server, "served") and turn(server, true):
		return pick(Whose.LINES.knows).replace("{by}", Whose.name_of(state, server))
	for one: Dictionary in all:
		# Again's only for what they've had before: that crop or bread, or anything else that player's done in the same trade.
		var is_in: bool = one.how.ends_with("_in")
		var ate: Dictionary = FamiliarFaces.knows(face, one.by).get("ate", {})
		if is_in and not ate.has(one.item) or not is_in and not FamiliarFaces.has_had_like(face, one.by, one.item):
			continue
		if is_known.call(one.by, "made") and turn(one.by, true):
			var says: String = Whose.part_words(pick(Whose.LINES[("again_in" if is_in else "again") + ("_self" if one.by == server else "")]), one.item).replace("{by}", Whose.name_of(state, one.by))
			_home().comers.note_missed(one.by, 0, shopper.id, says)
			return says
	if has_usual:
		return pick(Whose.LINES.usual_box)
	if face.visits != 1:
		return ""
	if state.get("regulars", {}).has(shopper.id) or state.get("contacts", {}).values().any(func(book): return book.has(shopper.id)):
		return pick(Whose.LINES.back_known)
	return pick(Whose.LINES.back).replace("{me}", Names.first_of(RestTalk.name_of(state, shopper.id)))


# One of these lines, and not one of the last few said. When they all have been, the one from longest ago.
func pick(lines: Array) -> String:
	var fresh := lines.filter(func(line): return not line in _lines)
	var out: String = fresh[_luck.randi() % fresh.size()] if not fresh.is_empty() else _lines[_lines.find_custom(func(line): return line in lines)]
	_lines.erase(out)
	_lines.append(out)
	if _lines.size() > LINES_APART:
		_lines.pop_front()
	return out


# Whether this one may be named now, and if so that's their turn taken: ask only when it's about to be said. Not too soon after
# the last name, or the last time it was theirs, or before every other player at the stop who's done something today has had one,
# unless that's been too long. All staff share one wait. Someone who comes back and knows them (is_known) only waits for the first of those,
# as there are few of them a day.
func turn(id: String, is_known := false) -> bool:
	var now: float = _home().state.get("cook_clock", 0.0)
	if id == "" or now - _last < GAP:
		return false
	if Whose.is_staff(id):
		if now - _last_staff < LONG:
			return false
		_last_staff = now
	else:
		var before: float = _named.get(id, -INF)
		if not is_known and (now - before < AGAIN or now - before < LONG and _is_owed(id, before)):
			return false
	_named[id] = now
	_last = now
	return true


# Of these ids, whichever was named longest ago.
func longest_ago(ids: Array) -> String:
	return ids.reduce(func(a, b): return b if _named.get(b, -INF) < _named.get(a, -INF) else a)


# The same as turn for whoever goes by this name, who built something.
func builder_turn(name: String, is_known := false) -> bool:
	return turn(Whose.id_of(_home().state, name), is_known)


# Whether another player at the stop who's done something today hasn't been named since then.
func _is_owed(id: String, since: float) -> bool:
	var state := _home().state
	return _home().people_here().any(func(name):
		var other := Whose.id_of(state, name)
		return other != id and _did.has(other) and _named.get(other, -INF) < since)
