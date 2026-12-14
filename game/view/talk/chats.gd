class_name Chats
extends RefCounted

# Practice conversations, to see how people look while they talk. They aren't real regulars and nothing comes of them.
# A line is {who, mood, says}. who is someone in CAST, or ME. One with choices has a few things I can say, each with what
# comes after it. {me} is my name.

const ME := "me"
const CAST := {
	"Kev": {"gender": "male", "skin": "honey", "hair": "short", "hair_color": "grey", "beard": "full", "hat": "cap", "top": "singlet", "color": "yellow", "pants": "shorts", "pants_color": "navy"},
	"Marg": {"gender": "female", "skin": "ivory", "hair": "bun", "hair_color": "grey", "beard": "none", "hat": "none", "top": "flannel", "color": "purple", "pants": "jeans", "pants_color": "blue"},
	"Priya": {"gender": "female", "skin": "brown", "hair": "ponytail", "hair_color": "black", "beard": "none", "hat": "none", "top": "hoodie", "color": "blue", "pants": "track", "pants_color": "charcoal"},
	"Dougie": {"gender": "male", "skin": "sand", "hair": "buzz", "hair_color": "red", "beard": "mustache", "hat": "none", "top": "hivis", "color": "orange", "pants": "cargo", "pants_color": "khaki"},
	"Shell": {"gender": "female", "skin": "bronze", "hair": "bun", "hair_color": "black", "beard": "none", "hat": "none", "top": "work", "color": "green", "pants": "cargo", "pants_color": "navy"},
	"Davo": {"gender": "male", "skin": "ivory", "hair": "short", "hair_color": "blonde", "beard": "stubble", "hat": "cap", "top": "work", "color": "green", "pants": "cargo", "pants_color": "navy"},
}

# Who comes in the ambulance. Unlike the rest of these, they're really here.
const CREW := ["Shell", "Davo"]
# What they say, one or the other of them. {paid} is what it cost.
const CALL_OUTS := [
	[{"who": "Shell", "mood": "surprised", "says": "There you are. You had a bit of a lie down in front of a car."}, {"who": "Shell", "mood": "cheeky", "says": "Be careful next time, hey? Look both ways. {paid}"}],
	[{"who": "Davo", "mood": "unsure", "says": "Easy, {me}. How many fingers? Good. They're all thumbs, but good."}, {"who": "Davo", "mood": "plain", "says": "Be careful next time. The road's for cars. {paid}"}],
	[{"who": "Shell", "mood": "plain", "says": "Nothing broken. You've got a good thick head on you."}, {"who": "Shell", "mood": "happy", "says": "Be careful next time, so you get to keep it. {paid}"}],
	[{"who": "Davo", "mood": "surprised", "says": "Mate. The car came off worse than you did. It's got a dent shaped like your bum."}, {"who": "Davo", "mood": "laugh", "says": "Be careful next time, all right? {paid}"}],
	[{"who": "Shell", "mood": "unsure", "says": "Shh, take it slow. You're all right, {me}."}, {"who": "Shell", "mood": "plain", "says": "They come along here quicker than you'd think. Be careful next time. {paid}"}],
	[{"who": "Davo", "mood": "thinking", "says": "Lucky there's a nice bit of grass here. Very soft. I've been lying on it."}, {"who": "Davo", "mood": "cheeky", "says": "Be careful next time, and let the car go first. {paid}"}],
]
const PAID := "It's $%d for the call-out."
const FREE := "No charge for this one."
const ON_US := "Second time today, so this one's on us."


static func call_out(which: int, paid: int, is_again := false) -> Array:
	var bill := PAID % paid if paid > 0 else ON_US if is_again else FREE
	return CALL_OUTS[which % CALL_OUTS.size()].map(func(line): return line.merged({"says": line.says.replace("{paid}", bill)}, true))


# One for each on the wheel. I start it, looking like that.
const BY_MOOD := {
	"happy": [
		{"who": ME, "mood": "happy", "says": "G'day! Pull up anywhere that isn't a tree."},
		{"who": "Kev", "mood": "surprised", "says": "Strewth. Last time I came through here it was all tree."},
		{"who": "Kev", "mood": "happy", "says": "Name's Kev. I do Gympie and back, most nights. What are you selling?"},
		{"who": ME, "choices": [
			{"mood": "happy", "says": "Firewood. Cut this morning.", "then": [
				{"who": "Kev", "mood": "cheeky", "says": "This morning! So it'll burn by about Christmas."},
				{"who": "Kev", "mood": "laugh", "says": "I'm having a lend. Chuck us a bundle."},
			]},
			{"mood": "cheeky", "says": "The view. First look's free.", "then": [
				{"who": "Kev", "mood": "thinking", "says": "Hm. And the second look?"},
				{"who": ME, "mood": "cheeky", "says": "Four dollars. Comes with a bundle of firewood."},
				{"who": "Kev", "mood": "laugh", "says": "Ha! You'll go all right, {me}."},
			]},
		]},
	],
	"laugh": [
		{"who": ME, "mood": "laugh", "says": "Sorry. It's the caravan. Is it meant to lean like that?"},
		{"who": "Marg", "mood": "cheeky", "says": "That's my husband's parking, love. The caravan's doing its best."},
		{"who": "Marg", "mood": "laugh", "says": "Forty-one years, and he still says the ground's crooked!"},
		{"who": ME, "mood": "happy", "says": "I've got some gravel, if he'd like it straighter."},
		{"who": "Marg", "mood": "happy", "says": "Give me three. I'll tell him it was his idea."},
	],
	"cheeky": [
		{"who": ME, "mood": "cheeky", "says": "That's a very clean ute for someone who says he works outside."},
		{"who": "Dougie", "mood": "surprised", "says": "Clean? There's mud on that! Round the back. Near the bottom."},
		{"who": ME, "mood": "thinking", "says": "Looks like chocolate milk to me."},
		{"who": "Dougie", "mood": "unsure", "says": "It's been a long day, all right? Iced choc's a food group."},
	],
	"surprised": [
		{"who": ME, "mood": "surprised", "says": "You drove from where? Tonight?"},
		{"who": "Priya", "mood": "tired", "says": "Bundaberg. I swapped a shift. Then I swapped it back. Then I stopped understanding it."},
		{"who": ME, "choices": [
			{"mood": "unsure", "says": "Do you want to sit down for a bit?", "then": [
				{"who": "Priya", "mood": "happy", "says": "If I sit down I live here now."},
				{"who": "Priya", "mood": "thinking", "says": "Actually, what's the rent?"},
			]},
			{"mood": "happy", "says": "I can do you flowers for the dash.", "then": [
				{"who": "Priya", "mood": "surprised", "says": "For me? Nobody's given a night nurse flowers since 2019."},
				{"who": "Priya", "mood": "happy", "says": "Three dollars. Worth it. Thank you, {me}."},
			]},
		]},
	],
	"thinking": [
		{"who": ME, "mood": "thinking", "says": "So if I put the sign there, the trucks see it. But then I can't see the trucks."},
		{"who": "Dougie", "mood": "thinking", "says": "You could move the highway."},
		{"who": ME, "mood": "surprised", "says": "Can you do that?"},
		{"who": "Dougie", "mood": "laugh", "says": "I've been trying for eleven years! Nah. Move the sign."},
	],
	"unsure": [
		{"who": ME, "mood": "unsure", "says": "It's not much yet. Bit of dirt, some rocks. One of them's a nice rock."},
		{"who": "Marg", "mood": "happy", "says": "Love, we ate tea beside a drain last night. This is the Ritz."},
		{"who": "Marg", "mood": "cheeky", "says": "Go on, then. Show me the rock."},
		{"who": ME, "mood": "happy", "says": "Right this way."},
	],
	"sad": [
		{"who": ME, "mood": "sad", "says": "Sold out. Every last bundle."},
		{"who": "Kev", "mood": "unsure", "says": "Isn't that good, but?"},
		{"who": ME, "mood": "thinking", "says": "Huh."},
		{"who": ME, "mood": "laugh", "says": "Yeah. Yeah, it is!"},
	],
	"angry": [
		{"who": ME, "mood": "angry", "says": "Who put a boulder in my car park?"},
		{"who": "Dougie", "mood": "unsure", "says": "I'd say that was about twenty-five million years ago."},
		{"who": ME, "mood": "angry", "says": "Well, it's a loading zone now."},
		{"who": "Dougie", "mood": "cheeky", "says": "I'll let the volcano know."},
	],
}
