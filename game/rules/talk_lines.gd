class_name TalkLines
extends RefCounted

# What travellers say when they've sat down, written by hand in small pieces: an opening, a topic and a goodbye, plus one-line
# remarks. The long ones, with more to them the next time, are in StoryLines. when is what has to be true for a piece to be said,
# in TrueNow's words, all the way through the talk. Add more any time.

# The traveller's first words when one of us comes over.
const OPENINGS := [
	{"id": "o_hello", "when": "first", "lines": [
		{"who": "them", "mood": "surprised", "says": "Oh, g'day. I was about to get up. Then I thought better of it."},
		{"who": "them", "mood": "happy", "says": "I'm {name}. You from round here?"},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "I'm {me}. We built this bit.", "then": [
				{"who": "them", "mood": "happy", "says": "Did you? You've done all right, {me}."},
			]},
			{"mood": "cheeky", "says": "Depends. Are you about to complain?", "then": [
				{"who": "them", "mood": "laugh", "says": "Not yet. Give me ten minutes."},
			]},
		]},
	]},
	{"id": "o_night", "when": "late quiet first", "lines": [
		{"who": "them", "mood": "plain", "says": "Pull up a pew. Quiet out here this time of night, isn't it?"},
		{"who": "me", "mood": "plain", "says": "Just us and the odd truck."},
		{"who": "them", "mood": "thinking", "says": "I'm {name}. I like the odd truck. Means I'm not the only one awake."},
	]},
	{"id": "o_morning", "when": "6-8.4 !semi !local first", "lines": [
		{"who": "them", "mood": "plain", "says": "Morning. Don't mind me. I'm waiting for my brain to catch up with the car."},
		{"who": "me", "mood": "cheeky", "says": "Where'd you leave it?"},
		{"who": "them", "mood": "laugh", "says": "About forty k back. Should be here by nine. I'm {name}."},
	]},
	{"id": "o_semi", "when": "semi first", "lines": [
		{"who": "them", "mood": "happy", "says": "G'day. I've been sitting for nine hours. I'm only here to sit differently."},
		{"who": "them", "mood": "plain", "says": "{name}. I'm the big rig blocking your view."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "{me}. Stay as long as you need.", "then": [
				{"who": "them", "mood": "cheeky", "says": "Careful. My work diary says thirty minutes. My back says a week."},
			]},
			{"mood": "thinking", "says": "Where are you headed?", "then": [
				{"who": "them", "mood": "plain", "says": "North, till the paperwork says stop. Then south again."},
			]},
		]},
	]},
	{"id": "o_caravan", "when": "caravan first", "lines": [
		{"who": "them", "mood": "happy", "says": "Hello, love. We're the van with the wonky awning. I'm {name}."},
		{"who": "me", "mood": "happy", "says": "{me}. Staying long?"},
		{"who": "them", "mood": "cheeky", "says": "Till the kettle boils. Could be five minutes, could be Tuesday."},
	]},
	{"id": "o_fire", "when": "night dry campfire first", "lines": [
		{"who": "them", "mood": "happy", "says": "Come and stand by the fire, there's plenty to go round. I'm {name}."},
		{"who": "them", "mood": "thinking", "says": "Funny thing, a fire. Twenty minutes and I've told it all my problems."},
		{"who": "me", "mood": "cheeky", "says": "Did it have any advice?"},
		{"who": "them", "mood": "laugh", "says": "It crackled at me. I'm taking that as a yes."},
	]},
	{"id": "o_ute", "when": "9-17 farmer ute first", "lines": [
		{"who": "them", "mood": "plain", "says": "G'day. Excuse the boots. Been in the cattle yards since six."},
		{"who": "me", "mood": "surprised", "says": "I can tell from here."},
		{"who": "them", "mood": "laugh", "says": "Ha! Fair. I'm {name}. I'll sit downwind."},
	]},
	{"id": "o_shade", "when": "sunny shade first", "lines": [
		{"who": "them", "mood": "happy", "says": "Found the only bit of shade between here and Caboolture. I'm {name}, and I'm not moving."},
		{"who": "me", "mood": "laugh", "says": "It's all yours. I'm {me}."},
	]},
	{"id": "o_seat_taken", "when": "first", "lines": [
		{"who": "them", "mood": "cheeky", "says": "You're not here about the seat, are you? I've only just got it warm."},
		{"who": "me", "mood": "laugh", "says": "The seat's safe. I'm {me}."},
		{"who": "them", "mood": "happy", "says": "{name}. You've got a friend for life."},
	]},
	{"id": "o_list", "when": "first", "lines": [
		{"who": "them", "mood": "thinking", "says": "Hang on. Milk, stamps, string. Sorry. If I stop saying it, it's gone."},
		{"who": "me", "mood": "cheeky", "says": "What was the last one?"},
		{"who": "them", "mood": "laugh", "says": "Oh, you're trouble. I'm {name}."},
	]},
	{"id": "o_boots", "when": "first", "lines": [
		{"who": "them", "mood": "happy", "says": "Good shoes. You can tell a lot from shoes. Yours say you've been busy."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Always. I'm {me}.", "then": [
				{"who": "them", "mood": "plain", "says": "{name}. Mine say I sit down a lot. They're not wrong."},
			]},
			{"mood": "cheeky", "says": "They say a lot about gravel, too.", "then": [
				{"who": "them", "mood": "laugh", "says": "Ha! They do. I'm {name}. Mind if I keep my seat?"},
			]},
		]},
	]},
	{"id": "o_talking", "when": "first", "lines": [
		{"who": "them", "mood": "surprised", "says": "Was I talking to myself? I was, wasn't I."},
		{"who": "me", "mood": "cheeky", "says": "A bit. You were winning."},
		{"who": "them", "mood": "laugh", "says": "First time all week. {name}. Nice to meet you."},
	]},
	{"id": "o_wave", "when": "first", "lines": [
		{"who": "them", "mood": "happy", "says": "I waved before, but you had your hands full. I like it here already. I'm {name}."},
		{"who": "me", "mood": "happy", "says": "Here's one back, then. I'm {me}."},
	]},
	{"id": "o_crossword", "when": "first", "lines": [
		{"who": "them", "mood": "thinking", "says": "Seven letters. Something you lose on a long drive. I've got a P in the middle."},
		{"who": "me", "mood": "thinking", "says": "Patience?"},
		{"who": "them", "mood": "laugh", "says": "That's eight. And yes, I have. I'm {name}."},
	]},
	{"id": "o_no_plan", "when": "traveller first", "lines": [
		{"who": "them", "mood": "happy", "says": "G'day. I'm {name}. I've got no plan, no booking and half a packet of biscuits."},
		{"who": "me", "mood": "laugh", "says": "Sounds like a plan to me. I'm {me}."},
	]},
	{"id": "o_local", "when": "local first", "lines": [
		{"who": "them", "mood": "happy", "says": "I'm {name}. I only live up the road. I just like it better here than at my place."},
		{"who": "me", "mood": "cheeky", "says": "What's wrong with your place?"},
		{"who": "them", "mood": "laugh", "says": "The dishes know I'm home."},
	]},
	{"id": "o_semi_wave", "when": "semi first", "lines": [
		{"who": "them", "mood": "happy", "says": "Somebody here always waves when we go past. We talk about it on the radio, you know."},
		{"who": "me", "choices": [
			{"mood": "surprised", "says": "Do you? What do you say?", "then": [
				{"who": "them", "mood": "cheeky", "says": "That it's like being shown where to land a plane. In a good way. I'm {name}."},
			]},
			{"mood": "happy", "says": "Somebody's got to. I'm {me}.", "then": [
				{"who": "them", "mood": "happy", "says": "{name}. It makes a difference, a wave. You'd be surprised."},
			]},
		]},
	]},
	{"id": "o_semi_boots", "when": "semi 10-3 first", "lines": [
		{"who": "them", "mood": "plain", "says": "Don't get up. I'm just checking the ground's still here. Haven't felt it since breakfast."},
		{"who": "me", "mood": "cheeky", "says": "Still there?"},
		{"who": "them", "mood": "happy", "says": "Seems to be. {name}. I'll keep an eye on it."},
	]},
	{"id": "o_caravan_chairs", "when": "caravan first", "lines": [
		{"who": "them", "mood": "cheeky", "says": "Four folding chairs in that van, and here I am in yours. I'm {name}."},
		{"who": "me", "mood": "laugh", "says": "What's wrong with your chairs?"},
		{"who": "them", "mood": "laugh", "says": "You have to unfold them."},
	]},
	{"id": "o_tradie", "when": "tradie 6-17 first", "lines": [
		{"who": "them", "mood": "plain", "says": "Don't tell the boss I'm sitting down. Actually, I am the boss. Good on me."},
		{"who": "me", "mood": "happy", "says": "You've earned it. I'm {me}."},
		{"who": "them", "mood": "happy", "says": "{name}. Best boss I've ever had, me. Very easy on the staff."},
	]},
	{"id": "o_farmer", "when": "farmer first", "lines": [
		{"who": "them", "mood": "plain", "says": "If a brown cow comes past, you haven't seen me."},
		{"who": "me", "mood": "surprised", "says": "Is a brown cow likely?"},
		{"who": "them", "mood": "laugh", "says": "With my fences? Any minute. I'm {name}."},
	]},
	{"id": "o_rain_dry", "when": "rain covered first", "lines": [
		{"who": "them", "mood": "happy", "says": "Come in out of it! Not that it's mine. I'm {name}. I've been listening to it come down."},
		{"who": "me", "mood": "happy", "says": "{me}. It's a good sound from in here."},
		{"who": "them", "mood": "thinking", "says": "Best sound there is. As long as you're not in it."},
	]},
	{"id": "o_rain_wet", "when": "rain open first", "lines": [
		{"who": "them", "mood": "cheeky", "says": "Yes, I know it's raining. I'm already wet, so I thought, why stop now?"},
		{"who": "me", "mood": "laugh", "says": "You're committed. I'm {me}."},
		{"who": "them", "mood": "laugh", "says": "{name}. I've got one dry bit left, and I'm not telling you where."},
	]},
	{"id": "o_storm", "when": "storm first", "lines": [
		{"who": "them", "mood": "surprised", "says": "Did you hear that one? I felt it in my teeth."},
		{"who": "me", "mood": "unsure", "says": "That was close."},
		{"who": "them", "mood": "plain", "says": "I'm {name}. I'll talk to anyone in a storm. It helps."},
	]},
	{"id": "o_after_rain", "when": "after_rain first", "lines": [
		{"who": "them", "mood": "happy", "says": "Take a big breath. Go on. You don't get that smell from a bottle."},
		{"who": "me", "mood": "happy", "says": "Wet dirt. Best there is. I'm {me}."},
		{"who": "them", "mood": "happy", "says": "{name}. I'd wear it if they sold it."},
	]},
	{"id": "o_hot", "when": "hot first", "lines": [
		{"who": "them", "mood": "tired", "says": "I'm {name}. I'd stand up and say hello, but I've stuck to the seat."},
		{"who": "me", "mood": "laugh", "says": "Take your time. I'm {me}."},
		{"who": "them", "mood": "cheeky", "says": "Could be here till it cools down. Could be here for good."},
	]},
	{"id": "o_stars", "when": "stars first", "lines": [
		{"who": "them", "mood": "thinking", "says": "I've been trying to count them. I keep losing my spot at about sixty."},
		{"who": "me", "mood": "happy", "says": "Start again from the left."},
		{"who": "them", "mood": "laugh", "says": "That's what I said at sixty! I'm {name}."},
	]},
	{"id": "o_sunset", "when": "17-18.5 clear !indoors first", "lines": [
		{"who": "them", "mood": "happy", "says": "Shh. Look at that sky. All right, now you can talk. I'm {name}."},
		{"who": "me", "mood": "happy", "says": "{me}. It does that a lot out here."},
		{"who": "them", "mood": "happy", "says": "And you don't even charge for it."},
	]},
	{"id": "o_busy", "when": "busy first", "lines": [
		{"who": "them", "mood": "surprised", "says": "It's like a train station in here. I got the last quiet corner. I'm {name}."},
		{"who": "me", "mood": "happy", "says": "{me}. I'll try to keep it quiet for you."},
	]},
	{"id": "o_quiet", "when": "quiet first", "lines": [
		{"who": "them", "mood": "cheeky", "says": "I didn't scare everyone off, did I? I did have a shower."},
		{"who": "me", "mood": "laugh", "says": "It comes and goes. I'm {me}."},
		{"who": "them", "mood": "happy", "says": "{name}. I'll enjoy it while it's gone, then."},
	]},
	{"id": "o_biscuit", "when": "first", "lines": [
		{"who": "them", "mood": "happy", "says": "You've come at the right time. I've got two biscuits and I only need one."},
		{"who": "me", "mood": "happy", "says": "That's my kind of maths. I'm {me}."},
		{"who": "them", "mood": "laugh", "says": "{name}. Don't tell the others. There's no third biscuit."},
	]},
	{"id": "o_name_guess", "when": "first", "lines": [
		{"who": "them", "mood": "cheeky", "says": "Don't tell me your name. Let me guess. No, I've got nothing."},
		{"who": "me", "mood": "laugh", "says": "It's {me}."},
		{"who": "them", "mood": "happy", "says": "I was never going to get that. I'm {name}."},
	]},
	{"id": "o_important", "when": "first", "lines": [
		{"who": "them", "mood": "thinking", "says": "You look like someone who knows things."},
		{"who": "me", "choices": [
			{"mood": "cheeky", "says": "I know where the shovel is.", "then": [
				{"who": "them", "mood": "laugh", "says": "That's more than most. I'm {name}."},
			]},
			{"mood": "unsure", "says": "What sort of things?", "then": [
				{"who": "them", "mood": "happy", "says": "Anything. The radio's run out of things to tell me. I'm {name}."},
			]},
		]},
	]},
	{"id": "o_sigh", "when": "!local first", "lines": [
		{"who": "them", "mood": "plain", "says": "Ahhhh. Sorry. That was a big one. I've been saving it since the last town."},
		{"who": "me", "mood": "laugh", "says": "Let it out. I'm {me}."},
		{"who": "them", "mood": "happy", "says": "{name}. That's better. I've got at least one more in me."},
	]},
	{"id": "o_whistle", "when": "first", "lines": [
		{"who": "them", "mood": "happy", "says": "What's the name of that tune? I've been whistling it all day, and it's driving me up the wall."},
		{"who": "me", "mood": "unsure", "says": "I didn't catch it. Go again?"},
		{"who": "them", "mood": "laugh", "says": "Better not. Then there'd be two of us. I'm {name}."},
	]},
	{"id": "o_company", "when": "first", "lines": [
		{"who": "them", "mood": "happy", "says": "Sit down, sit down. You're making me feel lazy. I'm {name}."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "I could use a break. I'm {me}.", "then": [
				{"who": "them", "mood": "happy", "says": "There you go. Now we're both lazy."},
			]},
			{"mood": "cheeky", "says": "You're doing a good job of it.", "then": [
				{"who": "them", "mood": "laugh", "says": "I've trained for years."},
			]},
		]},
	]},
	{"id": "o_owner", "when": "first", "lines": [
		{"who": "them", "mood": "thinking", "says": "Now, are you the one I say well done to?"},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "That'd be me. I'm {me}.", "then": [
				{"who": "them", "mood": "happy", "says": "Well done, {me}! I'm {name}. There. That's been building up."},
			]},
			{"mood": "cheeky", "says": "Depends what broke.", "then": [
				{"who": "them", "mood": "laugh", "says": "Nothing! Not one thing. I'm {name}. I had a look."},
			]},
		]},
	]},
	{"id": "o_shy", "when": "first", "lines": [
		{"who": "them", "mood": "unsure", "says": "I was working up to saying hello. You've saved me the trouble."},
		{"who": "me", "mood": "happy", "says": "Hello, then. I'm {me}."},
		{"who": "them", "mood": "happy", "says": "{name}. That wasn't so hard, was it?"},
	]},
	{"id": "o_watch", "when": "first", "lines": [
		{"who": "them", "mood": "thinking", "says": "My watch stopped in Gympie. So as far as I'm concerned, it's still Gympie o'clock."},
		{"who": "me", "mood": "laugh", "says": "You're right on time, then."},
		{"who": "them", "mood": "happy", "says": "First time ever! I'm {name}."},
	]},
	{"id": "o_odd_socks", "when": "!local first", "lines": [
		{"who": "them", "mood": "cheeky", "says": "Go on, say something. About the socks."},
		{"who": "me", "mood": "surprised", "says": "They're odd."},
		{"who": "them", "mood": "laugh", "says": "Thank you! Three towns, and nobody's said a word. I'm {name}."},
	]},
	{"id": "o_seat_test", "when": "!local first", "lines": [
		{"who": "them", "mood": "happy", "says": "I give every seat a score out of ten. I've been round the whole country."},
		{"who": "me", "mood": "thinking", "says": "How are we doing?"},
		{"who": "them", "mood": "cheeky", "says": "You're an eight. It'd be a nine if someone brought me a cushion. I'm {name}."},
	]},
	{"id": "o_secret", "when": "first", "lines": [
		{"who": "them", "mood": "cheeky", "says": "Can you keep a secret? I'm meant to be on a diet."},
		{"who": "me", "mood": "laugh", "says": "I didn't see a thing. I'm {me}."},
		{"who": "them", "mood": "happy", "says": "I like you, {me}. I'm {name}. There's crumbs on your side as well now."},
	]},
	{"id": "o_far", "when": "!local !caravan first", "lines": [
		{"who": "them", "mood": "plain", "says": "I've come five hundred k to sit on this seat. I didn't know it till I got here."},
		{"who": "me", "mood": "happy", "says": "Was it worth it?"},
		{"who": "them", "mood": "happy", "says": "So far! I'm {name}. Ask me again when I try to stand up."},
	]},
	{"id": "o_long_name", "when": "first", "lines": [
		{"who": "them", "mood": "happy", "says": "I'm {name}. I'd shake your hand, but mine's sticky, and I don't know why."},
		{"who": "me", "mood": "laugh", "says": "Let's just nod, then. I'm {me}."},
	]},
	{"id": "o_quiet_one", "when": "first", "lines": [
		{"who": "them", "mood": "plain", "says": "I'm {name}. I don't say much."},
		{"who": "me", "mood": "happy", "says": "That's all right. Nor do I. I'm {me}."},
		{"who": "them", "mood": "laugh", "says": "That's a lie on my part, I'll be honest. I never stop."},
	]},
	{"id": "o_semi_quiet", "when": "semi first", "lines": [
		{"who": "them", "mood": "happy", "says": "Turned the engine off, and my ears are still going brrrr. Say something so I know they work."},
		{"who": "me", "mood": "cheeky", "says": "Something."},
		{"who": "them", "mood": "laugh", "says": "Loud and clear. I'm {name}."},
	]},
	{"id": "o_van_kettle", "when": "caravan first", "lines": [
		{"who": "them", "mood": "happy", "says": "I'm {name}. I'm hiding. There's a sink full of dishes in that van with my name on it."},
		{"who": "me", "mood": "laugh", "says": "I never saw you."},
		{"who": "them", "mood": "cheeky", "says": "You're a good person. If anyone asks, I went that way."},
	]},
	{"id": "o_local_gossip", "when": "local first", "lines": [
		{"who": "them", "mood": "cheeky", "says": "I'm {name}, from up the road. I'm here to find out what everyone's been talking about."},
		{"who": "me", "choices": [
			{"mood": "unsure", "says": "What have they been saying?", "then": [
				{"who": "them", "mood": "happy", "says": "All good things. I had to come and look for a bad one. No luck yet."},
			]},
			{"mood": "cheeky", "says": "You're looking at it.", "then": [
				{"who": "them", "mood": "laugh", "says": "Ha! You'll do."},
			]},
		]},
	]},
	{"id": "o_back_meant", "when": "back", "lines": [
		{"who": "them", "mood": "happy", "says": "I'm back. I meant to say I would be."},
		{"who": "me", "mood": "happy", "says": "Good to see you, {name}."},
		{"who": "them", "mood": "happy", "says": "You too. My chair at home's got nothing on this."},
	]},
	{"id": "o_back_passing", "when": "back", "lines": [
		{"who": "them", "mood": "cheeky", "says": "Me again. I'd say I was just passing, but I wasn't."},
		{"who": "me", "mood": "laugh", "says": "We won't tell anyone, {name}."},
	]},
	{"id": "o_back_remember", "when": "back", "lines": [
		{"who": "them", "mood": "unsure", "says": "It's {name}. In case I've fallen out of your head."},
		{"who": "me", "mood": "happy", "says": "Not a chance. Hello again."},
		{"who": "them", "mood": "happy", "says": "Oh, good. I practised that in case you said no."},
	]},
	{"id": "o_back_seat", "when": "back", "lines": [
		{"who": "them", "mood": "happy", "says": "I told myself, if there's a seat, it's meant to be. And look."},
		{"who": "me", "mood": "cheeky", "says": "We were keeping it for you."},
		{"who": "them", "mood": "laugh", "says": "You weren't. But thank you."},
	]},
	{"id": "o_back_excuse", "when": "back", "lines": [
		{"who": "them", "mood": "cheeky", "says": "I had a really good reason for coming back. I've forgotten it."},
		{"who": "me", "mood": "laugh", "says": "Was it the company?"},
		{"who": "them", "mood": "happy", "says": "It might've been, you know."},
	]},
	{"id": "o_back_same", "when": "back", "lines": [
		{"who": "them", "mood": "thinking", "says": "Now, where were we? I feel like I was halfway through a sentence."},
		{"who": "me", "mood": "cheeky", "says": "You usually are."},
		{"who": "them", "mood": "laugh", "says": "Fair. I'll start a new one, then."},
	]},
	{"id": "o_back_nod", "when": "back", "lines": [
		{"who": "them", "mood": "happy", "says": "There's that face! How've you been?"},
		{"who": "me", "mood": "happy", "says": "Busy. You?"},
		{"who": "them", "mood": "cheeky", "says": "I've been sitting down in all sorts of places. This one's still the best."},
	]},
	{"id": "o_back_told", "when": "back", "lines": [
		{"who": "them", "mood": "happy", "says": "I've been telling people about this place. I hope that's all right."},
		{"who": "me", "mood": "happy", "says": "It's very all right. Welcome back, {name}."},
	]},
	{"id": "o_back_semi", "when": "semi back", "lines": [
		{"who": "them", "mood": "happy", "says": "Same truck, same road, same seat. I'm a creature of habit."},
		{"who": "me", "mood": "happy", "says": "Good habit, {name}."},
		{"who": "them", "mood": "laugh", "says": "It's the only good one I've got."},
	]},
	{"id": "o_back_rain", "when": "rain back", "lines": [
		{"who": "them", "mood": "cheeky", "says": "I only came back to see what this place looks like wet."},
		{"who": "me", "mood": "laugh", "says": "And?"},
		{"who": "them", "mood": "happy", "says": "Still good. Shinier."},
	]},
]

# What you talk about.
const TOPICS := [
	{"id": "t_windscreen", "when": "car|ute", "lines": [
		{"who": "them", "mood": "angry", "says": "See the crack in my windscreen? Stone off a road train near Childers. Bang."},
		{"who": "them", "mood": "sad", "says": "It was a dot. Now it's halfway across. I check on it every morning like a pet."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "You should get that fixed.", "then": [
				{"who": "them", "mood": "unsure", "says": "I know. But I've named it now. It's Gary."},
				{"who": "them", "mood": "laugh", "says": "You can't replace Gary. Gary's family."},
			]},
			{"mood": "cheeky", "says": "Give it a week and you'll have two windscreens.", "then": [
				{"who": "them", "mood": "laugh", "says": "Two for one! I'll sell the spare."},
			]},
		]},
	]},
	{"id": "t_dog", "when": "semi !hot", "lines": [
		{"who": "them", "mood": "happy", "says": "There's a kelpie in my cab called Biscuit. Best co-driver I've had. Never touches the radio."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Can I say g'day to Biscuit?", "then": [
				{"who": "them", "mood": "happy", "says": "Later, maybe. Biscuit's asleep on my good jumper."},
			]},
			{"mood": "thinking", "says": "Doesn't Biscuit get bored?", "then": [
				{"who": "them", "mood": "thinking", "says": "Never. Biscuit watches the road the whole way. I'm only there to hold the wheel."},
				{"who": "them", "mood": "laugh", "says": "Some days I reckon Biscuit could do the run alone. Just needs longer legs."},
			]},
		]},
	]},
	{"id": "t_prawns", "when": "day car|ute", "lines": [
		{"who": "them", "mood": "happy", "says": "I've got two kilos of prawns from Bowen in the cooler. Off the boat yesterday."},
		{"who": "me", "mood": "surprised", "says": "You drove prawns all the way from Bowen?"},
		{"who": "them", "mood": "cheeky", "says": "Twelve hours. Stopped four times to check the ice. I don't check on my kids that often."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Lucky prawns.", "then": [
				{"who": "them", "mood": "laugh", "says": "Lucky me. Tonight it's prawns on the verandah, and nobody's allowed to talk."},
			]},
			{"mood": "cheeky", "says": "Want a hand eating a few?", "then": [
				{"who": "them", "mood": "thinking", "says": "Hmm. You've got an honest face."},
				{"who": "them", "mood": "laugh", "says": "That's what worries me. No."},
			]},
		]},
	]},
	{"id": "t_bbq", "when": "bbq !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "Next time, I'm bringing snags for that barbecue of yours."},
		{"who": "them", "mood": "plain", "says": "My own onion and my own tongs, too. Nobody ever has tongs."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "That's what it's there for.", "then": [
				{"who": "them", "mood": "happy", "says": "Good answer. You'll get the first one off."},
			]},
			{"mood": "cheeky", "says": "There's a fee. One sausage.", "then": [
				{"who": "them", "mood": "laugh", "says": "Steep! Done. But you're getting the one I drop."},
			]},
		]},
	]},
	{"id": "t_name", "when": "named !semi", "lines": [
		{"who": "them", "mood": "thinking", "says": "{place}. Who came up with that name?"},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "It took a whole night to come up with.", "then": [
				{"who": "them", "mood": "happy", "says": "Worth it. It's stuck in my head already."},
			]},
			{"mood": "unsure", "says": "Long story. I argued with myself.", "then": [
				{"who": "them", "mood": "laugh", "says": "Best names come out of a fight. Ask my dog. The dog's called Second Choice."},
			]},
			{"mood": "cheeky", "says": "Why, don't you like it?", "then": [
				{"who": "them", "mood": "surprised", "says": "No, I love it! I've been saying it out loud in the car."},
			]},
		]},
	]},
	{"id": "t_lights", "when": "night string_lights tradie ute", "lines": [
		{"who": "them", "mood": "thinking", "says": "Who strung up the lights? I've been sitting here counting bulbs."},
		{"who": "them", "mood": "unsure", "says": "Forty-one. One's out. Sorry. I'm a sparky. I can't switch it off."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "Which one's out?", "then": [
				{"who": "them", "mood": "plain", "says": "Third from the left. Don't worry. I'll only think about it all the way home."},
			]},
			{"mood": "cheeky", "says": "That one's a feature.", "then": [
				{"who": "them", "mood": "laugh", "says": "Ha! That's what I tell customers. Never works on customers either."},
			]},
		]},
	]},
	{"id": "t_birdbath", "when": "6-9.5 dry birdbath", "lines": [
		{"who": "them", "mood": "happy", "says": "The birds love that birdbath of yours. All the way in, they go. Like a hotel spa."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "They're our regulars.", "then": [
				{"who": "them", "mood": "laugh", "says": "I'd come back too. Not a care in the world, birds."},
			]},
			{"mood": "thinking", "says": "Should I be charging them rent?", "then": [
				{"who": "them", "mood": "cheeky", "says": "Take it in singing. Best deal you'll get all day."},
			]},
		]},
	]},
	{"id": "t_pond", "when": "night pond", "lines": [
		{"who": "them", "mood": "happy", "says": "Your frogs are going flat out. My nephew Charlie would sit here all night with a torch."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Bring Charlie next time.", "then": [
				{"who": "them", "mood": "laugh", "says": "You'd never get rid of Charlie. Fair warning."},
			]},
			{"mood": "thinking", "says": "Does Charlie catch frogs?", "then": [
				{"who": "them", "mood": "plain", "says": "Only to say hello. Then back in, gentle as anything. Charlie's seven and very serious about frogs."},
			]},
		]},
	]},
	{"id": "t_lap", "when": "caravan", "lines": [
		{"who": "them", "mood": "cheeky", "says": "We're doing the big lap round Australia. Nine weeks in, we're forty minutes from home."},
		{"who": "me", "mood": "laugh", "says": "How did that happen?"},
		{"who": "them", "mood": "happy", "says": "Every town's got a bakery. Every bakery's got a vanilla slice. We have to try each one."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "No rush, is there?", "then": [
				{"who": "them", "mood": "happy", "says": "That's what I say. Lorraine says Darwin by June."},
				{"who": "them", "mood": "laugh", "says": "I say Darwin's got bakeries too."},
			]},
			{"mood": "cheeky", "says": "You'll be home by Christmas at this rate.", "then": [
				{"who": "them", "mood": "thinking", "says": "Which Christmas, though? We haven't picked one."},
			]},
		]},
	]},
	{"id": "t_deck", "when": "5-10 dry tradie ute", "lines": [
		{"who": "them", "mood": "plain", "says": "Building a deck in Noosa. Client wants it by Friday. Client's also changed the timber twice."},
		{"who": "me", "choices": [
			{"mood": "unsure", "says": "Will you make it?", "then": [
				{"who": "them", "mood": "thinking", "says": "If I skip lunch, sleep in the ute and the rain holds off. So, no."},
				{"who": "them", "mood": "laugh", "says": "Friday week. Every job's Friday week."},
			]},
			{"mood": "cheeky", "says": "Want a job here instead?", "then": [
				{"who": "them", "mood": "cheeky", "says": "Depends. Do you change your mind about timber?"},
				{"who": "me", "mood": "laugh", "says": "Only on Tuesdays."},
				{"who": "them", "mood": "laugh", "says": "I'll take Wednesday to Monday, then."},
			]},
		]},
	]},
	{"id": "t_knee", "when": "grey|rain_soon", "lines": [
		{"who": "them", "mood": "thinking", "says": "Reckon it'll storm later? My knee says yes. The radio says no."},
		{"who": "them", "mood": "cheeky", "says": "I trust the knee."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "What's the knee's record?", "then": [
				{"who": "them", "mood": "happy", "says": "Undefeated since I came off a trail bike."},
			]},
			{"mood": "cheeky", "says": "The weather bureau has degrees, you know.", "then": [
				{"who": "them", "mood": "laugh", "says": "So's my knee. Two operations. That's practically a degree."},
			]},
		]},
	]},
	{"id": "t_kids", "when": "day car !local", "lines": [
		{"who": "them", "mood": "plain", "says": "Two kids in the back and ninety minutes of 'are we there yet'. Sam's on duty now."},
		{"who": "them", "mood": "happy", "says": "So this is my five minutes. I'm going to sit here and hear nothing."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "I'll be quiet, then.", "then": [
				{"who": "them", "mood": "laugh", "says": "Thank you. You're my favourite person today."},
			]},
			{"mood": "thinking", "says": "Where are you all headed?", "then": [
				{"who": "them", "mood": "plain", "says": "Grandma's, in Maryborough. Grandma's got a pool. That's the whole holiday."},
			]},
		]},
	]},
	{"id": "t_fork", "when": "semi !eating !waiting", "lines": [
		{"who": "them", "mood": "thinking", "says": "Know what I miss on the road? Eating at a table. With a fork. Like a person."},
		{"who": "them", "mood": "unsure", "says": "Everything I eat goes on my knee. Pies, chips, spag bol once. Never again."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "Spag bol on the knee?", "then": [
				{"who": "them", "mood": "laugh", "says": "Corner near Miriam Vale. Lost the lot. The cab still smells like garlic."},
			]},
			{"mood": "happy", "says": "Sit as long as you like.", "then": [
				{"who": "them", "mood": "happy", "says": "Careful. Say that to a truckie and you've got a lodger."},
			]},
		]},
	]},
	{"id": "t_fire", "when": "night dry campfire", "lines": [
		{"who": "them", "mood": "happy", "says": "That smoke smells exactly like my nan's backyard in Kilcoy."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "We cut it ourselves.", "then": [
				{"who": "them", "mood": "happy", "says": "You can tell. Bought wood smells like nothing."},
			]},
			{"mood": "thinking", "says": "What was the backyard like?", "then": [
				{"who": "them", "mood": "happy", "says": "Chooks, a mango tree and an old drum for burning leaves. Best place on earth."},
				{"who": "them", "mood": "sad", "says": "The house got sold years back. This smell's the closest I'll get."},
				{"who": "me", "mood": "plain", "says": "Then stay till it burns down."},
				{"who": "them", "mood": "happy", "says": "I might, {me}. I might."},
			]},
		]},
	]},
	{"id": "t_sandwich", "when": "", "lines": [
		{"who": "them", "mood": "thinking", "says": "Settle something for me. Sandwiches. Cut in triangles or squares?"},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Triangles. Every time.", "then": [
				{"who": "them", "mood": "happy", "says": "Thank you! They taste better. I can't prove it, but they do."},
			]},
			{"mood": "plain", "says": "Squares. They hold together.", "then": [
				{"who": "them", "mood": "surprised", "says": "That's what my brother says. You two would get on. You're both wrong."},
			]},
			{"mood": "cheeky", "says": "Who's got time to cut them?", "then": [
				{"who": "them", "mood": "laugh", "says": "Straight in, like a shark. I respect that."},
			]},
		]},
	]},
	{"id": "t_lost_property", "when": "", "lines": [
		{"who": "them", "mood": "happy", "says": "I found a glove on the road back there. Just the one. So I'm looking for someone with one cold hand."},
		{"who": "me", "mood": "cheeky", "says": "That could take a while."},
		{"who": "them", "mood": "thinking", "says": "I've got time. I've also got nine other gloves. None of them match."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "You collect them?", "then": [
				{"who": "them", "mood": "laugh", "says": "I didn't mean to. It just got away from me."},
			]},
			{"mood": "thinking", "says": "You could make odd pairs.", "then": [
				{"who": "them", "mood": "surprised", "says": "Odd pairs! And sell them! Oh, now I won't sleep."},
			]},
		]},
	]},
	{"id": "t_ukulele", "when": "", "lines": [
		{"who": "them", "mood": "cheeky", "says": "I'm learning the ukulele. I know two chords and I'm not afraid to use them."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Go on, then. Play us something.", "then": [
				{"who": "them", "mood": "laugh", "says": "It's packed at the bottom of the bag. On purpose. My family did that."},
			]},
			{"mood": "thinking", "says": "How many songs is two chords?", "then": [
				{"who": "them", "mood": "happy", "says": "One and a half. The half's my favourite."},
			]},
		]},
	]},
	{"id": "t_left_behind", "when": "", "lines": [
		{"who": "them", "mood": "unsure", "says": "You ever get that feeling you've left something behind?"},
		{"who": "me", "mood": "thinking", "says": "Like what?"},
		{"who": "them", "mood": "thinking", "says": "I've got my keys, wallet, phone, hat. It's not a thing. It's just a feeling."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Maybe you just needed to stop for a bit.", "then": [
				{"who": "them", "mood": "happy", "says": "You know, I think that's it. It's going already."},
			]},
			{"mood": "cheeky", "says": "Did you leave the oven on?", "then": [
				{"who": "them", "mood": "surprised", "says": "Don't! I don't even cook. Now I'm worried about an oven I never touch."},
			]},
		]},
	]},
	{"id": "t_big_things", "when": "", "lines": [
		{"who": "them", "mood": "happy", "says": "I've seen a giant pineapple, a giant banana and a giant prawn. I'm a serious person otherwise."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Which one's best?", "then": [
				{"who": "them", "mood": "thinking", "says": "The prawn. It looks like it knows something."},
			]},
			{"mood": "cheeky", "says": "What should ours be?", "then": [
				{"who": "them", "mood": "laugh", "says": "A big gumboot. No, a big kettle! You'd see it for miles. Have a think about it."},
			]},
		]},
	]},
	{"id": "t_wrong_wedding", "when": "!semi", "lines": [
		{"who": "them", "mood": "laugh", "says": "I went to the wrong wedding once. Sat down, sang the songs, cried a bit."},
		{"who": "me", "mood": "surprised", "says": "When did you notice?"},
		{"who": "them", "mood": "cheeky", "says": "At the speeches. Nobody'd mentioned my cousin."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "What did you do?", "then": [
				{"who": "them", "mood": "happy", "says": "Stayed for cake. They were lovely. We still send each other cards."},
			]},
			{"mood": "thinking", "says": "Did you make it to the right one?", "then": [
				{"who": "them", "mood": "laugh", "says": "Got there for the dancing. Told them I'd had a flat tyre."},
			]},
		]},
	]},
	{"id": "t_snorer", "when": "!local", "lines": [
		{"who": "them", "mood": "tired", "says": "I share a room with a snorer when I travel. It's like sleeping next to a mower."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "Have you tried earplugs?", "then": [
				{"who": "them", "mood": "laugh", "says": "I've tried earplugs, a pillow and moving to the bath. The bath echoes."},
			]},
			{"mood": "cheeky", "says": "Have you asked if you snore too?", "then": [
				{"who": "them", "mood": "surprised", "says": "Nobody's ever said. Oh no. Nobody's ever said."},
			]},
		]},
	]},
	{"id": "t_postcards", "when": "!local", "lines": [
		{"who": "them", "mood": "happy", "says": "I still send postcards. One from every stop. Nobody writes any more, so I do it for everyone."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "What will you say about us?", "then": [
				{"who": "them", "mood": "thinking", "says": "\"Good seat. Friendly. Stayed longer than I meant to.\" That's high marks."},
			]},
			{"mood": "thinking", "says": "Who do you send them to?", "then": [
				{"who": "them", "mood": "happy", "says": "My old teacher, mostly. Ninety-one. Sends them back with the spelling fixed."},
			]},
		]},
	]},
	{"id": "t_thermos", "when": "", "lines": [
		{"who": "them", "mood": "plain", "says": "This thermos is older than I am. It's been dropped off two cliffs and a horse."},
		{"who": "me", "mood": "surprised", "says": "And it still works?"},
		{"who": "them", "mood": "cheeky", "says": "Better than I do. It's never once complained about its back."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "They don't make them like that.", "then": [
				{"who": "them", "mood": "laugh", "says": "They do, actually. I bought a new one. It lasted a week."},
			]},
			{"mood": "thinking", "says": "What were you doing on a cliff with a thermos?", "then": [
				{"who": "them", "mood": "happy", "says": "Having a cuppa. Where else would you have it?"},
			]},
		]},
	]},
	{"id": "t_recipe", "when": "", "lines": [
		{"who": "them", "mood": "thinking", "says": "My aunty made the best lemon slice in the world and wouldn't tell anyone how."},
		{"who": "me", "mood": "unsure", "says": "Did you ever get the recipe?"},
		{"who": "them", "mood": "laugh", "says": "She wrote it down for me in the end. It just says \"lemons, the usual, and don't rush it.\""},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "That's not a recipe.", "then": [
				{"who": "them", "mood": "happy", "says": "It's the best one I've got. I've made it a dozen times. It's nearly right."},
			]},
			{"mood": "happy", "says": "The last bit's good advice.", "then": [
				{"who": "them", "mood": "thinking", "says": "It is, isn't it? I should have that on a wall."},
			]},
		]},
	]},
	{"id": "t_shortcut", "when": "!semi", "lines": [
		{"who": "them", "mood": "angry", "says": "Never trust anyone who says \"you can't miss it\"."},
		{"who": "me", "mood": "laugh", "says": "You missed it?"},
		{"who": "them", "mood": "laugh", "says": "Three times! It was a letterbox. They meant turn at the letterbox. There were thirty letterboxes."},
		{"who": "me", "choices": [
			{"mood": "cheeky", "says": "What did yours look like?", "then": [
				{"who": "them", "mood": "cheeky", "says": "Like a letterbox."},
			]},
			{"mood": "thinking", "says": "How did you find it?", "then": [
				{"who": "them", "mood": "happy", "says": "I didn't. They came out and found me. I was in a chook yard."},
			]},
		]},
	]},
	{"id": "t_teaching", "when": "car|caravan !farmer !tradie", "lines": [
		{"who": "them", "mood": "happy", "says": "I taught Year Threes for years. I still count heads everywhere I go."},
		{"who": "me", "mood": "cheeky", "says": "How are we doing here?"},
		{"who": "them", "mood": "cheeky", "says": "All present. One's picking its nose, but I won't say who."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "Do you miss it?", "then": [
				{"who": "them", "mood": "thinking", "says": "I miss the questions. \"Do worms have birthdays?\" Nobody asks me that now."},
			]},
			{"mood": "thinking", "says": "Do worms have birthdays?", "then": [
				{"who": "them", "mood": "happy", "says": "I said yes. We had a cake. It was a very good Thursday."},
			]},
		]},
	]},
	{"id": "t_hat", "when": "", "lines": [
		{"who": "them", "mood": "happy", "says": "My good hat's been blown off in six states. I always go back for it."},
		{"who": "me", "choices": [
			{"mood": "surprised", "says": "Even off a bridge?", "then": [
				{"who": "them", "mood": "laugh", "says": "Especially off a bridge. I had to buy it back off a bloke with a fishing rod."},
			]},
			{"mood": "cheeky", "says": "Maybe it's trying to leave.", "then": [
				{"who": "them", "mood": "thinking", "says": "I did wonder. But it keeps the sun off, so we've agreed to stay together."},
			]},
		]},
	]},
	{"id": "t_quiz", "when": "", "lines": [
		{"who": "them", "mood": "thinking", "says": "I came second in a pub quiz last week. By one point. I've been cranky ever since."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "What was the question?", "then": [
				{"who": "them", "mood": "angry", "says": "What's the capital of Australia. I said Sydney. I live here! I've been to Canberra!"},
			]},
			{"mood": "happy", "says": "Second's still good.", "then": [
				{"who": "them", "mood": "unsure", "says": "We were beaten by a table of nine-year-olds."},
			]},
		]},
	]},
	{"id": "t_neighbour", "when": "", "lines": [
		{"who": "them", "mood": "plain", "says": "My neighbour mows at six in the morning. Every Saturday. I've started mowing at half past five."},
		{"who": "me", "mood": "laugh", "says": "Who's winning?"},
		{"who": "them", "mood": "tired", "says": "Nobody. We're both exhausted, and the lawns look incredible."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "You could just talk about it.", "then": [
				{"who": "them", "mood": "surprised", "says": "Talk to them? After nine years? I wouldn't know where to start."},
			]},
			{"mood": "cheeky", "says": "Go for five.", "then": [
				{"who": "them", "mood": "laugh", "says": "You're a bad influence. I'll buy a head torch."},
			]},
		]},
	]},
	{"id": "t_smell", "when": "", "lines": [
		{"who": "them", "mood": "happy", "says": "Every place has a smell. My school was floor polish. My gran's was mothballs and toast."},
		{"who": "me", "mood": "thinking", "says": "What are we?"},
		{"who": "them", "mood": "thinking", "says": "Dirt, gum leaves and somebody working hard. It's a good one."},
		{"who": "me", "choices": [
			{"mood": "cheeky", "says": "Is that a nice way of saying I need a shower?", "then": [
				{"who": "them", "mood": "laugh", "says": "I said it was a good one! I didn't say it was subtle."},
			]},
			{"mood": "happy", "says": "I'll take that.", "then": [
				{"who": "them", "mood": "happy", "says": "You should. You'll smell it one day somewhere else, and you'll be right back here."},
			]},
		]},
	]},
	{"id": "t_radio_song", "when": "!semi", "lines": [
		{"who": "them", "mood": "laugh", "says": "I've had one tape stuck in the player since I bought the thing. It's all polka."},
		{"who": "me", "choices": [
			{"mood": "surprised", "says": "How long ago was that?", "then": [
				{"who": "them", "mood": "laugh", "says": "Fourteen years. I know every word, and there aren't any words."},
			]},
			{"mood": "cheeky", "says": "You must be good at polka by now.", "then": [
				{"who": "them", "mood": "happy", "says": "I'm magnificent. From the waist up."},
			]},
		]},
	]},
	{"id": "t_swap", "when": "", "lines": [
		{"who": "them", "mood": "cheeky", "says": "I swapped a boat for a piano. Then the piano for a trailer. Then the trailer for a boat."},
		{"who": "me", "mood": "laugh", "says": "The same boat?"},
		{"who": "them", "mood": "laugh", "says": "The same boat! It took me four years to get nowhere."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "At least you ended up with a boat.", "then": [
				{"who": "them", "mood": "thinking", "says": "It leaks. It always leaked. That's why I swapped it."},
			]},
			{"mood": "thinking", "says": "What are you swapping it for next?", "then": [
				{"who": "them", "mood": "cheeky", "says": "What've you got?"},
			]},
		]},
	]},
	{"id": "t_first_job", "when": "", "lines": [
		{"who": "them", "mood": "thinking", "says": "My first job was painting white lines on a footy field. I sneezed. They played round it for a year."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "What did it look like?", "then": [
				{"who": "them", "mood": "laugh", "says": "A bit like Tasmania. The full back got lost in it."},
			]},
			{"mood": "happy", "says": "Did they keep you on?", "then": [
				{"who": "them", "mood": "happy", "says": "Ten years. They made me captain of the line machine."},
			]},
		]},
	]},
	{"id": "t_sit_still", "when": "!local !semi", "lines": [
		{"who": "them", "mood": "happy", "says": "Doctor told me to slow down. So I drove four hours to sit still."},
		{"who": "me", "choices": [
			{"mood": "cheeky", "says": "Is it working?", "then": [
				{"who": "them", "mood": "thinking", "says": "Ask me in ten minutes. I'm still slowing down."},
			]},
			{"mood": "happy", "says": "You've picked a good spot for it.", "then": [
				{"who": "them", "mood": "happy", "says": "I have. Nobody's asked me for anything since I sat down. Except you, and you're all right."},
			]},
		]},
	]},
	{"id": "t_semi_logbook", "when": "semi", "lines": [
		{"who": "them", "mood": "plain", "says": "Two million k I've done. That's to the moon and back twice, and the parking was better there."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "What's the best bit of road?", "then": [
				{"who": "them", "mood": "happy", "says": "The bit with the kettle at the end of it."},
			]},
			{"mood": "cheeky", "says": "See any aliens?", "then": [
				{"who": "them", "mood": "laugh", "says": "One. Turned out to be a bloke with a glow stick, looking for his dog."},
			]},
		]},
	]},
	{"id": "t_semi_names", "when": "semi", "lines": [
		{"who": "them", "mood": "happy", "says": "Everyone on the radio's got a handle. Mine's Teapot."},
		{"who": "me", "mood": "laugh", "says": "Teapot? Why?"},
		{"who": "them", "mood": "laugh", "says": "Always on the boil, and I whistle when I'm happy. I didn't pick it."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "What would mine be?", "then": [
				{"who": "them", "mood": "thinking", "says": "Lighthouse. You're the one we look for when we come over the hill."},
			]},
			{"mood": "cheeky", "says": "It suits you.", "then": [
				{"who": "them", "mood": "cheeky", "says": "Watch it. I'll tip myself over."},
			]},
		]},
	]},
	{"id": "t_semi_cargo", "when": "semi", "lines": [
		{"who": "them", "mood": "cheeky", "says": "Guess what I've got on the back. Go on. You'll never get it."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "Bananas.", "then": [
				{"who": "them", "mood": "laugh", "says": "That was last week. Eleven tonnes of garden gnomes. All facing me in the mirrors."},
			]},
			{"mood": "cheeky", "says": "Another truck.", "then": [
				{"who": "them", "mood": "laugh", "says": "Close! It's garden gnomes. Eleven tonnes. I can feel them looking at me."},
			]},
		]},
	]},
	{"id": "t_semi_home", "when": "semi", "lines": [
		{"who": "them", "mood": "thinking", "says": "My youngest thinks I live in the truck and visit the house."},
		{"who": "me", "choices": [
			{"mood": "unsure", "says": "How often do you get home?", "then": [
				{"who": "them", "mood": "happy", "says": "Every weekend, no matter what. I read the same book about a wombat. I do the voices."},
			]},
			{"mood": "happy", "says": "What does your youngest think of the truck?", "then": [
				{"who": "them", "mood": "laugh", "says": "Wants one. For Christmas. A real one. I said we'd see."},
			]},
		]},
	]},
	{"id": "t_van_map", "when": "caravan", "lines": [
		{"who": "them", "mood": "happy", "says": "We've got a map on the van wall with a pin in every place we've had a good cuppa."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Do we get a pin?", "then": [
				{"who": "them", "mood": "happy", "says": "You get the red one. We've only got the one red one. Don't tell the others."},
			]},
			{"mood": "thinking", "says": "Where's the best cuppa?", "then": [
				{"who": "them", "mood": "thinking", "says": "A shed near Winton. Tin mug, no milk, and a dog on my foot. Perfect."},
			]},
		]},
	]},
	{"id": "t_van_reverse", "when": "caravan", "lines": [
		{"who": "them", "mood": "unsure", "says": "We have a rule. Whoever isn't driving does the hand signals. Nobody speaks till it's parked."},
		{"who": "me", "mood": "cheeky", "says": "How's that going?"},
		{"who": "them", "mood": "laugh", "says": "Today I got this one. No idea what it means. I think it was rude."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "It means stop.", "then": [
				{"who": "them", "mood": "laugh", "says": "That explains the gatepost."},
			]},
			{"mood": "happy", "says": "You're still talking, though.", "then": [
				{"who": "them", "mood": "happy", "says": "We are. And we've only ever lost the one gatepost."},
			]},
		]},
	]},
	{"id": "t_van_small", "when": "caravan", "lines": [
		{"who": "them", "mood": "cheeky", "says": "You know what's great about living in a van? I can reach the fridge from the bed."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "Living the dream.", "then": [
				{"who": "them", "mood": "happy", "says": "I'm serious! I had cheese at midnight without standing up. Kings don't live like that."},
			]},
			{"mood": "thinking", "says": "And what's not great?", "then": [
				{"who": "them", "mood": "laugh", "says": "So can my husband."},
			]},
		]},
	]},
	{"id": "t_farm_chook", "when": "farmer", "lines": [
		{"who": "them", "mood": "plain", "says": "I've got a chook that thinks it's a dog. Fetches. Not well, but it has a go."},
		{"who": "me", "choices": [
			{"mood": "surprised", "says": "What does it fetch?", "then": [
				{"who": "them", "mood": "laugh", "says": "Nothing you want. Mostly beetles. It's very proud."},
			]},
			{"mood": "cheeky", "says": "Have you told the dog?", "then": [
				{"who": "them", "mood": "happy", "says": "The dog's retired. Took one look at the chook and lay down for good."},
			]},
		]},
	]},
	{"id": "t_farm_sky", "when": "farmer", "lines": [
		{"who": "them", "mood": "thinking", "says": "My whole job is looking up. Is it coming, is it going, and why is it always next door."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "You must be good at it by now.", "then": [
				{"who": "them", "mood": "cheeky", "says": "All my life, and I still get beaten by the ants. Ants always know."},
			]},
			{"mood": "thinking", "says": "Does next door say the same about you?", "then": [
				{"who": "them", "mood": "laugh", "says": "They do, now you mention it. Every single time."},
			]},
		]},
	]},
	{"id": "t_farm_gate", "when": "farmer", "lines": [
		{"who": "them", "mood": "laugh", "says": "There's an orange on my gatepost every Friday. Been going on for six years. No idea who."},
		{"who": "me", "choices": [
			{"mood": "surprised", "says": "You never found out?", "then": [
				{"who": "them", "mood": "happy", "says": "I don't want to. I leave a jar of jam there Thursdays. It works. Why poke at it?"},
			]},
			{"mood": "thinking", "says": "Are they good oranges?", "then": [
				{"who": "them", "mood": "happy", "says": "Best you ever had. I'd know the tree if I saw it, I reckon. I'm not looking."},
			]},
		]},
	]},
	{"id": "t_tradie_door", "when": "tradie", "lines": [
		{"who": "them", "mood": "laugh", "says": "I hung a door upside down this week. Perfect job otherwise. Beautiful work."},
		{"who": "me", "choices": [
			{"mood": "surprised", "says": "Did you fix it?", "then": [
				{"who": "them", "mood": "cheeky", "says": "The lady likes it. Says the cat can reach the handle now."},
			]},
			{"mood": "cheeky", "says": "How do you hang a door upside down?", "then": [
				{"who": "them", "mood": "unsure", "says": "Confidently."},
			]},
		]},
	]},
	{"id": "t_tradie_lunch", "when": "tradie", "lines": [
		{"who": "them", "mood": "plain", "says": "I could build you a house. Can't make a sandwich that stays together, but."},
		{"who": "me", "choices": [
			{"mood": "cheeky", "says": "Try nails.", "then": [
				{"who": "them", "mood": "laugh", "says": "I've thought about glue, to be honest with you."},
			]},
			{"mood": "happy", "says": "You need a wider base.", "then": [
				{"who": "them", "mood": "thinking", "says": "A wider base. Load on the bottom. You know, that's not bad. You've done this before."},
			]},
		]},
	]},
	{"id": "t_tradie_shed", "when": "tradie", "lines": [
		{"who": "them", "mood": "happy", "says": "I spend all week fixing other people's places. My own back step's been a milk crate since winter."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "One day, eh?", "then": [
				{"who": "them", "mood": "cheeky", "says": "That's what I tell the milk crate."},
			]},
			{"mood": "cheeky", "says": "Sounds like you need a good tradie.", "then": [
				{"who": "them", "mood": "laugh", "says": "I rang one. It was me. I couldn't fit me in till March."},
			]},
		]},
	]},
	{"id": "t_local_history", "when": "local", "lines": [
		{"who": "them", "mood": "thinking", "says": "Everyone round here's got a story about the one that got away. Mine's a fridge."},
		{"who": "me", "mood": "surprised", "says": "A fridge got away?"},
		{"who": "them", "mood": "laugh", "says": "Off the back of my trailer, down the hill and into the creek. We still say g'day to it."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "You never got it out?", "then": [
				{"who": "them", "mood": "happy", "says": "There's a family of ducks in it now. It'd be rude."},
			]},
			{"mood": "thinking", "says": "Does it still work?", "then": [
				{"who": "them", "mood": "cheeky", "says": "Keeps things cold. Well. Wet."},
			]},
		]},
	]},
	{"id": "t_local_show", "when": "local", "lines": [
		{"who": "them", "mood": "cheeky", "says": "I won second at the show for my marmalade. There's a lady who's won first since before I was born."},
		{"who": "me", "choices": [
			{"mood": "cheeky", "says": "Time for a rematch.", "then": [
				{"who": "them", "mood": "happy", "says": "Next year. I've got a plan. The plan is more ginger."},
			]},
			{"mood": "thinking", "says": "What's the secret to first?", "then": [
				{"who": "them", "mood": "laugh", "says": "Being her, as far as I can tell."},
			]},
		]},
	]},
	{"id": "t_rain_washing", "when": "rain !caravan !semi", "lines": [
		{"who": "them", "mood": "laugh", "says": "You know what I've got out on the line at home? Everything. Every single thing I own."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "It'll get a good rinse.", "then": [
				{"who": "them", "mood": "laugh", "says": "They'll be the cleanest wet sheets in Queensland."},
			]},
			{"mood": "cheeky", "says": "What are you wearing, then?", "then": [
				{"who": "them", "mood": "cheeky", "says": "What you see. This is it. This is all that's left."},
			]},
		]},
	]},
	{"id": "t_rain_roof", "when": "rain covered !semi", "lines": [
		{"who": "them", "mood": "thinking", "says": "I had a tin roof as a kid. Dad'd stop talking when the rain got loud. We all did."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "That sounds nice.", "then": [
				{"who": "them", "mood": "happy", "says": "It was. Best talks we never had."},
			]},
			{"mood": "thinking", "says": "Do you still like it?", "then": [
				{"who": "them", "mood": "happy", "says": "I drive out of my way for it. I sit in the car sometimes with the engine off, just for the noise."},
			]},
		]},
	]},
	{"id": "t_rain_frog", "when": "rain", "lines": [
		{"who": "them", "mood": "surprised", "says": "A frog got in with me at the lights. Green one. Sat on the dash like it was paying."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "Where did you drop it off?", "then": [
				{"who": "them", "mood": "happy", "says": "First puddle after the bridge. It didn't look back."},
			]},
			{"mood": "thinking", "says": "Is it still in there?", "then": [
				{"who": "them", "mood": "unsure", "says": "I hope not. I've left it with the snacks."},
			]},
		]},
	]},
	{"id": "t_storm_count", "when": "storm", "lines": [
		{"who": "them", "mood": "thinking", "says": "My nan said every bang was somebody upstairs moving a wardrobe."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Did you believe it?", "then": [
				{"who": "them", "mood": "laugh", "says": "Till I was twelve. I used to yell out \"left a bit!\""},
			]},
			{"mood": "cheeky", "says": "That's a lot of wardrobes.", "then": [
				{"who": "them", "mood": "happy", "says": "She said they never like where it goes."},
			]},
		]},
	]},
	{"id": "t_puddle", "when": "after_rain", "lines": [
		{"who": "them", "mood": "cheeky", "says": "I'm a grown adult, and I just jumped in a puddle. Both feet."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "How was it?", "then": [
				{"who": "them", "mood": "happy", "says": "Cold. Wet. Wonderful. I've got spare socks. I came prepared."},
			]},
			{"mood": "laugh", "says": "Did anyone see?", "then": [
				{"who": "them", "mood": "laugh", "says": "I hope so. It was a good one. Somebody should have a photo."},
			]},
		]},
	]},
	{"id": "t_hot_car", "when": "hot !semi", "lines": [
		{"who": "them", "mood": "tired", "says": "I left a chocolate bar on the dash. It's not a bar any more. It's more of a feeling."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "You could drink it.", "then": [
				{"who": "them", "mood": "cheeky", "says": "What do you think I've been doing? Look at my shirt."},
			]},
			{"mood": "happy", "says": "Stay put till it cools down.", "then": [
				{"who": "them", "mood": "happy", "says": "I'll sit anywhere that isn't that car. You could fry an egg on the gearstick."},
			]},
		]},
	]},
	{"id": "t_beach_day", "when": "sunny traveller", "lines": [
		{"who": "them", "mood": "happy", "says": "I've got a beach towel, a bucket and no idea which beach. Somebody said turn right at some point."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "You'll hear it before you see it.", "then": [
				{"who": "them", "mood": "happy", "says": "Ooh, I like that. I'll wind the window down and follow my ears."},
			]},
			{"mood": "cheeky", "says": "You've come a fair way inland for a beach.", "then": [
				{"who": "them", "mood": "surprised", "says": "Have I? I did think there were a lot of cows for a beach."},
			]},
		]},
	]},
	{"id": "t_first_light", "when": "6-9 clear", "lines": [
		{"who": "them", "mood": "happy", "says": "I saw the sun come up over the road this morning. Well. Between the wipers and the bug on the glass."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Best part of the day.", "then": [
				{"who": "them", "mood": "happy", "says": "It is. Nobody's done anything wrong yet."},
			]},
			{"mood": "tired", "says": "I missed it.", "then": [
				{"who": "them", "mood": "laugh", "says": "There's another one tomorrow. They're pretty reliable."},
			]},
		]},
	]},
	{"id": "t_lunch_packed", "when": "11-14 !caravan !semi !eating !waiting", "lines": [
		{"who": "them", "mood": "sad", "says": "I packed a beautiful lunch. Chicken, the good bread, a little pickle. It's on the kitchen bench."},
		{"who": "me", "choices": [
			{"mood": "unsure", "says": "Oh no.", "then": [
				{"who": "them", "mood": "laugh", "says": "The cat'll have had it by now. I hope it liked the pickle."},
			]},
			{"mood": "cheeky", "says": "So what are you having?", "then": [
				{"who": "them", "mood": "thinking", "says": "Half a mint and a think about my life."},
			]},
		]},
	]},
	{"id": "t_night_road", "when": "night", "lines": [
		{"who": "them", "mood": "thinking", "says": "You know what I like at night? One light, way off. You wonder who's up, and what they're doing."},
		{"who": "me", "mood": "happy", "says": "That might be us."},
		{"who": "them", "mood": "happy", "says": "It might! I'll wonder about you, now. Going past."},
		{"who": "me", "choices": [
			{"mood": "cheeky", "says": "We're probably stacking wood.", "then": [
				{"who": "them", "mood": "laugh", "says": "That's exactly what I'd pictured."},
			]},
			{"mood": "happy", "says": "Toot when you do.", "then": [
				{"who": "them", "mood": "happy", "says": "Two short ones. So you know it's me."},
			]},
		]},
	]},
	{"id": "t_star_name", "when": "stars", "lines": [
		{"who": "them", "mood": "happy", "says": "I named a star after my sister for her birthday. Cost me nothing. I just pointed."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "Which one is it?", "then": [
				{"who": "them", "mood": "thinking", "says": "That one. No, that one. It moves around a bit. So does she."},
			]},
			{"mood": "happy", "says": "Did she like it?", "then": [
				{"who": "them", "mood": "happy", "says": "She said it was the best present she ever got. And I'd forgotten to buy one!"},
			]},
		]},
	]},
	{"id": "t_moth", "when": "night dry", "lines": [
		{"who": "them", "mood": "laugh", "says": "There's a moth that's been doing laps of me for ten minutes. I think I'm its street light."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "You've got a glow about you.", "then": [
				{"who": "them", "mood": "happy", "says": "That's the nicest thing anyone's said to me since Rockhampton."},
			]},
			{"mood": "cheeky", "says": "Has it got a name?", "then": [
				{"who": "them", "mood": "thinking", "says": "Kevin. Kevin's not going anywhere, and neither am I."},
			]},
		]},
	]},
	{"id": "t_sunset_ritual", "when": "16.5-18.5 clear", "lines": [
		{"who": "them", "mood": "plain", "says": "Wherever I am, I stop for the sunset. Five minutes. It's my one rule."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "That's a good rule.", "then": [
				{"who": "them", "mood": "happy", "says": "I made it after a bad year. Haven't missed one I could see since."},
			]},
			{"mood": "thinking", "says": "What if you're in the middle of something?", "then": [
				{"who": "them", "mood": "cheeky", "says": "Then it can wait. It's never once been more important."},
			]},
		]},
	]},
	{"id": "t_garden_gift", "when": "day grows:pumpkins|grows:tomatoes|grows:lettuces|grows:potatoes", "lines": [
		{"who": "them", "mood": "happy", "says": "I had a stickybeak at your vegies. I hope that's all right. I'm a leaner. I lean on fences."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Lean away.", "then": [
				{"who": "them", "mood": "happy", "says": "You've got a good patch there. Somebody's out early with the watering can."},
			]},
			{"mood": "thinking", "says": "Any tips?", "then": [
				{"who": "them", "mood": "cheeky", "says": "Sing to them. I do the big hits. My beans know all the words."},
			]},
		]},
	]},
	{"id": "t_radio_shelf", "when": "has:wireless|has:valve_radio", "lines": [
		{"who": "them", "mood": "surprised", "says": "You've got a proper old wireless! We used to sit round one of those like it was a fire."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "What did you listen to?", "then": [
				{"who": "them", "mood": "laugh", "says": "The cricket, the news and my uncle telling everyone to be quiet for the cricket."},
			]},
			{"mood": "thinking", "says": "Do you still have it?", "then": [
				{"who": "them", "mood": "sad", "says": "It went in a move. I still remember the sound of the knob. Clunk."},
			]},
		]},
	]},
]

# How it ends.
const GOODBYES := [
	{"id": "g_any", "when": "!semi !waiting !eating", "lines": [
		{"who": "them", "mood": "plain", "says": "Right. The car won't drive itself. Not yet, anyway."},
		{"who": "them", "mood": "happy", "says": "Thanks for the chat, {me}."},
		{"who": "me", "mood": "happy", "says": "Safe travels, {name}."},
	]},
	{"id": "g_semi", "when": "semi !waiting !eating", "lines": [
		{"who": "them", "mood": "plain", "says": "That's my break done. Back to the big seat."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Drive safe.", "then": [
				{"who": "them", "mood": "happy", "says": "Always. If you hear a horn go past later, that's me saying g'day."},
			]},
			{"mood": "cheeky", "says": "Bring us back something good.", "then": [
				{"who": "them", "mood": "laugh", "says": "Ha! I'll see what falls off the back."},
			]},
		]},
	]},
	{"id": "g_night", "when": "late !waiting !eating", "lines": [
		{"who": "them", "mood": "unsure", "says": "Better go before I fall asleep in your chair."},
		{"who": "me", "mood": "plain", "says": "Mind the roos out there."},
		{"who": "them", "mood": "happy", "says": "Will do. Night, {me}."},
	]},
	{"id": "g_caravan", "when": "caravan !waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "I'd better get back before the kettle boils dry. Lovely to see you, {me}."},
		{"who": "me", "mood": "happy", "says": "You too. Call in on the way home."},
		{"who": "them", "mood": "cheeky", "says": "If we ever go home."},
	]},
	{"id": "g_morning", "when": "5-10.5 !waiting !eating", "lines": [
		{"who": "them", "mood": "plain", "says": "Right. The day's not going to start itself."},
		{"who": "me", "mood": "happy", "says": "Have a good one, {name}."},
		{"who": "them", "mood": "happy", "says": "Already is."},
	]},
	{"id": "g_fire", "when": "night dry campfire !waiting !eating", "lines": [
		{"who": "them", "mood": "sad", "says": "Hardest part of any fire is walking away from it."},
		{"who": "me", "mood": "plain", "says": "It'll be here next time."},
		{"who": "them", "mood": "happy", "says": "Good. Keep it going for the next one, {me}."},
	]},
	{"id": "g_legs", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "plain", "says": "That's enough sitting. If I stay any longer I'll grow roots."},
		{"who": "me", "mood": "cheeky", "says": "We'd water you."},
		{"who": "them", "mood": "laugh", "says": "Don't tempt me! See you, {me}."},
	]},
	{"id": "g_one_more", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "thinking", "says": "One more minute. No. No, I said that five minutes ago."},
		{"who": "me", "mood": "laugh", "says": "See you next time, {name}."},
		{"who": "them", "mood": "happy", "says": "You will. Ta, {me}."},
	]},
	{"id": "g_tell_everyone", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "I'm going to tell everyone I know about this place. That's four people, but still."},
		{"who": "me", "mood": "happy", "says": "Four's a good start."},
	]},
	{"id": "g_good_chat", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "That was a good chat. I'd forgotten how to have one of those."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Any time.", "then": [
				{"who": "them", "mood": "happy", "says": "Careful. I'll take you up on it."},
			]},
			{"mood": "cheeky", "says": "You did most of it.", "then": [
				{"who": "them", "mood": "laugh", "says": "Ha! I did. You nod very well."},
			]},
		]},
	]},
	{"id": "g_hugs", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "I'm a hugger, but I'll spare you. Consider yourself hugged."},
		{"who": "me", "mood": "happy", "says": "Same to you, {name}."},
	]},
	{"id": "g_advice", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "thinking", "says": "Here's my last bit of advice. Never go past a good seat. That's it."},
		{"who": "me", "mood": "happy", "says": "I'll write it down."},
		{"who": "them", "mood": "happy", "says": "Look after yourself, {me}."},
	]},
	{"id": "g_road_song", "when": "dry !semi !waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "Right. Windows down, music up, back to it."},
		{"who": "me", "mood": "happy", "says": "Sing a loud one for us."},
		{"who": "them", "mood": "laugh", "says": "They're all loud ones."},
	]},
	{"id": "g_semi_long", "when": "semi !waiting !eating", "lines": [
		{"who": "them", "mood": "tired", "says": "Three hundred to go. That's only a couple of sing-alongs."},
		{"who": "me", "mood": "happy", "says": "Toot on your way past."},
		{"who": "them", "mood": "happy", "says": "Every time, {me}. Every time."},
	]},
	{"id": "g_ute", "when": "ute !waiting !eating", "lines": [
		{"who": "them", "mood": "plain", "says": "I'd better go. The ute gets jealous if I sit on anything else."},
		{"who": "me", "mood": "laugh", "says": "Go on, then. See you, {name}."},
	]},
	{"id": "g_van_vote", "when": "caravan !waiting !eating", "lines": [
		{"who": "them", "mood": "cheeky", "says": "We take a vote on when to leave. It's one all, so I'm calling it."},
		{"who": "me", "mood": "laugh", "says": "Safe trip, both of you."},
		{"who": "them", "mood": "happy", "says": "Bye, {me}. Keep the seat warm."},
	]},
	{"id": "g_local", "when": "local !waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "I should go home and pretend I've been busy."},
		{"who": "me", "mood": "cheeky", "says": "Your secret's safe."},
		{"who": "them", "mood": "laugh", "says": "See you round, {me}. I'm only up the road."},
	]},
	{"id": "g_rain", "when": "rain !waiting !eating", "lines": [
		{"who": "them", "mood": "unsure", "says": "Well, it's not going to stop just for me. Wish me luck."},
		{"who": "me", "mood": "happy", "says": "Go slow out there."},
		{"who": "them", "mood": "happy", "says": "Slow's the only way I know. See you, {me}."},
	]},
	{"id": "g_after_rain", "when": "after_rain !waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "I'm going while it's dry. I've only got to dodge the big puddle."},
		{"who": "me", "mood": "cheeky", "says": "Which one?"},
		{"who": "them", "mood": "laugh", "says": "Good point. All of them."},
	]},
	{"id": "g_hot", "when": "hot shade|covered !waiting !eating", "lines": [
		{"who": "them", "mood": "tired", "says": "Time to go and sit in the oven again. Lovely shady talking to you."},
		{"who": "me", "mood": "laugh", "says": "Mind the seat belt buckle."},
		{"who": "them", "mood": "surprised", "says": "Oh, don't. I'd just stopped thinking about it."},
	]},
	{"id": "g_dusk", "when": "dusk !waiting !eating", "lines": [
		{"who": "them", "mood": "plain", "says": "I want to get there before the roos come out."},
		{"who": "me", "mood": "plain", "says": "They'll be out already. Take it easy."},
		{"who": "them", "mood": "happy", "says": "I'll wave them across. See you, {me}."},
	]},
	{"id": "g_keys", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "unsure", "says": "Now, where did I put my keys? They're in my hand. That's me ready."},
		{"who": "me", "mood": "laugh", "says": "Go well, {name}."},
	]},
	{"id": "g_not_goodbye", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "I don't say goodbye. It's bad luck. So, hello."},
		{"who": "me", "mood": "cheeky", "says": "Hello, {name}."},
		{"who": "them", "mood": "laugh", "says": "Hello, {me}. See you."},
	]},
	{"id": "g_half_story", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "cheeky", "says": "There's more to tell, but I'll save it. Then I've got to come back."},
		{"who": "me", "mood": "happy", "says": "We'll be here."},
	]},
	{"id": "g_creak", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "laugh", "says": "Hear that? That was my knees. They've voted to stay."},
		{"who": "me", "mood": "cheeky", "says": "You've got the casting vote."},
		{"who": "them", "mood": "happy", "says": "And I say up. Ooh. See you, {me}."},
	]},
	{"id": "g_wave_mirror", "when": "day dry !waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "I'll wave when I go past. Look for the arm."},
		{"who": "me", "mood": "happy", "says": "I'll wave back."},
		{"who": "them", "mood": "happy", "says": "You'd better!"},
	]},
	{"id": "g_unwritten", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "I'm putting you in my diary tonight. A whole page."},
		{"who": "me", "mood": "cheeky", "says": "Spell my name right."},
		{"who": "them", "mood": "cheeky", "says": "{me}. In capitals, with a gold star."},
	]},
	{"id": "g_long_drive", "when": "!local !waiting !eating", "lines": [
		{"who": "them", "mood": "plain", "says": "Well. A long way still to go, and nobody else is offering to do it."},
		{"who": "me", "mood": "happy", "says": "Take care of yourself, {name}."},
		{"who": "them", "mood": "happy", "says": "You too. Drink some water. I say that to everyone."},
	]},
	{"id": "g_lighter", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "You know, I feel about ten kilos lighter. Must be all the talking."},
		{"who": "me", "mood": "laugh", "says": "Or the sitting."},
		{"who": "them", "mood": "happy", "says": "Bit of both. Thanks, {me}."},
	]},
	{"id": "g_next_stop", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "thinking", "says": "Everyone else is going to have to work hard to beat this stop."},
		{"who": "me", "mood": "happy", "says": "That's what we like to hear."},
	]},
	{"id": "g_pat_seat", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "Good seat. Good dog. Stay."},
		{"who": "me", "mood": "laugh", "says": "It'll be here when you get back."},
		{"who": "them", "mood": "laugh", "says": "It's very well trained. See you, {me}."},
	]},
	{"id": "g_bucket", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "cheeky", "says": "If I was a richer person, I'd buy this place and leave it just how it is."},
		{"who": "me", "mood": "happy", "says": "It's not for sale, {name}."},
		{"who": "them", "mood": "happy", "says": "Good. That's the right answer."},
	]},
	{"id": "g_mum", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "I promised I'd ring my sister from wherever I had the best chat. So I'd better go and ring her."},
		{"who": "me", "mood": "happy", "says": "Say g'day from us."},
	]},
	{"id": "g_first_name", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "unsure", "says": "I never forget a name. Or is it a face? One of those. See you, {me}."},
		{"who": "me", "mood": "laugh", "says": "See you, {name}. It was both."},
	]},
	{"id": "g_shake", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "plain", "says": "You've got good hands, you know. You can tell a worker by the hands."},
		{"who": "me", "mood": "happy", "says": "Safe trip, {name}."},
	]},
	{"id": "g_say_when", "when": "!waiting !eating", "lines": [
		{"who": "them", "mood": "thinking", "says": "You're meant to leave while you're still having fun. So I'm off."},
		{"who": "me", "mood": "cheeky", "says": "That's a compliment, I think."},
		{"who": "them", "mood": "laugh", "says": "Big one. Bye, {me}."},
	]},
	{"id": "g_semi_gears", "when": "semi !waiting !eating", "lines": [
		{"who": "them", "mood": "happy", "says": "Eighteen gears, and I've got to go through every one of them. See you, {me}."},
		{"who": "me", "mood": "happy", "says": "Mind how you go, {name}."},
	]},
	{"id": "g_semi_kettle", "when": "semi !waiting !eating", "lines": [
		{"who": "them", "mood": "plain", "says": "Diary says I'm good to go. My backside says ask again later."},
		{"who": "me", "mood": "laugh", "says": "See you next run."},
		{"who": "them", "mood": "happy", "says": "Next run. Hold my seat."},
	]},
	{"id": "g_van_missing", "when": "caravan !waiting !eating", "lines": [
		{"who": "them", "mood": "cheeky", "says": "I'd better go and see if we've left without me. It's happened."},
		{"who": "me", "mood": "surprised", "says": "Really?"},
		{"who": "them", "mood": "laugh", "says": "Got as far as Miles. Said it was the quietest hour of the whole trip."},
	]},
	{"id": "g_tradie", "when": "tradie 6-15 !waiting !eating", "lines": [
		{"who": "them", "mood": "plain", "says": "Back on the tools. Somebody's bathroom hasn't got a floor."},
		{"who": "me", "mood": "laugh", "says": "Best get moving, then."},
		{"who": "them", "mood": "happy", "says": "See you, {me}. Mind your thumbs."},
	]},
	{"id": "g_farmer", "when": "farmer !waiting !eating", "lines": [
		{"who": "them", "mood": "plain", "says": "Right. Something'll have got out by now. Something always has."},
		{"who": "me", "mood": "cheeky", "says": "Give it our best."},
		{"who": "them", "mood": "happy", "says": "Will do. See you, {me}."},
	]},
	{"id": "g_night_low", "when": "night !caravan !semi !waiting !eating", "lines": [
		{"who": "them", "mood": "plain", "says": "Better get moving. My pillow's not going to come to me."},
		{"who": "me", "mood": "happy", "says": "Take it easy out there."},
		{"who": "them", "mood": "happy", "says": "Always. Night, {me}."},
	]},
	{"id": "g_wait_name", "when": "waiting", "lines": [
		{"who": "them", "mood": "happy", "says": "I'll let you get on. I'm listening out for my food."},
		{"who": "me", "mood": "happy", "says": "Won't be long, {name}."},
	]},
	{"id": "g_wait_smell", "when": "waiting", "lines": [
		{"who": "them", "mood": "thinking", "says": "Go on, off you go. I'm going to sit here and look forward to it."},
		{"who": "me", "mood": "laugh", "says": "Best part of a meal."},
		{"who": "them", "mood": "cheeky", "says": "Second best."},
	]},
	{"id": "g_wait_rush", "when": "waiting", "lines": [
		{"who": "them", "mood": "happy", "says": "No rush on the tucker. I've enjoyed this."},
		{"who": "me", "mood": "happy", "says": "So have I. Sit tight."},
	]},
	{"id": "g_wait_help", "when": "waiting", "lines": [
		{"who": "them", "mood": "cheeky", "says": "I'd better stop talking, or nobody'll be cooking it."},
		{"who": "me", "mood": "laugh", "says": "I didn't want to say."},
		{"who": "them", "mood": "laugh", "says": "Go! Go!"},
	]},
	{"id": "g_wait_tummy", "when": "waiting", "lines": [
		{"who": "them", "mood": "unsure", "says": "Was that thunder, or my tummy? It was my tummy."},
		{"who": "me", "mood": "laugh", "says": "I'll go and see about that."},
		{"who": "them", "mood": "happy", "says": "Ta, {me}."},
	]},
	{"id": "g_eat_cold", "when": "eating", "lines": [
		{"who": "them", "mood": "happy", "says": "I'd better pay attention to this before it feels left out."},
		{"who": "me", "mood": "happy", "says": "Enjoy it, {name}."},
	]},
	{"id": "g_eat_mouth", "when": "eating", "lines": [
		{"who": "them", "mood": "happy", "says": "I'm going to stop talking with my mouth full. My mum'd be proud."},
		{"who": "me", "mood": "laugh", "says": "I'll leave you to it."},
	]},
	{"id": "g_eat_share", "when": "eating", "lines": [
		{"who": "them", "mood": "cheeky", "says": "This is where I'd offer you a bite. I'm not going to."},
		{"who": "me", "mood": "laugh", "says": "I respect that."},
		{"who": "them", "mood": "happy", "says": "See you, {me}."},
	]},
	{"id": "g_wait_list", "when": "waiting", "lines": [
		{"who": "them", "mood": "thinking", "says": "If they call out a name and it's not mine, I'm still putting my hand up."},
		{"who": "me", "mood": "laugh", "says": "I'll pretend I didn't hear that."},
	]},
	{"id": "g_wait_spoon", "when": "waiting", "lines": [
		{"who": "them", "mood": "happy", "says": "I'll be right here. I'm good at sitting."},
		{"who": "me", "mood": "cheeky", "says": "You're a natural."},
		{"who": "them", "mood": "laugh", "says": "Years of practice."},
	]},
	{"id": "g_wait_watch", "when": "waiting", "lines": [
		{"who": "them", "mood": "plain", "says": "You go. I'll keep the seat from blowing away."},
		{"who": "me", "mood": "happy", "says": "Good on you, {name}."},
	]},
	{"id": "g_wait_kitchen", "when": "waiting", "lines": [
		{"who": "them", "mood": "cheeky", "says": "Put in a good word for me with the cook?"},
		{"who": "me", "mood": "thinking", "says": "That might be me."},
		{"who": "them", "mood": "laugh", "says": "Then you're looking lovely today."},
	]},
	{"id": "g_wait_plan", "when": "waiting", "lines": [
		{"who": "them", "mood": "happy", "says": "Now I've got nothing to do but wait. I can't remember the last time."},
		{"who": "me", "mood": "happy", "says": "Enjoy it, {name}."},
	]},
	{"id": "g_wait_brave", "when": "waiting", "lines": [
		{"who": "them", "mood": "unsure", "says": "I'm not looking over there. If I look, it takes longer."},
		{"who": "me", "mood": "laugh", "says": "I'll look for you."},
	]},
	{"id": "g_wait_back", "when": "waiting", "lines": [
		{"who": "them", "mood": "happy", "says": "Come back and see me if it gets boring over there."},
		{"who": "me", "mood": "happy", "says": "It never does. But I might."},
	]},
	{"id": "g_wait_small", "when": "waiting", "lines": [
		{"who": "them", "mood": "thinking", "says": "I ordered what I wanted. Now I want what everyone else ordered."},
		{"who": "me", "mood": "laugh", "says": "Too late, {name}."},
	]},
	{"id": "g_wait_polite", "when": "waiting", "lines": [
		{"who": "them", "mood": "happy", "says": "Good yarn, that. It's made the wait feel like nothing."},
		{"who": "me", "mood": "happy", "says": "Glad to hear it."},
	]},
	{"id": "g_wait_ready", "when": "waiting", "lines": [
		{"who": "them", "mood": "cheeky", "says": "I've got my elbows off the table and everything."},
		{"who": "me", "mood": "laugh", "says": "Very proper."},
	]},
	{"id": "g_eat_slow", "when": "eating", "lines": [
		{"who": "them", "mood": "happy", "says": "I'm going to eat the rest of this slowly and think about nothing."},
		{"who": "me", "mood": "happy", "says": "Sounds perfect. See you, {name}."},
	]},
	{"id": "g_eat_last", "when": "eating", "lines": [
		{"who": "them", "mood": "thinking", "says": "I always save the best bite for last. I need to concentrate."},
		{"who": "me", "mood": "laugh", "says": "I'll get out of your light."},
	]},
	{"id": "g_eat_crumbs", "when": "eating", "lines": [
		{"who": "them", "mood": "unsure", "says": "Have I got some on my chin?"},
		{"who": "me", "mood": "cheeky", "says": "A bit. It suits you."},
		{"who": "them", "mood": "laugh", "says": "I'll keep it, then."},
	]},
	{"id": "g_eat_quiet", "when": "eating", "lines": [
		{"who": "them", "mood": "happy", "says": "You know it's good when I run out of things to say."},
		{"who": "me", "mood": "happy", "says": "I'll take that. Enjoy."},
	]},
	{"id": "g_eat_talked", "when": "eating", "lines": [
		{"who": "them", "mood": "laugh", "says": "Look at that. You've eaten nothing and I've eaten nearly all of it."},
		{"who": "me", "mood": "laugh", "says": "Fair's fair. It's yours."},
		{"who": "them", "mood": "happy", "says": "Ta for the company, {me}."},
	]},
	{"id": "g_eat_job", "when": "eating", "lines": [
		{"who": "them", "mood": "plain", "says": "Go on, I know you've got things to do. So have I. I'm holding mine."},
		{"who": "me", "mood": "laugh", "says": "Looks like hard work."},
	]},
	{"id": "g_eat_seconds", "when": "eating", "lines": [
		{"who": "them", "mood": "thinking", "says": "Don't let me order another one. No matter what I say."},
		{"who": "me", "mood": "cheeky", "says": "I'm not going to stop you, {name}."},
	]},
	{"id": "g_eat_nod", "when": "eating", "lines": [
		{"who": "them", "mood": "happy", "says": "If I just nod from here on, that's not rude. That's chewing."},
		{"who": "me", "mood": "laugh", "says": "Understood."},
	]},
]

# What a traveller might say to one of us sitting nearby, before any chat, as {what has to be true: [lines]}.
const REMARKS := {
	"15-23": [
		"Long day?",
	],
	"": [
		"Good seat, this. Doesn't wobble. You'd be amazed how many wobble.",
		"Tea from home. Want some? I've only got the lid to drink it out of.",
		"I've sat on worse seats and paid for it.",
		"I'm only going to sit for a minute. Said that a while ago.",
		"Do you ever just sit? You should. It's great.",
		"I've got crumbs in places I can't talk about.",
		"Don't get up. I'm bad at goodbyes.",
		"My mate said this road was boring. My mate's boring.",
		"I brought a book. I've read the same page four times.",
		"I've been meaning to ring my brother. Maybe I'll ring my brother.",
		"You ever notice nobody honks out here? Bliss.",
		"I'm good at two things. This is one of them.",
		"Funny how you talk to people at a place like this.",
		"If I nod off, just turn me towards the road.",
		"Somebody thought about where to put this seat. You can tell.",
		"I can feel my shoulders coming down from round my ears.",
		"Do I look like I know what I'm doing? Good.",
		"You've got a leaf on your shoulder. It suits you.",
		"My niece got into uni this week. Sorry. I'm telling everyone.",
	],
	"car": [
		"I've found the bit of the seat that doesn't hurt. I had to get out of the car to do it.",
		"I've eaten so many snacks I'm mostly snack.",
	],
	"stars": [
		"If you lie back, it's like falling up.",
		"Saw a satellite. Somebody's working late.",
	],
	"night dry open": [
		"The mozzies have found me. Very friendly bunch.",
	],
	"5-8.5": [
		"Is it too early to be this tired?",
	],
	"4-7.5 ute": [
		"You're up early. Or late. I can't tell anymore.",
	],
	"15-16 !semi": [
		"Three o'clock. That time of day I'd swap the car for a nap.",
	],
	"21-24": [
		"Getting late. The radio's down to slow songs and ads for tyres.",
	],
	"night dry campfire": [
		"Funny. Ten minutes by a fire and I haven't looked at my phone once.",
		"Mind if I poke the fire? I won't make it worse. Probably.",
		"I've been watching that one log. It's got a face.",
	],
	"night lantern": [
		"That lantern's doing a lot of work for one little lantern.",
	],
	"night string_lights": [
		"The lights make it feel like a party nobody told me about.",
		"You can't be cranky under little lights. It's impossible.",
	],
	"day dry flowers": [
		"There's a bee in every one of your flowers. Busy little place.",
	],
	"planter": [
		"Something in that planter smells lovely. Can't place it.",
	],
	"day dry pond": [
		"Blue dragonfly on your pond. Haven't seen one of those since school.",
	],
	"night pond": [
		"Frogs mean clean water. My dad always said so, anyway.",
	],
	"bbq !eating": [
		"That barbecue's calling my name. I haven't got any sausages, but it's still calling.",
	],
	"sunny shade": [
		"Good shade, this. I'd pay for this shade.",
	],
	"semi": [
		"Ten more minutes and I'm legal to drive again. Ten lovely minutes.",
		"My back's got opinions about the seat in my cab. Strong ones.",
		"Don't look in the cab. I mean it. Nobody looks in the cab.",
		"I can still feel the road going. Give it a minute.",
		"My chair at home doesn't bounce. I don't trust it.",
		"They put a camera in my cab. I sing to it.",
		"I know this road by its potholes. We say hello.",
	],
	"night semi": [
		"Six hundred k to go and my coffee's gone cold. Tell me something cheerful.",
	],
	"ute": [
		"Everything rattles in my ute except the bit that's meant to.",
		"There's a spanner loose in the tray. I've been listening to it for a week.",
	],
	"farmer ute": [
		"The pickers start Monday. This is my last sit-down for a month.",
	],
	"caravan": [
		"Want a scone? I made a dozen and Alan's only allowed two.",
		"We've got a rule. Whoever burns the toast picks the next town.",
		"The van's full of things we might need. We've needed the tin opener.",
		"I've got a photo of the van in front of every pub so far.",
		"Took half an hour to back the van in at the last place. People clapped.",
	],
	"night caravan": [
		"Ken's asleep in the van already. Snores like a tractor going up a hill.",
	],
	"hot car": [
		"The air con died near Nambour. I'm just going to sit here and be a puddle.",
	],
	"day car": [
		"Nine times through the same song in that car. I'm having a rest from it.",
	],
	"traveller": [
		"We've played I Spy for six hours. It was always a tree.",
		"I keep a list of good stops. You're on it.",
		"We're not lost till we both say it.",
		"I took a photo of my feet up. That's the holiday sorted.",
	],
	"local": [
		"I can nearly see my place from here. That's far enough.",
	],
	"farmer": [
		"If I sit still long enough, something at home breaks.",
		"I've been up since before the chooks.",
		"That dirt you've got here's not bad. Not bad at all.",
	],
	"tradie": [
		"This seat's dead level. Sorry. I had to check.",
		"My back's older than the rest of me.",
		"I've got sawdust in my tea, and I don't even mind.",
	],
	"day": [
		"I counted nine kinds of green on the way here.",
		"I might shut my eyes. Just the one at a time.",
	],
	"sunny": [
		"I've turned pink on one side. It's the driver's side.",
	],
	"hot": [
		"Too hot to be clever. Just sit.",
	],
	"rain covered": [
		"We're all right under here. Let it come down.",
		"I could listen to that all day.",
		"Watch the drops race each other. I've got money on the left one.",
	],
	"rain open": [
		"Yes, I'm sitting in the rain. I started, so I'll finish.",
		"This'd be a lovely seat, dry.",
	],
	"rain": [
		"You can't hurry in the rain. That's the good thing about it.",
		"My granny said rain's just the sky doing the dishes.",
	],
	"storm covered": [
		"That was a big one. Stay here with me a minute, would you?",
	],
	"rain night": [
		"Rain at night. Makes you glad of any light at all.",
	],
	"after_rain": [
		"Hear the dripping? That's the trees having their turn.",
		"The whole place looks like it's had a bath.",
	],
	"grey": [
		"That sky's thinking about something.",
	],
	"rain_soon": [
		"I can smell it coming. Can you?",
		"Give it a bit. It'll be wet out there.",
	],
	"6-9": [
		"I like the day better before anyone's used it.",
	],
	"11.5-14": [
		"I've had half my lunch. The other half's for later. It won't make it.",
	],
	"14.5-17": [
		"The arvo goes slowly when you let it.",
	],
	"night": [
		"Night driving makes you think. Sitting down makes you stop.",
	],
	"late": [
		"I'll pay for this tomorrow.",
	],
	"pond": [
		"I could look at a pond all day. I nearly have.",
	],
	"busy": [
		"Best people-watching on the highway, this seat.",
		"I've given everyone here a pretend name. You're Clive.",
	],
	"quiet": [
		"Just us, is it? Suits me.",
	],
	"6-9 dry": [
		"Listen to those birds. They've got a lot on this morning.",
	],
	"quiet dry": [
		"It's so quiet I can hear my watch.",
	],
	"first !local": [
		"Took a wrong turn off the motorway. Best mistake I've made all year.",
	],
	"first !local !farmer !caravan": [
		"You live out here? Lucky. I live above a laundromat. Everything smells like socks.",
	],
	"first": [
		"So what do you do here? You look like you do something.",
	],
	"local first": [
		"I drive past here most days. About time I sat down.",
	],
	"11.5-12.5 sunny": [
		"Midday. The shadows have all gone home.",
	],
	"sunny open !shade": [
		"Sun on my face, nothing in my diary.",
		"I'm a lizard. Leave me here. I'm charging up.",
	],
	"sunny !indoors": [
		"You couldn't paint a sky like that. You'd be told it's too much.",
	],
	"18-19 clear !indoors": [
		"There goes the sun. Good effort today, I thought.",
	],
	"18-20": [
		"All those headlights. Everyone's going home to someone.",
	],
	"17-18.6 clear !indoors": [
		"Love this time of day. Everything goes orange for a bit.",
	],
	"night !indoors": [
		"I always sleep better after I've sat outside a bit.",
	],
	"late quiet": [
		"We're the only ones awake in the whole world, I reckon.",
	],
	"local 8-18": [
		"My lot think I'm at the shops. I am, sort of.",
	],
	"car !hot": [
		"Kids are asleep in the car. Please don't sneeze.",
		"The kids have drawn on the windows. From the inside, at least.",
	],
	"ute dry !hot": [
		"Don't mind the dog on the back. Rusty only barks at seagulls.",
	],
	"6-10 dry birdbath": [
		"A noisy miner just told me off from your birdbath. Fair enough. It was there first.",
		"Two of them are fighting over your birdbath, and there's room for ten.",
	],
	"6-17.5 dry": [
		"Hear that whipbird? Every time, I think somebody's cracked a whip at me.",
	],
	"!local": [
		"I'd swap my whole street for this.",
		"I've read this map three times. It's upside down, isn't it?",
		"I had a plan for today. This is better.",
	],
	"car !local": [
		"Been in the car so long my legs forgot how to be legs.",
	],
	"night dry campfire !summer !local": [
		"My hands are finally warm. First time since Brisbane.",
	],
	"night quiet !local !caravan": [
		"Nice to see a face. The radio's been my only company since Maryborough.",
	],
	"night dry quiet !pond !campfire !local !farmer": [
		"Hear that? Nothing. I'd forgotten what nothing sounds like.",
	],
	"stars !local !farmer": [
		"You get proper stars out here. At home I get about four.",
		"At my place the sky's orange all night. This is what it's meant to look like.",
	],
	"14.5-17 !semi !farmer !tradie": [
		"This is when I'd normally be in a meeting. Ha.",
	],
}
