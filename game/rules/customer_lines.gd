class_name CustomerLines
extends RefCounted

# What customers say as they come and go, written by hand. Each lot has what has to be true for it to be said, in TrueNow's words,
# and "" is for lines that are true any time. Add more any time. Keep each short enough to read in a few seconds.

# To nobody in particular, as they pass one of us.
const PASSING := {
	"": [
		"I only came in for one thing. I've forgotten what it was.",
		"My phone's flat. It's lovely.",
		"I could murder a cuppa.",
		"Don't mind me. Just stretching the legs.",
		"I told everyone I'd be five minutes. That was a lie.",
		"Now this is more like it.",
		"You can't beat a place with a bit of dirt on its boots.",
		"Reckon I left the iron on. Oh well.",
		"I always say yes to a stop. It's how I met my best mate.",
		"I've got a drawer at home just for things from places like this.",
		"Good on you for having a go at this.",
		"My knees sound like a bag of chips.",
		"I counted eleven roadworks signs and not one bloke working.",
		"I'm on a health kick. It starts Monday. It always starts Monday.",
		"If anyone asks, I was never here.",
		"I've been practising my wave. One finger off the wheel. See?",
		"There's a sock on my dashboard and it isn't mine.",
		"My sister swears by the motorway. My sister misses out.",
		"What a good little spot.",
		"I keep meaning to learn the guitar. Seven years now.",
		"Do you ever talk to your tomatoes? You should.",
		"Never trust a clean ute.",
		"I've got a playlist for every road. This one gets the good stuff.",
		"Somebody's put real work into this.",
		"My nan would've loved this. She'd have reorganised it, but she'd have loved it.",
		"I've got a mate who'd move in here if you let them.",
		"I sing better in the car. Everyone does.",
		"The best bit of any trip is the bit nobody planned.",
		"I promised the dog a new stick. Not any stick. A good one.",
		"I've had the same song in my head since Tuesday.",
		"I wrote a list. I left the list on the fridge.",
		"I used to be in a hurry. Can't remember what for.",
		"Nobody ever says they wish they'd stopped less.",
		"My cousin collects tea towels. Four hundred and counting.",
		"I'm meant to be cutting back on stopping at places.",
		"I tell you what, this beats a car park.",
		"I like a place where people say g'day first.",
		"There's sand in my shoes and I haven't been to the beach in a year.",
		"My uncle had a place like this. He never sat down either.",
		"I read the sign out loud. I read every sign out loud. Ask anyone.",
		"I thought I saw a wombat. It was a tyre. I waved at it.",
		"The trick with long drives is snacks. That's the whole trick.",
		"I packed three kinds of biscuit and no socks.",
		"I could learn a lot from a place like this. Mostly about shovels.",
		"My neighbour's minding the fish. I've left a two page letter.",
		"I like the bit of a trip where you stop checking the time.",
	],
	"first": [
		"I've driven past this place a dozen times. Finally stopped.",
		"Someone at work told me about this place.",
		"I don't remember this being here.",
		"First time here. Won't be the last.",
	],
	"back": [
		"Me again. You can't get rid of me.",
		"I told you I'd be back.",
		"I've started planning my trips around this place.",
	],
	"crew": [
		"How many of you does it take to run this place?",
		"You lot look like you're having fun.",
		"Which one of you's the boss? Nobody ever owns up.",
		"Mates who can work together. That's rare, that is.",
		"I tried running a shop with my mates once. We still don't talk about the till.",
		"You all live out here together? That's brilliant.",
	],
	"alone !has:help_wanted": [
		"Just you out here today?",
		"You've got your work cut out here. Good on you.",
		"If you need a hand, don't ask me. I can't even keep a fern alive.",
	],
	"named": [
		"I'm telling people the name of this place. If I can spell it.",
		"I like the name. Easy to remember.",
		"Took a photo of your sign. Sent it to everyone I know.",
	],
	"car": [
		"My car makes a noise. I turned the radio up. Fixed.",
		"There's a banana somewhere in my car. I can smell it. I can't find it.",
		"I've got the back seat full of my sister's furniture.",
		"The car's got four hundred thousand on the clock and one good door.",
		"I've named my car. I'm not telling you what.",
		"Someone's eaten all the lolly snakes and left me the bananas.",
	],
	"ute": [
		"I've got half a shed on the back of the ute.",
		"The ute's older than I am, and it starts better.",
		"Everybody I know wants to borrow the ute. Funny that.",
		"I went to buy one bag of cement and came home with a trailer.",
	],
	"semi": [
		"I've been past here more times than I've been to my own kitchen.",
		"Twenty-six wheels and not one good seat.",
		"I know every bump on this road by name.",
		"They want it there by Thursday. They always want it there by Thursday.",
		"My logbook says rest. I never argue with the logbook.",
		"Backing it in is easy. Backing it in with people watching isn't.",
		"I've got a photo of my kids and a photo of my truck. Same size.",
		"I wave at every truck. One day they'll all wave back.",
		"I listen to ghost podcasts. Bad idea on your own.",
	],
	"caravan": [
		"We've got a kitchen in the van. We've never used it.",
		"Thirty-eight days in a van. We're still married.",
		"We sold the house and kept the good chairs.",
		"The van's got a name. We're not allowed to say it in front of people.",
		"We gave ourselves a year. That was two years ago.",
		"You learn a lot about someone when you share a sink that small.",
		"I've reversed the van once. Once.",
	],
	"farmer": [
		"I've got a fence to fix. I've always got a fence to fix.",
		"My dog can count sheep. Falls asleep every time.",
		"I've got a gate that only opens for my mother.",
		"Everything on my place is held up with wire and good luck.",
		"The goat got into the kitchen again. Ate a cookbook.",
		"I grew one enormous pumpkin once. Nobody took a photo.",
	],
	"farmer ute": [
		"I came in to get away from my cows. One of them's following the ute.",
		"There's a chook asleep in the tray. I'm not game to wake it.",
	],
	"tradie": [
		"I measured twice and it's still wrong. Must be the wall.",
		"I've got nine tape measures and I can't find one.",
		"Client wants it all white. Everything. With three kids and a dog.",
		"I said two weeks. I didn't say which two.",
		"Whoever built this knows which end of a hammer's which.",
	],
	"local": [
		"I'm only from up the road. Any excuse.",
		"I walked the long way round the house to get to the car. Don't ask.",
		"My neighbour's rooster thinks it's always morning.",
	],
	"traveller": [
		"We're collecting towns starting with B. There's a lot.",
		"I've got a map with coffee on every place I liked.",
		"I send my mum a photo from every stop. She sends back a thumb.",
		"Somebody told us to look out for the pointy mountains.",
		"I packed for every weather except the one we got.",
	],
	# What they're doing.
	"arriving": [
		"Let's see what you've got, then.",
		"Pulled over before I could talk myself out of it.",
		"I've been hanging out for a stop like this.",
		"I'll have a look round first. I always have a look round.",
		"I've got a good feeling about this place.",
		"Right. Legs, meet ground.",
	],
	"shopping": [
		"Ooh, what's this then?",
		"I don't need it. I'm getting it.",
		"Which one's the good one? They all look like the good one.",
		"I'll just have a squiz.",
		"I came for one. I'm leaving with an armful.",
		"This'll do nicely.",
	],
	"queueing": [
		"No rush. I'm busy choosing.",
		"Take your time. I'm on holidays from being on time.",
		"I practise my order so I don't muck it up.",
	],
	"queueing busy": [
		"Popular, aren't you?",
		"Half the highway's in here.",
		"You could do with another counter.",
	],
	"waiting": [
		"My stomach's talking. I hope nobody can hear it.",
		"Good things take a while. That's what I tell my stomach.",
		"I skipped a meal for this.",
		"If it's half as good as I've heard, I'm set.",
		"I can almost taste it.",
	],
	"eating": [
		"Don't talk to me. I'm having a moment.",
		"Oh, that's good. That's really good.",
		"I'm not sharing. I've told everyone.",
		"That hit the spot.",
		"I was only going to eat half.",
		"I've had worse at places with tablecloths.",
		"I'm wearing most of it, but gee it's good.",
	],
	"leaving": [
		"Right. Back to it.",
		"I'll be back. You've been warned.",
		"Keep it up. This road needs you.",
		"See you next time, then.",
		"That was just what I needed.",
		"I feel like a new person. Same shirt, but.",
		"I'm telling everyone about this place.",
		"Ta for having us.",
		"Well, that was worth pulling over for.",
		"Same time next time?",
		"Leave the place where it is. I'll want it again.",
		"Off we go. I've already forgotten where to.",
		"That's my legs working again.",
		"I came in grumpy. I'm not taking it with me.",
		"If anyone asks, I was here five minutes.",
		"I'd stay longer, but I'd start giving you advice.",
		"Hooroo. Look after yourselves.",
		"That's going in the diary. I don't have a diary. I'll get one.",
		"Good stop. Ten out of ten. Nine, so you've got something to aim for.",
		"All right, road. Where were we?",
		"Thanks for that. I needed to stand still for a bit.",
		"Someone remind me I was happy here.",
		"I'm going before I ask if you've got a spare room.",
		"You've done me a power of good.",
		"Right, keys. Pocket. Other pocket. Got them.",
		"I'll tell my sister about you. She tells everyone else.",
		"See you when I see you.",
		"You've got a good thing going here. Don't tell too many people.",
		"That's me sorted. Ta.",
		"I only stopped to stretch. Look at me, all cheered up.",
		"I'll be thinking about this place for the next few hills.",
		"Onwards. Slowly.",
		"Well, I'm not in a hurry any more. That's your fault.",
	],
	# How busy it is.
	"busy": [
		"Is it always this busy? Good on you.",
		"It's going off here.",
		"I've been to weddings with fewer people.",
	],
	"quiet": [
		"Nearly got the place to myself. Fancy.",
		"I like it when it's quiet. Don't tell anyone.",
	],
	# The sun's out.
	"sunny": [
		"Not a cloud. You couldn't order a better one.",
		"Should've brought the sunscreen.",
		"What a ripper of a day.",
		"Sun's out. Shame about my legs.",
		"You could see all the way to the coast from the top of the hill.",
		"This is the sort of weather they put on postcards.",
	],
	"hot": [
		"Warm one, isn't it?",
		"The steering wheel's hot enough to cook on.",
		"I'm sweating in places I didn't know I had.",
		"Hot enough for you? Sorry. I had to.",
		"The seat belt buckle got me. Every single time.",
		"I'd kill for something cold.",
		"The road's gone soft. I left a footprint.",
	],
	"hot indoors|covered": [
		"Oh, that's better. Out of the sun.",
		"I might just stand here in the shade a minute.",
	],
	"hot car": [
		"It's an oven in that car. I've been basting myself.",
		"Windows down the whole way. My hair's never coming back.",
	],
	# Raining.
	"rain": [
		"Good weather for ducks.",
		"The garden'll be happy, anyway.",
		"My umbrella's at home, nice and dry.",
		"I love the smell of rain.",
		"The frogs'll be having a party.",
		"At least I don't have to water anything.",
		"Wet socks. Worst thing in the world.",
	],
	"rain covered": [
		"Lovely sound, rain overhead when you're dry.",
		"Nice and dry under here.",
	],
	"rain indoors": [
		"Good roof. You notice a good roof when it's like this.",
	],
	"rain indoors !leaving": [
		"I'll wait in here till it eases off, if that's all right.",
		"Dry in here. I might never leave.",
	],
	"rain open": [
		"It's running down the back of my neck.",
		"I'm not wet. I'm rinsed.",
		"I'd get out of the rain, but I'm committed now.",
	],
	"drizzle": [
		"It's only spitting.",
		"This isn't rain. This is the sky clearing its throat.",
		"Not enough to bother with a coat. Enough to be annoying.",
		"Bit of a drizzle. It'll pass.",
	],
	"pouring": [
		"It's absolutely bucketing!",
		"That's not rain, that's a river stood on its end.",
	],
	"storm": [
		"Did you hear that one? Right overhead.",
		"I count between the flash and the bang. That was not many.",
		"The dog'll be under the bed by now.",
	],
	"storm indoors !leaving": [
		"I'm not going back out there till that's gone over.",
		"Good storm, this. Good from in here, I mean.",
	],
	"pouring day": [
		"Dark enough for headlights, and it isn't even night.",
	],
	"rain night": [
		"Can't see a thing out there. Rain and dark together.",
		"The road's all shiny lights and guesswork tonight.",
		"I pulled over because I couldn't find the white line.",
		"Miserable night to be out. Good night to stop somewhere.",
		"Wet and dark. I said I'd stop at the first light I saw.",
		"Rain at night makes me want soup.",
	],
	# Rain's about.
	"grey rain_soon day": [
		"Look at that sky. That's not mucking about.",
		"It's gone a funny colour out there.",
	],
	"rain_soon day": [
		"Smells like rain, doesn't it?",
		"I'd bring the washing in, if I were you.",
		"The ants are on the move. That means rain.",
	],
	"rain_soon grey day": [
		"Something's coming over those hills.",
		"I'd like to be home before that breaks.",
	],
	"after_rain": [
		"Everything smells so clean after rain.",
		"Mind the puddles. I found the deep one.",
		"That cooled things down.",
		"Well, that's cleared the air.",
	],
	"after_rain day": [
		"The birds come out the second it stops. Listen to them.",
		"Everything's gone about three shades greener.",
	],
	# The time of day.
	"6-9": [
		"Morning. Don't expect sense out of me yet.",
		"I'm a morning person. I'm sorry. I know.",
		"I beat the alarm. First time in my life.",
	],
	"6-8 clear !summer": [
		"There was mist sitting in the low paddocks. Gorgeous.",
	],
	"9-11.5": [
		"Perfect time for morning tea, I reckon.",
		"I've already had a full day and it isn't even lunch.",
	],
	"11.5-14": [
		"Lunchtime. My favourite time.",
		"I've been thinking about lunch since breakfast.",
	],
	"14-16.5": [
		"That time of the arvo when everything gets a bit slow.",
		"I could go a nap. Is there a rule about naps?",
		"Halfway there. Or halfway back. One of those.",
	],
	"dusk": [
		"Knock-off time. Best time there is.",
		"I want to be there before it's properly dark.",
		"Everyone and their dog's on the road right now.",
		"Watch for roos this time of day. They come out to look at you.",
	],
	"17-18.6 clear": [
		"Look at that sky. Somebody's showing off.",
		"I pulled over just to look at the hills go orange.",
		"The whole windscreen was gold coming down that hill.",
	],
	"night": [
		"I'm nearly home. I just didn't want to be home yet.",
		"I like driving at night. Nobody wants anything.",
		"I'll be asleep before the kettle boils.",
	],
	"night has:copper_lamp|has:wall_lamp|has:hanging_lamp|has:lantern|has:string_lights|has:neon_open": [
		"Saw your lights from way back down the road.",
	],
	"stars": [
		"Have you looked up? Go on. Look up.",
		"You can see the whole Milky Way out here.",
		"I saw a shooting star. Wished for a feed. Here I am.",
		"I found the Southern Cross. That's the only one I know.",
	],
	"late": [
		"I should've been in bed hours ago.",
		"Is it today or tomorrow? I've lost track.",
		"Just me, the road and the possums.",
		"Nobody makes good choices at this hour.",
		"What are you still doing up?",
		"I've had the high beams on so long I'm squinting at everything.",
	],
	# What's been built, grown and put on sale.
	"campfire night dry arriving|sitting": [
		"Oh, a fire. That settles it. I'm staying a bit.",
		"I followed the smell of the smoke.",
	],
	"string_lights night": [
		"The lights are lovely. Makes you want to stay.",
		"I might do my back verandah up like this.",
	],
	"birdbath day dry": [
		"There's a very bossy little bird in your birdbath.",
	],
	"pond night": [
		"Your frogs are louder than my radio.",
	],
	"pond day": [
		"Is that a tadpole in your pond? There's hundreds!",
	],
	"planter": [
		"Whoever did the planters has an eye for it.",
	],
	"has:wireless|has:valve_radio": [
		"You've got a wireless! My grandad had one by the bed.",
	],
	"has:canvas_awning": [
		"Nice awning. Gives the place a bit of style.",
	],
	"has:neon_kookaburra night": [
		"I saw a glowing kookaburra. I thought I was more tired than I was.",
	],
	"has:board_roos": [
		"Good sign about the roos. I slowed right down.",
	],
	"has:picnic_table": [
		"A proper picnic table! I nearly packed sandwiches.",
	],
	"has:hand_mill": [
		"Is that a real mill? You grind your own?",
	],
	"grows:pumpkins day": [
		"Are those pumpkins? Look at the size of the leaves.",
	],
	"grows:tomatoes day": [
		"Are those tomatoes? You can't beat homegrown.",
	],
	"grows:strawberries day": [
		"You grow strawberries! I'm ten years old again.",
	],
	"grows:pineapples day": [
		"I always thought pineapples grew on trees. Look at that!",
	],
	"grows:wheat day": [
		"I like the wheat. The way it all leans the same way.",
	],
	"grows:lettuces|grows:radishes|grows:potatoes day": [
		"You can tell a place by its vegie patch. Good patch.",
	],
	"sells:dishes arriving|queueing": [
		"I've heard about the food here. All good. Mostly shouting, but good.",
	],
	"sells:hot_chips arriving|queueing": [
		"I could go hot chips. I'm not made of stone.",
		"Hot chips fix everything. That's science.",
	],
	"sells:loaves arriving|shopping": [
		"Real bread. My day just got better.",
	],
	"sells:garden_salad queueing": [
		"I should get the salad. I won't, but I should.",
	],
	"sells:wood arriving|shopping": [
		"That reminds me, the wood box at home's empty.",
	],
	"sells:flowers arriving|shopping": [
		"Fresh flowers! I know someone who'd love those.",
	],
	"sells:strawberries arriving|shopping": [
		"If I buy strawberries, they won't make it out the gate.",
	],
	"!local": [
		"If I lived closer I'd be a pest.",
		"I'm not lost. I'm having a look at the long way.",
		"My GPS keeps telling me to turn around. We're not speaking.",
		"I bought a jumper on the way up. In Queensland. What was I thinking?",
		"I'm saving the good biscuit for the last hour.",
		"Every road trip needs one stop you tell people about.",
		"Is it just me, or does everything taste better on a road trip?",
	],
	"open dry !campfire !sells:hot_chips": [
		"Smell that? No, me neither. Fresh air. Forgot what it's like.",
	],
	"eating !local": [
		"I'd drive an hour for that. I did drive an hour for that.",
	],
	"stars !local !farmer": [
		"Can't see the stars where I live. Too many street lights.",
	],
	"6-9 !local": [
		"I left home in the dark. That's how keen I am.",
	],
	"local back": [
		"I told my neighbour about you. Now you'll never get rid of us.",
	],
	"local first": [
		"I've lived round here my whole life. This is new.",
	],
	"traveller 6-12": [
		"No plan past lunch. That's the plan.",
	],
	"local night": [
		"It's good to see lights on along this road again.",
	],
	"quiet 6-17": [
		"Beat the crowd, did I?",
	],
	"21-5": [
		"There's not much open this time of night. Good on you.",
	],
	"7-9 clear": [
		"You should've seen the sun come up over the hills.",
	],
	"6-9 arriving|shopping|queueing": [
		"Is it breakfast if you're standing up?",
	],
	"pouring arriving": [
		"Wipers on full since the last town.",
		"Slow going out there. Everyone's driving like my nan.",
	],
	"rain car": [
		"I washed the car yesterday. You're welcome.",
	],
	"rain car arriving": [
		"I ran from the car. Didn't help.",
	],
	"rain car|caravan": [
		"I packed a raincoat for the kids and nothing for me.",
	],
	"pouring open": [
		"Is it me, or is it coming down sideways?",
	],
	"pouring car": [
		"I couldn't see the front of my own car out there.",
	],
	"after_rain 9-17": [
		"There's steam coming up off the road.",
	],
	"queueing !quiet": [
		"I've picked the slow line. I always pick the slow line.",
		"I've changed my mind three times. Glad there's a line.",
		"After you. No, really. I'm still thinking.",
		"I don't mind a line. Means it's good.",
	],
	"leaving car !quiet": [
		"Now, which one's my car?",
	],
	"arriving car": [
		"I saw the sign and the car sort of turned by itself.",
	],
	"tradie indoors": [
		"Nice joinery, that. Sorry. I can't help looking.",
	],
	"busy crew": [
		"You need roller skates, you lot.",
	],
	"sells:dishes food queueing": [
		"I'm here for a feed. I can smell it from here.",
	],
	"local 11-21 food": [
		"I was going to cook. Then I thought, no.",
	],
	"arriving first": [
		"I said next place we see, we're stopping. And here you are.",
		"Ooh. Hello. This looks all right.",
	],
}

# Two customers beside each other, turn and turn about. Neither knows the other, and what has to be true is for them both.
const CHATS := {
	"": [
		["What's the longest you've ever driven?", "Too long.", "How far was that?", "Just too long."],
		["I can wiggle my ears.", "Go on, then.", "I didn't say I'd do it."],
		["My tooth's been hurting since Ipswich.", "You should see someone.", "I'm seeing you."],
		["I nearly bought a horse yesterday.", "What stopped you?", "I've got a flat."],
		["You know what I love?", "What?", "I was hoping you'd know. I've gone blank."],
		["Do you think fish get thirsty?", "I'd never thought about it.", "Now you will."],
		["I always wear my lucky undies on a trip.", "Are they lucky?", "I'm still here, aren't I?"],
		["My son wants to be a clown.", "Has he got the feet for it?"],
		["I've had three birthdays this year.", "How?", "I keep telling cafes."],
		["I used to be a hand model.", "What happened?", "Gardening."],
		["If you could live anywhere, where?", "Somewhere with a good bakery.", "That's not a place.", "It is to me."],
		["I'm on the way to my school reunion.", "Excited?", "I still owe someone lunch money."],
		["I've got a cousin in Perth.", "So have I!", "What's yours called?", "Not the same cousin, mate."],
		["Got a tissue?", "I've got a receipt.", "That'll do."],
		["My sister's getting a pig.", "As a pet?", "She hasn't told the pig."],
		["How do you keep awake on a long drive?", "My husband's singing."],
		["You from Toowoomba?", "How'd you know?", "It's on your shirt."],
		["I gave up coffee.", "How long ago?", "Breakfast. It's been awful."],
		["I once shook hands with the Prime Minister.", "Which one?", "He didn't say."],
		["Can you whistle?", "No.", "Me neither. Good chat."],
		["I've got a splinter.", "Show me. That's a crumb."],
		["What do you reckon that is?", "That's a stick.", "Good. I thought it was looking at me."],
		["I'm learning to say no.", "Good for you. Can I borrow ten bucks?", "Yes. Oh, bother."],
		["My dog's on a diet.", "How's that going?", "I've lost four kilos."],
		["Have you tried the new bypass?", "No. Is it good?", "It goes past everything."],
		["Nice shirt.", "Thanks. It was on the floor of the car."],
		["You look like my cousin.", "Is that good?", "Depends what you've done with my mower."],
		["I'm trying to give up sugar.", "How's it going?", "It's going in my mouth."],
		["Motorway or old road?", "Old road.", "Good answer."],
		["My daughter says I talk to strangers too much.", "Do you?", "I'm doing it now."],
		["Do you ever just keep driving?", "Once. Ended up in Longreach.", "How was it?", "Flat."],
		["I'm off to my brother's place.", "Good bloke?", "Owes me a ladder."],
		["I can never fold a map.", "Nobody can. They lie about it."],
		["Someone let me merge today.", "No!", "With a wave and everything."],
		["I collect spoons.", "Any good ones?", "They're spoons, mate."],
		["I once drove all day to see a big prawn.", "Was it big?", "It was so big."],
		["I'm writing a book.", "What about?", "Haven't got that far."],
		["I thought I knew a shortcut.", "And?", "I've seen a lot of cows."],
		["Got any kids?", "Four.", "Names?", "Give me a sec."],
		["Do I know you?", "Did you go to Nanango High?", "No.", "Then no."],
		["What's the best biscuit?", "How long have you got?", "I've got all day.", "Good. It starts with ginger."],
		["I've got a very good feeling about today.", "What sort?", "Can't tell. Could be wind."],
		["Can you keep a secret?", "Yes.", "So can I."],
		["Do you ever name your plants?", "Only the ones that pull through."],
		["I had a pet snail once.", "What happened to it?", "It got away."],
	],
	"10-20 !local": [
		["Come far?", "Since breakfast. You?", "Same. We should start a club."],
	],
	"car": [
		["Is that your dog in the car?", "No. That's my husband.", "Ah."],
	],
	"ute": [
		["My ute's done half a million k.", "Same engine?", "Same everything. Same sandwich in the glovebox."],
	],
	"eating": [
		["Are you going to finish that?", "We've only just met.", "Worth a shot."],
		["Is yours as good as mine?", "I'm not swapping.", "I'm only asking."],
	],
	"queueing": [
		["What are you getting?", "Same as you, by the look of it."],
		["Is this the line?", "I hope so. I've been standing here a while."],
		["You go first.", "No, you go.", "We'll both starve at this rate."],
	],
	"sitting": [
		["Mind if my bag sits there?", "Only if it's quiet."],
		["I could sit here for a week.", "Give it an hour. Your bum'll tell you."],
		["Best seat on the highway, this.", "Don't tell everyone."],
	],
	"waiting": [
		["Have you ordered?", "Yep. I've been thinking about it ever since."],
		["Smells good, doesn't it?", "Don't. I'm barely holding on."],
	],
	"rain": [
		["Wet enough for you?", "I've got a fish in my boot."],
		["My weather app says sunny.", "Mine says it's Perth."],
		["They needed this rain.", "Who did?", "They. You know. Them."],
	],
	"storm": [
		["One, two, three...", "What are you doing?", "Counting. It's close."],
	],
	"hot": [
		["Hot, isn't it?", "I've left a bit of myself on the car seat."],
	],
	"hot summer": [
		["It's not the heat, it's the humidity.", "It's the heat."],
	],
	"after_rain": [
		["It's stopped, has it?", "Finally. I waited in the car like a coward."],
	],
	"6-10": [
		["You're up early.", "I'm up late. Haven't been to bed."],
	],
	"17-18.6 clear": [
		["Would you look at that sky.", "I am. It's ruining my photo."],
	],
	"night": [
		["See any roos?", "One. It saw me first."],
		["Do you like night driving?", "I like night arriving."],
	],
	"stars": [
		["Is that a planet?", "That's a plane.", "I made a wish on it."],
		["Which one's the Southern Cross?", "The one that looks like a kite.", "Oh. I've been waving at the wrong one."],
	],
	"campfire night dry": [
		["Nothing like a fire.", "Mm.", "Mm."],
		["Got a marshmallow on you?", "I wish. I've got half a muesli bar."],
	],
	"semi": [
		["That your rig out there?", "Not much to look at, but it's all paid off.", "Ripper."],
		["What are you carting?", "Toilet paper.", "Important work."],
	],
	"caravan": [
		["How long have you been on the road?", "What month is it?"],
		["Is the van hard to tow?", "Only forwards and backwards."],
	],
	"farmer": [
		["How's your season?", "Can't complain.", "Really?", "No, I could go for hours."],
	],
	"!local": [
		["I've got forty k to go.", "Lucky. I've got four hundred.", "Want a mint?"],
		["Do you know if there's a town after this one?", "There's always a town after this one."],
	],
	"traveller": [
		["How's your trip?", "The kids are on their third fight.", "Only third? You're flying."],
	],
	"!trucker": [
		["Which way are you heading?", "Away from work.", "Lovely down there, I hear."],
	],
	"!trucker !farmer !tradie": [
		["What do you do for a crust?", "I fix pianos.", "Much call for that out here?", "You'd be surprised."],
		["What do you do, then?", "I paint lines on roads.", "That was you? Lovely work."],
	],
	"night !local": [
		["Much further tonight?", "Two hours. If the coffee holds."],
	],
	"6-10 car !local": [
		["Sleep well?", "In a car? No."],
	],
	"first": [
		["Been here before?", "First time. You?", "Same. I'll be back, but."],
	],
	"day dry": [
		["Do I look sunburnt?", "No.", "Then I'm just embarrassed."],
	],
	"pouring": [
		["Did you drive through that?", "I think I swam."],
	],
}

# Waited too long for it.
const GIVES_UP := {
	"": [
		"Can't wait all day, sorry.",
		"Too slow, mate. Next time.",
		"I've got to keep moving, sorry.",
		"Another time, eh?",
		"I'll be late. Sorry.",
		"I'm out of time. Next trip.",
		"I'll have to leave it, sorry.",
		"Sorry. The road's calling.",
		"You're flat out. I'll try next time.",
		"No hard feelings. I've got to go.",
		"I've read every sign here twice. I'm off.",
		"Sorry, the meter's running. Well, the engine is.",
		"I'd wait, but my legs won't.",
		"No stress. You've got your hands full.",
		"I'll catch you when it's calmer.",
		"That's my break gone. Sorry.",
		"I'll have to love you and leave you.",
		"Hands full today? I'll be back.",
		"I'm meant to be there already.",
		"I gave it a good go.",
		"Can't do it today. Sorry, mate.",
		"Rain check?",
		"I waited longer than I wait for the dentist.",
		"Next time I'll ring ahead.",
		"It's all right. I'm only a bit heartbroken.",
		"Good luck in there!",
		"It'll have to be another day.",
		"You're run off your feet. I'll leave you to it.",
		"Sorry, I'm no good at standing still.",
		"That's me. I've run out of patience and I only had a bit.",
		"No harm done. See you.",
		"I'll leave it for someone more patient.",
		"Give my spot to the next one.",
		"You've forgotten me, haven't you? It's fine.",
		"Another ten minutes and I'd live here.",
		"I'm all waited out.",
		"Can't stop any longer. Time's getting away.",
		"Better luck next time. For both of us.",
		"I might've been too quiet about it.",
		"You look busy. I'll come back when you're bored.",
		"I'll have to call it. Sorry.",
	],
	"!local": [
		"I've got a long way to go yet. Another time.",
	],
	"food": [
		"My stomach can't wait. Sorry.",
		"Never mind. I've got a muesli bar.",
		"I'll grab something down the road.",
		"It smelled worth waiting for, too.",
		"I'll eat my emergency biscuit.",
		"I'm off before I start eating my hat.",
		"I thought about it for so long I'm not hungry.",
		"My mum said never wait for a bus, a boat or a sandwich.",
		"I'll have to drive hungry.",
		"I'm going to go and eat a mint very slowly.",
		"You need more hands in there.",
		"I'll fill up on apples. Sorry.",
		"My tummy's given up on both of us.",
		"There's half a sandwich in the glovebox with my name on it.",
	],
}
const NOTHING_FOR_ME := ["Nothing I'm after. Never mind.", "Not quite what I was after. Ta anyway.", "I'll leave it this time. Cheers.", "Hm. Not today, thanks.", "I was after something else. No stress.", "Have you got anything else? No? All good.", "Not for me today. Nice place, but.", "I'll know it when I see it. Not today.", "Just looking, as it turns out.", "I'm fussy. It's not you."]
# There's none of what they came for.
const OUT := ["Oh, you're out", "Ah, all gone? Fair enough.", "None left? I'm too slow.", "Sold out? Good for you. Bad for me.", "Missed out again.", "Empty! Somebody beat me to it.", "Ah well. I had my heart set on that.",
	"No more? Next time, then.", "All gone, eh? I'll come earlier.", "Cleaned out. You must be doing well.", "Just my luck. All gone.", "Not even one? Ah well.", "I should've left earlier.", "You need more of that.", "Gone already? It must be good."]
const NO_WORRIES := ["No worries, another time", "All good. Next time, eh?", "Fair enough. I'll be back.", "No dramas. I wasn't that hungry.", "That's all right. These things happen.", "She'll be right. Next trip.",
	"No stress. I've got a sandwich somewhere.", "Never mind. I'll try you again."]
# Every line's too long.
const QUEUE_FULL := ["Busy, eh. Next time", "That's a lot of line. I'll come back.", "Look at that queue. Another day.", "You're packed! Good on you. Bye.", "I'd be here till Christmas.", "Too many people. I'll try later.", "Whoa. I'm not joining the end of that.", "That line's got its own postcode.", "I'll come back when half of you've gone home.", "You've got more people than chairs. Good on you.", "I wanted it, but I didn't want it that much.", "Everyone had the same idea, eh?"]
# The sign promoted it, and it's gone.
const SIGN_SAID := ["Sign said %s, mate", "But the sign says %s.", "No %s? It's on the sign.", "I pulled over for the %s. Ah well.", "The sign got my hopes up about the %s."]
# From a menu board: they add it, or stop for it on their way past.
const ADDS_ON := ["Throw in the %s too", "And the %s, thanks.", "Go on, the %s as well.", "I'll have the %s while I'm at it.", "Oh, and the %s. The board got me.", "Better add the %s."]
const WALKS_IN := ["That %s looks the go", "Hang on. The %s?", "I could go the %s.", "Ooh, the %s. Yes please.", "I wasn't hungry till I read about the %s.", "The %s it is, then."]

# Left in a donation box by someone who liked their seat.
const NOTES := {
	"": ["Lovely spot. Keep it up.", "Best stop between here and Brisbane.", "Ta. Needed that.", "Coming back this way Friday.", "For whoever made the seat.", "It's not much, but thank you.", "Buy yourselves a treat.",
		"Worth pulling over for.", "Keep this place going.", "From someone who needed a sit down.", "Told my whole family about you.", "Best sit of the whole trip.", "Don't change a thing.", "Found this in the ashtray. Yours now.",
		"You made my day.", "From me and the dog.", "My back says thank you."],
	"quiet": ["Thanks for the quiet."],
	"trucker": ["From a tired truckie. Cheers.", "Ten hours down, two to go. Ta.", "Better than any truck bay."],
	"caravan": ["From the van with the wonky awning.", "Best place we've stopped in a month."],
	"car": ["The kids stopped fighting. Thank you."],
	"campfire night dry": ["Thanks for the fire."],
	"campfire night dry !summer": ["Haven't been this warm all week."],
	"flowers|planter": ["For the flowers.", "Buy more flowers!"],
	"birdbath": ["The kids loved the birdbath.", "For the birds. And the bath."],
	"pond": ["For the frogs.", "Love the pond."],
	"string_lights night": ["For the lights. Magic."],
	"shade sunny": ["Good shade. Worth every cent."],
	"bbq": ["Love that there's a barbie."],
	"rain covered": ["Thanks for the dry seat."],
	"stars": ["For the stars. I know they're not yours."],
	"late": ["Thanks for being here at this hour."],
}
# Left in an honesty box, by whoever paid in full and whoever didn't.
const BOX_NOTES := ["Honest as. Ta.", "Fresh as. Cheers.", "Love a roadside box.", "Back for more Friday.", "Good stuff. Keep it up.", "Ta for trusting us.", "Rounded up. You earned it.", "All there. Count it.", "Took one, paid for one. Promise.",
	"Nobody was looking and I paid anyway.", "Good honest box, this.", "Paid in coins. Sorry about your pockets.", "You're a trusting lot. I like it.", "This is how it should be.", "My mum raised me right.", "Best shop on the highway. No queue.",
	"Counted it twice.", "Same again next week."]
const BOX_NOTES_SHORT := ["Bit short today. Sorry!", "All I had on me. I'll fix it up.", "IOU. I mean it.", "I'm a bit short. Next time, double.", "Sorry. The kids had my change.", "Forgot my wallet. I feel awful."]
