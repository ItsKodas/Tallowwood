class_name TalkLines
extends RefCounted

# What travellers say at the rest area, written by hand in small pieces: an opening, a topic and a goodbye, plus
# one-line remarks and follow-ups for a traveller met again. Each piece says when it fits. Add more any time.

# The traveller's first words when you come over. "when" says when one fits (see below).
const OPENINGS := [
	{"id": "o_hello", "when": {}, "lines": [
		{"who": "them", "mood": "surprised", "says": "Oh, g'day. I wasn't asleep. I was resting my eyes. Very hard."},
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
	{"id": "o_night", "when": {"night": true}, "lines": [
		{"who": "them", "mood": "plain", "says": "Pull up a pew. Quiet out here this time of night, isn't it?"},
		{"who": "me", "mood": "plain", "says": "Just us and the odd truck."},
		{"who": "them", "mood": "thinking", "says": "I'm {name}. I like the odd truck. Means I'm not the only one awake."},
	]},
	{"id": "o_morning", "when": {"hour": [5, 10], "not_kind": ["semi"]}, "lines": [
		{"who": "them", "mood": "plain", "says": "Morning. Don't mind me. I'm waiting for my brain to catch up with the car."},
		{"who": "me", "mood": "cheeky", "says": "Where'd you leave it?"},
		{"who": "them", "mood": "laugh", "says": "About forty k back. Should be here by nine. I'm {name}."},
	]},
	{"id": "o_semi", "when": {"kind": ["semi"]}, "lines": [
		{"who": "them", "mood": "happy", "says": "G'day. I've been sitting for eleven hours. I'm only here to sit differently."},
		{"who": "them", "mood": "plain", "says": "{name}. I'm the big rig blocking your view."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "{me}. Stay as long as you need.", "then": [
				{"who": "them", "mood": "cheeky", "says": "Careful. My work diary says thirty minutes. My back says a week."},
			]},
			{"mood": "thinking", "says": "Where are you headed?", "then": [
				{"who": "them", "mood": "plain", "says": "Mackay, with a load of fridges. Empty ones. Sounds like a joke, but it pays."},
			]},
		]},
	]},
	{"id": "o_caravan", "when": {"kind": ["caravan"]}, "lines": [
		{"who": "them", "mood": "happy", "says": "Hello, love. We're the van with the wonky awning. I'm {name}."},
		{"who": "me", "mood": "happy", "says": "{me}. Staying long?"},
		{"who": "them", "mood": "cheeky", "says": "Till the kettle boils. Could be five minutes, could be Tuesday."},
	]},
	{"id": "o_fire", "when": {"night": true, "has": ["campfire"]}, "lines": [
		{"who": "them", "mood": "happy", "says": "Come and stand by the fire, there's plenty to go round. I'm {name}."},
		{"who": "them", "mood": "thinking", "says": "Funny thing, a fire. Twenty minutes and I've told it all my problems."},
		{"who": "me", "mood": "cheeky", "says": "Did it have any advice?"},
		{"who": "them", "mood": "laugh", "says": "It crackled at me. I'm taking that as a yes."},
	]},
	{"id": "o_ute", "when": {"kind": ["ute"], "hour": [6, 18], "who": ["farmer"]}, "lines": [
		{"who": "them", "mood": "plain", "says": "G'day. Excuse the boots. Been in the cattle yards since six."},
		{"who": "me", "mood": "surprised", "says": "I can tell from here."},
		{"who": "them", "mood": "laugh", "says": "Ha! Fair. I'm {name}. I'll sit downwind."},
	]},
	{"id": "o_shade", "when": {"night": false, "has": ["shade"]}, "lines": [
		{"who": "them", "mood": "happy", "says": "Found the only bit of shade between here and Caboolture. I'm {name}, and I'm not moving."},
		{"who": "me", "mood": "laugh", "says": "It's all yours. I'm {me}."},
	]},
]

# What you talk about: small talk, and proper stories. story is true for the few long ones with choices that change what's said.
const TOPICS := [
	# Stories
	{"id": "t_story_wedding", "story": true, "when": {"kind": ["car"]}, "lines": [
		{"who": "them", "mood": "happy", "says": "Our Jess is getting married in Rocky on Saturday. I've got the cake on the back seat."},
		{"who": "me", "mood": "surprised", "says": "The whole wedding cake? In the car?"},
		{"who": "them", "mood": "unsure", "says": "Three tiers, forty sugar roses. Every pothole since Brisbane, I've held my breath."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Who's the lucky one?", "then": [
				{"who": "them", "mood": "cheeky", "says": "Tom. Fixes boat engines. Shook my hand like it was a job interview."},
				{"who": "them", "mood": "happy", "says": "Then Tom fixed my mower without being asked. So. Tom's in."},
			]},
			{"mood": "thinking", "says": "Why not get a cake made in Rocky?", "then": [
				{"who": "them", "mood": "surprised", "says": "And miss driving six hundred k with a cake? Never."},
				{"who": "them", "mood": "sad", "says": "Truth is, my mum made my wedding cake. I wanted Jess to have one made by me."},
				{"who": "me", "choices": [
					{"mood": "happy", "says": "Jess is lucky.", "then": [
						{"who": "them", "mood": "happy", "says": "Don't. I'll cry on the roses."},
					]},
					{"mood": "cheeky", "says": "And if a rose falls off?", "then": [
						{"who": "them", "mood": "laugh", "says": "Then it's a rustic cake. Very fashionable. Jess will never know."},
					]},
				]},
			]},
			{"mood": "cheeky", "says": "Want me to taste-test it for you?", "then": [
				{"who": "them", "mood": "laugh", "says": "Nice try. I've counted the roses. All forty."},
				{"who": "them", "mood": "cheeky", "says": "If one's missing at Rocky, I'm driving straight back here."},
			]},
		]},
	]},
	{"id": "t_story_flood", "story": true, "when": {"kind": ["semi"]}, "lines": [
		{"who": "them", "mood": "thinking", "says": "Ever been stuck somewhere? Properly stuck?"},
		{"who": "them", "mood": "plain", "says": "Years back, the creek came over the road at a pub near Gin Gin. Nine of us. Three days."},
		{"who": "me", "choices": [
			{"mood": "surprised", "says": "Three days! What did you eat?", "then": [
				{"who": "them", "mood": "laugh", "says": "Day one, steak. Day two, sausages. Day three, pumpkin. Every way you can cook a pumpkin."},
				{"who": "them", "mood": "happy", "says": "Best feed of my life, that pumpkin. Hunger does that."},
				{"who": "me", "choices": [
					{"mood": "cheeky", "says": "I could find you a pumpkin, if you're missing it.", "then": [
						{"who": "them", "mood": "laugh", "says": "Keep it away from me. I still dream about pumpkin."},
					]},
					{"mood": "thinking", "says": "Do you still hear from any of the nine?", "then": [
						{"who": "them", "mood": "happy", "says": "Christmas cards, every year. Nine strangers and a cook. Funny what sticks."},
					]},
				]},
			]},
			{"mood": "unsure", "says": "Were you worried?", "then": [
				{"who": "them", "mood": "plain", "says": "Night one, yeah. Water up to the pub steps, dark, no phone signal."},
				{"who": "them", "mood": "happy", "says": "Then the cook got a guitar out. A dairy farmer from Biggenden could really sing."},
				{"who": "them", "mood": "thinking", "says": "Couldn't tell you the farmer's name now. I can still hum the song."},
			]},
			{"mood": "cheeky", "says": "Sounds like a holiday.", "then": [
				{"who": "them", "mood": "laugh", "says": "Ha! Not with a load of frozen chickens sitting out the back for three days."},
				{"who": "them", "mood": "unsure", "says": "The fridge held. Just. Longest three days of my working life."},
			]},
		]},
	]},
	{"id": "t_story_servo", "story": true, "when": {"kind": ["caravan"]}, "lines": [
		{"who": "them", "mood": "thinking", "says": "I worked on this road, you know. A servo about ten k north. Pumped petrol there at sixteen."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "What was it like back then?", "then": [
				{"who": "them", "mood": "happy", "says": "Busy! Cars out to the road on a long weekend. We sold ice faster than we could bag it."},
				{"who": "them", "mood": "plain", "says": "There was a milk bar next door. Best chips on the coast, and I'll hear no argument."},
				{"who": "me", "choices": [
					{"mood": "cheeky", "says": "We'll see about that.", "then": [
						{"who": "them", "mood": "laugh", "says": "Ha! Good. Somebody should have a go."},
					]},
					{"mood": "thinking", "says": "Is the milk bar still there?", "then": [
						{"who": "them", "mood": "sad", "says": "A slab of concrete and a lemon tree. The lemon tree's doing fine, mind."},
					]},
				]},
			]},
			{"mood": "sad", "says": "What happened to it?", "then": [
				{"who": "them", "mood": "sad", "says": "Motorway opened. The traffic went over the hill overnight. Like turning off a tap."},
				{"who": "them", "mood": "plain", "says": "The boss hung on two years. Then the pumps came out and the sign came down."},
				{"who": "them", "mood": "happy", "says": "So when I saw a new sign on this road, I told Gwen to pull over. Had to see it."},
				{"who": "me", "choices": [
					{"mood": "happy", "says": "I'm glad you did.", "then": [
						{"who": "them", "mood": "happy", "says": "Me too. Keep it going, {me}. This road's been quiet long enough."},
					]},
					{"mood": "thinking", "says": "Got any advice for us?", "then": [
						{"who": "them", "mood": "thinking", "says": "Learn everyone's name. The motorway can't do that."},
					]},
				]},
			]},
		]},
	]},
	{"id": "t_story_navigator", "story": true, "when": {"kind": ["car", "caravan"]}, "lines": [
		{"who": "them", "mood": "plain", "says": "This is the first long drive I've done on my own. For forty years, Pat did the map."},
		{"who": "them", "mood": "laugh", "says": "Pat was hopeless at it. We went looking for the beach once and found Kingaroy."},
		{"who": "me", "choices": [
			{"mood": "unsure", "says": "Pat's not with you now?", "then": [
				{"who": "them", "mood": "sad", "says": "Passed last winter. I'm all right. Some days better than others."},
				{"who": "them", "mood": "happy", "says": "Today's a good one. New road, new seat. Pat would've liked this."},
				{"who": "me", "choices": [
					{"mood": "happy", "says": "Pat sounds like good company.", "then": [
						{"who": "them", "mood": "happy", "says": "The best. Lost most of the time, but the best."},
					]},
					{"mood": "thinking", "says": "Where are you headed now?", "then": [
						{"who": "them", "mood": "thinking", "says": "No idea. I left the map at home on purpose. Seemed right."},
					]},
				]},
			]},
			{"mood": "laugh", "says": "Kingaroy! How far off was that?", "then": [
				{"who": "them", "mood": "laugh", "says": "Two hours inland. Pat called it the scenic route. Every wrong turn was scenic."},
				{"who": "them", "mood": "sad", "says": "Pat passed last winter. I get everything right now, and it's dead boring."},
				{"who": "me", "mood": "happy", "says": "You found this place, though."},
				{"who": "them", "mood": "happy", "says": "I did. Wasn't looking for it, either. Maybe Pat's still doing the map."},
			]},
		]},
	]},
	{"id": "t_story_bull", "story": true, "when": {"kind": ["ute"], "who": ["farmer"]}, "lines": [
		{"who": "them", "mood": "thinking", "says": "Ever walked a bull three k down a highway with a bucket of molasses?"},
		{"who": "me", "choices": [
			{"mood": "surprised", "says": "No. Have you?", "then": [
				{"who": "them", "mood": "laugh", "says": "Tuesday. Big Red got through the fence and stood on the road like a toll booth."},
				{"who": "them", "mood": "plain", "says": "Cars backed up both ways. A truckie got out to help. Mostly helped by laughing."},
				{"who": "me", "choices": [
					{"mood": "laugh", "says": "So how did you get Big Red home?", "then": [
						{"who": "them", "mood": "cheeky", "says": "Walked backwards three k, rattling the bucket. Big Red followed like a puppy the size of a car."},
					]},
					{"mood": "thinking", "says": "Did you fix the fence?", "then": [
						{"who": "them", "mood": "unsure", "says": "Sort of. It's mostly wire and hope now. I give it till Friday."},
					]},
				]},
			]},
			{"mood": "cheeky", "says": "Is this a farmer joke?", "then": [
				{"who": "them", "mood": "angry", "says": "I wish! I've still got molasses in my boots."},
				{"who": "them", "mood": "laugh", "says": "Big Red got the bucket at the gate and wouldn't give it back. Fair trade, I reckon."},
			]},
		]},
	]},
	# Small talk
	{"id": "t_windscreen", "story": false, "when": {"kind": ["car", "ute"]}, "lines": [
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
	{"id": "t_dog", "story": false, "when": {"kind": ["semi"]}, "lines": [
		{"who": "them", "mood": "happy", "says": "There's a kelpie in my cab called Biscuit. Best co-driver I've had. Never touches the radio."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Can I say g'day to Biscuit?", "then": [
				{"who": "them", "mood": "happy", "says": "Go on. Mind the tail. It knocks coffees over for a living."},
			]},
			{"mood": "thinking", "says": "Doesn't Biscuit get bored?", "then": [
				{"who": "them", "mood": "thinking", "says": "Never. Biscuit watches the road the whole way. I'm only there to hold the wheel."},
				{"who": "them", "mood": "laugh", "says": "Some days I reckon Biscuit could do the run alone. Just needs longer legs."},
			]},
		]},
	]},
	{"id": "t_prawns", "story": false, "when": {"kind": ["car", "ute", "caravan"]}, "lines": [
		{"who": "them", "mood": "happy", "says": "I've got two kilos of prawns from Bowen in the cooler. Off the boat yesterday."},
		{"who": "me", "mood": "surprised", "says": "You drove prawns all the way from Bowen?"},
		{"who": "them", "mood": "cheeky", "says": "Eleven hours. Stopped four times to check the ice. I don't check on my kids that often."},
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
	{"id": "t_bbq", "story": false, "when": {"has": ["bbq"]}, "lines": [
		{"who": "them", "mood": "happy", "says": "Hope you don't mind. I've put a couple of snags on your barbecue."},
		{"who": "them", "mood": "plain", "says": "Brought my own onion and my own tongs. Nobody ever has tongs."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "That's what it's there for.", "then": [
				{"who": "them", "mood": "happy", "says": "Good answer. Here. You get the first one off."},
			]},
			{"mood": "cheeky", "says": "There's a fee. One sausage.", "then": [
				{"who": "them", "mood": "laugh", "says": "Steep! Done. But you're getting the one I dropped."},
			]},
		]},
	]},
	{"id": "t_name", "story": false, "when": {"not_kind": ["semi"]}, "lines": [
		{"who": "them", "mood": "thinking", "says": "{place}. Who came up with that name?"},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "All of us. It took a whole night.", "then": [
				{"who": "them", "mood": "happy", "says": "Worth it. It's stuck in my head already."},
			]},
			{"mood": "unsure", "says": "Long story. There was shouting.", "then": [
				{"who": "them", "mood": "laugh", "says": "Best names come out of a fight. Ask my dog. The dog's called Second Choice."},
			]},
			{"mood": "cheeky", "says": "Why, don't you like it?", "then": [
				{"who": "them", "mood": "surprised", "says": "No, I love it! I've been saying it out loud in the car."},
			]},
		]},
	]},
	{"id": "t_lights", "story": false, "when": {"night": true, "kind": ["ute"], "has": ["string_lights"], "who": ["tradie"]}, "lines": [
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
	{"id": "t_birdbath", "story": false, "when": {"night": false, "has": ["birdbath"]}, "lines": [
		{"who": "them", "mood": "happy", "says": "A little honeyeater's been in your birdbath ten minutes. All the way in. Like a hotel spa."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "That's one of our regulars.", "then": [
				{"who": "them", "mood": "laugh", "says": "I'd come back too. Look at it. Not a care in the world."},
			]},
			{"mood": "thinking", "says": "Should I be charging it rent?", "then": [
				{"who": "them", "mood": "cheeky", "says": "Take it in singing. Best deal you'll get all day."},
			]},
		]},
	]},
	{"id": "t_pond", "story": false, "when": {"night": true, "has": ["pond"]}, "lines": [
		{"who": "them", "mood": "happy", "says": "Your frogs are going flat out. My grandson Charlie would sit here all night with a torch."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Bring Charlie next time.", "then": [
				{"who": "them", "mood": "laugh", "says": "You'd never get rid of Charlie. Fair warning."},
			]},
			{"mood": "thinking", "says": "Does Charlie catch frogs?", "then": [
				{"who": "them", "mood": "plain", "says": "Only to say hello. Then back in, gentle as anything. Charlie's seven and very serious about frogs."},
			]},
		]},
	]},
	{"id": "t_lap", "story": false, "when": {"kind": ["caravan"]}, "lines": [
		{"who": "them", "mood": "cheeky", "says": "We're doing the big lap round Australia. Eleven weeks in, we're forty minutes from home."},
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
	{"id": "t_deck", "story": false, "when": {"kind": ["ute"], "hour": [5, 10], "who": ["tradie"]}, "lines": [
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
	{"id": "t_knee", "story": false, "when": {}, "lines": [
		{"who": "them", "mood": "thinking", "says": "Reckon it'll storm later? My knee says yes. The radio says no."},
		{"who": "them", "mood": "cheeky", "says": "I trust the knee."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "What's the knee's record?", "then": [
				{"who": "them", "mood": "happy", "says": "Undefeated since I came off a trail bike in 1990."},
			]},
			{"mood": "cheeky", "says": "The weather bureau has degrees, you know.", "then": [
				{"who": "them", "mood": "laugh", "says": "So's my knee. Two operations. That's practically a degree."},
			]},
		]},
	]},
	{"id": "t_kids", "story": false, "when": {"night": false, "kind": ["car"]}, "lines": [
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
	{"id": "t_fork", "story": false, "when": {"kind": ["semi"]}, "lines": [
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
	{"id": "t_fire", "story": false, "when": {"night": true, "has": ["campfire"]}, "lines": [
		{"who": "them", "mood": "happy", "says": "Is that gum you're burning? Smells exactly like my nan's backyard in Kilcoy."},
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
]

# How it ends.
const GOODBYES := [
	{"id": "g_any", "when": {"not_kind": ["semi"]}, "lines": [
		{"who": "them", "mood": "plain", "says": "Right. The car won't drive itself. Not yet, anyway."},
		{"who": "them", "mood": "happy", "says": "Thanks for the chat, {me}."},
		{"who": "me", "mood": "happy", "says": "Safe travels, {name}."},
	]},
	{"id": "g_semi", "when": {"kind": ["semi"]}, "lines": [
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
	{"id": "g_night", "when": {"night": true}, "lines": [
		{"who": "them", "mood": "unsure", "says": "Better go before I fall asleep in your chair."},
		{"who": "me", "mood": "plain", "says": "Mind the roos out there."},
		{"who": "them", "mood": "happy", "says": "Will do. Night, {me}."},
	]},
	{"id": "g_caravan", "when": {"kind": ["caravan"]}, "lines": [
		{"who": "them", "mood": "happy", "says": "I'd better get back before the kettle boils dry. Lovely to meet you, {me}."},
		{"who": "me", "mood": "happy", "says": "You too. Call in on the way home."},
		{"who": "them", "mood": "cheeky", "says": "If we ever go home."},
	]},
	{"id": "g_morning", "when": {"hour": [5, 11]}, "lines": [
		{"who": "them", "mood": "plain", "says": "Right. The day's not going to start itself."},
		{"who": "me", "mood": "happy", "says": "Have a good one, {name}."},
		{"who": "them", "mood": "happy", "says": "Already is."},
	]},
	{"id": "g_fire", "when": {"night": true, "has": ["campfire"]}, "lines": [
		{"who": "them", "mood": "sad", "says": "Hardest part of any fire is walking away from it."},
		{"who": "me", "mood": "plain", "says": "It'll be here next time."},
		{"who": "them", "mood": "happy", "says": "Good. Keep it going for the next one, {me}."},
	]},
]

# One-off remarks a traveller might say to a player sitting nearby, before any chat. A single line each, said by them.
const REMARKS := [
	{"id": "r_long_day", "when": {}, "says": "Long day?", "mood": "plain"},
	{"id": "r_good_seat", "when": {}, "says": "Good seat, this. Doesn't wobble. You'd be amazed how many wobble.", "mood": "happy"},
	{"id": "r_legs", "when": {"kind": ["car"]}, "says": "Been in the car so long my legs forgot how to be legs.", "mood": "laugh"},
	{"id": "r_wrong_turn", "when": {}, "says": "Took a wrong turn off the motorway. Best mistake I've made all year.", "mood": "happy"},
	{"id": "r_tea", "when": {}, "says": "Tea from home. Want some? I've only got the lid to drink it out of.", "mood": "happy"},
	{"id": "r_live_here", "when": {}, "says": "You live out here? Lucky. I live above a laundromat. Everything smells like socks.", "mood": "cheeky"},
	{"id": "r_what_you_do", "when": {}, "says": "So what do you do here? You look like you do something.", "mood": "thinking"},
	{"id": "r_grandkid_uni", "when": {}, "says": "My grandkid got into uni this week. Sorry. I'm telling everyone.", "mood": "happy"},
	{"id": "r_kookaburra", "when": {"night": false}, "says": "Hear that kookaburra? Sounds like it just heard a good one.", "mood": "laugh"},
	{"id": "r_quiet", "when": {"night": true}, "says": "Hear that? Nothing. I'd forgotten what nothing sounds like.", "mood": "thinking"},
	{"id": "r_stars", "when": {"night": true}, "says": "You get proper stars out here. At home I get about four.", "mood": "happy"},
	{"id": "r_mozzies", "when": {"night": true}, "says": "The mozzies have found me. Very friendly bunch.", "mood": "unsure"},
	{"id": "r_company", "when": {"night": true}, "says": "Nice to see a face. The radio's been my only company since Gin Gin.", "mood": "sad"},
	{"id": "r_morning_tired", "when": {"hour": [5, 9]}, "says": "Is it too early to be this tired?", "mood": "unsure"},
	{"id": "r_up_early", "when": {"kind": ["ute"], "hour": [4, 8]}, "says": "You're up early. Or late. I can't tell anymore.", "mood": "thinking"},
	{"id": "r_three_oclock", "when": {"hour": [15, 16], "not_kind": ["semi"]}, "says": "Three o'clock. That time of day I'd swap the car for a nap.", "mood": "unsure"},
	{"id": "r_orange", "when": {"hour": [17, 19]}, "says": "Love this time of day. Everything goes orange for a bit.", "mood": "happy"},
	{"id": "r_slow_songs", "when": {"hour": [20, 23]}, "says": "Getting late. The radio's down to slow songs and ads for tyres.", "mood": "plain"},
	{"id": "r_fire_phone", "when": {"night": true, "has": ["campfire"]}, "says": "Funny. Ten minutes by a fire and I haven't looked at my phone once.", "mood": "thinking"},
	{"id": "r_fire_poke", "when": {"night": true, "has": ["campfire"]}, "says": "Mind if I poke the fire? I won't make it worse. Probably.", "mood": "cheeky"},
	{"id": "r_warm_hands", "when": {"night": true, "has": ["campfire"]}, "says": "My hands are finally warm. First time since Brisbane.", "mood": "happy"},
	{"id": "r_lantern", "when": {"night": true, "has": ["lantern"]}, "says": "That lantern's doing a lot of work for one little lantern.", "mood": "happy"},
	{"id": "r_lights_party", "when": {"night": true, "has": ["string_lights"]}, "says": "The lights make it feel like a party nobody told me about.", "mood": "laugh"},
	{"id": "r_flowers_bees", "when": {"night": false, "has": ["flowers"]}, "says": "There's a bee in every one of your flowers. Busy little place.", "mood": "happy"},
	{"id": "r_planter", "when": {"has": ["planter"]}, "says": "Something in that planter smells lovely. Can't place it.", "mood": "thinking"},
	{"id": "r_birdbath_magpie", "when": {"night": false, "has": ["birdbath"]}, "says": "A magpie just told me off from your birdbath. Fair enough. It was there first.", "mood": "surprised"},
	{"id": "r_pond_dragonfly", "when": {"night": false, "has": ["pond"]}, "says": "Blue dragonfly on your pond. Haven't seen one of those since school.", "mood": "surprised"},
	{"id": "r_pond_frogs", "when": {"night": true, "has": ["pond"]}, "says": "Frogs mean clean water. My dad always said so, anyway.", "mood": "thinking"},
	{"id": "r_bbq_calling", "when": {"has": ["bbq"]}, "says": "That barbecue's calling my name. I haven't got any sausages, but it's still calling.", "mood": "sad"},
	{"id": "r_shade", "when": {"night": false, "has": ["shade"]}, "says": "Good shade, this. I'd pay for this shade.", "mood": "happy"},
	{"id": "r_semi_legal", "when": {"kind": ["semi"]}, "says": "Ten more minutes and I'm legal to drive again. Ten lovely minutes.", "mood": "happy"},
	{"id": "r_semi_cold_coffee", "when": {"night": true, "kind": ["semi"]}, "says": "Six hundred k to go and my coffee's gone cold. Tell me something cheerful.", "mood": "sad"},
	{"id": "r_semi_back", "when": {"kind": ["semi"]}, "says": "My back's got opinions about the seat in my cab. Strong ones.", "mood": "angry"},
	{"id": "r_semi_cab_mess", "when": {"kind": ["semi"]}, "says": "Don't look in the cab. I mean it. Nobody looks in the cab.", "mood": "cheeky"},
	{"id": "r_ute_dog", "when": {"kind": ["ute"]}, "says": "Don't mind the dog on the back. Rusty only barks at seagulls.", "mood": "plain"},
	{"id": "r_ute_pickers", "when": {"kind": ["ute"], "who": ["farmer"]}, "says": "The pickers start Monday. This is my last sit-down for a month.", "mood": "sad"},
	{"id": "r_caravan_parking", "when": {"kind": ["caravan"]}, "says": "Took forty minutes to back the van in at the last place. Your car park's a dream.", "mood": "happy"},
	{"id": "r_caravan_scones", "when": {"kind": ["caravan"]}, "says": "Want a scone? I made a dozen and Alan's only allowed two.", "mood": "cheeky"},
	{"id": "r_caravan_snoring", "when": {"night": true, "kind": ["caravan"]}, "says": "Ken's asleep in the van already. Snores like a tractor going up a hill.", "mood": "laugh"},
	{"id": "r_car_aircon", "when": {"night": false, "kind": ["car"]}, "says": "The air con died near Nambour. I'm just going to sit here and be a puddle.", "mood": "angry"},
	{"id": "r_car_sleeping_kids", "when": {"kind": ["car"]}, "says": "Kids are asleep in the car. Please don't sneeze.", "mood": "unsure"},
	{"id": "r_car_same_song", "when": {"night": false, "kind": ["car"]}, "says": "Sorry about the noise from the car. That's the ninth time through the same song.", "mood": "sad"},
]

# Topics that carry on when you meet the same traveller again (they come back another day). Each names the topic it follows.
const AGAIN := [
	{"id": "a_wedding", "after": "t_story_wedding", "lines": [
		{"who": "them", "mood": "happy", "says": "It's me again! The cake! You'll want to know about the cake."},
		{"who": "me", "mood": "surprised", "says": "I really do. Did it make it?"},
		{"who": "them", "mood": "laugh", "says": "All three tiers. One rose fell off near Gin Gin, and I ate the evidence."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "And the wedding?", "then": [
				{"who": "them", "mood": "happy", "says": "Jess cried, I cried, Tom cried. Tom cried the most, actually."},
				{"who": "them", "mood": "happy", "says": "Thanks for asking, {me}. Not everyone remembers the cake person."},
			]},
			{"mood": "cheeky", "says": "So it was a thirty-nine rose cake.", "then": [
				{"who": "them", "mood": "cheeky", "says": "Nobody counted but me. And now you. Keep it quiet."},
			]},
		]},
	]},
	{"id": "a_navigator", "after": "t_story_navigator", "lines": [
		{"who": "them", "mood": "happy", "says": "You're the one I told about Pat, aren't you? Thought I'd stop in again."},
		{"who": "them", "mood": "thinking", "says": "Went to Kingaroy last month. On purpose. Felt strange, getting there first go."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "How was it?", "then": [
				{"who": "them", "mood": "laugh", "says": "Peanuts everywhere and not a beach in sight. Pat was right. Very scenic."},
			]},
			{"mood": "sad", "says": "Do you miss the wrong turns?", "then": [
				{"who": "them", "mood": "plain", "says": "Every day. So I take one now and then. Yesterday's brought me back here."},
			]},
		]},
	]},
	{"id": "a_servo", "after": "t_story_servo", "lines": [
		{"who": "them", "mood": "happy", "says": "Brought something this time. A photo of the old servo. Look, that's me in the terrible shorts."},
		{"who": "me", "mood": "laugh", "says": "Those are terrible shorts."},
		{"who": "them", "mood": "laugh", "says": "Gwen says the shorts should've been burned years ago."},
		{"who": "them", "mood": "thinking", "says": "Look at that queue, though. Right out to the road. You could have that one day."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "We'll get there.", "then": [
				{"who": "them", "mood": "happy", "says": "When you do, I'll wear the shorts for the occasion."},
			]},
			{"mood": "thinking", "says": "Was it hard, being that busy?", "then": [
				{"who": "them", "mood": "plain", "says": "Hard? Best years I had. Busy's just another word for people."},
			]},
		]},
	]},
	{"id": "a_windscreen", "after": "t_windscreen", "lines": [
		{"who": "them", "mood": "sad", "says": "Remember Gary, the crack in my windscreen? New windscreen. Gary's gone."},
		{"who": "them", "mood": "unsure", "says": "I kept a photo. Is that strange?"},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "Very.", "then": [
				{"who": "them", "mood": "laugh", "says": "Good. I like being a bit strange."},
			]},
			{"mood": "sad", "says": "Rest in peace, Gary.", "then": [
				{"who": "them", "mood": "happy", "says": "Thank you, {me}. You're the only one who's said that."},
			]},
		]},
	]},
	{"id": "a_lap", "after": "t_lap", "lines": [
		{"who": "them", "mood": "laugh", "says": "Remember us? The big lap? Good news. We made it all the way to Gympie."},
		{"who": "me", "mood": "surprised", "says": "That's about an hour from here."},
		{"who": "them", "mood": "cheeky", "says": "Seventy-two minutes. Lorraine timed it. Gympie's slice was an eight, by the way."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Where to next?", "then": [
				{"who": "them", "mood": "thinking", "says": "There's a town up the road with two bakeries. Two! Somebody has to settle it."},
			]},
			{"mood": "cheeky", "says": "Darwin by June, then?", "then": [
				{"who": "them", "mood": "laugh", "says": "Darwin by some June. Lorraine's stopped saying which."},
			]},
		]},
	]},
	{"id": "a_bull", "after": "t_story_bull", "lines": [
		{"who": "them", "mood": "cheeky", "says": "Remember Big Red, the bull? The fence held. For six days."},
		{"who": "me", "mood": "laugh", "says": "Only six?"},
		{"who": "them", "mood": "laugh", "says": "Day seven, Big Red got into the neighbour's mangoes. Ate like a king. Wouldn't come home for molasses."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "So how did you get Big Red back?", "then": [
				{"who": "them", "mood": "plain", "says": "Didn't. The neighbour likes the company. Big Red lives over there now."},
			]},
			{"mood": "cheeky", "says": "Sounds like Big Red's winning.", "then": [
				{"who": "them", "mood": "unsure", "says": "Big Red's always winning. I'm just the one with the bucket."},
			]},
		]},
	]},
]
