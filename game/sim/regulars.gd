class_name Regulars
extends RefCounted

# Who comes back, on the host. Someone who's bought what one of us made or grew may be remembered (left), and then one to three days
# later they take the place of a car that was coming for the same thing (take_place), so they change who comes and never what the stop
# earns. Each time, they get to know whoever made, grew or served what they had, or built where they sat. The rules are in FamiliarFaces.

# How likely a new customer's remembered, and somebody who comes back keeps on, by the best of what they had (_best_of).
const REMEMBERED := {Trades.PLAIN: 0.02, Trades.GOOD: 0.05, Trades.RIPPER: 0.1}
const KEEPS_ON := {Trades.PLAIN: 0.5, Trades.GOOD: 0.75, Trades.RIPPER: 0.9}
# Whoever has nobody of their own gets this customer of theirs today.
const PROMISED := 3
# With nobody wanting their usual for this long after they were due, they take any of the same sort of customer's place.
const WAITS := 12.0
# And after this long they'll come for anything, as what they came for may never be sold here again.
const TAKES_ANY := 72.0
# They aren't back sooner than this, however it went.
const NOT_AGAIN := 3.0

# Stand in for luck, from 0 to 1, when they aren't under 0.
var new_roll := -1.0
var keep_roll := -1.0

var _land: WeakRef
var _luck := RandomNumberGenerator.new()
# {number: the hour they could next come}.
var _not_before := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_luck.randomize()


func _home() -> Homestead:
	return _land.get_ref()


# These players are on now.
func note_on(players: Array) -> void:
	var now: float = FamiliarFaces.clock.call()
	var on := {}
	for player: String in players:
		if player != "" and not Whose.is_staff(player):
			on[player] = now
	# A clock that's been put back leaves dates that haven't been yet.
	for player: String in _home().state.get("last_on", {}):
		if _home().state.last_on[player] > now:
			on[player] = now
	if not on.is_empty():
		_home().change({"do": "last_on", "on": on})


func connected() -> Array:
	return _home().connected().map(func(name): return Whose.id_of(_home().state, name))


# A new customer's on their way, wanting these things: a hungry driver ("meal"), a shopper ("goods") or someone after a rest ("rest").
# If one who comes back is due and would do the same, it's them. on_sale gives which of those they could buy, and is only asked when
# somebody could be. Whether it was.
func take_place(vehicle: Dictionary, sort: String, on_sale := Callable()) -> bool:
	var state := _home().state
	var now := FamiliarFaces.hours(state)
	var ready: Array = state.get("faces", {}).keys().filter(func(id): return state.faces[id].due <= now and _not_before.get(id, 0.0) <= now \
		and (sort in FamiliarFaces.sorts(state.faces[id]) or now - state.faces[id].due >= TAKES_ANY) and FamiliarFaces.parks_as(state.faces[id].kind) == FamiliarFaces.parks_as(vehicle.kind) and _is_free(id))
	if ready.is_empty():
		return false
	var could_buy: Array = on_sale.call() if on_sale.is_valid() else []
	if sort != "rest" and could_buy.is_empty():
		return false
	ready.sort_custom(func(a, b): return state.faces[a].due < state.faces[b].due)
	for id: int in ready:
		var face: Dictionary = state.faces[id]
		var usual := FamiliarFaces.usual(face)
		var wants_it := usual in could_buy
		if not wants_it and "rest" not in FamiliarFaces.sorts(face) and now - face.due < WAITS:
			continue
		vehicle.id = id
		vehicle.kind = face.kind
		if wants_it:
			vehicle.usual = usual
			var list: Array = vehicle.hungry if sort == "meal" else vehicle.wants
			list.erase(usual)
			list.push_front(usual)
		_not_before[id] = now + NOT_AGAIN
		return true
	return false


# Not one who's on the road already, works here, or is coming because one of us rang.
func _is_free(id: int) -> bool:
	var home := _home()
	return not home.traffic.vehicles.any(func(one): return one.id == id) and not home.state.get("phone", {}).get("coming", {}).has(id) \
		and not home.state.get("staff", {}).values().any(func(one): return one.get("look") == id)


# Every player who made, grew or served what this customer had, or built where they sat, and which: {player's id: {what they did: true}}. Nobody
# comes back for whoever dug a thunder egg.
static func players_of(shopper: Dictionary) -> Dictionary:
	var out := {}
	for one: Dictionary in shopper.get("had", []):
		if not Whose.is_staff(one.by) and one.how != "dug":
			out.get_or_add(one.by, {})["made" if one.how in Thanks.WORK else "served"] = true
	if shopper.get("sat_by", "") != "":
		out.get_or_add(shopper.sat_by, {}).built = true
	return out


# How good the best thing they had was, whatever went into it. Staff's dishes are plain unless they say, and whatever else has nothing to say so is as if it were good.
static func _best_of(shopper: Dictionary) -> int:
	var best := 0
	for one: Dictionary in shopper.get("had", []):
		if one.how in ["made", "grew"]:
			var grade := Trades.grade_of(one)
			if grade == 0:
				grade = Trades.PLAIN if Whose.is_staff(one.by) and Trades.of_item(one.item) != "" else Trades.GOOD
			best = maxi(best, grade)
	if best > 0:
		return best
	# What staff grow has nobody's name on it.
	return Trades.PLAIN if shopper.get("got", []).any(func(item): return Trades.of_item(item) == Trades.GROWER) else Trades.GOOD


# What says whether they keep on: how good what they had was. But for whoever's only served them or built where they sit, plain food
# isn't their doing, and doesn't lose them anybody.
static func _keeps_by(shopper: Dictionary, face: Dictionary, best: Array) -> int:
	var grade := _best_of(shopper)
	# Nor is it theirs for only what went into it.
	var theirs: Array = shopper.get("had", []).filter(func(one): return one.by in best and one.how in Thanks.WORK)
	if not theirs.is_empty() and theirs.all(func(one): return one.how.ends_with("_in")):
		return maxi(grade, Trades.GOOD)
	return grade if best.any(func(player): return FamiliarFaces.knows(face, player).made > 0) else maxi(grade, Trades.GOOD)


# Whether half of all there's room for know this player best already, and no fewer than there'd be room for if they played alone. With
# friends playing too, the rest is left for theirs, however good one cook is.
func _has_plenty(player: String) -> bool:
	var state := _home().state
	if state.get("last_on", {}).keys().filter(func(one): return FamiliarFaces.is_lately(state, one)).size() < 2:
		return false
	var theirs: int = state.get("faces", {}).values().filter(func(face): return not FamiliarFaces.is_lost(state, face) and player in FamiliarFaces.best(state, face)).size()
	return theirs >= maxi(FamiliarFaces.ROOM + FamiliarFaces.EACH, FamiliarFaces.room(state) / 2)


# They're back in their car, so it's settled whether they'll be here again.
func left(shopper: Dictionary, kind: String) -> void:
	# She's kept for herself (Nadine).
	if shopper.has("nadine"):
		return
	var home := _home()
	var state := home.state
	var who := players_of(shopper)
	var got: Array = shopper.get("got", [])
	var face := FamiliarFaces.of(state, shopper.id).duplicate(true)
	if not face.is_empty():
		if got.is_empty() and who.is_empty():
			return
		face.visits += 1
		_get_to_know(face, who, got)
		_note_ate(face, shopper)
		face.due = FamiliarFaces.due_in(state, _luck)
		# They only stop coming on a day whoever they know best has played.
		var best := FamiliarFaces.best(state, face)
		var today := _players_today()
		if not best.is_empty() and best.all(func(player): return player in today) and (keep_roll if keep_roll >= 0.0 else _luck.randf()) >= KEEPS_ON[_keeps_by(shopper, face, best)]:
			face = {}
		home.change({"do": "face", "id": shopper.id, "face": face})
		return
	if who.is_empty() or shopper.get("rung", false) or shopper.get("farmer", false) or shopper.has("passerby") or shopper.has("sign"):
		return
	var own := _promised(who)
	# Not for friends who've stopped playing, or what they left behind would bring them more every day.
	var is_remembered: bool = who.keys().any(func(player): return who[player].has("made") and FamiliarFaces.is_lately(state, player) and not _has_plenty(player)) and FamiliarFaces.count(state) < FamiliarFaces.room(state) \
		and (new_roll if new_roll >= 0.0 else _luck.randf()) < REMEMBERED[_best_of(shopper)]
	if own == "" and not is_remembered:
		return
	face = {"kind": kind, "visits": 1, "knows": {}, "own": own, "had": {}, "due": FamiliarFaces.due_in(state, _luck)}
	_get_to_know(face, who, got)
	_note_ate(face, shopper)
	Known.remember(home, shopper.id, kind)
	home.change({"do": "face", "id": shopper.id, "face": face})


static func _get_to_know(face: Dictionary, who: Dictionary, got: Array) -> void:
	for player: String in who:
		var known := FamiliarFaces.knows(face, player).duplicate()
		known.n += 1
		for did in who[player]:
			known[did] += 1
		face.knows[player] = known
	for item: String in got:
		# Thunder eggs are too rare and too dear for anybody's usual.
		if ThunderEggs.about(item).is_empty():
			var many: int = face.had.get(item, 0) + 1
			# Last in is the latest.
			face.had.erase(item)
			face.had[item] = many


# Whose of what they had this time, for the players who made or grew it. Of a dish somebody only grew or baked for, it's the crop or the bread. _get_to_know has counted the visit already.
static func _note_ate(face: Dictionary, shopper: Dictionary) -> void:
	var by_player := {}
	for one: Dictionary in shopper.get("had", []):
		if one.how in Thanks.WORK and not Whose.is_staff(one.by):
			by_player.get_or_add(one.by, {})[one.item] = true
	for player: String in by_player:
		var known: Dictionary = face.knows[player]
		known.ate = known.get("ate", {}).duplicate()
		for item: String in by_player[player]:
			known.ate[item] = known.ate.get(item, 0) + 1


# Which of these players this one's promised to, or "": somebody with nobody of their own, on their third customer today.
func _promised(who: Dictionary) -> String:
	var first: Dictionary = _home().today.get_or_add("first_faces", {})
	var out := ""
	for player: String in who:
		if not FamiliarFaces.is_lately(_home().state, player) or FamiliarFaces.has_one(_home().state, player):
			continue
		first[player] = first.get(player, 0) + 1
		if first[player] >= PROMISED and (out == "" or first[player] > first[out]):
			out = player
	return out


func _players_today() -> Array:
	var state := _home().state
	return connected() + _home().today.get("been_here", []).map(func(name): return Whose.id_of(state, name))


# What they say as they order, if it's their usual and they've got one by now, or "".
func ordering_words(id: int, item: String) -> String:
	return _home().thanks.pick(Whose.LINES.usual) if is_usual(id, item) else ""


# Whether this is their usual, by now.
func is_usual(id: int, item: String) -> bool:
	var face := FamiliarFaces.of(_home().state, id)
	return not face.is_empty() and face.visits + 1 >= FamiliarFaces.USUAL_AT and item != "" and FamiliarFaces.usual(face) == item \
		and face.had[item] >= FamiliarFaces.USUAL_HAD


# Somebody away had their name said, or a customer have something of theirs.
func note_missed(player: String, more: int, who := 0, words := "") -> void:
	var home := _home()
	if player == "" or Whose.is_staff(player) or player in connected() or Whose.name_of(home.state, player) == "":
		return
	var missed: Dictionary = home.state.get("missed", {}).get(player, {"many": 0, "said": []}).duplicate(true)
	missed.many += more
	if words != "":
		missed.said = (missed.said + [{"who": RestTalk.name_of(home.state, who), "words": words}]).slice(-FamiliarFaces.MOST_SAID)
	home.change({"do": "missed", "player": player, "missed": missed})


# What Nadine wants somebody who's away told, on their card. The latest is enough.
func note_book(player: String, words: String) -> void:
	var home := _home()
	if player == "" or Whose.is_staff(player) or player in connected() or Whose.name_of(home.state, player) == "":
		return
	home.change({"do": "missed", "player": player, "missed": home.state.get("missed", {}).get(player, {"many": 0, "said": []}).merged({"book": words}, true)})


# Somebody away got better at a trade: {trade: the level they're on now}.
func note_level(player: String, trade: String, level: int) -> void:
	var home := _home()
	if player in connected() or Whose.name_of(home.state, player) == "":
		return
	var missed: Dictionary = home.state.get("missed", {}).get(player, {"many": 0, "said": []}).duplicate(true)
	missed.get_or_add("up", {})[trade] = level
	home.change({"do": "missed", "player": player, "missed": missed})


# They've read what they missed.
func heard_missed(name: String) -> String:
	var player := Whose.id_of(_home().state, name)
	if _home().state.get("missed", {}).has(player):
		_home().change({"do": "missed", "player": player, "missed": {}})
	return ""


# They work here now.
func hired(id: int) -> void:
	if not FamiliarFaces.of(_home().state, id).is_empty():
		_home().change({"do": "face", "id": id, "face": {}})
