class_name CabLines
extends RefCounted

# What Wal says as his cab sets off, to everyone in it, one for each ride. As in CustomerLines, each lot has what has to be true
# for it to be said. What he knows about the mine is only ever in his scene there (WalScene).

const WAL := {
	"": [
		"Wave at the letterbox shaped like a pig. Everyone does.",
		"I've had this hat on so long it's holding my head together.",
		"There's half a sandwich in the glovebox. It's not for you. It's for emergencies.",
		"Somebody asked if I do airports. I said, which one, and they said, any.",
		"I once drove a wedding cake and a set of drums. Same trip. Never again.",
		"I talk to the cab. It's a good listener. Bad starter.",
		"Tell me if I miss the turn. I've missed it twice in thirty years, and both times I was talking.",
		"You can put your feet up, just not on the dash.",
		"That squeak's on the left. The clunk's on the right. Between them, I know where I am.",
		"I had a parrot in here once. It gave better directions than its owner.",
		"Lean into this corner. It helps. It doesn't, but I like it when people do.",
		"I'm not saying I'm slow, but a butterfly overtook us last week.",
		"Meter? No. I just like the look of it.",
		"Hold on to your hat. That window's got a mind of its own.",
		"I've got a joke about a roundabout. It goes on a bit.",
		"If you find a button back there, it's mine.",
		"I know a fella who can whistle through his ears. That's not a story. I just know him.",
		"New air freshener. It says pine. I say soap.",
		"Belts on. I've only got the one speed, but it's a good one.",
		"The seat goes back if you ask it nicely.",
		"I've had this cab longer than I've had this hip.",
		"That rattle's normal. It's when it stops that I worry.",
		"There's mints in the door. Don't ask how long.",
		"I had a goat in here last week. Better manners than some.",
		"I know this road so well I could tell you which gum's which.",
		"Everyone reckons I talk too much. Anyway.",
		"If you hear a duck, that's the horn. Been like that since winter.",
		"No radio today. It only gets the one station, and they only get the one song.",
		"I used to have a map. Then I realised I'd drawn it.",
		"I had a bloke in here who wanted to go to Sydney. I said, sit down, mate.",
		"I've never been lost. I've been late, but never lost.",
		"You can open the window if you wind it and pull at the same time.",
		"I keep a shovel in the boot. You never know. I've never known, either.",
		"Best job in the world, this. You sit down and people tell you things.",
		"If I'm quiet it means I'm thinking. Don't worry, it never lasts.",
		"I've done this run so often the cab knows the way home.",
		"I'm teaching the dog to answer the phone. If it barks, hold the line.",
		"Somebody left a tuba in here once. Never came back for it.",
		"You lot are my favourite fare. I say that to everyone, but.",
		"Watch the pothole. There. Did you feel that? That's an old mate, that one.",
	],
	"to_town": [
		"Town it is. Don't let Bert sell you a clock. None of them go.",
		"Say hello to Dot for me. Tell her I want my bucket back.",
		"I'll drop you by the bench. Best bench in town.",
		"If you're buying something big, the roof's got ropes.",
		"Lorna wants to put neon on the cab. I'm thinking about it.",
		"The shops shut at five. Even Bert, and he can't find the door.",
	],
	"to_mine": [
		"Got your lunch? It's a long way back for a sandwich.",
		"I've packed a thermos. I'll be right. You take your time.",
		"Boots, light, hat, water. Say it with me.",
		"I don't mind the wait. I do the crossword. Badly.",
		"Bring me back a shiny one.",
		"Mind your head in there. I didn't, once.",
		"Got a light on you? Good. Got another one? Better.",
		"I'll be about when you want to come home. Ring me.",
		"Tie your bootlaces before we get there. Trust me.",
	],
	"to_home": [
		"Everyone in? Count yourselves. I always count.",
		"That's the good bit done. Now the other good bit.",
		"Home, was it? Good. I only know the one way.",
		"Home again. Did you get what you went for?",
		"Back we go. I bet someone's got the kettle on.",
		"You smell like a day well spent.",
		"I like bringing people home. It's the best half of the job.",
	],
	"to_home night": [
		"Nothing like seeing your own place come up in the headlights.",
	],
	"sunny": [
		"You couldn't ask for a better day for it.",
		"I've got the visor down and I'm still squinting.",
	],
	"hot": [
		"The air con's a window. Give it a wind.",
		"Careful of the seat belt buckle. It's been in the sun.",
	],
	"rain": [
		"The wipers do left, or they do right. Today it's left.",
		"Road's a bit slippery. I'll go slow. Slower.",
		"If it drips on you, move over. That spot's always dripped.",
		"I love driving in the rain. Everyone else gets off the road.",
	],
	"storm": [
		"Safest place in a storm, a car. So they tell me.",
		"Good heavens, look at that! Lit up the whole valley.",
	],
	"after_rain": [
		"There'll be water over the dip. We've done worse.",
	],
	"rain_soon": [
		"I give it an hour before that comes down.",
	],
	"6-9": [
		"Early start! I've only had the one cuppa, so be gentle.",
	],
	"17-18.6 clear": [
		"Would you look at that sky. I don't even charge extra.",
	],
	"dusk": [
		"Keep an eye out for roos. You do the left, I'll do the right.",
	],
	"night": [
		"I like the road at night. Just us and the cat's eyes.",
		"High beams are on. Both of them, for once.",
	],
}
