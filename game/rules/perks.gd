class_name Perks
extends RefCounted

# What friends pick as they get better at a trade (Trades), in the Trades app. Each trade has six in three branches of two, and somebody
# gets a pick at each of PICKS_AT, so they've all six by the last and no choice is wrong. The second of a branch waits for its first.
# They help somebody notice more, do more at once, stay down the mine longer or put their name to something. None earns more or makes anything better.
# state.perks is {player's id (Whose): {trade: {has: [what they've picked, in order], signs: the dish that carries their name, if one does}}}.
# What a perk does is worked out on its player's own PC from what every PC has anyway, but for LOW_FLAME, which goes on the tray (Ovens), and DARK_EYES, SEND_UP and YOUR_MARK, which the host does (Fading and Miners).

const PICKS_AT := [2, 3, 4, 5, 7, 9]

const NOSE := "nose"
const BAKERS_CLOCK := "bakers_clock"
const AGAIN := "again"
const LOW_FLAME := "low_flame"

const ROUNDS := "rounds"
const HANDS_OFF := "hands_off"
const ARMFUL := "armful"
const LONG_ROWS := "long_rows"

const SHORT := "short"
const COUNTS := "counts"
const SEND_UP := "send_up"
const DARK_EYES := "dark_eyes"
const TALLY := "tally"
const YOUR_MARK := "your_mark"

const WANTED := "wanted"
const LOW := "low"
const EAR := "ear"
const CLOCK := "clock"
const REMEMBERED := "remembered"
const SIGNATURE := "signature"
# after is the one it waits for, and needs what the stop has to have opened in Research before anybody's even told what it is. with is
# what else it does once something's open, as [the build, the words for all of it].
const OF := {
	Trades.COOK: {
		WANTED: {"name": "What's wanted", "icon": "docket", "branch": 0,
			"words": "See what everyone in line is after before they get to the front, in a list on the left."},
		LOW: {"name": "Running low", "icon": "garden_salad", "branch": 0, "after": WANTED,
			"words": "You're told when a dish is down to its last two plates."},
		EAR: {"name": "Good ear", "icon": "ear", "branch": 1,
			"words": "At 4 pm you're told if cold food you made will go off tonight.",
			"with": ["fryer", "You're told when your basket wants a shake or a lift, and at 4 pm if cold food you made will go off tonight."]},
		CLOCK: {"name": "Cook's clock", "icon": "clock", "branch": 1, "after": EAR, "needs": "fryer",
			"words": "Your basket says how long till it wants you, and how long you've got. Look at a friend's and it says too."},
		REMEMBERED: {"name": "Remembered", "icon": "contacts", "branch": 2,
			"words": "See who comes back for your food, what they've had of yours and when they're due."},
		SIGNATURE: {"name": "Your signature", "icon": "pencil", "branch": 2, "after": REMEMBERED, "needs": "menu_board",
			"words": "Pick a dish to put your name to. A menu board showing it says it's yours."},
	},
	Trades.BAKER: {
		NOSE: {"name": "Nose for it", "icon": "loaves", "branch": 0,
			"words": "You're told the moment your tray's ready, wherever you are at the stop."},
		BAKERS_CLOCK: {"name": "Baker's clock", "icon": "clock", "branch": 0, "after": NOSE,
			"words": "Your tray says how long till it's ready, and how long you've got to get it out. Look at a friend's and it says too."},
		AGAIN: {"name": "Same again", "icon": "same_again", "branch": 1, "needs": "prep_table",
			"words": "Make the last tray you shaped all over again with one click, dough and all."},
		LOW_FLAME: {"name": "Low flame", "icon": "flame", "branch": 1, "after": AGAIN,
			"words": "Your trays take twice as long to burn. They're still only at their best for as long as before."},
		REMEMBERED: {"name": "Remembered", "icon": "contacts", "branch": 2,
			"words": "See who comes back for your bakes, what they've had of yours and when they're due."},
		SIGNATURE: {"name": "Your signature", "icon": "pencil", "branch": 2, "after": REMEMBERED, "needs": "menu_board",
			"words": "Pick a bake to put your name to. A menu board showing it says it's yours."},
	},
	Trades.GROWER: {
		ROUNDS: {"name": "Paddock rounds", "icon": "sun", "branch": 0,
			"words": "Your morning card also says what went dry last night, what'll be ripe tomorrow and what the weather's going to do."},
		HANDS_OFF: {"name": "Hands off", "icon": "water", "branch": 0, "after": ROUNDS,
			"words": "At 5 pm you're told if anything you planted hasn't had water today."},
		ARMFUL: {"name": "Armful", "icon": "lettuces", "branch": 1,
			"words": "Hold Shift and click a ripe crop to pick the whole patch, as far as you can reach and carry."},
		LONG_ROWS: {"name": "Long rows", "icon": "hoe", "branch": 1, "after": ARMFUL,
			"words": "Hold Shift and drag to hoe or plant a whole row, like you can with the watering can."},
		REMEMBERED: {"name": "Remembered", "icon": "contacts", "branch": 2,
			"words": "See who comes back for what you grow, what they've had of yours and when they're due."},
		SIGNATURE: {"name": "Your signature", "icon": "pencil", "branch": 2, "after": REMEMBERED,
			"words": "Pick a crop to put your name to. The road sign says it's yours whenever it's up there."},
	},
	Trades.MINER: {
		SHORT: {"name": "What's short", "icon": "copper_bars", "branch": 0,
			"words": "Your morning card says when everyone's plans are short of a metal, and how many bars you could pour with what's here."},
		COUNTS: {"name": "Count the blows", "icon": "hammer", "branch": 0, "after": SHORT,
			"words": "Each wedge says how many more light taps it wants."},
		SEND_UP: {"name": "Send it up", "icon": "copper_ore", "branch": 1,
			"words": "Once a day, from the ore cart at any landing, send your ore up to the crates by the furnace. Anything else you've dug for the furnace goes too."},
		DARK_EYES: {"name": "Eyes for the dark", "icon": "mine_lantern", "branch": 1, "after": SEND_UP,
			"words": "The dark takes twice as long to get to you."},
		TALLY: {"name": "Your tally", "icon": "contacts", "branch": 2,
			"words": "See all the ore you've brought up since you started as a Miner, and your best split."},
		YOUR_MARK: {"name": "Your mark", "icon": "pencil", "branch": 2, "after": TALLY,
			"words": "Pick something at the stop that's made with metal. Anyone who points at it is told it's your copper."},
	},
}
# What the stop has to have opened for a trade's work. The Miner's is the mine itself (is_open).
const WORKS_AT := {Trades.COOK: "prep_table", Trades.BAKER: "oven", Trades.GROWER: "hoe"}
const BRANCHES := 3
const PICK := "You've got a perk to pick, in Trades on your phone."
const PICK_MANY := "You've got %d perks to pick, in Trades on your phone."
const FIRST := "Pick %s first."
const NO_PICKS := "Your next pick is at level %d."
const FOR_LATER := "That's for later on."


# Whether a trade's work is open here, so there's something to show of it.
static func is_open(state: Dictionary, trade: String) -> bool:
	if trade == Trades.MINER:
		return state.get("mine", {}).get("opened", false)
	return Unlocks.is_open(state, WORKS_AT[trade])


static func _of(state: Dictionary, player: String, trade: String) -> Dictionary:
	return state.get("perks", {}).get(player, {}).get(trade, {})


static func all(state: Dictionary, player: String, trade: String) -> Array:
	return _of(state, player, trade).get("has", [])


static func has(state: Dictionary, player: String, trade: String, perk: String) -> bool:
	return player != "" and perk in all(state, player, trade)


# How many picks they've earned and not used.
static func picks(state: Dictionary, player: String, trade: String) -> int:
	var level := Trades.level(state, player, trade)
	return maxi(PICKS_AT.filter(func(at): return at <= level).size() - all(state, player, trade).size(), 0)


# The level that gives them another once they've none to use, or 0 when they've all of them. By how many they have, which can be more than
# their level gives once two of their ids are joined (changed).
static func next_at(state: Dictionary, player: String, trade: String) -> int:
	var many := all(state, player, trade).size()
	return PICKS_AT[many] if many < PICKS_AT.size() else 0


# Whether anybody can be told what it is yet. One whose first can't be shown would only give that away.
static func can_show(state: Dictionary, trade: String, perk: String) -> bool:
	var about: Dictionary = OF[trade][perk]
	return (not about.has("needs") or Unlocks.is_open(state, about.needs)) and (not about.has("after") or can_show(state, trade, about.after))


# What it does, as far as anybody can be told yet.
static func words(state: Dictionary, trade: String, perk: String) -> String:
	var more: Array = OF[trade][perk].get("with", [])
	return more[1] if not more.is_empty() and Unlocks.is_open(state, more[0]) else OF[trade][perk].words


# Why somebody can't pick it now, or "" if they can. Never names one that can't be shown.
static func why_not(state: Dictionary, player: String, trade: String, perk: String) -> String:
	if not OF.has(trade) or not OF[trade].has(perk) or player == "" or has(state, player, trade, perk):
		return Homestead.NONSENSE
	if not is_open(state, trade) or not can_show(state, trade, perk):
		return FOR_LATER
	if picks(state, player, trade) == 0:
		return NO_PICKS % next_at(state, player, trade)
	var after: String = OF[trade][perk].get("after", "")
	if after != "" and not has(state, player, trade, after):
		return FIRST % OF[trade][after].name
	return ""


# How many picks they can use now. The rest wait for the stop to open something.
static func to_pick(state: Dictionary, player: String, trade: String) -> int:
	if not is_open(state, trade):
		return 0
	var left: Array = OF[trade].keys().filter(func(perk): return can_show(state, trade, perk) and not has(state, player, trade, perk))
	return mini(picks(state, player, trade), left.size())


static func to_pick_in_all(state: Dictionary, player: String) -> int:
	return OF.keys().reduce(func(sum, trade): return sum + to_pick(state, player, trade), 0)


# The trades whose work's open here.
static func open_ones(state: Dictionary) -> Array:
	return OF.keys().filter(func(trade): return is_open(state, trade))


# The open trades that wait for them to say they're taking them further (Trades.asks).
static func asks(state: Dictionary, player: String) -> Array:
	return Trades.asks(state, player).filter(func(trade): return is_open(state, trade))


# What tells them there's something to pick, or "".
static func pick_words(state: Dictionary, player: String) -> String:
	var many := to_pick_in_all(state, player)
	return "" if many == 0 else PICK if many == 1 else PICK_MANY % many


# The dish that carries their name, or "".
static func signs(state: Dictionary, player: String, trade: String) -> String:
	return _of(state, player, trade).get("signs", "") if has(state, player, trade, SIGNATURE) else ""


# Whether anybody can put their name to it: only what the stop's come across and could make, or it'd give away what's still to come.
static func can_sign(state: Dictionary, trade: String, dish: String) -> bool:
	var at: String = Dishes.made_at(dish) if Dishes.is_dish(dish) else WORKS_AT.get(Trades.of_item(dish), "")
	return Trades.of_item(dish) == trade and Things.ITEMS.has(dish) and Unlocks.is_open(state, at) and Discovered.knows(state, dish)


# Everything of a trade's they could put their name to here, with what they have (mine) in front.
static func to_sign(state: Dictionary, trade: String, mine := "") -> Array:
	if trade == Trades.COOK:
		return Dishes.ALL.filter(func(dish): return dish == mine or can_sign(state, trade, dish))
	var known: Array = state.get("discovered", {}).keys().filter(func(item): return item != mine and can_sign(state, trade, item))
	known.sort()
	return ([mine] if mine != "" else []) + known


# Whose name a dish has today, or "" for nobody's. Friends who've put theirs to the same one take a day each.
static func signer(state: Dictionary, dish: String) -> String:
	var trade := Trades.of_item(dish)
	var ids: Array = state.get("perks", {}).keys().filter(func(id): return signs(state, id, trade) == dish and Whose.name_of(state, id) != "") if trade != "" else []
	ids.sort()
	return ids[posmod(int(state.day), ids.size())] if not ids.is_empty() else ""


# A player goes by a new id (Whose.changed). They keep what they'd picked under both.
static func changed(to: Dictionary, from: String, player: String) -> void:
	var everyone: Dictionary = to.get("perks", {})
	if from == player or not everyone.has(from):
		return
	var mine: Dictionary = everyone.get_or_add(player, {})
	for trade: String in everyone[from]:
		var was: Dictionary = everyone[from][trade]
		var now: Dictionary = mine.get_or_add(trade, {"has": []})
		now.has = now.has + was.has.filter(func(perk): return not perk in now.has)
		if was.has("signs") and not now.has("signs"):
			now.signs = was.signs
	everyone.erase(from)


# As a save's opened: whatever isn't what it should be goes.
static func drop_bad(state: Dictionary) -> void:
	var out := {}
	var everyone: Variant = state.get("perks")
	for player in everyone if everyone is Dictionary else {}:
		if not player is String or not everyone[player] is Dictionary:
			continue
		for trade in everyone[player]:
			var one: Variant = everyone[player][trade]
			if not OF.has(trade) or not one is Dictionary or not one.get("has") is Array:
				continue
			var got := []
			for perk: Variant in one.has:
				if perk is String and OF[trade].has(perk) and not perk in got and OF[trade][perk].get("after", perk) in got + [perk]:
					got.append(perk)
			var kept := {"has": got}
			if SIGNATURE in got and one.get("signs") is String and Trades.of_item(one.signs) == trade:
				kept.signs = one.signs
			out.get_or_add(player, {})[trade] = kept
	state.perks = out
