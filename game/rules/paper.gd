class_name Paper
extends RefCounted

# The town's paper, in the mailbox each morning: what's on the page, and who's read what. Everything's kept as facts, never as
# words, so a story follows a rename and its words can be changed later. The host's side is Moments in sim: it notes the good
# moments and puts the page together at the end of each day. Its local stories and notices are in PaperStories.
#
# state.paper is {
#   first: the day of the first paper, or 0 till there's been one,
#   number: the last big story's number. They only ever go up, so dropping an old one never changes what's been read,
#   told: {id of a big story: {n: its number, day: the day it was in, or 0 from before there was a paper}},
#   best: the last of ROUND the takings have been past, had: {what's been built or cooked here before, or "named": true},
#   used: ids of the local stories told since they were last all told,
#   seen_in: {name: the last day a moment of theirs was in}, nodded: {name: the last day that said they'd passed out},
#   page: {day, front: {kind, id, took, mark}, moments: [{kind, by, n, what, with, way}]}}
#
# Each person has paper: {read: the last story number they've read up to, is_new: whether they've never read one and weren't here
# from the start}, and once they've read one, {on: the day, before and was_new: what those were as they opened it}, so opening it
# again that day shows the same page.

# The paper's name. It's all that says so.
const NAME := "The Tallowwood Times"

# The takings that make the front page, the first time a day goes past each.
const ROUND := [100, 250, 500, 1000, 1500, 2000, 3000, 4000, 5000, 7500, 10000, 15000, 20000, 30000, 50000, 100000]
# How many old stories a page has room for, a line or two each.
const MOST_LATE := 7

const THE_STOP := "the stop on the highway"
const NONE_YET := "No paper yet. The first one comes in the morning."
const QUIET := "A quiet day out at %s. The paper hopes everyone had a cuppa and a sit down."
const TOLD_OF := "There's a paper in the mailbox by the road. Press %s at it for a read."
const OLDER := "And %d more from before that."

# Every kind of moment. says is what's printed, any one of them, with {by}, {n}, {what}, {with} and {stop} filled in. what is what
# {what} is: a "build" ("a brick oven"), an "item" ("fruit cups"), "one" of an item ("a fruit cup"), or already a "name". good is how much it's worth printing, and least how many
# there have to be. Counted ones go up through the day, and the rest are once each. Never say who did most, or least, of anything.
const KINDS := {
	"named": {"good": 10, "says": ["{by} gave {stop} its name. The council has been told to fix its maps."]},
	"pairing": {"good": 9, "what": "one", "says": ["{by} put things in pastry that nobody here had thought to, and got {what}. People are talking.",
		"History was made at the prep table. {by} is the first to come up with {what}."]},
	"tool": {"good": 9, "what": "one", "says": ["{by} put the edge on {what} yesterday. It's a beauty, and so is the grin.",
		"If you hear ringing out on the highway, that was {by}, sharpening up {what}."]},
	"lamp": {"good": 9, "says": ["{by} lit the old lamp at the mouth of the mine. It's a good sight."]},
	"cart": {"good": 9, "says": ["{by} found a cart in the mine with the ore still in it. Whoever left it must have knocked off early."]},
	"egg": {"good": 8, "what": "one", "says": ["{by} cracked a rock out at the mine and found {what} inside.", "It looked like a plain old rock till {by} had a go at it. Now it's {what}."]},
	"raved": {"good": 8, "least": 3, "what": "item", "says": ["A driver pulled over just to tell us about {by}'s {what}. We've asked for a sample.",
		"Word on the highway is that {by}'s {what} are worth stopping for."]},
	"built": {"good": 7, "what": "build", "says": ["{by} put the finishing touch on {what}, the first {stop} has had.", "There's {what} at {stop} now, the very first. {by} finished the job.",
		"{by} finished {what}, a first for {stop}, and stood back to look for a good while."]},
	"dish": {"good": 7, "what": "one", "says": ["{by} made {what} yesterday, the first {stop} has ever had on the menu.", "Something new to eat at {stop}: {what}, with thanks to {by}."]},
	"find": {"good": 7, "what": "one", "says": ["{by} couldn't leave Bert's without {what}. Nobody can.", "Bert has sold {by} {what}, and the story that goes with it."]},
	"hired": {"good": 6, "what": "name", "says": ["{by} gave {what} a job at {stop}. Say g'day if you're passing.", "{what} works at {stop} now, thanks to {by}."]},
	"farmer": {"good": 6, "says": ["{by} had a yarn with a farmer and came away with an armful of veg."]},
	"lights": {"good": 6, "says": ["{by} hung lights at {stop}. It looks a treat after dark."]},
	"lark": {"good": 6, "says": ["{by} was seen carrying {with} about at {stop}. Neither of them would say why.", "{with} got a lift from {by} yesterday. Not in a car."]},
	"dusk": {"good": 5, "least": 4, "says": ["{by} served {n} hungry people after five, and still had a smile at the end of it.", "Tea time got busy, and {by} sent {n} people off fed."]},
	"baked": {"good": 5, "least": 4, "what": "item", "says": ["{by} pulled {n} {what} out of the oven. You could smell it from the road.", "The oven was going all day. {by} got {n} {what} out of it."]},
	"served": {"good": 4, "least": 4, "says": ["{by} served {n} customers and knew what half of them wanted before they did.", "{n} people went off down the highway happy, thanks to {by}."]},
	"cooked": {"good": 4, "least": 4, "says": ["{by} made {n} meals and only stopped to wash up.", "{n} plates of food came out of the kitchen with {by} on the tools."]},
	"ore": {"good": 4, "least": 4, "says": ["{by} came up out of the mine with {n} lumps of ore and a dirty face."]},
	"scrap": {"good": 4, "least": 3, "says": ["{by} got {n} bits of copper out of things other people had given up on."]},
	"picked": {"good": 4, "least": 8, "says": ["{by} brought in {n} from the garden, and had the dirt under the nails to show for it.", "The garden's doing well. {by} picked {n} yesterday."]},
	"trees": {"good": 3, "least": 5, "says": ["{by} had a big day on the axe: {n} trees down.", "{n} trees came down yesterday. {by} yelled timber every time."]},
	"rocks": {"good": 3, "least": 4, "says": ["{by} broke up {n} boulders. The boulders had nothing to say."]},
	"planted": {"good": 3, "least": 6, "says": ["{by} put in {n} beds of seeds. Now for the waiting."]},
	"chats": {"good": 3, "least": 3, "says": ["{by} stopped for a yarn with {n} people passing through, and heard all about it.", "If you've got a story, {by} will hear you out. {n} people did yesterday."]},
	"nodded": {"good": 0, "what": "beside", "says": ["{by} worked till there was nothing left and nodded off {what}. Happens to the best of us.", "{by} slept out {what} last night. The stars were lovely, we're told."]},
	"watered": {"good": 2, "least": 10, "says": ["{by} had the watering can out all day. {n} beds had a drink.", "The garden got a good soak, thanks to {by}."]},
	"dug": {"good": 2, "least": 8, "says": ["{by} was down the mine with a pickaxe, and came up blinking.", "The tunnel's a fair bit longer than it was. That'd be {by}."]},
	"crafted": {"good": 2, "least": 10, "says": ["{by} was busy with the tools and made {n} things we'd have had to buy.", "Bang, bang, bang. {by} made {n} bits and pieces yesterday."]},
	"here": {"good": 1, "says": ["{by} kept {stop} ticking over yesterday. It doesn't run itself.", "A lot of little jobs got done at {stop}, and {by} was behind them."]},
	"town": {"good": 2, "says": ["{by} was in town yesterday. Lorna says it was lovely to see you, love.", "{by} had a wander down the main street. The barber waved."]},
}
# The kinds with a number. One person's all add up to one moment.
const COUNTED := ["raved", "dusk", "baked", "served", "cooked", "ore", "scrap", "picked", "trees", "rocks", "planted", "chats", "watered", "dug", "crafted"]

# The news that lights the "!", best first. A big story is one line here, whenever there's something new to tell: is_so says, from
# the state, whether it's happened, head and words are the front page, and line is for whoever missed it. {stop} is the stop's name.
# It's told once, the first morning it's so, or the next if something better has the front page. Don't reuse an id, or name anything Research still keeps to itself.
static var BIG: Array[Dictionary] = _chapters() + ([
	# Only for a save from before there were any. moments.morning asks as the night before ends.
	{"id": "seasons", "pic": "autumn", "for_old": true, "is_so": func(state: Dictionary) -> bool: return Seasons.began(state) > 1 and int(state.day) + 1 >= Seasons.began(state), "head": "THE SEASONS ARE HERE",
		"words": "The district has four of them now, thirty days each, and what grows depends on which one it is. Whatever's in the ground out at {stop} will finish growing. There's a calendar on your phone.",
		"line": "The district got its seasons."},
	{"id": "mine_open", "pic": "mine_lantern", "is_so": func(state: Dictionary) -> bool: return MineState.is_open(state), "head": "OLD MINE OPEN AGAIN",
		"words": "The rocks are gone from the mouth of the mine at Hollow Hill, and the crew from {stop} did it by hand. Nobody's been down there in years. Take a light.",
		"line": "The old mine opened up."},
	{"id": "berts_moulds", "pic": "axe_mould", "is_so": func(state: Dictionary) -> bool: return Bronze.is_in(state, Bronze.mould(Things.AXE)), "head": "NEW MOULDS AT BERT'S",
		"words": "Bert's Old Wares has more moulds in from the old foundry: one for an axe, and one for a scythe. Bert says each is good for one go, so pour it carefully.",
		"line": "Bert got new moulds in."},
	{"id": "winding_house", "pic": "mine_lantern", "is_so": func(state: Dictionary) -> bool: return Winding.is_found(state), "head": "OLD WINDING HOUSE FOUND",
		"words": "The crew from {stop} dug their way into the mine's old winding house. The big wheel still turns, with a few hands on it, and brings the old lamps up from the bottom of the shaft one by one.",
		"line": "The old winding house turned up in the mine."},
	{"id": "nadines_book", "pic": "notebook", "is_so": func(state: Dictionary) -> bool: return Nadine.is_in_pen(state), "head": "TRUCKIE'S BOOK GETS A PAGE",
		"words": "A truckie's notebook of good feeds has a new page in it, for {stop}, and it's in pen. The council has asked if it can be in the book too. It can't.",
		"line": "A truckie's book of good feeds got a new page, in pen."},
] as Array[Dictionary])


# A new chapter gives its name and nothing else, the newest first.
static func _chapters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for number in range(Unlocks.CHAPTERS.size(), 1, -1):
		var name: String = Unlocks.CHAPTERS[number - 1].name
		out.append({"id": "chapter_%d" % number, "pic": "research", "is_so": func(state: Dictionary) -> bool: return Unlocks.is_on(state) and int(state.get("chapter", 1)) == number,
			"head": name.to_upper(), "words": "A new chapter has begun out at {stop}, and it's called %s. There's more to do and more to work out. Your phone has the rest, under Research." % name,
			"line": "%s began." % name})
	return out


static func big(id: String) -> Dictionary:
	for one in BIG:
		if one.id == id:
			return one
	return {}


static func none() -> Dictionary:
	return {"first": 0, "number": 0, "told": {}, "best": 0, "had": {}, "used": [], "seen_in": {}, "nodded": {}, "page": {}}


# As a save opens, and for new land. One from before the paper has had its chapters and the rest already: they're told, for the
# story so far, and light nothing. Everyone who's been here has read all there is.
static func fill_in(state: Dictionary) -> void:
	var is_new := not _is_sound(state.get("paper"))
	if is_new:
		var paper := none()
		for build: Dictionary in state.builds.values():
			if build.get("left", 0) <= 0:
				paper.had[build.what] = true
		paper.had.named = state.get("place_name", "") != ""
		for deed: Variant in state.get("deeds", {}):
			if deed is String and deed.get_slice(":", 0) == "sold":
				paper.had[deed.get_slice(":", 1)] = true
		state.paper = paper
		catch_up(state)
	for person: Dictionary in state.people.values():
		# Its numbers start again, so what they'd read up to does too.
		if is_new or not _is_mark(person.get("paper")):
			person.paper = {"read": state.paper.number, "is_new": false}


# What's happened already isn't news. Session does this too once it's worked out how far a save from before Research had got.
static func catch_up(state: Dictionary) -> void:
	for one in BIG:
		if not one.get("for_old", false) and not state.paper.told.has(one.id) and one.is_so.call(state):
			state.paper.told[one.id] = {"n": 0, "day": 0}
	state.paper.best = maxi(state.paper.best, round_under(int(state.get("deeds", {}).get("best_day", 0))))


static func _is_mark(mark: Variant) -> bool:
	return mark is Dictionary and mark.get("read") is int and mark.get("is_new") is bool and mark.get("on", 0) is int \
			and mark.get("before", 0) is int and mark.get("was_new", false) is bool


static func is_moment(one: Variant) -> bool:
	return one is Dictionary and one.get("kind") is String and KINDS.has(one.kind) and one.get("n") is int \
			and ["by", "what", "with"].all(func(field: String) -> bool: return one.get(field) is String)


static func _is_sound(paper: Variant) -> bool:
	if not paper is Dictionary:
		return false
	var fresh := none()
	if not fresh.keys().all(func(field: String) -> bool: return typeof(paper.get(field)) == typeof(fresh[field])):
		return false
	if not paper.told.values().all(func(one: Variant) -> bool: return one is Dictionary and one.get("n") is int and one.get("day") is int):
		return false
	if not (paper.seen_in.values() + paper.nodded.values()).all(func(day: Variant) -> bool: return day is int):
		return false
	var page: Dictionary = paper.page
	if page.is_empty():
		return true
	return page.get("day") is int and page.get("front") is Dictionary and page.front.get("kind") is String and page.front.get("id", "") is String \
			and page.front.get("took", 0) is int and page.front.get("mark", 0) is int and page.get("moments") is Array and page.moments.all(is_moment)


# What someone who's never been here starts with. They weren't here for what's happened, so theirs is the story so far.
static func for_new(state: Dictionary) -> Dictionary:
	return {"read": state.paper.number, "is_new": state.paper.first > 0 or not state.paper.told.is_empty()}


# Someone's opened it.
static func read(state: Dictionary, mark: Dictionary) -> Dictionary:
	var is_again: bool = mark.get("on", 0) == state.day
	return {"read": state.paper.number, "is_new": false, "on": state.day,
		"before": mark.get("before", 0) if is_again else mark.get("read", 0), "was_new": mark.get("was_new", false) if is_again else mark.get("is_new", false)}


# Whether there's real news somebody hasn't read, which is all that puts the "!" over the mailbox.
static func has_news_for(state: Dictionary, name: String) -> bool:
	var mark: Variant = state.get("people", {}).get(name, {}).get("paper")
	if not mark is Dictionary or not state.get("paper") is Dictionary or state.paper.page.is_empty():
		return false
	return state.paper.number > mark.get("read", 0) or mark.get("is_new", false) and not state.paper.told.is_empty()


# The biggest round number the takings have been past.
static func round_under(took: int) -> int:
	var out := 0
	for one: int in ROUND:
		if took >= one:
			out = one
	return out


static func stop_name(state: Dictionary) -> String:
	var name: String = state.get("place_name", "")
	return name if name != "" else THE_STOP


# Today's page as somebody sees it: {day, is_new, head, words, pic, late: [lines], moments: [lines], notice}, or {} when there isn't one yet.
# late is what was in while they were away, or for someone new, all of it.
static func page_for(state: Dictionary, name: String) -> Dictionary:
	var page: Dictionary = state.get("paper", none()).page
	if page.is_empty():
		return {}
	var mark: Dictionary = state.people.get(name, {}).get("paper", {})
	var is_again: bool = mark.get("on", 0) == state.day
	var before: int = mark.get("before", 0) if is_again else mark.get("read", 0)
	var is_new: bool = mark.get("was_new", false) if is_again else mark.get("is_new", false)
	var out := _so_far(state, name) if is_new else _front(state, page.front)
	var late: Array = state.paper.told.keys().filter(func(id: String) -> bool:
		return not big(id).is_empty() and (is_new or state.paper.told[id].n > before and not (page.front.get("kind") == "big" and page.front.get("id") == id)))
	# The newest first, and of those told together, the best first.
	var order := BIG.map(func(one: Dictionary) -> String: return one.id)
	late.sort_custom(func(a: String, b: String) -> bool:
		return state.paper.told[a].day > state.paper.told[b].day if state.paper.told[a].day != state.paper.told[b].day else order.find(a) < order.find(b))
	out.late = late.slice(0, MOST_LATE).map(func(id: String) -> String:
		var day: int = state.paper.told[id].day
		return (Seasons.words(day) + ". " if day > 0 else "") + _filled(state, big(id).line))
	if late.size() > MOST_LATE:
		out.late.append(OLDER % (late.size() - MOST_LATE))
	out.day = page.day
	out.is_new = is_new
	out.moments = page.moments.map(func(moment: Dictionary) -> String: return moment_words(state, moment))
	if out.moments.is_empty():
		out.moments = [QUIET % stop_name(state)]
	out.notice = PaperStories.NOTICES[page.day % PaperStories.NOTICES.size()]
	return out


static func _front(state: Dictionary, front: Dictionary) -> Dictionary:
	match front.get("kind", ""):
		"big":
			var story := big(front.get("id", ""))
			if not story.is_empty():
				return {"head": _filled(state, story.head), "words": _filled(state, story.words), "pic": Seasons.of(int(state.day)) if story.pic in Seasons.ALL else story.pic}
		"first":
			return {"head": "G'DAY, HIGHWAY!", "pic": "truck",
				"words": _filled(state, "This paper now goes all the way out to {stop}, and there'll be one in the mailbox every morning. If you do something good, don't be shy. We'll hear about it.")}
		"best":
			return {"head": "BEST DAY YET", "pic": "coin",
				"words": _filled(state, "{stop} took $%d yesterday, and it's the first time a day has gone past $%d. Whatever's going on out there, keep at it." % [front.get("took", 0), front.get("mark", 0)])}
	var local := PaperStories.story(front.get("id", ""))
	if local.is_empty():
		# One that's gone since.
		local = PaperStories.STORIES[0]
	return {"head": local.head, "words": local.words, "pic": local.pic}


# For someone reading their first one, who wasn't here from the start.
static func _so_far(state: Dictionary, name: String) -> Dictionary:
	var words := "Welcome to {stop}. It's %s" % Seasons.words(state.day)
	if Unlocks.is_on(state):
		words += ", and the chapter's called %s" % Unlocks.CHAPTERS[clampi(int(state.get("chapter", 1)), 1, Unlocks.CHAPTERS.size()) - 1].name
	words += "."
	var crew: Array = state.people.keys().filter(func(one: String) -> bool: return one != name)
	if not crew.is_empty():
		words += " You'll run into %s. Say g'day." % TownWords.names(crew)
	return {"head": "THE STORY SO FAR", "words": _filled(state, words), "pic": "contacts"}


static func moment_words(state: Dictionary, moment: Dictionary) -> String:
	var kind: Dictionary = KINDS[moment.kind]
	var what: String = moment.get("what", "")
	match kind.get("what", ""):
		"build":
			what = _some(Things.BUILDS[what].name) if Things.BUILDS.has(what) else "something new"
		"item":
			what = Things.ITEMS[what].name.to_lower() if Things.ITEMS.has(what) else "things"
		"one":
			what = TownStock.a(what) if TownStock.is_find(what) else _a(Things.ITEMS[what].one) if Things.ITEMS.get(what, {}).has("one") else _some(Things.ITEMS[what].name) if Things.ITEMS.has(what) else "something new"
		"beside":
			what = "beside the " + _lowered(Things.BUILDS[what].name) if Things.BUILDS.has(what) else "under the gums"
	var says: String = kind.says[posmod(int(moment.get("way", 0)), kind.says.size())]
	return _filled(state, says, {"by": moment.by, "with": moment.get("with", ""), "n": str(moment.get("n", 1)), "what": what})


# "a brick oven", or "some shelves".
static func _some(name: String) -> String:
	return "some " + _lowered(name) if name.ends_with("s") and not name.ends_with("ss") else _a(name)


# "an anvil", "a box of chicken wings", "a Help Wanted sign".
static func _a(name: String) -> String:
	var words := _lowered(name)
	return ("an " if words.left(1).to_lower() in ["a", "e", "i", "o", "u"] else "a ") + words


# As it's said in a sentence. A sign with a name of its own keeps its capitals.
static func _lowered(name: String) -> String:
	var second := name.get_slice(" ", 1) if " " in name else ""
	if second != "" and second != second.to_lower() and second != second.to_upper():
		return name
	return TownStock._lowered(name)


# All in one go, so nothing in a name is ever filled in too. The first letter's a capital, whatever's put there.
static func _filled(state: Dictionary, words: String, with := {}) -> String:
	var out := words.format({"stop": stop_name(state)}.merged(with))
	return out.left(1).to_upper() + out.substr(1)


# Every name in it, for someone back under a new one. See People.
static func rename(paper: Variant, from: String, to: String) -> void:
	if not paper is Dictionary:
		return
	for field in ["seen_in", "nodded"]:
		People.rekey(paper.get(field), from, to)
	if paper.get("page") is Dictionary and paper.page.get("moments") is Array:
		paper.page = paper.page.merged({"moments": renamed(paper.page.moments, from, to)}, true)


# A copy of a list of moments, with from as to.
static func renamed(moments: Array, from: String, to: String) -> Array:
	return moments.map(func(one: Dictionary) -> Dictionary:
		var out := one.duplicate()
		for field in ["by", "with"]:
			if out.get(field) is String and out[field] == from:
				out[field] = to
		return out)
