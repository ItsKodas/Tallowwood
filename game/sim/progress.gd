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


# Who name is: their Steam ID, "local" for the host off Steam, or "" for someone who came by the port, who's known by
# their character: key, which only it has, whatever it's called (see Session._key_of). A character who comes back with
# another id brings their points along. Someone new gets the middle of what the crew has to spend, but everyone here before the tree
# gets all the stop's earned.
# The host is always the player they first hosted as, signed in to Steam or not. What they make goes by their own id though (Whose).
func meet(name: String, player: String, is_host := false, key := "") -> void:
	var home := _home()
	var state := home.state
	if not Unlocks.is_on(state) or not state.people.has(name):
		return
	var person: Dictionary = state.people[name]
	var was := Unlocks.player_of(state, name)
	var was_whose := Whose.id_of(state, name)
	var own := "pc:" + (key if key != "" else name)
	var whose := own if player == "local" else player
	if is_host:
		player = str(state.get("host_player", player))
	if player == "":
		player = was
	if player == "":
		player = own
	var is_theirs: bool = was_whose != "" and not state.people.keys().any(func(one): return one != name and Whose.id_of(state, one) == was_whose)
	# By the port they keep the one they had, if nobody else has it. It's never the host's, as player can be once they've hosted.
	if whose == "":
		whose = was_whose if is_theirs else own
	var said := {"do": "player", "name": name, "player": player, "is_host": is_host and not state.has("host_player"), "whose": whose}
	if is_theirs and was_whose != whose:
		said.was_whose = was_whose
	# Not from the host's id, or one another character here goes by.
	var is_moving: bool = was != "" and was != player and not is_host and state.spent.has(was) and was != str(state.get("host_player", "")) \
		and not state.people.keys().any(func(one): return one != name and Unlocks.player_of(state, one) == was)
	if is_moving:
		said.from = was
	elif not state.spent.has(player):
		said.spent = 0 if person.get("old_crew", false) else Unlocks.earned(state) - Unlocks.newcomer_balance(state)
	if person.get("player") != player or said.has("spent") or person.has("old_crew") or said.is_host \
			or person.get("whose") != whose or state.get("played_as", {}).get(whose) != name:
		home.change(said)
	home.comers.note_on([whose])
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
	for payer: String in Unlocks.payers(state, player):
		var take := mini(left - put, Unlocks.balance(state, payer))
		if take > 0:
			_home().change({"do": "chip", "node": node, "player": payer, "many": take})
			put += take
	if put == 0 and left > 0:
		return Unlocks.NO_POINTS
	check()
	return ""


# Takes up to many of name's own points back out of a node that isn't open yet. Nobody else's: only who a point's from can.
func unchip(name: String, node: String, many: int) -> String:
	var state := _home().state
	var player := Unlocks.player_of(state, name)
	if not Unlocks.is_on(state) or player == "" or many < 1:
		return Homestead.NONSENSE
	if not Unlocks.NODES.has(node):
		return Unlocks.NO_NODE % node
	if state.nodes.has(node):
		return Unlocks.IS_OPEN % Unlocks.node_name(node)
	var take := mini(many, Unlocks.own_in(state, player, node))
	if take <= 0:
		return Unlocks.NONE_IN % Unlocks.node_name(node)
	_home().change({"do": "chip", "node": node, "player": player, "many": -take})
	return ""


# Whether name lets the crew spend their points, while they're here and while they're away.
func share(name: String, on: bool) -> String:
	var player := Unlocks.player_of(_home().state, name)
	if not Unlocks.is_on(_home().state) or player == "":
		return Homestead.NONSENSE
	_home().change({"do": "share", "player": player, "on": on})
	return ""


# The console's points: many more for name to spend. It's kept as having spent less, which can go below nothing. Gives why
# not, or "".
func gift(name: String, many: int) -> String:
	var state := _home().state
	var player := Unlocks.player_of(state, name)
	if not Unlocks.is_on(state) or player == "" or many < 1:
		return Homestead.NONSENSE
	var has: int = Unlocks.balance(state, player) if state.spent.has(player) else Unlocks.newcomer_balance(state)
	_home().change({"do": "player", "name": name, "player": player, "spent": Unlocks.earned(state) - has - many})
	return ""


# The console's unlock: everything and every node, in the last chapter, with nobody told of each.
func open_all() -> void:
	var home := _home()
	var nodes: Array = Unlocks.NODES.keys().filter(func(node): return not home.state.get("nodes", {}).has(node))
	home.change({"do": "unlock", "open": Unlocks.THINGS.keys(), "news": [], "nodes": nodes, "quiet": true, "chapter": Unlocks.CHAPTERS.size(), "from": int(home.state.get("chapter", 1))})
