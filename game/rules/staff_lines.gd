class_name StaffLines
extends RefCounted

# What staff say, and whoever's after work. As in CustomerLines, each lot has what has to be true for it to be said.

# At their work, to whoever's near.
const WORKING := {
	"": [
		"I've written a poem about this place. It rhymes, mostly.",
		"Somebody asked me for directions, and I got it right. I'm still buzzing.",
		"My flatmate thinks I work in an office. I haven't said otherwise.",
		"I'm on my best behaviour. This is it. This is the best.",
		"If I win the lotto, I'm still coming in. For a week.",
		"I can tell what someone'll buy by their shoes.",
		"A customer told me I had a kind face. I've been doing the face ever since.",
		"I've got a system. Nobody else understands it. Nor do I.",
		"Who whistles that tune? It's catching.",
		"You ever stop and think, someone built all this?",
		"I'm not slow. I'm careful. Slowly.",
		"I got a new pen. It's been a big week.",
		"My phone counts how many times I laugh here. It's a lot. I made that up.",
		"Every day's a bit different here. I like that.",
		"I've started a list of good dog names from the customers.",
		"My feet are asleep, and the rest of me's jealous.",
		"I like the smell here. Dirt and hard work.",
		"I've got ten jobs, and I like nine of them.",
		"Beats my last job. My last job was gherkins.",
		"I've told my mum all about this place.",
		"My feet have opinions about today.",
		"I've got that song stuck in my head again. You know the one.",
		"I had a dream about this place. Everything was made of bread.",
		"You're all right to work for, you know.",
		"I've started saying g'day in my sleep.",
		"One day I'll have my own place. Smaller. With a dog.",
		"I had a big night. I read two whole chapters.",
		"I've worked out the trick to this place. I'm not telling anyone.",
		"If I start humming, tell me to stop.",
		"I brought lunch from home and I've already eaten it.",
		"I never knew how many kinds of truck there were.",
		"I like the regulars. They're odd, but they're our odd.",
		"My nan thinks I run this place. Don't tell her.",
		"I'm saving up for a kayak. I can't swim. One thing at a time.",
		"I counted my steps yesterday. I had to sit down after.",
		"You've got something on your face. No. Other side. Got it.",
		"I'm getting better at this. Don't look too closely.",
		"I've never had a job with this much sky.",
		"Someone tipped me in walnuts once. Not here. But still.",
		"My brother reckons he could do this job. He couldn't.",
		"I'm learning whistling. Sorry in advance.",
	],
	"serving": [
		"Coming right up!",
		"Who's next? You're next. I'll be right with you.",
		"I love a customer who knows what they want.",
		"Everyone wants the same thing at the same time. Every time.",
		"I got a wave and a thank you. That's me set.",
		"I can carry four plates. I shouldn't, but I can.",
		"Somebody just called me chef. I'm keeping that.",
	],
	"till": [
		"I know the prices off by heart now. Test me. Actually, don't.",
		"Someone paid all in five cent pieces. I counted it twice.",
		"I like it behind the counter. You see everyone.",
		"I've had three g'days, two how's-it-goings and a nod.",
		"I'm working on my counter lean. How's this?",
	],
	"restocking": [
		"Shelves don't fill themselves. I checked.",
		"I only just filled that one!",
		"Labels to the front. It matters.",
		"There's nothing like a full shelf.",
		"Bend your knees, my dad always said. He never did.",
	],
	"tidying|binning": [
		"How does it get like this?",
		"A place for everything. That's what I keep telling everything.",
	],
	"watering": [
		"Drink up, you lot.",
		"I give the droopy ones a bit extra. And a pep talk.",
		"I've watered my own boot again.",
		"You can nearly hear them saying thanks.",
	],
	"picking": [
		"Look at that! That's a beauty.",
		"One for the basket. One for the basket. None for me. Promise.",
		"I found one shaped like my uncle.",
		"Nothing better than picking something you watered.",
	],
	"planting": [
		"In you go. See you in a few days.",
		"I always tell them good luck when I plant them.",
		"I hope that was the right way up.",
	],
	"digging": [
		"Good dirt, this. I know dirt.",
		"I found a worm. I've named it. I put it back.",
		"I'll sleep well after this.",
	],
	"cooking": [
		"Pinch of this. Bit of that. Don't tell anyone it's that easy.",
		"I could make these with my eyes shut. I won't. But I could.",
		"Smells all right, if I say so myself.",
		"Don't watch me. I go all wobbly when someone watches.",
		"I cook better when I'm singing. You've been warned.",
		"Nobody ever sees the ones I drop.",
	],
	"nothing": [
		"Anything need doing? I'm all out of things.",
		"I've leaned on everything there is to lean on.",
		"If you want me, I'll be here. Looking busy.",
		"I'm on a break. It started when I ran out of jobs.",
		"I've alphabetised my thoughts.",
	],
	"leaving": [
		"That's me done. See you next time.",
		"Knock-off! My favourite word.",
		"I'm off. Don't have fun without me.",
	],
	"busy": [
		"It's like someone rang a bell out on the highway.",
		"Where do they all come from?",
	],
	"quiet": [
		"Bit quiet. I don't mind it.",
		"I can hear myself think. It's not very interesting.",
		"I waved at a truck and it waved back. That's my news.",
		"It'll pick up. It always picks up when I sit down.",
	],
	"crew": [
		"Which one of you left a boot in the garden?",
		"You lot are louder than the trucks.",
		"I told my mates I work for a pack of mates. They're jealous.",
	],
	"hot": [
		"I'm melting. I'll be a puddle by knock-off.",
		"Somebody turn the sun down.",
	],
	"sunny": [
		"What a day. I'd be at the beach if I didn't like it here.",
	],
	"rain": [
		"I've got one dry sock left and I'm looking after it.",
		"At least the garden's getting a drink.",
	],
	"rain indoors": [
		"Listen to that on the roof. I could fall asleep standing up.",
		"They all come in dripping. I should hand out towels.",
		"I mopped. Then it rained. Then everyone came in.",
	],
	"storm": [
		"I'm not scared of thunder. I just like standing near people.",
		"Whoa. Did the ground shake or was that me?",
	],
	"rain_soon day": [
		"I don't like the look of that sky.",
		"I reckon we'll get wet before the day's out.",
	],
	"after_rain": [
		"It's stopped! Quick, everyone act normal.",
		"There's a puddle out there with my name on it.",
	],
	"6-9.5": [
		"I'm awake. My face just hasn't heard yet.",
		"The magpies had a go at me on the way in.",
		"Morning! I've already had two cups of tea.",
	],
	"11.5-14": [
		"I've been smelling other people's lunches all day.",
	],
	"14-17": [
		"Is it knock-off yet? Just asking.",
	],
	"dusk !quiet": [
		"Here they come. Everyone wants their tea at once.",
		"This is the busy bit. I like the busy bit.",
	],
	"17-18.6 clear": [
		"Come and look at the sky. Quick, before someone wants something.",
	],
	"night": [
		"It's nice here at night. Everyone's a bit softer.",
		"I'm on my second wind. It might be my third.",
	],
	"stars": [
		"I came outside for a rag and stayed for the stars.",
	],
	"campfire night dry": [
		"I'm only standing near the fire to check on it.",
	],
	"pond night": [
		"I've named the loud frog Trevor.",
	],
	"6-10 dry birdbath": [
		"The noisy miner in the birdbath looked me right in the eye.",
	],
	"grows:pumpkins": ["The pumpkins are plotting something. I can tell."],
	"grows:strawberries": ["I've not eaten a single strawberry. That's my story."],
	"grows:tomatoes": ["The tomatoes are doing better than I am."],
	"hot has:fridge": [
		"I walked past the fridge and just stood there a minute.",
	],
	"binning": [
		"That one's past it. Don't smell it. I smelled it.",
	],
	"tidying": [
		"Whoever left this here, I forgive you. Just.",
	],
	"sunny indoors": [
		"Too nice to be inside, today.",
	],
	"rain has:tank": [
		"Good rain for the tank.",
	],
	"11.5-14 !quiet": [
		"Here comes the lunch lot.",
	],
	"night dry": [
		"The moths have found us again.",
	],
	"14-17 grows:lettuces": [
		"That slow bit of the arvo. I could nod off in the lettuce.",
	],
	"busy !nothing": [
		"I haven't stopped since I got here!",
		"This is the good kind of flat out.",
	],
}

# Two of them beside each other.
const CHATS := {
	"": [
		["Did you do the thing?", "Which thing?", "The thing.", "Oh. Yes. No."],
		["Swap you jobs.", "What's wrong with yours?", "Nothing. I just want to see your face."],
		["You've got mud on your nose.", "How long's that been there?", "Since Monday."],
		["What are you doing on your day off?", "Coming here, probably."],
		["I'm faster than you.", "Quieter too, if you try."],
		["Did you see that hat?", "I saw it before I saw the person."],
		["Is it true you used to be in a band?", "Who told you that?", "You. Four times."],
		["If we get a dog, I'm naming it.", "We're not getting a dog.", "Gravel. That's its name."],
		["Have you ever dropped a whole tray?", "Never.", "The floor says different."],
		["I made up a new dance.", "Is that what that was?"],
		["What's the best bit of this job?", "Home time.", "Second best?", "Everything before that."],
		["Quick, look busy.", "I am busy.", "Good. Keep that up."],
	],
	"busy": [
		["Where are they all coming from?", "The highway, mate."],
	],
	"quiet": [
		["I spy with my little eye.", "Is it a truck?", "It's always a truck."],
		["Quiet, isn't it?", "You had to say it."],
	],
	"rain": [
		["You're dripping.", "I'm watering the floor."],
	],
	"hot": [
		["Is it hot, or is it me?", "It's hot. It's also you."],
	],
	"6-10": [
		["Morning.", "Is it?"],
	],
	"night": [
		["Yawning's catching, you know.", "Then stop it.", "I can't. You started it."],
	],
	"busy !nothing": [
		["You right over there?", "Ask me when I've got hands."],
	],
}

# Getting by one of us who's standing in the way.
const SQUEEZING_PAST := ["'Scuse me!", "Just squeezing past!", "Coming through!", "Mind if I get in there?", "Beep beep!", "Behind you!", "Sorry, just need that spot.", "Only me!", "Budge up a bit?", "Watch your toes!",
	"Sorry! Little gap, big hurry.", "Pardon me.", "In and out. Won't be a sec.", "You're in my office!"]

# By the Help Wanted sign, the first thing they say when one of us comes over, and how it ends.
const ASKS := ["Any work going?", "Saw the sign. Is the job still going?", "I'm after some work, if you've got it.", "Who do I talk to about a job?", "I can start whenever you like.", "Still looking for someone?"]
const APPLIES := ["G'day. Saw your sign. I'm {name}.", "I'm {name}. I'm here about the work.", "Hi, I'm {name}. The sign said help wanted, and here I am.", "G'day, {name}. I'm good with people and all right with mornings.",
	"I'm {name}. I've been working up to asking."]
const HIRED := ["Too right. Show me where.", "You beauty! Where do I start?", "I was hoping you'd say that. Point me at it.", "Right now's good. Lead the way."]
const NOT_HIRED := ["No worries. Good luck with the place.", "Fair enough. You know where I am.", "All good. Worth asking.", "No stress. Lovely spot you've got here."]
