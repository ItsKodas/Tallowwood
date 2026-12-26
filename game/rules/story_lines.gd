class_name StoryLines
extends RefCounted

# The stories travellers tell, a few a day, in the same pieces as TalkLines: when is what has to be true, in TrueNow's words.
# Everyone in one is made up, and none of them is about the town or the mine.

const STORIES := [
	{"id": "t_story_wedding", "when": "car !hot !local", "lines": [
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
	{"id": "t_story_flood", "when": "semi", "lines": [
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
	{"id": "t_story_servo", "when": "caravan has:sign old first", "lines": [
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
				{"who": "them", "mood": "happy", "says": "So when I saw a sign up on this road, I told Gwen to pull over. Had to see it."},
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
	{"id": "t_story_navigator", "when": "day car !local old first", "lines": [
		{"who": "them", "mood": "plain", "says": "This is the first long drive I've done on my own. For thirty years, Pat did the map."},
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
	{"id": "t_story_bull", "when": "farmer ute", "lines": [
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
	{"id": "t_story_letter", "when": "car|ute|caravan", "lines": [
		{"who": "them", "mood": "thinking", "says": "I've got a letter in the glovebox. My mum wrote it in 1974. I found it behind a drawer last month."},
		{"who": "them", "mood": "plain", "says": "It's not to me. It's to someone called Dell, in Childers. It never got posted. It's still got the stamp on."},
		{"who": "me", "choices": [
			{"mood": "surprised", "says": "What does it say?", "then": [
				{"who": "them", "mood": "happy", "says": "I haven't opened it. It's not mine to open. So I'm taking it to Childers."},
				{"who": "them", "mood": "unsure", "says": "Fifty years late. I don't know if there's still a Dell. But there might be."},
				{"who": "me", "mood": "happy", "says": "What will you do if there is?"},
				{"who": "them", "mood": "laugh", "says": "Say sorry about the post."},
			]},
			{"mood": "thinking", "says": "How will you find Dell?", "then": [
				{"who": "them", "mood": "plain", "says": "I rang the bakery. You always ring the bakery. They said there's a Dell on Ashby Lane with a green gate."},
				{"who": "them", "mood": "unsure", "says": "I've been driving slower and slower ever since. I think I'm nervous."},
			]},
			{"mood": "happy", "says": "I hope you find them.", "then": [
				{"who": "them", "mood": "happy", "says": "So do I. Mum never talked about Childers. Not once. I'd like to know what the garden was like."},
			]},
			{"mood": "sad", "says": "What if there's no one there?", "then": [
				{"who": "them", "mood": "thinking", "says": "Then I'll post it. Put it in the box and let it finish the trip. That'd be all right too."},
			]},
		]},
	]},
	{"id": "t_story_piano", "when": "ute|semi", "lines": [
		{"who": "them", "mood": "happy", "says": "You're looking at someone who once drove a piano to Birdsville. For a birthday."},
		{"who": "me", "mood": "surprised", "says": "Whose birthday?"},
		{"who": "them", "mood": "laugh", "says": "The piano's! Hundred years old. They wanted it to have one more party."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "How does a piano get to Birdsville?", "then": [
				{"who": "them", "mood": "plain", "says": "Slowly. Mattresses all round it. Every bump, it played a note. I got to know its moods."},
				{"who": "them", "mood": "happy", "says": "Out on the flat it went quiet for two hundred k. I think it was asleep."},
			]},
			{"mood": "happy", "says": "How was the party?", "then": [
				{"who": "them", "mood": "happy", "says": "The whole town came. A lady in her nineties sat down and played it. She'd learnt on that same one."},
				{"who": "them", "mood": "thinking", "says": "She got to the end and closed the lid, ever so gently. Nobody clapped. It wasn't that sort of quiet."},
			]},
			{"mood": "cheeky", "says": "Did you get a turn?", "then": [
				{"who": "them", "mood": "laugh", "says": "I know one song. It's the one with two fingers. I got a standing ovation. They were already standing."},
			]},
		]},
	]},
	{"id": "t_story_goat", "when": "car|ute", "lines": [
		{"who": "them", "mood": "unsure", "says": "Have you ever been in the paper? I have. \"Local steals goat.\" I didn't steal it."},
		{"who": "me", "mood": "laugh", "says": "What happened?"},
		{"who": "them", "mood": "plain", "says": "I stopped for a stretch. Left the door open. Drove off. Twenty k later something ate my map."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "You drove twenty k with a goat?", "then": [
				{"who": "them", "mood": "laugh", "says": "It was being very good! It had its seat belt on. No, it didn't. But it was sitting like it did."},
				{"who": "them", "mood": "happy", "says": "I took it straight back. The owner said, \"Keep it another week, will you? It's been so peaceful.\""},
			]},
			{"mood": "cheeky", "says": "So you did steal a goat.", "then": [
				{"who": "them", "mood": "angry", "says": "The goat got in on its own! It's a hitchhiker, if anything."},
				{"who": "them", "mood": "laugh", "says": "The paper never printed that. I wrote them a letter. The goat signed it. Well. Ate a corner."},
			]},
			{"mood": "thinking", "says": "Do you still see it?", "then": [
				{"who": "them", "mood": "happy", "says": "Every Easter. I bring it a road map. It doesn't read it. It's lunch."},
			]},
		]},
	]},
	{"id": "t_story_dance", "when": "car|caravan old", "lines": [
		{"who": "them", "mood": "happy", "says": "I met my husband on this road, you know. Flat tyre. Pouring rain. 1981."},
		{"who": "them", "mood": "laugh", "says": "He stopped to help and he'd never changed a tyre in his life. Neither had I. We stood there and read the book."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Did you get it changed?", "then": [
				{"who": "them", "mood": "laugh", "says": "Two hours! We put it on inside out. I didn't know you could. You can't, really."},
				{"who": "them", "mood": "happy", "says": "He said, \"I'd better follow you home, in case it falls off.\" It fell off. He was very pleased."},
			]},
			{"mood": "thinking", "says": "When did you know?", "then": [
				{"who": "them", "mood": "thinking", "says": "When he gave me the umbrella and held the torch in his teeth. You can't be smooth with a torch in your teeth."},
			]},
			{"mood": "cheeky", "says": "Can you both change a tyre now?", "then": [
				{"who": "them", "mood": "cheeky", "says": "I can. He holds the umbrella. We've never needed to swap."},
			]},
		]},
	]},
	{"id": "t_story_bus", "when": "car|caravan !farmer !tradie old", "lines": [
		{"who": "them", "mood": "plain", "says": "I drove a school bus out west for thirty-one years. Same loop. Same kids, only they kept changing."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "You must remember some of them.", "then": [
				{"who": "them", "mood": "happy", "says": "All of them. Where they sat, who was sick on hills. One used to bring me a lemon every Monday."},
				{"who": "me", "mood": "thinking", "says": "Why a lemon?"},
				{"who": "them", "mood": "laugh", "says": "Never found out! I had two hundred lemons. I got very good at cordial."},
			]},
			{"mood": "thinking", "says": "What was the last day like?", "then": [
				{"who": "them", "mood": "sad", "says": "I did the loop, dropped the last one off, and turned the engine off at the gate. It was that quiet."},
				{"who": "them", "mood": "happy", "says": "Then I looked up and there they all were, down both sides of the road. Grown up. Some with their own kids."},
				{"who": "them", "mood": "laugh", "says": "And every one of them holding a lemon. So somebody talked."},
			]},
			{"mood": "cheeky", "says": "Ever leave one behind?", "then": [
				{"who": "them", "mood": "unsure", "says": "Once. For four minutes. A little one called Dennis, who'd hidden under the seat to finish a book."},
				{"who": "them", "mood": "laugh", "says": "Dennis is a librarian now. So that worked out."},
			]},
		]},
	]},
	{"id": "t_story_parrot", "when": "caravan", "lines": [
		{"who": "them", "mood": "laugh", "says": "We inherited a parrot. Seventy years old. It only says one thing, and it's in my late father-in-law's voice."},
		{"who": "me", "mood": "surprised", "says": "What does it say?"},
		{"who": "them", "mood": "cheeky", "says": "\"Who left the light on?\" Every night. The moment you turn a light on."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "That would scare me to death.", "then": [
				{"who": "them", "mood": "laugh", "says": "The first night, my husband stood to attention. In his undies. Holding a slipper."},
				{"who": "them", "mood": "happy", "says": "Now we say, \"Sorry, Dad,\" and turn it off. The power bill's never been lower."},
			]},
			{"mood": "thinking", "says": "Is it nice to hear the voice?", "then": [
				{"who": "them", "mood": "thinking", "says": "I didn't think it would be. He was a gruff old thing. But the van's a bit less empty with him in it."},
				{"who": "them", "mood": "happy", "says": "Last week it said something new. \"Goodnight, love.\" None of us knew he'd ever said it."},
			]},
			{"mood": "cheeky", "says": "Is it here now?", "then": [
				{"who": "them", "mood": "cheeky", "says": "Asleep, under the tea towel. Don't touch a light switch."},
			]},
		]},
	]},
	{"id": "t_story_marathon", "when": "car|ute", "lines": [
		{"who": "them", "mood": "happy", "says": "I ran a marathon last year. Came dead last. I beat nobody, and they'd packed up the finish line."},
		{"who": "me", "choices": [
			{"mood": "surprised", "says": "Dead last? But you finished?", "then": [
				{"who": "them", "mood": "happy", "says": "Seven hours and two minutes. A bloke folding up chairs unfolded one for me. That was my medal."},
				{"who": "them", "mood": "laugh", "says": "Then he looked at his list and said, \"You're not on here.\" I'd run the wrong day. The race was Saturday."},
			]},
			{"mood": "thinking", "says": "What made you do it?", "then": [
				{"who": "them", "mood": "thinking", "says": "I told my little niece I'd do one before she could walk. She was getting very good at crawling."},
				{"who": "them", "mood": "happy", "says": "She took her first steps the week after. I like to think she was waiting for me."},
			]},
			{"mood": "cheeky", "says": "Would you do it again?", "then": [
				{"who": "them", "mood": "laugh", "says": "Not a chance. My toenails have only just forgiven me."},
			]},
		]},
	]},
	{"id": "t_story_lighthouse", "when": "car|caravan", "lines": [
		{"who": "them", "mood": "thinking", "says": "I grew up in a lighthouse. A proper one, on an island. Dad kept the light."},
		{"who": "me", "choices": [
			{"mood": "surprised", "says": "What was that like?", "then": [
				{"who": "them", "mood": "happy", "says": "Round. You can't put a bookshelf anywhere. Everything we owned was slightly in the way."},
				{"who": "them", "mood": "thinking", "says": "And you'd fall asleep with the light going past the window. I still can't sleep in a dark room."},
			]},
			{"mood": "thinking", "says": "Were you lonely?", "then": [
				{"who": "them", "mood": "plain", "says": "People always ask. No. We waved at every ship. Some of them had our names. They'd flash the lamp on birthdays."},
				{"who": "them", "mood": "happy", "says": "That's why I like a place like this. It's the same job, isn't it? Leave a light on. See who comes in."},
			]},
			{"mood": "cheeky", "says": "Who did the shopping?", "then": [
				{"who": "them", "mood": "laugh", "says": "A boat, once a fortnight, if the sea was in the mood. We ate a lot of tinned peaches. I can't look at a peach."},
			]},
		]},
	]},
	{"id": "t_story_semi_dog", "when": "semi", "lines": [
		{"who": "them", "mood": "plain", "says": "See the bell on my key ring? That belonged to a dog I never owned."},
		{"who": "them", "mood": "thinking", "says": "A red heeler, at a servo past Charleville. Met every truck. Walked you to the door and walked you back."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Whose dog was it?", "then": [
				{"who": "them", "mood": "happy", "says": "Everyone's. There was a tin on the counter for its tucker, and that tin was never empty."},
				{"who": "them", "mood": "laugh", "says": "It was the fattest working dog in Queensland. Forty truckies, forty breakfasts."},
			]},
			{"mood": "sad", "says": "What happened to it?", "then": [
				{"who": "them", "mood": "sad", "says": "Got old. One trip it only walked me halfway. Next trip it just lifted its head. I sat with it a while."},
				{"who": "them", "mood": "happy", "says": "They cut up its collar and gave us each a bit. I got the bell. I've not been late for anything since."},
			]},
			{"mood": "thinking", "says": "Do you want another dog?", "then": [
				{"who": "them", "mood": "happy", "says": "I've got one at home. Sleeps through everything. It's hopeless. I love it."},
			]},
		]},
	]},
	{"id": "t_story_semi_baby", "when": "semi", "lines": [
		{"who": "them", "mood": "cheeky", "says": "I've delivered fridges, bricks and a baby. Guess which one didn't come with paperwork."},
		{"who": "me", "mood": "surprised", "says": "You delivered a baby?"},
		{"who": "them", "mood": "laugh", "says": "I held a torch and said \"you're doing great\". The mum did the rest. On the side of the road, near Emerald."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Was everyone all right?", "then": [
				{"who": "them", "mood": "happy", "says": "Perfect. Three kilos, with a set of lungs like an air horn. The ambos turned up for the photos."},
				{"who": "them", "mood": "cheeky", "says": "They wanted to call it after me. I said, don't you dare. The middle name's mine, but."},
			]},
			{"mood": "cheeky", "says": "What did you say after \"you're doing great\"?", "then": [
				{"who": "them", "mood": "laugh", "says": "\"So am I.\" I wasn't. I had to sit on the step with my head between my knees."},
			]},
			{"mood": "thinking", "says": "Do you still hear from them?", "then": [
				{"who": "them", "mood": "happy", "says": "There's a photo every birthday. Six this year. Wants to drive trucks. I've said nothing. I'm very proud."},
			]},
		]},
	]},
	{"id": "t_story_farm_drought", "when": "farmer", "lines": [
		{"who": "them", "mood": "plain", "says": "You know the longest I ever went without rain? Four years, two months. You count, in a drought."},
		{"who": "me", "choices": [
			{"mood": "unsure", "says": "How did you get through it?", "then": [
				{"who": "them", "mood": "thinking", "says": "Neighbours. Somebody'd turn up with hay and say they'd got too much. Nobody had too much."},
				{"who": "them", "mood": "happy", "says": "I've still got a list on the fridge of who brought what. I'll be paying it back till I'm ninety. Gladly."},
			]},
			{"mood": "happy", "says": "What was it like when it broke?", "then": [
				{"who": "them", "mood": "happy", "says": "Three in the morning. One drop on the roof. Then nothing. I thought I'd dreamt it."},
				{"who": "them", "mood": "laugh", "says": "Then down it came. We all ran out in our pyjamas. My father danced with a cow. Eighty-one years old."},
			]},
			{"mood": "thinking", "says": "Did you ever think of leaving?", "then": [
				{"who": "them", "mood": "plain", "says": "Every night. And every morning I'd go out to the paddock and be too stubborn. It's most of farming, stubborn."},
			]},
		]},
	]},
	{"id": "t_story_tradie_treehouse", "when": "tradie", "lines": [
		{"who": "them", "mood": "happy", "says": "Best job I ever did was a treehouse. I got paid in drawings."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "Who was it for?", "then": [
				{"who": "them", "mood": "happy", "says": "Three kids next door. They had plans. Four storeys, a slide, a jail and a room for a tiger."},
				{"who": "them", "mood": "laugh", "says": "I said I could do one storey and a rope. They held a meeting. In the end, they let me off the tiger."},
			]},
			{"mood": "cheeky", "says": "How many drawings?", "then": [
				{"who": "them", "mood": "cheeky", "says": "Twenty-six. I'm in every one, and I've got enormous hands."},
				{"who": "them", "mood": "happy", "says": "I put them up in the site office. Clients come in and look at the walls and trust me straight away."},
			]},
			{"mood": "thinking", "says": "Is it still up?", "then": [
				{"who": "them", "mood": "thinking", "says": "Fifteen years. The eldest rang me last month. Got a kid of their own now. Wants to know if I do tigers."},
			]},
		]},
	]},
]

# What someone says when we meet them again (they come back another day), carrying on from the piece in after.
# days is how many have to go by first, for what's happened since, and 1 with none.
const AGAIN := [
	{"id": "a_wedding", "days": 5, "after": "t_story_wedding", "lines": [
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
	{"id": "a_navigator", "days": 8, "after": "t_story_navigator", "lines": [
		{"who": "them", "mood": "happy", "says": "You're the one I told about Pat, aren't you? Thought I'd stop in again."},
		{"who": "them", "mood": "thinking", "says": "Went to Kingaroy last week. On purpose. Felt strange, getting there first go."},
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
	{"id": "a_windscreen", "days": 2, "after": "t_windscreen", "lines": [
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
	{"id": "a_lap", "days": 2, "after": "t_lap", "lines": [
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
	{"id": "a_bull", "days": 8, "after": "t_story_bull", "lines": [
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
	{"id": "a_letter", "days": 8, "after": "t_story_letter", "lines": [
		{"who": "them", "mood": "happy", "says": "You! I was hoping you'd be here. The letter. I found Dell."},
		{"who": "me", "mood": "surprised", "says": "You found Dell!"},
		{"who": "them", "mood": "happy", "says": "Green gate, just like the bakery said. Eighty-four, and sharp as a tack. I handed it over and couldn't speak."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "What was in it?", "then": [
				{"who": "them", "mood": "laugh", "says": "A recipe for passionfruit sponge, and an apology for losing the first one. That was it! Fifty years!"},
				{"who": "them", "mood": "happy", "says": "So Dell made it. We ate the lot. I've got the recipe in the glovebox now. Same spot."},
			]},
			{"mood": "happy", "says": "What did Dell say?", "then": [
				{"who": "them", "mood": "happy", "says": "\"About time.\" Then a very big hug. We ring each other on Sundays now."},
			]},
		]},
	]},
	{"id": "a_goat", "days": 10, "after": "t_story_goat", "lines": [
		{"who": "them", "mood": "laugh", "says": "It's the goat person again. I have to tell someone. It had kids. Two of them."},
		{"who": "me", "mood": "happy", "says": "Congratulations!"},
		{"who": "them", "mood": "cheeky", "says": "One's named after me. The other one's called Atlas."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "Have they got in a car yet?", "then": [
				{"who": "them", "mood": "laugh", "says": "Give them time. Atlas has already worked out the door handle."},
			]},
			{"mood": "thinking", "says": "Did the paper run it?", "then": [
				{"who": "them", "mood": "happy", "says": "Front page! \"Goat thief a proud godparent.\" I'm having it framed."},
			]},
		]},
	]},
	{"id": "a_parrot", "after": "t_story_parrot", "lines": [
		{"who": "them", "mood": "happy", "says": "Remember our parrot? It's learnt a new one. We think it got it from us."},
		{"who": "me", "mood": "thinking", "says": "What does it say?"},
		{"who": "them", "mood": "laugh", "says": "\"Sorry, Dad.\" It asks who left the light on, and then it says sorry to itself."},
		{"who": "me", "choices": [
			{"mood": "laugh", "says": "So it's sorted the whole thing out.", "then": [
				{"who": "them", "mood": "happy", "says": "It doesn't need us at all! We just sit there and listen to the two of them."},
			]},
			{"mood": "happy", "says": "That's lovely.", "then": [
				{"who": "them", "mood": "happy", "says": "It is, isn't it? I cried into my toast. Then it asked who'd left the toaster on."},
			]},
		]},
	]},
	{"id": "a_marathon", "days": 2, "after": "t_story_marathon", "lines": [
		{"who": "them", "mood": "cheeky", "says": "You won't believe what I've gone and done. I've signed up again."},
		{"who": "me", "mood": "surprised", "says": "The marathon? After last time?"},
		{"who": "them", "mood": "happy", "says": "I ran the last one on the wrong day. I've written this one on both hands."},
		{"who": "me", "choices": [
			{"mood": "cheeky", "says": "How are your feet?", "then": [
				{"who": "them", "mood": "laugh", "says": "They haven't been told. Don't say anything near my shoes."},
			]},
			{"mood": "happy", "says": "Will anyone be cheering you on?", "then": [
				{"who": "them", "mood": "happy", "says": "My little niece. She's only just walking, and she's still quicker than me."},
			]},
		]},
	]},
	{"id": "a_treehouse", "days": 8, "after": "t_story_tradie_treehouse", "lines": [
		{"who": "them", "mood": "happy", "says": "G'day, it's the treehouse builder. The kids always wanted a room for a tiger. I've had to learn how."},
		{"who": "me", "mood": "laugh", "says": "You built the tiger room!"},
		{"who": "them", "mood": "happy", "says": "Plywood, orange paint and a door the right height for a tiger. The plans were very clear."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "Is there a tiger in it?", "then": [
				{"who": "them", "mood": "cheeky", "says": "There's a cat called Tiger. So yes. Legally, yes."},
			]},
			{"mood": "happy", "says": "What did you get paid?", "then": [
				{"who": "them", "mood": "happy", "says": "Nine drawings. My hands have got bigger."},
			]},
		]},
	]},
	{"id": "a_bus", "days": 3, "after": "t_story_bus", "lines": [
		{"who": "them", "mood": "laugh", "says": "Me again, the bus driver. One of my kids gave me a lemon every Monday, and I never knew why. I found out."},
		{"who": "me", "mood": "surprised", "says": "After all this time?"},
		{"who": "them", "mood": "happy", "says": "Got a card in the mail. \"You looked tired, and Mum said lemons help.\" That was it. Every Monday, for six years."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "That's a good kid.", "then": [
				{"who": "them", "mood": "happy", "says": "A nurse now. Of course a nurse. I cried all over the lemons."},
			]},
			{"mood": "cheeky", "says": "Did they help?", "then": [
				{"who": "them", "mood": "laugh", "says": "You know what? I never had a cold in thirty-one years. So maybe!"},
			]},
		]},
	]},
	{"id": "a_semi_baby", "days": 4, "after": "t_story_semi_baby", "lines": [
		{"who": "them", "mood": "happy", "says": "Got a new photo for you. Remember the baby from the side of the road? Look. In my truck."},
		{"who": "me", "mood": "happy", "says": "In the driver's seat!"},
		{"who": "them", "mood": "laugh", "says": "Couldn't reach the pedals. Did the horn, but. Twenty times. My ears are still going."},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "You must be proud.", "then": [
				{"who": "them", "mood": "happy", "says": "I am. I said, \"You're doing great.\" And I got told, \"So are you.\" Well. That was me done."},
			]},
			{"mood": "cheeky", "says": "Future truckie?", "then": [
				{"who": "them", "mood": "cheeky", "says": "Changed to vet last week. Then pilot. I've got my fingers crossed we'll come back round."},
			]},
		]},
	]},
	{"id": "a_lighthouse", "days": 4, "after": "t_story_lighthouse", "lines": [
		{"who": "them", "mood": "thinking", "says": "I went back, you know. To the lighthouse. After I told you about it, I couldn't stop thinking."},
		{"who": "me", "mood": "happy", "says": "How was it?"},
		{"who": "them", "mood": "happy", "says": "Smaller. The light's automatic now. But they let me stay a night. I slept like a baby."},
		{"who": "me", "choices": [
			{"mood": "thinking", "says": "Did you see any ships?", "then": [
				{"who": "them", "mood": "happy", "says": "One. I waved a torch at it, like we used to. And do you know, it flashed back."},
			]},
			{"mood": "cheeky", "says": "Find anything of yours?", "then": [
				{"who": "them", "mood": "laugh", "says": "One tin of peaches, at the back of the cupboard. We lived on those. I didn't look at the date."},
			]},
		]},
	]},
]
