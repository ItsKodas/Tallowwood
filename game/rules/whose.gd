class_name Whose
extends RefCounted

# Whose work something is. Food carries by, a player's id or staff:<name>, and nothing at all when nobody knows. A player's id is
# their person's whose, which isn't always the one their points go by (Unlocks.player_of): whoever hosts shares the first host's
# points, and a friend opening the save mustn't be thanked for all the first host made.
# Buildings, trays, baskets and soil keep a character's name instead, which id_of turns into one of these.
# state.played_as is {player's id: the character they played last}, and state.was_player {an id a player had: theirs now}, for
# food marked before it changed.

const STAFF := "staff:"

# What drivers say to thank someone, {by} being their name. made and grew are about them and the ones with _self are to them, when
# it's them who handed it over. ripper's for the best there is (Trades), one is for a single thing that isn't hot, warm for what's hot or just baked, lots for more than one,
# and fresh for a crop just picked. taught is about who staff learnt a dish from, served is to whoever handed it over, and took about whoever took the order. The last are for
# seats they built, with seat for any of those.
const LINES := {
	"made": ["This is {by}'s work, isn't it? Beauty.", "Tell {by} good on 'em.", "{by} made this? Good stuff.", "Compliments to {by}, eh?", "{by}'s been busy. Beauty.", "You can tell when {by}'s made something.", "Someone give {by} a medal.", "{by} knows what's what.", "Is this {by}'s? Thought so.", "Tell {by} it was worth the drive."],
	"one": ["Is this one of {by}'s?", "{by} made this one? Lucky me.", "This one's got {by} written all over it."],
	"ripper": ["Ripper feed. Tell {by} from me.", "{by} made this? That's a ripper.", "Best I've had all year. Tell {by}.", "Whatever {by}'s doing, don't stop.", "{by}'s outdone everyone with this."],
	"ripper_self": ["Ripper feed, {by}. Cheers.", "That's a ripper, {by}.", "Best I've had all year, {by}.", "Whatever you're doing, {by}, don't stop.", "You've outdone yourself, {by}."],
	"warm": ["Tell {by} it smells unreal.", "Still warm! Tell {by} I'm a fan.", "{by}'s timed that perfectly. Still warm."],
	"made_self": ["You made this, {by}? Beauty.", "Made it yourself, {by}? Legend.", "Looks great, {by}. Good on you.", "Your own work, {by}? Good stuff.", "You've got the knack, {by}.", "I came here for one of yours, {by}.", "Nice work, {by}. Really nice."],
	"warm_self": ["That smells unreal, {by}.", "Still warm! You're a star, {by}.", "Perfect timing, {by}. Still warm."],
	# With their name to that dish on a menu board (Perks.signer). {these} is "this is" for one, and "these are" for more or for chips.
	"signature": ["So {these} {by}'s famous {dish}?", "Saw {by}'s name on the board. Good call."],
	"signature_self": ["So {these} the famous {dish}, {by}?", "Saw your name on the board, {by}. Good call."],
	"grew": ["You can tell {by} looks after that garden.", "{by} grew this? Good on 'em.", "{by}'s got a green thumb, eh?", "{by} must talk to them. They look happy.", "Tell {by} the garden's paying off.", "I wish mine came up like {by}'s."],
	"lots": ["{by} grew this lot? Looks a treat.", "All this from {by}'s garden? Good season."],
	"fresh": ["Straight out of {by}'s garden, eh?", "Just picked? {by} doesn't muck about."],
	# And to a crop on the road sign.
	"signature_grew": ["So {these} {by}'s famous {dish}?", "Saw {by}'s name on the sign. Good call."],
	"signature_grew_self": ["So {these} the famous {dish}, {by}?", "Saw your name on the sign, {by}. Good call."],
	"ripper_grew": ["{by} grew this? That's a ripper.", "Haven't seen any this good in years. Tell {by} from me.", "Whatever {by} feeds them, I want some."],
	"ripper_grew_self": ["You grew this, {by}? That's a ripper.", "Haven't seen any this good in years, {by}.", "Whatever you feed them, {by}, I want some."],
	"grew_self": ["Grew it yourself, {by}? Good on you.", "You've got a green thumb, {by}.", "That's a good garden you've got, {by}.", "Mine never look like that, {by}.", "You must talk to them, {by}.", "Grown right here by you, {by}? Love it."],
	# In something they didn't make: {crops} is what of theirs (part_words), and {are_those} goes with it.
	"grew_in": ["{are_those} {by}'s {crops}? Beauty.", "{by} grew the {crops}? Good on 'em.", "You can taste {by}'s {crops} in it. Lovely.", "Tell {by} the {crops} made it."],
	"grew_in_self": ["{are_those} your {crops}, {by}? Beauty.", "You grew the {crops}, {by}? Good on you.", "I can taste your {crops}, {by}. Lovely.", "Your {crops} made it, {by}."],
	"ripper_grew_in": ["Ripper {crops}. Tell {by} from me."],
	"ripper_grew_in_self": ["Ripper {crops}, {by}."],
	"baked_in": ["Is that {by}'s bread? Beauty.", "Good bread, this. Tell {by} from me.", "{by}'s bread? That's the best bit.", "I'd eat {by}'s bread on its own."],
	"baked_in_self": ["Is that your bread, {by}? Beauty.", "Good bread, this, {by}.", "Your bread's the best bit, {by}.", "I'd eat your bread on its own, {by}."],
	"ripper_baked_in": ["Ripper bread, this. Tell {by} from me."],
	"ripper_baked_in_self": ["Ripper bread, this, {by}."],
	# A thunder egg out of the mine.
	"dug": ["{by} crack this one open? Beauty.", "{by} found this down the mine? Good on 'em."],
	"dug_self": ["You crack this one open, {by}? Beauty.", "Found this down the mine, did you, {by}? Good on you."],
	# To a Good one an Old hand on staff made (Skills), about a player who's shown how.
	"taught": ["That's how {by} does it.", "Tastes like one of {by}'s. Beauty.", "{by} showed them how to make this? Good on 'em.", "Just how {by} makes it. Lovely."],
	"taught_self": ["That's how you do it, {by}.", "Tastes like one of yours, {by}. Beauty.", "You showed them how to make this, {by}? Good on you.", "Just how you make it, {by}. Lovely."],
	"served": ["Cheers, {by}.", "Ta, {by}. You're a legend.", "Thanks, {by}. That'll do me.", "Good on you, {by}.", "You're a champion, {by}.", "Cheers for that, {by}.", "Lovely, {by}. Ta.", "Much appreciated, {by}.", "Just the ticket. Thanks, {by}.", "You're a star, {by}.", "Too good, {by}. Cheers.", "Ta muchly, {by}.", "That's the one. Thanks, {by}.", "Beauty. Ta, {by}.", "You've made my day, {by}.", "Onya, {by}.", "Perfect. Thanks, {by}.", "Bless you, {by}.", "Ripper. Thanks, {by}.", "I owe you one, {by}.", "Spot on, {by}. Cheers.", "You're all right, {by}.", "Thanks a million, {by}.", "{by}, you're a lifesaver.", "Look at that. Thanks, {by}.", "Good as gold, {by}. Ta.", "Cheers, {by}. Have a good one.", "Exactly what I was after. Ta, {by}."],
	"took": ["{by} took my order. Tell {by} thanks.", "Say thanks to {by} for taking my order.", "{by} got my order spot on. Say thanks.", "Tell {by} the order was perfect.", "{by} looked after me. Pass on my thanks."],
	"seat": ["Good spot for a feed. Tell {by} thanks.", "Good seat, this. Cheers to {by}.", "{by} built this seat? My back says thanks.", "Nice spot {by} made here."],
	"bench": ["{by} knocked this bench together? Comfy.", "{by}'s bench? It doesn't even wobble."],
	"log_bench": ["{by} made the log seat? Good spot for it.", "Nothing wrong with a log. Good one, {by}."],
	"stump": ["A stump to sit on. Nice one, {by}.", "{by}'s found the best stump in Queensland."],
	"picnic_table": ["{by} built this table? Solid as.", "Proper table, this. Tell {by} good job."],
	# From someone who comes back (FamiliarFaces). off is when {best}, whose food they've had before, isn't playing and today's is {by}'s, and
	# {when} is today or tonight. again is about whoever made it before, and knows to whoever's served them before. back is their
	# second visit, when they say who they are ({me}), and back_known the same from someone who's had a yarn or is in a phone already. usual's at a
	# till and usual_box at an honesty box, with nobody to order from.
	"off": ["{best} off {when}? This one's {by}'s? Not bad.", "No {best} {when}? Good on {by} for filling in.", "Say g'day to {best} for me. {by}'s, is it? Lovely.", "Is {best} having a rest {when}? {by}'s done well."],
	"off_lots": ["{best} off {when}? These are {by}'s? Not bad.", "No {best} {when}? Good on {by} for filling in.", "Say g'day to {best} for me. {by}'s, are they? Lovely.", "Is {best} having a rest {when}? {by}'s done well."],
	"off_self": ["{best} off {when}? Cheers for looking after me, {by}.", "No {best} {when}? Good on you for filling in, {by}.", "Is {best} having a rest {when}? You've done well, {by}."],
	"knows": ["Good to see you, {by}.", "Me again, {by}.", "How's things, {by}?", "Hello again, {by}.", "{by}! Still here, I see.", "There's a face I know. G'day, {by}.", "I was hoping it'd be you, {by}.", "Back for more, {by}.", "How've you been, {by}?"],
	"again": ["{by}'s again? Beauty.", "I was hoping for some of {by}'s.", "Can't go wrong with {by}'s.", "More of {by}'s? My lucky day.", "I've been thinking about {by}'s since last time.", "{by}'s! I'd know it anywhere."],
	"again_self": ["Yours again, {by}? Beauty.", "I was hoping for some of yours, {by}.", "Another one of yours, {by}? Lucky me.", "I've been thinking about yours since last time, {by}."],
	"again_in": ["{by}'s {crops} again? Beauty.", "I was hoping for some of {by}'s {crops}.", "I came back for {by}'s {crops}."],
	"again_in_self": ["Your {crops} again, {by}? Beauty.", "I was hoping for some of your {crops}, {by}.", "I came back for your {crops}, {by}."],
	"back": ["Back again. I'm {me}, by the way.", "Me again. Name's {me}.", "Couldn't stay away. I'm {me}.", "Reckoned I'd stop in again. {me}'s the name.",
		"Good to be back. {me}, by the way.", "I liked it that much I came back. I'm {me}.", "I should say, I'm {me}. I'll be a regular soon.", "Second time here. I'm {me}. Hello.", "You'll get sick of me. I'm {me}.", "{me}. We didn't do names last time."],
	"back_known": ["Back again. Couldn't stay away.", "Reckoned I'd stop in again.", "Me again. Good to be back.", "Look who it is. Only me.", "I said I'd be back.", "You can't get rid of me.", "Here I am again. Like a bad penny.", "Good spot. Had to come back."],
	"my_seat": ["Good to be back on one of {by}'s seats.", "Never say no to one of {by}'s seats.", "{by}'s seats are worth coming back for.", "My favourite kind of seat. One of {by}'s."],
	"usual_box": ["Got my usual.", "Just grabbing the usual.", "The usual for me.", "Same again for me.", "My usual. Ta.", "You know what I'm here for.", "The usual. I'm a creature of habit.", "Usual's here. Good.", "One usual, thanks, box."],
	"usual": ["The usual, thanks.", "Just the usual, thanks.", "Same as always, thanks.", "You know me. The usual.", "The usual. Why change it?", "My usual, if there's some going.", "Usual, please. I've been looking forward to it.", "I'll have what I always have.", "The usual. Surprise nobody.", "Go on, the usual."],
}
# What's in something, when it isn't said as many: "Jo's lettuce", but "Jo's tomatoes".
const PART_WORDS := {"lettuces": "lettuce", "pumpkins": "pumpkin", "pineapples": "pineapple", "wheat": "wheat", "loaves": "bread", "beetroot": "beetroot", "sweet_corn": "corn", "watermelons": "watermelon"}
# The seats there's something to say about.
const SEATS := ["bench", "log_bench", "stump", "picnic_table"]


# The id of whoever goes by this name here, or "" for nobody known. A name that's a player's and staff's is the player's. In a save
# from before whose, anyone who's hosted has the first host's id, so until they're back there's no telling whose is theirs.
static func id_of(state: Dictionary, name: String) -> String:
	if state.get("people", {}).has(name):
		var player := Unlocks.player_of(state, name)
		return state.people[name].get("whose", player if player != str(state.get("host_player", "")) else "")
	return STAFF + name if name != "" and state.get("staff", {}).has(name) else ""


static func is_staff(by: String) -> bool:
	return by.begins_with(STAFF)


# The id someone with this one goes by now.
static func now(state: Dictionary, by: String) -> String:
	return state.get("was_player", {}).get(by, by)


# What to call them: the character that player played last, by its name now, or staff who are still here. "" for nobody to name.
static func name_of(state: Dictionary, by: String) -> String:
	if is_staff(by):
		var name := by.trim_prefix(STAFF)
		return name if state.get("staff", {}).has(name) else ""
	var id := now(state, by)
	if id == "":
		return ""
	var last: String = state.get("played_as", {}).get(id, "")
	if state.get("people", {}).has(last) and id_of(state, last) == id:
		return last
	for name: String in state.get("people", {}):
		if id_of(state, name) == id:
			return name
	return ""


# A stamp for food made by whoever goes by this name: {by}, or {} for nobody known.
static func mark(state: Dictionary, name: String) -> Dictionary:
	var id := id_of(state, name)
	return {"by": id} if id != "" else {}


# Someone's joined or opened the save, on every PC: change is Progress.meet's, with whose the id their work goes by and was_whose the
# one it did, if that's only theirs.
static func met(to: Dictionary, change: Dictionary) -> void:
	var person: Variant = to.people.get(change.name)
	if person is Dictionary:
		person.whose = change.whose
		Christmas.met(to, change.name, change.whose)
	if change.has("was_whose"):
		changed(to, change.was_whose, change.whose)
	to.get_or_add("played_as", {})[change.whose] = change.name
	# An id somebody's using is never an old one of someone else's.
	to.get_or_add("was_player", {}).erase(change.whose)


# A player's known by a new id, on every PC. Each old one leads straight to the newest, and never round in a circle.
static func changed(to: Dictionary, from: String, player: String) -> void:
	var was: Dictionary = to.get_or_add("was_player", {})
	for old: String in was:
		if was[old] == from:
			was[old] = player
	was[from] = player
	was.erase(player)
	to.get_or_add("played_as", {}).erase(from)
	FamiliarFaces.changed(to, from, player)
	Trades.changed(to, from, player)
	Perks.changed(to, from, player)
	Ingredients.changed(to, from, player)
	Miners.changed(to, from, player)
	MineState.changed(to, from, player)
	Nadine.changed(to, from, player)
	Christmas.changed(to, from, player)


# A broken save's are mended.
static func drop_bad(state: Dictionary) -> void:
	for person: Variant in state.get("people", {}).values():
		if person is Dictionary and person.has("whose") and not person.whose is String:
			person.erase("whose")
	for field in ["played_as", "was_player"]:
		if not state.has(field):
			continue
		var all: Variant = state[field]
		state[field] = {}
		if all is Dictionary:
			for key in all:
				if key is String and all[key] is String:
					state[field][key] = all[key]


# What could be said for one of a customer's thanks (see Thanks.sold), before their name's in it. is_to_them is whether they're the
# one being spoken to, and is_signed whether a menu board has their name to it.
static func lines_for(one: Dictionary, is_to_them: bool, is_signed := false) -> Array:
	var kinds: Array = [one.how + "_self" if is_to_them and LINES.has(one.how + "_self") else one.how]
	match one.how:
		"grew_in", "baked_in":
			if Trades.grade_of(one) == Trades.RIPPER:
				kinds.append("ripper_" + one.how + ("_self" if is_to_them else ""))
		"made":
			if Trades.grade_of(one) == Trades.RIPPER:
				kinds.append("ripper_self" if is_to_them else "ripper")
			if is_signed:
				kinds.append("signature_self" if is_to_them else "signature")
			var is_warm: bool = Dishes.is_hot(one.item) or Baking.is_home(one.item) and one.is_fresh
			if is_warm:
				kinds.append("warm_self" if is_to_them else "warm")
			if one.many == 1 and not Dishes.is_hot(one.item) and not is_to_them:
				kinds.append("one")
		"grew":
			if Trades.grade_of(one) == Trades.RIPPER:
				kinds.append("ripper_grew_self" if is_to_them else "ripper_grew")
			if is_signed:
				kinds.append("signature_grew_self" if is_to_them else "signature_grew")
			if one.many > 1 and not is_to_them:
				kinds.append("lots")
			if one.is_fresh and not is_to_them:
				kinds.append("fresh")
	return kinds.reduce(func(all, kind): return all + LINES[kind], [])


# A line with what of theirs is in it put in: {crops} and {are_those}.
static func part_words(line: String, what: String) -> String:
	return line.replace("{crops}", PART_WORDS.get(what, Promotion.said_words(what))).replace("{are_those}", "Is that" if PART_WORDS.has(what) else "Are those")


static func seat_lines(what: String) -> Array:
	return LINES[what] + LINES.seat if what in SEATS else []
