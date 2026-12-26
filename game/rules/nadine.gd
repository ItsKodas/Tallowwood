class_name Nadine
extends RefCounted

# Nadine, the first of the regulars with a story: six visits, a step each, told to whoever talks to her and anyone near. What she says is in
# NadineLines, and how she turns up in NadineVisits, on the host. Design: docs/superpowers/specs/2026-12-26-nadine-design.md.
#
# state.nadine is {
#   done: the last step told, from 0 to LAST, told_on: the real day of it (real_day), told_at: when, in real seconds,
#   due: when she next comes, in hours, as a face's is (FamiliarFaces),
#   tries: visits running when a step that needs something a player made or grew found none,
#   heard: {player's id (Whose): the last step they were near for}, teller: the id of whoever she told the last one to,
#   took: what Wilf had, as had gives it, or {},
#   here: whether she's bought something and can be talked to, ready: the step she's here to tell, or 0,
#   page: {player's id: {kind: one of NadineLines.PAGE, n: which of its lines, item, wilf: whether it's in Wilf's writing}},
#   said: the last thing she said between visits}
# had is what she had: {item, by: whoever made or grew it, or "" for out of the garden, name: what they were called, how: "made" or "grew", what: the bread or the crop when
# it's only that of theirs, or else item, grade, many}.

# Nobody else's number: over any a car's given, under the ambulance crew's (Rescue.CREW_FROM).
const ID := 1900000
const NAME := "Nadine"
const VEHICLE := "semi"
const LOOK := {"gender": "female", "skin": "sand", "hair": "bob", "hair_color": "grey", "beard": "none", "hat": "none", "top": "flannel", "color": "brick",
	"pants": "jeans", "pants_color": "navy", "build": "larger", "height": "middle", "eyes": "hooded", "nose": "plain", "mouth": "thin", "glasses": "plain",
	"shoes": "boots", "shoe_color": "brown"}

const LAST := NadineLines.PEN
const FROM_DAY := 4
# These need something one of us made or grew, till it's been this many visits without.
const NEEDS_OURS := [NadineLines.PENCIL, NadineLines.FOR_WILF]
const TRIES := 2
# The last step waits this long, in real seconds, for half of who's been on lately to be on together.
const WAITS_FOR_FRIENDS := 7.0 * 24.0 * 60.0 * 60.0
# A real day turns over at this hour, so one late night is one day.
const DAY_TURNS := 5
# Someone's this many levels better at mining than at anything else before that's what they do most.
const MINES_MORE := 2
# Someone's put up this many things that are still here before that's what they do.
const BUILT_PLENTY := 30


static func none() -> Dictionary:
	return {"done": 0, "told_on": 0, "told_at": 0.0, "due": 0.0, "tries": 0, "heard": {}, "teller": "", "took": {}, "here": false, "ready": 0, "page": {}, "said": ""}


# As a save's opened, after Known has forgotten everyone nobody needs: whatever isn't what it should be goes, and nobody's here any more.
static func fill_in(state: Dictionary) -> void:
	var was: Variant = state.get("nadine")
	var out := none()
	if was is Dictionary:
		out.done = clampi(_whole(was.get("done")), 0, LAST)
		out.told_on = mini(_whole(was.get("told_on")), real_day())
		out.told_at = minf(_number(was.get("told_at")), FamiliarFaces.clock.call())
		out.due = _number(was.get("due"))
		out.tries = _whole(was.get("tries"))
		for field: String in ["teller", "said"]:
			out[field] = was[field] if was.get(field) is String else ""
		var heard: Variant = was.get("heard")
		for player: Variant in heard if heard is Dictionary else {}:
			if player is String:
				out.heard[player] = clampi(_whole(heard[player]), 0, out.done)
		var took: Variant = was.get("took")
		if took is Dictionary and _is_food(took.get("item")) and _is_food(took.get("what")) and took.get("by") is String and took.get("how") in ["made", "grew"]:
			out.took = {"item": took.item, "by": took.by, "how": took.how, "what": took.what, "name": took.name if took.get("name") is String else "", "grade": Trades.grade_of(took), "many": maxi(_whole(took.get("many")), 1)}
		var page: Variant = was.get("page")
		for player: Variant in page if page is Dictionary else {}:
			var one: Variant = page[player]
			if player is String and one is Dictionary and one.get("kind") is String and NadineLines.PAGE.has(one.kind) and (_is_food(one.get("item")) or not one.kind in ["made", "grew"]):
				out.page[player] = {"kind": one.kind, "n": _whole(one.get("n")), "item": one.item if _is_food(one.get("item")) else "", "wilf": one.get("wilf") is bool and one.wilf}
	# With nothing to say what Wilf had, that step's told again.
	if out.done >= NadineLines.FOR_WILF and out.done < LAST and out.took.is_empty():
		out.done = NadineLines.FOR_WILF - 1
	state.nadine = out
	state.known[ID] = {"kind": "trucker", "look": LOOK.duplicate(), "name": NAME}


static func _is_food(item: Variant) -> bool:
	return item is String and Things.ITEMS.has(item) and Trades.of_item(item) != ""


static func _whole(value: Variant) -> int:
	return maxi(int(value), 0) if value is int or value is float and is_finite(value) else 0


static func _number(value: Variant) -> float:
	return maxf(value, 0.0) if (value is int or value is float) and is_finite(value) else 0.0


static func of(state: Dictionary) -> Dictionary:
	return state.get("nadine", none())


# Her number while she's here to talk to, or 0.
static func waiting_id(state: Dictionary) -> int:
	return ID if of(state).here else 0


# Which real day it is where the game's running.
static func real_day() -> int:
	return floori((FamiliarFaces.clock.call() + Time.get_time_zone_from_system().bias * 60.0 - DAY_TURNS * 3600.0) / 86400.0)


# Whether it's a new real day since the last step. A clock that's been put back since doesn't lock her out.
static func is_new_day(state: Dictionary) -> bool:
	return of(state).done == 0 or of(state).told_on != real_day()


# Whether anybody's sold food they made or grew, which is the only way to learn these.
static func has_sold_ours(state: Dictionary) -> bool:
	return state.get("trades", {}).values().any(func(learnt): return [Trades.COOK, Trades.BAKER, Trades.GROWER].any(func(trade): return learnt.get(trade, 0.0) > 0.0))


# Everyone who's played lately, by id.
static func lately(state: Dictionary) -> Array:
	return state.get("last_on", {}).keys().filter(func(player): return FamiliarFaces.is_lately(state, player) and Whose.name_of(state, player) != "")


static func is_solo(state: Dictionary) -> bool:
	return lately(state).size() <= 1


# Whether at least half of who's been on lately are on now, and never only one of them: half of two is nobody to hear it with.
static func are_half_on(state: Dictionary, on: Array) -> bool:
	var all := lately(state)
	var here := all.filter(func(player): return player in on).size()
	return here * 2 >= all.size() and here >= mini(all.size(), 2)


# Whether the last step can be told with these players on.
static func may_end(state: Dictionary, on: Array) -> bool:
	return is_solo(state) or are_half_on(state, on) or absf(FamiliarFaces.clock.call() - of(state).told_at) >= WAITS_FOR_FRIENDS


# Whether this place is in her book, in pen, as a save's still being opened too.
static func is_in_pen(state: Dictionary) -> bool:
	var it: Variant = state.get("nadine")
	return it is Dictionary and it.get("done") is int and it.done >= LAST


# Whether Duchess's gearbox can be heard as she pulls in: from the visit she tells of it to the one she comes to say it's fixed.
static func is_grinding(state: Dictionary) -> bool:
	var done: int = of(state).done
	var on: Array = state.people.keys().filter(func(name): return state.people[name].here).map(func(name): return Whose.id_of(state, name))
	return done >= NadineLines.GEARBOX - 1 and done < LAST - 1 or done == LAST - 1 and not may_end(state, on)


# Whether she's here with something this player hasn't heard.
static func has_news_for(state: Dictionary, player: String) -> bool:
	var it := of(state)
	return it.here and (it.ready > 0 or it.heard.get(player, 0) < it.done)


# What to call whoever this is, staff by their first name, or "" when there's nobody by it any more.
static func called(state: Dictionary, by: String) -> String:
	var name := Whose.name_of(state, by)
	return Names.first_of(name) if Whose.is_staff(by) else name


# Everyone the page should have who isn't on it: whoever's played lately, and whoever made what Wilf had. Gives the whole page. Only "one of this lot"
# is ever changed, once there's more to say.
static func page_with_all(state: Dictionary) -> Dictionary:
	var it := of(state)
	var page: Dictionary = it.page.duplicate(true)
	var wilfs: String = Whose.now(state, it.took.get("by", ""))
	if wilfs != "" and not Whose.is_staff(wilfs) and not page.has(wilfs):
		page[wilfs] = _entry(it.took.how, it.took.what, page).merged({"wilf": true}, true)
	for player: String in lately(state):
		if page.has(player) and page[player].kind != "one":
			continue
		var most := does_most(state, player)
		if not page.has(player) or most.kind != "one":
			page[player] = _entry(most.kind, most.item, page)
	return page


# The first line of its kind nobody has yet.
static func _entry(kind: String, item: String, page: Dictionary) -> Dictionary:
	var taken := page.values().filter(func(one): return one.kind == kind).map(func(one): return one.n)
	var n := 0
	while n in taken:
		n += 1
	return {"kind": kind, "n": n, "item": item, "wilf": false}


# What a player does most here, as {kind, item}, by who comes back (FamiliarFaces) and what they've had of theirs. Serving and seats count for half:
# one person serves far more customers than anybody cooks for.
static func does_most(state: Dictionary, player: String) -> Dictionary:
	var did := {"made": 0.0, "served": 0.0, "built": 0.0}
	var ate := {}
	for face: Dictionary in state.get("faces", {}).values():
		var known := FamiliarFaces.knows(face, player)
		for field: String in did:
			did[field] += known[field]
		for item: String in known.get("ate", {}):
			if Trades.of_item(item) != "" and Things.ITEMS.has(item):
				ate[item] = ate.get(item, 0) + known.ate[item]
	var levels := {}
	for trade: String in Trades.NAMES:
		levels[trade] = Trades.level(state, player, trade)
	var best_food: int = [Trades.COOK, Trades.BAKER, Trades.GROWER].map(func(trade): return levels[trade]).max()
	if levels[Trades.MINER] >= best_food + MINES_MORE:
		return {"kind": "mined", "item": ""}
	if not ate.is_empty() and did.made >= maxf(did.served, did.built) / 2.0:
		var items := ate.keys()
		items.sort_custom(func(a, b):
			var at_a: int = levels[Trades.of_item(a)]
			var at_b: int = levels[Trades.of_item(b)]
			return at_a > at_b or at_a == at_b and (ate[a] > ate[b] or ate[a] == ate[b] and a < b))
		return {"kind": "grew" if Trades.of_item(items[0]) == Trades.GROWER else "made", "item": items[0]}
	if did.served + did.built > 0.0:
		return {"kind": "served" if did.served >= did.built else "built", "item": ""}
	# Nobody who comes back now has had anything of theirs, but plenty of others have.
	if levels[Trades.MINER] > best_food:
		return {"kind": "mined", "item": ""}
	for trade: String in [Trades.COOK, Trades.BAKER, Trades.GROWER]:
		if best_food > 1 and levels[trade] == best_food:
			return {"kind": trade, "item": ""}
	return {"kind": "builder" if has_built(state, player) >= BUILT_PLENTY else "one", "item": ""}


# How many finished builds and pieces that are still here a player put up.
static func has_built(state: Dictionary, player: String) -> int:
	var names := {}
	for build: Dictionary in state.builds.values():
		if build.get("left", 0) <= 0:
			names[build.get("by", "")] = names.get(build.get("by", ""), 0) + 1
	for pieces: Dictionary in [state.get("floors", {}), state.get("walls", {})]:
		for piece: Dictionary in pieces.values():
			names[piece.get("built", "")] = names.get(piece.get("built", ""), 0) + 1
	var out := 0
	for name: Variant in names:
		if name is String and name != "" and Whose.id_of(state, name) == player:
			out += names[name]
	return out


# The page as it's read: [{name, words, wilf}], whoever made what Wilf had first and then by name. Anyone who's gone for good is left out.
static func page_lines(state: Dictionary) -> Array:
	var out := []
	for player: String in of(state).page:
		var name := Whose.name_of(state, player)
		if name != "":
			var one: Dictionary = of(state).page[player]
			out.append({"name": name, "words": NadineLines.page_line(one), "wilf": one.wilf})
	out.sort_custom(func(a, b): return a.wilf and not b.wilf or a.wilf == b.wilf and a.name.naturalnocasecmp_to(b.name) < 0)
	return out


# A player goes by a new id (Whose.changed).
static func changed(to: Dictionary, from: String, player: String) -> void:
	if not to.has("nadine") or from == player:
		return
	var it: Dictionary = to.nadine
	if it.heard.has(from):
		it.heard[player] = maxi(it.heard[from], it.heard.get(player, 0))
		it.heard.erase(from)
	if it.teller == from:
		it.teller = player
	if it.took.get("by", "") == from:
		it.took.by = player
	if it.page.has(from):
		if not it.page.has(player) or it.page[from].wilf or it.page[player].kind == "one":
			it.page[player] = it.page[from]
		it.page.erase(from)
