class_name RestTalk
extends RefCounted

# Chatting with travellers at the rest area: who they are, and what they say, put together from the pieces in TalkLines.

# What travellers were called before Names. Anyone met back then keeps this name, so it must never change.
const NAMES := {
	"male": ["Barry", "Col", "Darren", "Ray", "Trev", "Mick", "Gaz", "Neville", "Luke", "Hamish", "Tuan", "Raj", "Stavros", "Wayne", "Rob"],
	"female": ["Bev", "Deb", "Narelle", "Tash", "Kylie", "Joy", "Fiona", "Lin", "Sonia", "Rhonda", "Mel", "Anh", "Carmel", "Jodie", "Gail"],
}
# How near I have to be to start, how near friends hear it, and how long they wait for an answer.
const CHATS_WITHIN := 2.6
const HEARS_WITHIN := 8.0
const WAITS_FOR := 45.0
# Only one or two a day have a proper story.
const STORIES_A_DAY := 2
const STORY_CHANCE := 0.35
# One may speak first to someone sitting this near and doing nothing, at most this often.
const REMARKS_WITHIN := 3.5
const REMARKS_EVERY := 150.0
# A traveller with more to tell may be back another day, in the same car.
const COMES_BACK := 0.3
const TALKING := "Someone's already having a chat."
const NOT_SITTING := "Nobody's sitting there."
# A chat nobody's carrying on ends after this long, so the visitor can go.
const LONGEST_CHAT := 180.0
const THEM := "them"


# How a traveller looked before there were kinds and the newer choices. Anyone remembered from back then was dressed by
# this, so it must never change: newer choices go in Looks.CHOICES, never here.
const TODAY := {
	"gender": ["male", "female"],
	"skin": ["sand", "ivory", "honey", "bronze", "brown", "deep"],
	"hair": ["short", "none", "buzz", "curly", "ponytail", "long", "bun"],
	"hair_color": ["brown", "black", "dark_brown", "red", "blonde", "grey", "pink"],
	"beard": ["none", "stubble", "mustache", "full"],
	"hat": ["none", "cap", "beanie", "bucket", "straw"],
	"top": ["work", "tee", "singlet", "flannel", "hivis", "hoodie"],
	"color": ["red", "orange", "yellow", "green", "blue", "purple", "pink", "white"],
	"pants": ["jeans", "shorts", "cargo", "track", "overalls"],
	"pants_color": ["navy", "blue", "khaki", "olive", "brown", "charcoal"],
}


static func look_of(id: int) -> Dictionary:
	var luck := RandomNumberGenerator.new()
	luck.seed = id
	var look := {}
	for field: String in TODAY:
		look[field] = TODAY[field][luck.randi() % TODAY[field].size()]
	if look.gender == "female":
		look.beard = "none"
	return Looks.filled(look)


# What someone's called: as they were when we met them, or for a stranger, worked out from their id.
static func name_of(state: Dictionary, id: int) -> String:
	var known: Variant = state.get("known", {}).get(id)
	return known.name if known is Dictionary and known.get("name") is String else Names.made(id, look_of(id).gender)


static func old_name_of(id: int) -> String:
	var names: Array = NAMES.get(look_of(id).gender, NAMES.male)
	return names[(id * 7 + 3) % names.size()]


# Whether a piece fits here and now. at is where they're sitting, kind what they drive and who what kind of person they are.
# A piece can be only for some kinds of person, or keep away from what someone drives.
static func fits(when: Dictionary, state: Dictionary, at: Vector2, kind: String, who := "") -> bool:
	var hour := fposmod(state.hour, 24.0)
	if when.has("night") and Rest.is_night(hour) != when.night:
		return false
	if when.has("kind") and not kind in when.kind:
		return false
	if when.has("not_kind") and kind in when.not_kind:
		return false
	if when.has("who") and not who in when.who:
		return false
	if when.has("hour") and (hour < when.hour[0] or hour >= when.hour[1]):
		return false
	if when.has("has"):
		# Talk keyed on a kind is about something someone made, so never a town thing.
		var here := Rest.around(state, at, state.hour).filter(func(one): return not Rest.is_from_town(state, one)).map(func(one): return one.kind)
		if not when.has.all(func(what): return what in here):
			return false
	return true


# A whole chat: {lines, topic}. heard is every topic anyone listening has heard already.
static func chat(state: Dictionary, at: Vector2, kind: String, id: int, me: String, heard: Array, tells_story: bool, luck: RandomNumberGenerator, who := "") -> Dictionary:
	var fit := func(piece: Dictionary) -> bool: return fits(piece.get("when", {}), state, at, kind, who)
	var topics := TalkLines.TOPICS.filter(fit)
	var fresh := topics.filter(func(one): return not one.id in heard)
	var stories := fresh.filter(func(one): return one.story)
	var small := fresh.filter(func(one): return not one.story)
	# A story never comes back just to fill a gap.
	if small.is_empty():
		small = topics.filter(func(one): return not one.story)
	var topic: Dictionary = stories.pick_random() if tells_story and not stories.is_empty() else small.pick_random() if not small.is_empty() else {}
	var lines: Array = _one_of(TalkLines.OPENINGS.filter(fit), luck).lines + topic.get("lines", []) + _one_of(TalkLines.GOODBYES.filter(fit), luck).lines
	var place: String = state.get("place_name", "")
	return {"lines": fill(lines, {"{me}": me, "{name}": Names.first_of(name_of(state, id)), "{place}": place if place != "" else "this place"}, name_of(state, id)), "topic": topic.get("id", ""), "is_story": topic.get("story", false)}


# Picking up where we left off with someone who's been before: {lines, topic}, or {} if there's nothing to pick up.
static func again(state: Dictionary, at: Vector2, kind: String, id: int, me: String, after: String, luck: RandomNumberGenerator, who := "") -> Dictionary:
	var follows := TalkLines.AGAIN.filter(func(one): return one.after == after)
	if follows.is_empty():
		return {}
	var fit := func(piece: Dictionary) -> bool: return fits(piece.get("when", {}), state, at, kind, who)
	var lines: Array = follows[0].lines + _one_of(TalkLines.GOODBYES.filter(fit), luck).lines
	var place: String = state.get("place_name", "")
	return {"lines": fill(lines, {"{me}": me, "{name}": Names.first_of(name_of(state, id)), "{place}": place if place != "" else "this place"}, name_of(state, id)), "topic": follows[0].id, "is_story": false}


# Whether a topic has more to it next time.
static func goes_on(topic: String) -> bool:
	return TalkLines.AGAIN.any(func(one): return one.after == topic)


# Something to say to someone sitting nearby, or "".
static func remark(state: Dictionary, at: Vector2, kind: String, luck: RandomNumberGenerator, who := "") -> String:
	var fitting := TalkLines.REMARKS.filter(func(one): return fits(one.get("when", {}), state, at, kind, who))
	return "" if fitting.is_empty() else fitting[luck.randi() % fitting.size()].says


# Pieces that say when they fit count twice, so a fire gets talked about when there is one. Saying who they're for, or what
# they keep away from, is only so they fit, and doesn't count.
static func _one_of(pieces: Array, luck: RandomNumberGenerator) -> Dictionary:
	var weighted := []
	for piece in pieces:
		weighted.append(piece)
		if piece.get("when", {}).keys().any(func(field): return not field in ["who", "not_kind"]):
			weighted.append(piece)
	return {"lines": []} if weighted.is_empty() else weighted[luck.randi() % weighted.size()]


# The lines with names put in, and "them" turned into who they are.
static func fill(lines: Array, words: Dictionary, them: String) -> Array:
	var out := []
	for line: Dictionary in lines:
		var one := line.duplicate()
		if one.get("who", "") == THEM:
			one.who = them
		if one.has("says"):
			one.says = _put_in(one.says, words)
		if one.has("choices"):
			one.choices = one.choices.map(func(choice): return choice.merged({"says": _put_in(choice.says, words), "then": fill(choice.get("then", []), words, them)}, true))
		out.append(one)
	return out


static func _put_in(text: String, words: Dictionary) -> String:
	for word in words:
		text = text.replace(word, words[word])
	return text
