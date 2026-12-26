class_name NadineLines
extends RefCounted

# Everything Nadine says (docs/superpowers/specs/2026-12-26-nadine-design.md), in the shape chats take (Chats). How she comes and what's kept
# is in Nadine. {me} and {place} are filled in by RestTalk.fill, and {maker}, {someone} and {teller} here.
# One line in each scene has counts: whoever's heard that far has been told it.

const NOTEBOOK := 1
const PENCIL := 2
const GEARBOX := 3
const FOR_WILF := 4
const DOOR := 5
const PEN := 6

# What the choice to see the page does (Main), and how the line that opens it starts.
const SHOW := "nadines_page"

# What's in them has to be cooked first, so Wilf can't eat it at the desk.
const COOK_FIRST := ["pumpkins", "potatoes"]

# Between visits: any time (known only once she's said who Duchess is), waiting to tell the last of it, and once it's all told.
const ANY_TIME := [
	{"says": "Don't mind me. I'm only here to be fussy."},
	{"says": "I've eaten at every servo on the motorway. That's why I'm here."},
	{"says": "The radio's stuck on one station. I know a lot about tractors now."},
	{"says": "Duchess says g'day. She'd come in, but she's shy.", "met": true},
]
const WAITING := [
	{"says": "Wilf's still thinking. The plant's worried."},
	{"says": "No news. Wilf went for a walk. Wilf doesn't walk."},
	{"says": "Came the whole way in fourth. Don't tell Wilf."},
	{"says": "There's news coming. I'd rather only tell it once.", "friends": true},
]
const AFTER := [
	{"says": "Still in pen. I checked."},
	{"says": "Wilf asked what I had. I read it out twice."},
	{"says": "Third gear's gone so quiet I miss it."},
	{"says": "Wilf's bought a second plant. I think it's going well."},
	{"says": "Wilf used to give marks out of ten. Nobody ever got ten."},
	{"says": "I've been telling people about you. Not everyone. The good ones."},
]

# For whoever missed a step: what she starts with when there's someone to name, and the rest.
const CAUGHT_UP := {
	NOTEBOOK: ["Did {teller} tell you about the book?", "I write down every good feed on the run. You lot are on trial."],
	PENCIL: ["Did {teller} tell you?", "This place is in my book of good feeds. In pencil, mind."],
	GEARBOX: ["Did {teller} tell you about the gearbox?", "That noise is Duchess, my truck. Wilf's offered me a new one. Wilf's the boss, and taught me to drive."],
	FOR_WILF: ["Did {teller} tell you?", "Wilf, my boss, wants me in a new truck that never leaves the motorway. So last time I took Wilf a feed from here."],
	DOOR: ["Did {teller} tell you?", "Wilf, my boss, had some of your lot's food, then wrote in my book. First time in nine years."],
	PEN: ["Did {teller} show you the page?", "Here. This place is in my book, in pen."],
}

# For everyone who's on, as she comes to tell the last of it, and once she has.
const HERE := "Nadine's here, and she's got news. She's by her truck."
const IN_THE_BOOK := "Nadine's put this place in her book, in pen. Have a look on your phone, under Trades."
# For whoever made what Wilf had, if they're on but weren't there to hear it.
const NAMED := "Nadine's told the others Wilf wrote your name in her book."
# On the card for whoever was away (MissedCard).
const TELL_MAKER := "Tell {maker} Wilf wrote their name down."
const TELL_ALL := "They're in the book. In pen."

# The page. {item} starts a line with a capital, and {things} is the same inside one.
const PLACE_LINE := "An hour out of the way. Worth it."
const FROM_WILF := "Nadine's right. Save me a seat. W."
const PAGE := {
	"made": ["{item}. Ask for them.", "The {things}. Get two.", "Makes the {things}. Don't share."],
	# Bread's not a them.
	"bread": ["The bread. Get there early.", "Bakes the bread. You can smell it from the road.", "Bread like that. Get two."],
	"grew": ["Grew the {things}. You can tell.", "The {things}. Straight out of the garden.", "Green thumb. Get the {things}."],
	# For whoever's good at a trade, when there's no telling what people have had of theirs.
	Trades.COOK: ["In the kitchen. Order something.", "Cooks. Go in hungry."],
	Trades.BAKER: ["At the oven. Follow your nose.", "Bakes. Go in hungry."],
	Trades.GROWER: ["In the garden. You can tell.", "Grows things. Eat them."],
	"served": ["Knows what you want before you do.", "Looks after you. Properly.", "Good hands to be in."],
	"built": ["Built the seat. Sit in it.", "Good with a hammer. Have a sit-down and see.", "Put the seat in. My back says thanks."],
	"builder": ["Built plenty round here. None of it wobbles.", "Handy. Look around, you'll see.", "Put a lot of this up. It's still standing."],
	"mined": ["Goes down that mine. Comes back up, so far.", "Always a bit dusty. Ask about the mine.", "Knows that mine. Bring a light."],
	"one": ["One of this lot. That'll do me.", "Here too. Glad of it.", "Says g'day and means it."],
}


# A step's lines. facts is {maker: who made or grew what she had (or what Wilf had, for DOOR), is_mine: whether that's whoever's talking,
# is_garden: whether it's staff's crop with nobody to name, someone: who else to thank, or "", someone_did: "served" or "built", someone_is_me,
# many, item, grade, is_solo}.
static func scene(step: int, facts: Dictionary) -> Array:
	var out := []
	match step:
		NOTEBOOK: out = _notebook()
		PENCIL: out = _pencil(facts)
		GEARBOX: out = _gearbox()
		FOR_WILF: out = _for_wilf(facts)
		DOOR: out = _door(facts)
		PEN: out = _pen()
	return _named(out, {"{maker}": facts.get("maker", ""), "{someone}": facts.get("someone", "")})


# What she says to someone who missed a step. teller is who she told it to, or "" with nobody to name.
static func caught_up(step: int, teller: String) -> Array:
	var said: Array = CAUGHT_UP[step]
	return _named([them("plain", " ".join(said) if teller != "" else said[1], true)], {"{teller}": teller})


# The lines she could say between visits, with nothing new to tell.
static func between(done: int, is_solo: bool) -> Array:
	var all: Array = AFTER if done >= PEN else ANY_TIME + (WAITING if done == DOOR else [])
	return all.filter(func(one): return not (one.get("met", false) and done < NOTEBOOK) and not (one.get("friends", false) and is_solo)).map(func(one): return one.says)


# Asked for a chat with nothing to tell, once the page is there to look at.
static func ask_for_page() -> Array:
	return [{"who": "me", "choices": [
		{"mood": "happy", "says": "Can I see our page?", "does": SHOW, "then": [them("happy", "Go on. Mind the sauce.")]},
		{"mood": "plain", "says": "Good to see you, Nadine.", "then": [them("happy", "You too, {me}.")]}]}]


# A line on the page, after the name: entry is Nadine.page's.
static func page_line(entry: Dictionary) -> String:
	var kind: String = "bread" if entry.kind == "made" and entry.item == "loaves" else entry.kind
	var lines: Array = PAGE[kind]
	var things: String = Promotion.said_words(entry.item) if entry.item != "" else ""
	return lines[posmod(entry.n, lines.size())].replace("{things}", things).replace("{item}", things.left(1).to_upper() + things.substr(1))


static func them(mood: String, says: String, counts := false) -> Dictionary:
	return {"who": "them", "mood": mood, "says": says}.merged({"counts": true} if counts else {})


static func me(mood: String, says: String) -> Dictionary:
	return {"who": "me", "mood": mood, "says": says}


static func _pick(choices: Array) -> Dictionary:
	return {"who": "me", "choices": choices}


static func _if_said(mood: String, says: String, then: Array) -> Dictionary:
	return {"mood": mood, "says": says, "then": then}


static func _named(lines: Array, words: Dictionary) -> Array:
	return RestTalk.fill(lines, words, RestTalk.THEM)


static func _notebook() -> Array:
	return [
		them("plain", "Hang on. I'm only writing something down."),
		_pick([
			_if_said("thinking", "What are you writing?", [
				them("plain", "Whether I'd pull in here again."),
				me("plain", "And would you?"),
				them("cheeky", "Ask me in fifty k. The first minute's just hunger talking.")]),
			_if_said("cheeky", "Is it about us? Is it good?", [
				them("plain", "It's about the food. People get in later, if they last.")])]),
		them("happy", "Nadine. The truck's Duchess. She's thirty-one and she hates hills."),
		me("happy", "{me}. What are you carrying?"),
		them("sad", "Blueberries. A whole truck of them, and I'm not allowed one."),
		them("plain", "Blueberries up, sweet potatoes home. The motorway's an hour quicker."),
		me("thinking", "So why come this way?"),
		them("thinking", "I'm looking for a good feed. I'll let you know.", true),
	]


static func _pencil(facts: Dictionary) -> Array:
	var out := [
		them("plain", "Well, I pulled in again. So that's that answered."),
		me("happy", "Are we in the book?"),
		them("plain", "In pencil. Nobody gets pen first go."),
		_pick([
			_if_said("thinking", "Why's so much of it crossed out?", [
				them("sad", "Shut. The motorway went round them, and that was that."),
				them("plain", "Fourteen places on this page. Two still have the lights on.")]),
			_if_said("cheeky", "That's not all your writing.", [
				them("happy", "Sharp eyes. The front half's Wilf's.")])]),
		them("happy", "Wilf taught me to drive. Nine years ago Wilf got a desk, and I got the book."),
		them("thinking", "\"Write down the good ones,\" Wilf said. \"The road won't do it for you.\""),
		them("plain", "Now, I need a name. Who do I put down for what I had?"),
	]
	if facts.is_garden:
		out.append_array([me("happy", "Straight out of the garden."), them("cheeky", "The garden. Right. Tell the garden I came an hour out of my way.")])
	elif facts.is_mine:
		out.append_array([me("happy", "That was me."), them("cheeky", "Was it? Then I came an hour out of my way for you, {me}. Don't let it go to your head.")])
	else:
		out.append_array([me("happy", "That was {maker}."), them("thinking", "{maker}. Right. Tell {maker} I came an hour out of my way.")])
	if facts.get("someone", "") != "":
		if facts.someone_did == "built":
			out.append(them("plain", "And there's a seat here %s built. That goes in too." % ("you" if facts.someone_is_me else "{someone}")))
		else:
			out.append(them("plain", "And you looked after me, {me}. That goes in too." if facts.someone_is_me else "And {someone} looked after me. That goes in too."))
	out[-1].counts = true
	return out


static func _gearbox() -> Array:
	return [
		them("unsure", "Did you hear me pull in? Be honest."),
		_pick([
			_if_said("unsure", "I heard something.", [them("sad", "That was third gear.")]),
			_if_said("cheeky", "I thought someone had hit a cow.", [them("laugh", "That was third gear. The cow's fine.")])]),
		them("plain", "The gearbox is on its way out. She's safe, she's been checked. She's just loud and slow."),
		them("cheeky", "Like me before breakfast."),
		me("thinking", "Can it be fixed?"),
		them("plain", "Anything can be fixed. Wilf says it'd cost more than Duchess is worth."),
		me("thinking", "Who's Wilf again?"),
		them("plain", "Taught me to drive. Runs the company now. There's a plant on the desk."),
		them("thinking", "There's a new truck going, if I want it. Picks its own gears. The seat heats up.", true),
		_pick([
			_if_said("happy", "That sounds pretty good.", [them("thinking", "It does, doesn't it? That's what's bothering me.")]),
			_if_said("sad", "What happens to Duchess?", [them("sad", "I didn't ask. I should've asked.")])]),
	]


static func _for_wilf(facts: Dictionary) -> Array:
	var out := [
		them("sad", "Wilf wants an answer about the new truck."),
		me("thinking", "What's the catch?"),
		them("plain", "It comes with a new run. Motorway, the whole way. A computer picks where I stop."),
		them("sad", "It won't pick here."),
		_pick([
			_if_said("sad", "We'd miss you.", [them("unsure", "Don't. I've got to drive after this.")]),
			_if_said("angry", "Tell Wilf no!", [them("laugh", "You tell Wilf. Wilf taught me to reverse. I can't win an argument with Wilf.")]),
			_if_said("thinking", "What do you want to do?", [them("thinking", "I want the warm seat and the old road. Nobody's selling those together.")])]),
		them("plain", "Thing is, Wilf wrote half this book. Hasn't opened it since the desk."),
		them("plain", "It's all servo sandwiches at that desk now. The plastic triangle sort."),
		them("cheeky", "So I got %s for Wilf. No speech. I'll just put %s down next to the plant." % (["some of these", "them"] if facts.many > 1 else ["a second one of these", "it"])),
	]
	if facts.is_garden:
		out.append_array([me("happy", "Is that out of our garden?"), them("happy", "It is. If that doesn't do it, nothing will.")])
	elif facts.is_mine:
		out.append_array([me("surprised", "That's mine. You're taking Wilf mine?"), them("happy", "I am. If that doesn't do it, nothing will.")])
	else:
		out.append_array([me("happy", "Is that {maker}'s?"), them("happy", "It is. If that doesn't do it, nothing will.")])
	out[-1].counts = true
	return out


static func _door(facts: Dictionary) -> Array:
	var it := "them" if facts.many > 1 else "it"
	var out := [
		them("happy", "I did it. Put %s on Wilf's desk and didn't say a word." % it),
		me("surprised", "What did Wilf say?"),
		them("plain", "Nothing. Looked at %s. Looked at me. Got up and shut the door." % it),
	]
	if facts.item in COOK_FIRST:
		out.append(them("laugh", "Wilf took %s home. Came in early next morning to tell me how to cook %s." % [it, it]))
	else:
		if facts.item == "hot_chips":
			out.append(them("laugh", "Stone cold by then, too. Wilf ate every one."))
		match facts.grade:
			Trades.RIPPER: out.append(them("happy", "Half an hour, that door was shut. The phone rang twice and Wilf let it."))
			Trades.GOOD: out.append(them("happy", "Ten minutes, that door was shut. Wilf never stops for ten minutes."))
			_: out.append(them("happy", "Then it opened, and Wilf said, \"That's honest, that is.\" From Wilf, that's a speech."))
	out.append_array([
		them("surprised", "And then Wilf asked for the book."),
		them("happy", "Read the front half standing up. Laughed at some. Went quiet at others."),
	])
	if facts.is_garden:
		out.append(them("happy", "Then it was, \"Whose is this?\" I said it came out of your garden. And Wilf wrote that down."))
	elif facts.is_mine:
		out.append(them("happy", "Then it was, \"Whose is this?\" I gave Wilf your name, {me}. And Wilf wrote it down."))
	else:
		out.append(them("happy", "Then it was, \"Whose is this?\" I said {maker}'s. And Wilf wrote it down."))
	out.append_array([
		them("thinking", "First thing Wilf's put in that book in nine years."),
		_pick([
			_if_said("happy", "So you're keeping the old road?", [them("cheeky", "Wilf's thinking. You can hear it from the car park.")]),
			_if_said("thinking", "What about the new truck?", [them("plain", "Still sitting there with its warm seat. I haven't looked at it. Much.")])]),
		them("happy", "I'll know next time. Keep a seat for me." if facts.is_solo else "I'll know soon. Get the others here, would you? I hate telling a thing twice.", true),
	])
	return out


static func _pen() -> Array:
	return [
		them("happy", "Did you hear me pull in?"),
		me("surprised", "No."),
		them("laugh", "No! That's third gear. That's what it's meant to sound like."),
		them("happy", "New gearbox. Wilf signed for it. Said a truck that knows the way is worth keeping."),
		me("surprised", "So you're staying on the old road?"),
		them("happy", "Every run. And there's this. Go on, have a look. It's in pen.", true),
		_pick([
			_if_said("cheeky", "An hour out of the way? Is that a complaint?", [
				them("happy", "That's the best mark there is. Nobody drives an extra hour for a complaint.")]),
			_if_said("happy", "Tell Wilf there's always a seat.", [
				them("happy", "I will. Wilf'll say it's too far. Then Wilf'll ask what's on.")])]),
		them("plain", "Right. We're off to find a hill."),
		them("happy", "See you next time, {me}."),
	]
