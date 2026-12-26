class_name RestTalk
extends RefCounted

# Chatting with travellers at the rest area: who they are, and what they say, put together from the pieces in TalkLines
# and StoryLines.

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


# A whole chat: {lines, topic, is_story, said}. facts are Voices.talk_facts: every piece has to be true now and for as long as we're talking.
# heard is every topic anyone listening has heard already, and said is Said.key_of for what's in it.
static func chat(state: Dictionary, facts: Array, id: int, me: String, heard: Array, tells_story: bool, luck: RandomNumberGenerator) -> Dictionary:
	var story: Variant = _one_of(state, StoryLines.STORIES.filter(func(one): return not one.id in heard), facts, luck) if tells_story else null
	var topic: Variant = story
	if topic == null:
		topic = _one_of(state, TalkLines.TOPICS.filter(func(one): return not one.id in heard), facts, luck)
	# They've heard it all, so it's whatever was longest ago. A story never comes back just to fill a gap.
	if topic == null:
		topic = _one_of(state, TalkLines.TOPICS, facts, luck)
	return _whole(state, [_one_of(state, TalkLines.OPENINGS, facts, luck), topic, _one_of(state, TalkLines.GOODBYES, facts, luck)], id, me).merged({"topic": topic.id if topic != null else "", "is_story": story != null})


# Picking up where we left off with someone who's been before: as chat, or {} if there's nothing to pick up.
static func again(state: Dictionary, facts: Array, id: int, me: String, after: String, luck: RandomNumberGenerator) -> Dictionary:
	var follows := StoryLines.AGAIN.filter(func(one): return one.after == after)
	if follows.is_empty():
		return {}
	return _whole(state, [follows[0], _one_of(state, TalkLines.GOODBYES, facts, luck)], id, me).merged({"topic": follows[0].id, "is_story": false})


# Whether enough days have gone by for someone (state.regulars) to have the rest of it to tell.
static func is_ready(regular: Dictionary, day: int) -> bool:
	var follows := StoryLines.AGAIN.filter(func(one): return one.after == regular.get("topic", ""))
	return day >= regular.day + (follows[0].get("days", 1) if not follows.is_empty() else 1)


# These pieces, one after another: {lines, said}.
static func _whole(state: Dictionary, pieces: Array, id: int, me: String) -> Dictionary:
	pieces = pieces.filter(func(one): return one != null)
	var place: String = state.get("place_name", "")
	var words := {"{me}": me, "{name}": Names.first_of(name_of(state, id)), "{place}": place if place != "" else "this place"}
	return {"lines": fill(pieces.reduce(func(all, one): return all + one.lines, []), words, name_of(state, id)), "said": pieces.map(Said.key_of)}


static func _one_of(state: Dictionary, pieces: Array, facts: Array, luck: RandomNumberGenerator) -> Variant:
	return Said.choose(state.get("said", {}), Said.now(state), pieces, facts, luck)


# Whether a topic has more to it next time.
static func goes_on(topic: String) -> bool:
	return StoryLines.AGAIN.any(func(one): return one.after == topic)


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
