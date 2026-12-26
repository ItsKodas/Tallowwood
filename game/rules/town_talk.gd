class_name TownTalk
extends RefCounted

# What Tallowwood's own people say: the townsfolk out on the street, and the keepers as we come in. As in CustomerLines, each lot
# has what has to be true for it to be said. None of it explains the town's story: that's the owner's to tell.

# One of the townsfolk, to whoever's near.
const FOLK := {
	"": [
		"I've got a spare zucchini, if you want one. Please want one.",
		"My cat's got its own chair at Dot's.",
		"You've got to say hello to the bench. I do.",
		"I've had the same haircut since 1985. It keeps coming back in.",
		"Did you see the size of that beetle?",
		"I only came out for bread. I've had four chats and no bread.",
		"I'm waiting for someone. I've forgotten who.",
		"My letterbox sticks. I've got mail in there from three weeks ago.",
		"I write to the paper every week. They've printed two.",
		"If you're after a good tomato, ask at number nine.",
		"The lamp out the front of mine hums. I hum back.",
		"I've been promised a lift home. I'll believe it when I see it.",
		"Nice to hear a different voice. I know all the others.",
		"My shed's got a shed.",
		"I took up painting. The dog took up hiding.",
		"I've seen you before. Or someone standing just like you.",
		"You're not from the council, are you? Good.",
		"Everybody waves here. It's good for the shoulders.",
		"I can still touch my toes. If I sit down first.",
		"I've got a tune stuck in my head and nobody to blame.",
		"I keep the good biscuits behind the bad biscuits.",
		"There's a wattle by my gate that's older than me. We don't discuss it.",
		"G'day. You're from the stop, aren't you?",
		"I only came down for stamps.",
		"I've walked this street every day for thirty years. Still find something new.",
		"Say hello to everyone for me. You know, everyone.",
		"Lorna's got another sign up. You can see it from my kitchen.",
		"Bert tried to sell me my own chair back.",
		"Ray fixed my wireless and wouldn't take a cent. I left a cake.",
		"Dot gave me a cutting. It's taken over the laundry.",
		"Col talked me into a tent. I've never been camping.",
		"Wal drove me home once and told me about every tree.",
		"You'll want to try the bench. It's a good bench.",
		"I've got a jar of buttons at home older than you are.",
		"Mind the step. Everyone finds that step.",
		"I never lock the door. The cat won't let anyone in.",
		"You've got a kind face. Want some lemons? I've got too many lemons.",
		"I wave at the cab every time. Wal toots. That's our whole friendship.",
		"My sister moved to the city. She says you can't park.",
		"I had a run-in with a goose this week. The goose won.",
		"If you see a brown dog, it's meant to be here. If it's got a shoe, it isn't.",
		"I've read every book in my house twice. Send help. Or books.",
		"I'm not nosy. I just like to know.",
		"I've still got a hailstone in the freezer. Big as a lemon.",
		"The magpie by the bench knows my name.",
		"Nobody's in a hurry here. That's why I stay.",
		"I swapped a pumpkin for a haircut once. Good deal both ways.",
		"I've knitted a jumper for the letterbox. It gets cold.",
		"Bert's got a lamp in there that winks. Go and look.",
	],
	"farmer": [
		"I came in for wire and I've bought a teapot.",
		"The cows can mind themselves for an hour.",
	],
	"8-10": [
		"Morning. I like the street before it's properly awake.",
		"Nice and early. You get the pick of the bench.",
	],
	"12-13.5": [
		"I'm meant to be home for lunch. Lunch can wait.",
	],
	"15.5-17": [
		"They shut at five, you know. On the dot. Not Dot. Well, Dot too.",
	],
	"sunny": [
		"Lovely day for a wander.",
		"I hung the washing out and it was dry before I got inside.",
	],
	"hot": [
		"Keep to the verandahs. That's what they're for.",
		"I'm overdressed for this, but I've committed.",
	],
	"rain": [
		"I left my umbrella at Bert's. It's probably been sold by now.",
		"The tanks'll be happy.",
		"I don't mind the rain. It's the puddles that get personal.",
		"Good soaking rain, this. You can hear the gardens cheering.",
		"The gutters are singing. Hear them?",
	],
	"storm": [
		"That one rattled my teeth.",
		"The dog'll be in the bath. Always goes to the bath.",
		"Stay under cover till that's gone over.",
	],
	"rain_soon": [
		"My elbow says rain. My elbow's never wrong.",
		"I'd have your umbrella handy.",
	],
	"after_rain": [
		"There. All washed and put away.",
		"The street looks brand new when it's wet.",
	],
	"after_rain !winter": [
		"The frangipanis smell twice as good after that.",
	],
	"grey": [
		"Funny sort of sky.",
	],
	"crew": [
		"You're a proper little gang, you lot.",
		"How many of you are there now? I lose count.",
		"There's nothing on the telly, so I came to look at you lot.",
	],
	"indoors": [
		"I'm only looking. I've been only looking since Easter.",
		"Don't tell anyone I'm in here again.",
		"I pick everything up. I can't help it.",
		"I'll buy something one day. I keep telling them.",
	],
	"open": [
		"I love a quiet street.",
	],
	"!sitting": [
		"I'd stop and chat, but I'd never get home.",
		"I'm on my second lap. Doctor's orders.",
		"I'm off to return a pie dish. It's a long story. There's no pie in it.",
		"I'm off home. I've been off home for an hour.",
	],
	"hot !sitting !indoors": [
		"I'm walking from shade to shade.",
	],
	"15.5-17 clear": [
		"The light goes lovely on the shopfronts about now.",
	],
	"15.5-17 !indoors": [
		"I'd get a wriggle on if you want the shops.",
	],
	"rain covered !indoors": [
		"I'll wait under here till it's done.",
		"You're wet, love. Come in under the verandah.",
	],
	"sunny !indoors": [
		"Look at that blue. You could paint a boat that blue.",
	],
}

# A pair who've stopped for a chat, or sat down together.
const CHATS := {
	"": [
		["That's a new sign.", "It's been there two years.", "Well, I've only just looked up."],
		["Who's that over there?", "That's them from the stop.", "They look nice.", "Stop pointing."],
		["I had a dream you were a horse.", "Was I a good horse?", "You were a very good horse."],
		["Bert's got a new old thing in.", "What is it?", "He doesn't know either."],
		["How's your knee?", "Which one?", "The one you go on about.", "Better than the other one."],
		["What day is it?", "Bin day.", "Again?"],
	],
	"sunny": [
		["Beautiful out.", "You said that at the last bench.", "It's still true."],
		["You're going pink.", "It's my natural colour."],
	],
	"rain": [
		["It's easing.", "It isn't.", "It's thinking about easing."],
		["Shall we make a run for it?", "At our age?", "A walk for it, then."],
	],
	"after_rain": [
		["Told you it'd stop.", "It always stops.", "And I'm always right."],
	],
	"15.5-17": [
		["We should head home.", "One more lap?", "Go on, then."],
	],
	"couple": [
		["Did you lock the back door?", "We don't have a lock.", "Did you shut it, then?"],
		["What's for tea?", "What do you want for tea?", "I asked first."],
		["Remember when we went dancing?", "You stood on my foot.", "It was a good foot."],
		["Say something nice.", "You've got good ears.", "I'll take it."],
		["You're humming again.", "I'm not.", "It's nice. Keep going."],
		["Did we have breakfast?", "You had mine."],
		["Where are my glasses?", "Which pair?", "The pair I use to find the other pair."],
		["What are you thinking about?", "Potatoes.", "Same."],
	],
	"mates": [
		["You walked right past me yesterday.", "I didn't have my glasses on.", "You were wearing them."],
		["I made too much soup.", "You always make too much soup.", "So you'll come round, then?", "I'll bring bread."],
		["Your letterbox is crooked.", "It's leaning on purpose.", "What for?", "So the postie can reach."],
		["I've got your ladder, you know.", "I know. I've got your drill."],
		["Your lawn's not as bad as it was.", "Thanks. I've stopped looking at it."],
		["You still owe me a chess game.", "You still owe me a knight."],
		["I'm thinking of getting a boat.", "There's no water.", "I'm only thinking."],
		["Did you get my postcard?", "You live next door.", "I know. I was proud of it."],
	],
	"rain couple": [
		["You said it wouldn't rain.", "I said it might not.", "You put the washing out!"],
	],
	"!sitting": [
		["Do you want to sit down?", "I'm not tired.", "I am. Sit with me."],
	],
}

# Each keeper's hello as we come in, one for each visit.
const HELLOS := {
	"lornas": {
		"": ["Have a look around, love.", "Mind the cords, they're live.", "Everything's lit up for you to see.", "Hello, love. If it glows, I made it.", "Don't stare at the pink one too long.", "Come in, come in. You'll go home with something shiny.",
			"I bent that one twice. Got it on the third go.", "Every place wants a sign. Some just don't know it yet.", "Is it bright in here? I can't tell any more.", "Hear that hum? That's money being spent.", "Pull up some light, love.",
			"There's a kookaburra in the corner. It doesn't laugh. Yet.", "I can't do quiet colours. I've tried."],
		"rain": ["Come in out of the wet. Mind the cords, though.", "Neon looks best in the rain. Look at it on the road."],
		"sunny": ["Bright out there. Brighter in here.", "Give your eyes a second, love. Everyone needs a second."],
		"grey|storm": ["Dark old day out there. Good for business."],
		"9-10.5": ["Morning, love. They're only just warm."],
		"16-17": ["You've caught me before I switch off. Just."],
		"crew": ["How are you all going out there? Lit up nicely, I hope."],
	},
	"berts": {
		"": ["G'day. Everything's got a story.", "Have a squiz. No rush.", "Some of this lot's older than me.", "If you can lift it, you can have a look at it.", "I don't know what half of it does. That's the fun.", "Careful of the pile. It's load bearing.",
			"It's not junk till I say it's junk.", "I had that one priced, and then I got fond of it.", "Mind the lamp. It's got a wobble. So have I.", "New to me, new to you. That's the deal.", "If it squeaks, that's how you know it's real.",
			"Somebody's nan loved that. Your turn.", "Come in. I'll shift something so you can stand."],
		"rain": ["Come in, you're dripping. Not on the hats.", "There's a bucket by the door. It's for sale."],
		"hot": ["It's cooler down the back. Darker, too."],
		"9-10.5": ["Morning. I've only just found the counter."],
		"16-17": ["We shut at five. Plenty of time to find something you don't need."],
		"after_rain": ["Stopped, has it? Only one leak today. New record."],
	},
	"rays": {
		"": ["G'day. Every set in here's been off and on again.", "They all come tuned and ready to go.", "Mind the valves. They get hot.", "Hang on. Just listening to this one. Right. Go on.", "If it's gone quiet, bring it in.", "I can fix anything but the football.",
			"There's a knack to it. Mostly you blow the dust out.", "That one picks up everything. Even the neighbours.", "Listen to that. Clear as a bell.", "I've got a drawer of knobs, if you're ever short a knob.", "Don't mind the bits. I know where all the bits go.",
			"I've been twiddling that one since breakfast.", "Nothing wrong with old. Old's just had more practice."],
		"rain": ["Hear that crackle? That's the weather, not the wireless.", "Good day to stay in with the wireless."],
		"storm": ["I've unplugged the lot till that passes over. Look around, though."],
		"sunny": ["You get lovely reception on a day like this."],
		"9-10.5": ["Morning. You're just in time for the news. Any news?"],
		"16-17": ["Nearly shutting time. I'll leave one going for you."],
	},
	"cols": {
		"": ["Good on ya for coming in.", "Tested every one of these on a long walk to nowhere.", "Packs, swags and billies. Take your time.", "I've slept in everything in this shop. Even the packs.", "If it doesn't leak, I'll sell it to you.", "Go on, have a sit in the chair. Everyone does.",
			"You can never have too much rope. That's not a joke.", "I'd sell you the lot and go bush myself.", "That one's been up three mountains and down four.", "Good boots, good hat, good mates. The rest is extra.", "I've got a stove in here older than the road.",
			"Try it on. Jump up and down a bit. That's how you test a pack.", "I lost a sleeping bag once. Long story. My mate was in it."],
		"rain": ["Bet you're glad you've got a roof. I sell those. Canvas ones.", "This is the weather that sorts out a good tent."],
		"hot": ["Got water on you? Good. Carry more."],
		"sunny": ["What are you doing in here on a day like this?"],
		"9-10.5": ["Morning! I've been up since five. Couldn't help it."],
		"16-17": ["Shutting soon. I'll be out the back, telling the hills goodnight."],
	},
	"dots": {
		"": ["Hello, love. If it grows, I've got it.", "If something won't grow, come and tell me about it.", "Lovely to see a face. Have a look round.", "Talk to them. It works. I don't care what anyone says.", "I've got dirt under my nails and I'm proud of it.", "Don't overwater. That's my whole speech.",
			"How's your garden, love? Tell me everything.", "Seeds are just very small promises.", "I put a bit of love in every packet. And a bit of dirt.", "Mind the fern. It's friendly, but it grabs.", "I've never met a plant I couldn't forgive.",
			"Plant one more than you need. That one's for the birds.", "You've got gardener's knees. I can tell."],
		"rain": ["Look at that! Free water. Come in, come in.", "The seedlings are out the back, getting a drink."],
		"after_rain": ["You could plant a stick today and it'd grow."],
		"hot": ["Did you water this morning, love? It's a thirsty one."],
		"sunny": ["Good growing day, this."],
		"9-10.5": ["Morning, love. The seedlings and I were just having a chat."],
		"16-17": ["In you come, quick. I've nearly tucked everyone in."],
	},
}
