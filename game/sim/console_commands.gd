class_name ConsoleCommands
extends RefCounted

# What the host can type in the console, and what each does to the world. Only the host's PC runs these: what they change
# goes out to everyone as usual.
# To add one, give it an entry in LIST and a line in run()'s match. run() has checked every word by then, so what each
# does gets them already sorted, written as in the choices. A word that can be anything, such as a name, needs choices()
# to give them. Each choice is one word, and typing it in small letters is fine. COUNT in place of a list takes any whole
# number from 1 to MOST, or to what its entry says is most.

# A word that's any whole number.
const COUNT := "count"
const MOST := 999

# {name: {says: what it's for, takes: one list for each word that follows, of what it can be, needs: how many of those
# have to be there (all of them if it's not said), most: the biggest number it takes, hint: what help shows for them, if not the lists}}
const LIST := {
	"help": {"says": "Lists what you can type", "takes": []},
	"weather": {"says": "Sets the weather until morning", "takes": [["clear", "showers", "rain", "storm", "auto"]]},
	"time": {"says": "Sets the clock for everyone", "takes": [[]], "hint": "morning/noon/dusk/night or an hour"},
	"give": {"says": "Puts things in your bag", "takes": [[], COUNT], "needs": 1, "hint": "<thing> <how many>"},
	"money": {"says": "Gives the stop money, which everyone shares", "takes": [COUNT], "most": 100000, "hint": "<how much>"},
	"unlock": {"says": "Opens everything to build, for good", "takes": []},
	"points": {"says": "Shows your points for research, or gives you more", "takes": [COUNT], "needs": 0, "hint": "<how many>"},
	"research": {"says": "Lists the stop's research, or one branch of it", "takes": [[]], "needs": 0, "hint": "<branch>"},
	"chip": {"says": "Puts your points into something to research", "takes": [[], COUNT], "hint": "<name> <points>"},
	"unchip": {"says": "Takes your points back out of research that isn't finished yet", "takes": [[], COUNT], "hint": "<name> <points>"},
	"share": {"says": "Lets the crew spend your points, or stops it", "takes": [["on", "off"]]},
	"mine": {"says": "Takes you to the mine. Open clears the rocks from the way in, and fresh puts them back on a new hill nobody's dug", "takes": [["everyone", "open", "fresh"]], "needs": 0, "hint": "<everyone, open or fresh>"},
	"town": {"says": "Takes you to Tallowwood", "takes": [["everyone"]], "needs": 0, "hint": "<everyone>"},
	"home": {"says": "Brings you back to the stop from town or the mine", "takes": [["everyone"]], "needs": 0, "hint": "<everyone>"},
	"xray": {"says": "Shows you everything hidden in the mine's rock, or hides it again", "takes": []},
	"preset": {"says": "Opens a test stop part way through the game, or lists them", "takes": [[]], "needs": 0, "hint": "<name>"},
}
# A little extra for whoever knows about it: first person. The owner wants it listed nowhere, so it's kept out of LIST, and so out of help and
# what Tab fills in. Leave it out of the changelog, the website and the docs as well.
const EYES := "fpv"
# Whether it's on. Only on this PC, and MyEyes shows it.
static var is_first_person := false
# Another, kept out of everything just the same: the world without its chunky pixels. PixelScreen draws it, only on this PC.
const FINE := "hd"
static var is_fine := false

# Other names a command goes by. Tab and help only give the first.
const ALSO := {"tallowwood": "town"}
# The ones that need no game, for the title screen.
const AT_TITLE := ["help", "preset"]

const UNKNOWN := "No command called %s. Type help."
const WHICH := "%s what? %s"
const CHOICES_SAID := 12
const TOO_MANY := "%s only needs %s."
const NOT_A_COUNT := "%s needs a number from 1 to %d."
# Named times of day, and the whole hours that can be typed. The clock runs past midnight until someone sleeps, so 1 is 25.
const TIMES := {"morning": 7.0, "noon": 12.0, "afternoon": 15.0, "dusk": 18.0, "night": 21.0, "midnight": 24.0}
const FIRST_HOUR := 6
const LAST_HOUR := 26
const TIME_SET := "It's %s."
const GAVE := "Put %s in your bag."
const GAVE_SOME := "Put %s in your bag. No room for %d more."
const NO_ROOM := "No room in your bag."
const ONLY_IN_GAME := "%s only works in a game. Type preset to open one to test."
const PRESET_LINE := "%s: %s"
const PRESETS_AFTER := "They're only for testing: nothing you do in one is saved."
const NOT_FROM_HERE := "That can't be opened from here."
const NOBODY := "You need to be in the game for that."
const GAVE_MONEY := "Gave the stop $%d. It has $%d now."
const ALL_OPEN := "Everything's open to build."
const NO_TREE := "This game has everything open, so there's nothing to research."
const POINTS := "You have %d points. The deeds have paid each player %d. %d play a day, and research costs %d times its base. The crew %s spend yours."
const GOT_POINTS := "Gave you %d. You have %d to spend."
const NODE_OPEN := "%s is open."
const NODE_IN := "%s has %d of %d points in it."
const SHARED := "Whoever's playing may spend your points now."
const NOT_SHARED := "Only you spend your points now."
const TO_MINE := "You're in the mine's yard."
const TO_TOWN := "You're in Tallowwood."
const SHOPS_SHUT := "The shops are open %s to %s."
const TOOK := "Took %s to %s."
const ALL_THERE := "Everyone's there already."
const NONE_WENT := "Nobody could go to %s."
const LEFT_BEHIND := "Left behind: %s."
const CANT_GO := "Not while you're %s."
const MINE_FRESH := "The rocks are back, on a new hill with nothing dug. The lamps are out, the first ride's free, and Wal has his story to tell again."
const MINE_OPEN := "The rocks are gone. The mine's open."
const MINE_IS_OPEN := "The mine's open already."
const ALREADY_IN := "You're in the mine already."
const ALREADY_IN_TOWN := "You're in town already."
const IN_CAB := "in Wal's cab"
const BACK_HOME := "You're back at the stop."
const ALL_HOME := "Brought %s back to the stop."
const NONE_IN := "Nobody's in town or at the mine."
const ALREADY_HOME := "You're at the stop already."
const FIRST_PERSON_ON := "You're looking through your own eyes. Close this, then look with the mouse and walk as usual. Type fpv again to go back."
const FINE_ON := "The pixels are off. Type hd again to have them back."
const FINE_OFF := "The pixels are back."
const FIRST_PERSON_OFF := "The camera's back."
const ONLY_AT_STOP := "That only works at the stop."
const XRAY_ON := "Showing what's in the mine's rock, down there and on your map (M). Only you see it. Type xray again to hide it."
const XRAY_LINE := "%s: %d"
const XRAY_MORE := "That's all there is near where people have been. There's more further in, made as you get there."
const XRAY_OFF := "It's hidden again."
# Other words for things, as players know them.
const CALLED := {"radio": "wireless"}
const WEATHER_SET := {
	"clear": "Clear skies until morning.",
	"showers": "Showers until morning.",
	"rain": "Rain until morning.",
	"storm": "A storm until morning.",
	"auto": "The weather's back to the day's own.",
}


static func _switch_eyes(world: Homestead, me: String) -> String:
	if not is_first_person and Homestead.where_of(world.state, me) != Town.STOP:
		return ONLY_AT_STOP
	is_first_person = not is_first_person
	return FIRST_PERSON_ON if is_first_person else FIRST_PERSON_OFF


# What the host, me, typed, run on the world, or on the title screen with no world. Gives what to say back, a line at a time. opens is what
# opens a preset, given its name, and says how it went.
static func run(world: Homestead, line: String, me := "", opens := Callable()) -> String:
	var words := split(line)
	if words.is_empty():
		return ""
	words[0] = ALSO.get(words[0], words[0])
	var name: String = words[0]
	if name == EYES and words.size() == 1 and world != null:
		return _switch_eyes(world, me)
	if name == FINE and words.size() == 1 and world != null:
		is_fine = not is_fine
		return FINE_ON if is_fine else FINE_OFF
	if not LIST.has(name):
		return UNKNOWN % name
	if world == null and not name in AT_TITLE:
		return ONLY_IN_GAME % name
	var takes: Array = LIST[name].takes
	var most: int = LIST[name].get("most", MOST)
	if words.size() > takes.size() + 1:
		return TOO_MANY % [name, _how_many(takes.size())]
	for i in takes.size():
		if i >= LIST[name].get("needs", takes.size()) and words.size() <= i + 1:
			break
		if takes[i] is String:
			var number := "" if words.size() <= i + 1 else words[i + 1]
			if not number.is_valid_int() or int(number) < 1 or int(number) > most:
				return NOT_A_COUNT % [" ".join(words.slice(0, i + 1)), most]
			continue
		var can_be := choices(world, name, i)
		var found := -1 if words.size() <= i + 1 else can_be.map(func(one): return one.to_lower()).find(words[i + 1])
		if found == -1:
			# Not every last thing there is to give.
			var some := can_be.slice(0, CHOICES_SAID)
			if can_be.size() > CHOICES_SAID:
				some.append("and %d more" % (can_be.size() - CHOICES_SAID))
			return WHICH % [" ".join(words.slice(0, i + 1)), ", ".join(some)]
		# As it's written in the choices, such as a name.
		words[i + 1] = can_be[found]
	match name:
		"help":
			return "\n".join(_names(world).map(func(one): return _help_line(world, one)))
		"weather":
			var what: String = words[1]
			world.force_weather("" if what == "auto" else what)
			return WEATHER_SET[what]
		"time":
			var hour := hour_of(words[1])
			var forced: Dictionary = world.state.get("forced_weather", {})
			world.change({"do": "clock", "hour": hour})
			# Weather set from here goes on from the new time too, even if that's earlier.
			if not forced.is_empty() and forced.from > hour:
				world.force_weather(forced.what)
			return TIME_SET % Day.words(hour)
		"give":
			if not world.state.people.has(me):
				return NOBODY
			var item: String = CALLED.get(words[1], words[1])
			var many := int(words[2]) if words.size() > 2 else Bag.stack_of(item)
			var bag := world.carried(me)
			var left := Carry.put(bag, item, many)
			if left == many:
				return NO_ROOM
			world.set_carried(me, bag)
			return GAVE % Things.some(item, many - left) if left == 0 else GAVE_SOME % [Things.some(item, many - left), left]
		"money":
			# Not earned, so it's no part of today's profit.
			var many := int(words[1])
			world.change({"do": "money", "money": world.state.money + many, "at_dawn": world.state.get("money_at_dawn", 0) + many})
			return GAVE_MONEY % [many, world.state.money]
		"unlock":
			world.progress.open_all()
			return ALL_OPEN
		"mine":
			return _mine(world, me, "" if words.size() < 2 else words[1])
		"town":
			return _town(world, me, words.size() > 1)
		"home":
			return _home(world, me, words.size() > 1)
		"xray":
			MineXray.is_on = not MineXray.is_on
			if not MineXray.is_on:
				return XRAY_OFF
			var many := MineXray.counts()
			return "\n".join([XRAY_ON] + many.keys().map(func(kind): return XRAY_LINE % [MineXray.NAMES[kind], many[kind]]) + [XRAY_MORE])
		"preset":
			if words.size() < 2:
				return "\n".join(Presets.LIST.keys().map(func(one): return PRESET_LINE % [one, Presets.LIST[one].says]) + [PRESETS_AFTER])
			return opens.call(words[1]) if opens.is_valid() else NOT_FROM_HERE
	if not Unlocks.is_on(world.state):
		return NO_TREE
	if not world.state.people.has(me):
		return NOBODY
	var state := world.state
	match name:
		"points":
			var player := Unlocks.player_of(state, me)
			if words.size() > 1:
				var why := world.progress.gift(me, int(words[1]))
				return why if why != "" else GOT_POINTS % [int(words[1]), Unlocks.balance(state, player)]
			var points := Unlocks.balance(state, player) if state.spent.has(player) else Unlocks.newcomer_balance(state)
			return POINTS % [points, Unlocks.earned(state), Unlocks.crew(state), Unlocks.cost_crew(state), "may" if state.share.has(player) else "may not"]
		"research":
			if words.size() > 1:
				return "\n".join(Unlocks.NODES.keys().filter(func(node): return node.begins_with(words[1])).map(func(node): return node_line(state, node)))
			var lines := []
			for branch: String in Unlocks.BRANCHES:
				var nodes: Array = Unlocks.NODES.keys().filter(func(node): return node.begins_with(branch + "_"))
				var shut: Array = nodes.filter(func(node): return not state.nodes.has(node))
				var next: Array = shut.filter(func(node): return Unlocks.why_not(state, node, {}) == "")
				lines.append("%s: %d of %d open.%s" % [branch.capitalize(), nodes.size() - shut.size(), nodes.size(), "" if next.is_empty() else " Next " + node_line(state, next[0])])
			lines.append(node_line(state, "cafe"))
			return "\n".join(lines)
		"chip", "unchip":
			var node: String = words[1]
			var why := world.progress.chip(me, node, int(words[2])) if name == "chip" else world.progress.unchip(me, node, int(words[2]))
			if why != "":
				return why
			if state.nodes.has(node):
				return NODE_OPEN % Unlocks.node_name(node)
			return NODE_IN % [Unlocks.node_name(node), Unlocks.chipped_in(state, node), Unlocks.cost(state, node)]
		"share":
			var why := world.progress.share(me, words[1] == "on")
			return why if why != "" else SHARED if words[1] == "on" else NOT_SHARED
	return UNKNOWN % name


# Off to the mine's yard: me, or with "everyone" whoever's got nothing on. With "open", the rocks across the way
# in are gone, and with "fresh" it's a new hill nobody's dug.
static func _mine(world: Homestead, me: String, what: String) -> String:
	if what == "fresh":
		world.digging.start_afresh()
		return MINE_FRESH
	if what == "open":
		if MineState.is_open(world.state):
			return MINE_IS_OPEN
		world.digging.open_mouth(me)
		return MINE_OPEN
	return _take(world, me, what == "everyone", Mine.IN_MINE, world.digging.send_in, TO_MINE, ALREADY_IN)


# Off to town, by the cab rank: me, or with everyone whoever's got nothing on. Any hour will do, so it says when the shops
# are open if they're shut.
static func _town(world: Homestead, me: String, is_everyone: bool) -> String:
	var said := _take(world, me, is_everyone, Town.IN_TOWN, world.taxi.send_in, TO_TOWN, ALREADY_IN_TOWN)
	var is_there := Homestead.where_of(world.state, me) == Town.IN_TOWN
	return said if not is_there or Town.is_open(world.state.hour) else said + "\n" + SHOPS_SHUT % [Day.words(Town.OPENS), Day.words(Town.SHUTS)]


# Takes me somewhere, or everyone who isn't there, with sends, and gives what to say.
static func _take(world: Homestead, me: String, is_everyone: bool, to: String, sends: Callable, arrived: String, already: String) -> String:
	if world.state.get("awaits_start", false):
		return Homestead.NOT_STARTED
	if is_everyone:
		var went := []
		var left := []
		var others := world.connected().filter(func(name): return Homestead.where_of(world.state, name) != to)
		if others.is_empty():
			return ALL_THERE
		for name in others:
			var busy := why_left(world.state, name)
			if busy == "":
				sends.call(name)
				went.append(name)
			else:
				left.append("%s, %s" % [name, busy])
		var said := NONE_WENT % TownWords.THERE[to] if went.is_empty() else TOOK % [TownWords.names(went), TownWords.THERE[to]]
		return said if left.is_empty() else said + "\n" + LEFT_BEHIND % "; ".join(left)
	if not world.state.people.has(me):
		return NOBODY
	var where := Homestead.where_of(world.state, me)
	if where == to:
		return already
	var busy := why_left(world.state, me)
	if busy != "":
		return CANT_GO % busy
	sends.call(me)
	return arrived


# What keeps someone from being taken off somewhere, or "".
static func why_left(state: Dictionary, name: String) -> String:
	var person: Dictionary = state.people[name]
	if Homestead.where_of(state, name) == Town.RIDING:
		return IN_CAB
	if person.get("asleep", false):
		return "asleep"
	if Rescue.is_out(person):
		return "knocked out" if not (Rescue.is_late(person) or Rescue.is_from_dark(person)) else "passed out"
	if Larks.is_busy(state, name):
		return "playing about"
	if not person.get("plates", []).is_empty():
		return "holding plates"
	if state.get("hands_on", {}).has(name) or state.get("prepping", {}).has(name) or state.get("carrying", {}).has(name):
		return "in the middle of a job"
	return ""


static func _home(world: Homestead, me: String, is_everyone: bool) -> String:
	if not is_everyone and Homestead.where_of(world.state, me) == Town.RIDING:
		return CANT_GO % IN_CAB
	var inside := world.connected().filter(func(name): return Homestead.where_of(world.state, name) in [Town.IN_TOWN, Mine.IN_MINE])
	if not is_everyone:
		inside = inside.filter(func(name): return name == me)
	for name in inside:
		world.digging.send_home(name)
	if is_everyone:
		return NONE_IN if inside.is_empty() else ALL_HOME % TownWords.names(inside)
	return ALREADY_HOME if inside.is_empty() else BACK_HOME


# A node, what's in it, named once it can be chipped into, and where it's at: "kitchen_3: Deep fryer. 12 points, 3 in".
static func node_line(state: Dictionary, node: String) -> String:
	var why := Unlocks.why_not(state, node, Unlocks.standing(state))
	var inside := Unlocks.things_in(node).map(func(what): return Unlocks.thing_name(what))
	var named := "?" if why != "" and not state.nodes.has(node) else "nothing yet" if inside.is_empty() else Things.names(inside)
	var at := "open" if state.nodes.has(node) else "%d points, %d in" % [Unlocks.cost(state, node), Unlocks.chipped_in(state, node)] if why == "" else why
	return "%s: %s. %s" % [node, named, at]


# The clock's hour for a time typed into time: a name or a whole hour, with 0 to 2 after midnight.
static func hour_of(word: String) -> float:
	if TIMES.has(word):
		return TIMES[word]
	var hour := int(word)
	return float(hour + 24 if hour < FIRST_HOUR else hour)


# What the word after a command's first `at` words can be.
static func choices(_world: Homestead, name: String, at: int) -> Array:
	var takes: Array = LIST[name].takes
	if at >= takes.size() or takes[at] is String:
		return []
	match name:
		"time":
			var out: Array = TIMES.keys()
			for hour in range(FIRST_HOUR, LAST_HOUR + 1):
				out.append(str(hour % 24))
			return out
		"give":
			var items: Array = Things.ITEMS.keys() + CALLED.keys()
			items.sort()
			return items
		"research":
			return Unlocks.BRANCHES + ["cafe"]
		"chip", "unchip":
			return Unlocks.NODES.keys()
		"preset":
			return Presets.LIST.keys()
	return takes[at]


# The commands there are: only AT_TITLE's with no world.
static func _names(world: Homestead) -> Array:
	return AT_TITLE if world == null else LIST.keys()


static func _how_many(many: int) -> String:
	return "its name" if many == 0 else "one more word" if many == 1 else "%d more words" % many


static func _help_line(world: Homestead, name: String) -> String:
	var line := name
	if LIST[name].has("hint"):
		return "%s %s: %s" % [line, LIST[name].hint, LIST[name].says]
	for i in LIST[name].takes.size():
		line += " " + "/".join(choices(world, name, i))
	return "%s: %s" % [line, LIST[name].says]


# The words in a line, in small letters.
static func split(line: String) -> PackedStringArray:
	return line.strip_edges().to_lower().split(" ", false)


# A whole command that's waiting for more words after it.
static func takes_more(line: String) -> bool:
	var words := split(line)
	return not words.is_empty() and LIST.has(words[0]) and words.size() <= LIST[words[0]].get("needs", LIST[words[0]].takes.size())


# The whole lines Tab can make of what's typed so far, in order.
static func completions(line: String, world: Homestead = null) -> Array[String]:
	var out: Array[String] = []
	var typed := line.to_lower().lstrip(" ")
	var words := typed.split(" ", false)
	# The word being typed, and the whole ones before it.
	var part := ""
	if not typed.ends_with(" ") and not words.is_empty():
		part = words[-1]
		words.remove_at(words.size() - 1)
	if words.is_empty():
		for name: String in _names(world):
			if name.begins_with(part):
				out.append(name)
		return out
	if not words[0] in _names(world):
		return out
	var before := " ".join(words)
	for one in choices(world, words[0], words.size() - 1):
		if one.to_lower().begins_with(part):
			out.append("%s %s" % [before, one])
	return out
