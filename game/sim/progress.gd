class_name Progress
extends RefCounted

# The host's side of Unlocks: sends today's deeds about every 5 seconds, folds them in each morning, pays tiers, knows who
# plays, chips points into the tree and takes them back, and opens what's earned. Land without state.open (tests, and land made by hand) has everything open, and this does nothing.

const SEND_SECONDS := 5.0

var _land: WeakRef
var _until := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func step(seconds: float) -> void:
	_until -= seconds
	if _until > 0.0:
		return
	_until = SEND_SECONDS
	send()


# Today's so far, whole, to everyone, and whatever it opens.
func send() -> void:
	var home := _home()
	if not Unlocks.is_on(home.state):
		return
	var now := Unlocks.of_today(home.today)
	if now != home.state.get("deeds_today", {}):
		home.change({"do": "deeds", "today": now})
	check()


# At the end of the day, before today's cleared.
func fold() -> void:
	var home := _home()
	if not Unlocks.is_on(home.state):
		return
	home.change({"do": "deeds", "today": Unlocks.of_today(home.today)})
	home.change({"do": "deeds", "deeds": Unlocks.folded(home.state), "today": {}})
	# Who played today counts towards the crew.
	var days: Array = home.state.get("crew_days", []).duplicate()
	days.append(Unlocks.played_today(home.state))
	home.change({"do": "crew_days", "days": days.slice(-Unlocks.CREW_DAYS)})
	check(true)


# Tiers reached pay everyone, players here today are seen, and what's earned or full opens. Deeds counted from what stands
# pay at dawn.
func check(is_dawn := false) -> void:
	var home := _home()
	if not Unlocks.is_on(home.state):
		return
	var tiers := Unlocks.new_tiers(home.state, Unlocks.standing(home.state), is_dawn)
	if not tiers.is_empty():
		home.change({"do": "tiers", "tiers": tiers, "paid": Unlocks.paid(home.state.tiers, tiers)})
	_see()
	var opened := Unlocks.newly_open(home.state)
	if not opened.is_empty():
		home.change({"do": "unlock"}.merged(opened))


# Everyone here today has played today, for the crew (Unlocks.crew).
func _see() -> void:
	var home := _home()
	var day := int(home.state.day)
	var players := []
	for name: String in home.connected():
		var player := Unlocks.player_of(home.state, name)
		if player != "" and int(home.state.seen.get(player, 0)) != day and not player in players:
			players.append(player)
	if not players.is_empty():
		home.change({"do": "seen", "players": players, "day": day})


# Who name is: their Steam ID, "local" for the host off Steam, or "" for someone who came by the port, who's known by the
# character they first had. Someone new gets the middle of what the crew has to spend, but everyone here before the tree
# gets all the stop's earned.
# The host is always the player they first hosted as, signed in to Steam or not.
func meet(name: String, player: String, is_host := false) -> void:
	var home := _home()
	var state := home.state
	if not Unlocks.is_on(state) or not state.people.has(name):
		return
	var person: Dictionary = state.people[name]
	if is_host:
		player = str(state.get("host_player", player))
	if player == "":
		player = Unlocks.player_of(state, name)
	if player == "":
		player = "pc:" + name
	var said := {"do": "player", "name": name, "player": player, "is_host": is_host and not state.has("host_player")}
	if not state.spent.has(player):
		said.spent = 0 if person.get("old_crew", false) else Unlocks.earned(state) - Unlocks.newcomer_balance(state)
	if person.get("player") != player or said.has("spent") or person.has("old_crew") or said.is_host:
		home.change(said)
	_see()


# Puts up to many of name's points into node, then from those who let the crew spend theirs, the most first. Gives why
# not, or "".
func chip(name: String, node: String, many: int) -> String:
	var state := _home().state
	var player := Unlocks.player_of(state, name)
	if not Unlocks.is_on(state) or player == "" or many < 1:
		return Homestead.NONSENSE
	var why := Unlocks.why_not(state, node, Unlocks.standing(state))
	if why != "":
		return why
	var left := mini(many, Unlocks.cost(state, node) - Unlocks.chipped_in(state, node))
	var put := 0
	for payer: String in _payers(state, player):
		var take := mini(left - put, Unlocks.balance(state, payer))
		if take > 0:
			_home().change({"do": "chip", "node": node, "player": payer, "many": take})
			put += take
	if put == 0 and left > 0:
		return Unlocks.NO_POINTS
	check()
	return ""


# Takes up to many of name's points back out of a node that isn't open yet, then those of whoever lets the crew spend theirs.
func unchip(name: String, node: String, many: int) -> String:
	var state := _home().state
	var player := Unlocks.player_of(state, name)
	if not Unlocks.is_on(state) or player == "" or many < 1:
		return Homestead.NONSENSE
	if not Unlocks.NODES.has(node):
		return Unlocks.NO_NODE % node
	if state.nodes.has(node):
		return Unlocks.IS_OPEN % Unlocks.node_name(node)
	var into: Dictionary = state.chipped.get(node, {})
	var left := many
	for payer: String in _payers(state, player):
		var take := mini(left, int(into.get(payer, 0)))
		if take > 0:
			_home().change({"do": "chip", "node": node, "player": payer, "many": -take})
			left -= take
	return Unlocks.NONE_IN % Unlocks.node_name(node) if left == many else ""


# Whether name lets the crew spend their points while they're away.
func share(name: String, on: bool) -> String:
	var player := Unlocks.player_of(_home().state, name)
	if not Unlocks.is_on(_home().state) or player == "":
		return Homestead.NONSENSE
	_home().change({"do": "share", "player": player, "on": on})
	return ""


# The player first, then everyone who lets the crew spend theirs, the most to spend first.
static func _payers(state: Dictionary, player: String) -> Array:
	var others: Array = state.share.keys().filter(func(one): return one != player)
	others.sort_custom(func(one, other): return Unlocks.balance(state, one) > Unlocks.balance(state, other))
	return [player] + others


# The console's unlock: everything and every node, in the last chapter, with nobody told of each.
func open_all() -> void:
	var home := _home()
	var nodes: Array = Unlocks.NODES.keys().filter(func(node): return not home.state.get("nodes", {}).has(node))
	home.change({"do": "unlock", "open": Unlocks.THINGS.keys(), "news": [], "nodes": nodes, "quiet": true, "chapter": Unlocks.CHAPTERS.size(), "from": int(home.state.get("chapter", 1))})
