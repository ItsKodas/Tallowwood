class_name SeatLines
extends RefCounted

# What someone says as they get up from a seat (Rest.remark): something good about what's by it, or a hint at what's missing. As in
# CustomerLines, each lot has what has to be true for it to be said.

# Of a seat that isn't a good spot, by what it could do with.
const HINTS := {
	"dark": {"!indoors": ["Bit dark out here, isn't it?", "I couldn't see my own feet. A lantern'd help.", "Could do with a bit of light on this seat.", "I sat down by feel.", "I said g'day to a tree. Thought it was a person.", "I'll tell the next one to bring a torch."]},
	"fire": {"dry night !summer !indoors": ["Cold one tonight. A fire'd go down well."], "dry !indoors": ["You know what this spot wants? A fire.", "Good spot for a campfire, right there.", "I'd have stayed longer if there was a fire going.", "All that wood out there, and no fire.", "I kept holding my hands out to nothing."]},
	"colour": {"!indoors": ["Nice enough spot. Could do with a bit of colour.", "Some flowers'd brighten this up.", "A planter would look lovely just there.", "It's a bit bare. Nothing a few flowers wouldn't fix.", "Pop a few flowers in, and I'd never leave.", "It wants something to look at. Something pink."]},
	"sun": {"sunny 9-16.5 open !winter": ["Sun's a bit fierce on this seat.", "My neck's cooked. Could do with a tree there."], "sunny 9-16.5 open": ["A bit of shade over this seat and it'd be perfect.", "Good seat. Shame there's no shade.", "I had to keep turning, like a sausage.", "I've got one brown arm now."]},
	"water": {"dry !indoors": ["Bit of water about would be nice. For the birds.", "You know what'd be lovely here? A birdbath.", "I'd put a pond in, if it were mine.", "Give the birds a drink and they'll sing for you.", "Not much for the birds here, is there?", "I like to look at a bit of water when I sit."]},
}

# Of what's best about a good one.
const PRAISE := {
	"campfire": {
		"": ["Haven't sat at a proper fire in years.", "I could look at a fire all day."],
		"night dry": ["Nothing beats a fire on a night like this.", "Smells like camping. Takes me back.", "I'm warm right through. Ta for the fire.", "I'll smell like smoke for a week. Worth it.", "Hard to leave a fire like that.",
			"That fire's better than the telly.", "Somebody knows how to stack a fire.", "I've roasted my knees. Lovely."],
	},
	"lantern": {
		"night": ["Nice bit of light out here. Feels safe.", "Good lanterns. You can see where you're putting your feet.", "I like the lantern. Cosy.", "I saw the lantern from the road. That's why I stopped.", "Lovely soft light, that.", "I could read by that lantern. I did read by it.", "Somebody's looked after the lights. Good on you."],
	},
	"string_lights": {
		"night": ["Those little lights. Lovely, that.", "Looks like a party out here with those lights up.", "I could sit under those lights all night.", "I'm going home to put lights up everywhere.", "Those lights make everyone look good. Even me."],
		"day": ["I bet those lights look good after dark.", "I'm coming back at night to see those lights on."],
	},
	"planter": {
		"": ["Who put the flowers there? Lovely.", "The flowers are a nice touch. Someone cares.", "Beautiful planters. Mine always die.", "It's the little things. The flowers, I mean.", "I had a good sniff of your flowers.",
			"Someone here's got an eye for a flower.", "I nearly pinched a flower. I didn't. I nearly did.", "Tell whoever waters those they're doing a good job."],
	},
	"birdbath": {
		"day dry": ["Saw a willy wagtail in your birdbath. Made my day.", "There was a queue for your birdbath.", "Two lorikeets were having a splash. Better than a show.", "I got a good look at a honeyeater just then."],
		"": ["The birds love that birdbath. So do I.", "Good on you for giving the birds a drink.", "A birdbath! My mum had one just like it."],
	},
	"pond": {
		"night": ["Could listen to those frogs all night.", "Your frogs sang me a song. I think it was a song."],
		"": ["The pond's beautiful. Real reeds and everything.", "Peaceful by the water, isn't it?", "I sat by the pond and thought about nothing. Bliss.", "I reckon that's the prettiest pond on the highway.", "Who'd have thought? A pond, out here.", "I made a wish at your pond. No coin. I hope it counts."],
	},
	"bbq": {
		"!eating": ["I'm bringing sausages next time."],
		"": ["Love a barbie at a rest stop.", "A barbecue! Proper rest stop, this.", "A barbie for anyone to use. That's class.", "I nearly invited everyone I know to that barbie.", "Good barbie. Somebody's kept it clean, too."],
	},
	"flowers": {
		"": ["All the wildflowers out. Pretty spot.", "You left the wildflowers. Good on you.", "I like that you haven't mown the lot.", "Those wildflowers are worth the drive.", "I counted six kinds of flower from one seat."],
	},
	"shade": {
		"sunny": ["Good bit of shade under that tree.", "Lovely and cool under that tree.", "That tree's earned its keep today.", "Best shade I've sat in all week.", "Ten degrees cooler under that tree. Easy."],
		"day rain": ["That tree kept most of the rain off me."],
	},
}
const PRAISE_BY := {
	"campfire": {"": ["{by} built the fire? Tell {by} it's a beauty.", "Good fire. Thank {by} for me.", "That's a well built fire. {by} knows what's what.", "{by}'s fire is the best on this road.", "Is it {by}'s fire? It's a good one."]},
	"lantern": {"": ["{by} put the lanterns up? Good thinking.", "Tell {by} ta for the light.", "{by}'s lantern's a beauty.", "Good idea of {by}'s, that lantern.", "Was it {by} who lit the place up? Magic."]},
	"string_lights": {"": ["{by} hung those lights? Tell {by} the lights are lovely.", "{by}'s lights are the best thing on this road.", "{by}'s got an eye for lights.", "Did {by} do the lights? They're magic.", "Thank {by} for the lights. I feel fancy."]},
	"planter": {"": ["{by} planted those flowers? Green thumbs.", "Tell {by} the flowers cheered me up.", "{by}'s flowers are a picture.", "Did {by} do the flower box? Lovely job.", "Thank {by} for the flowers."]},
	"birdbath": {"": ["{by} made the birdbath? The birds say thanks.", "{by}'s birdbath is the place to be.", "Tell {by} the birds love it.", "Did {by} do the birdbath? Good on 'em.", "That's a grand birdbath {by} made."]},
	"pond": {"": ["{by} dug that pond? Worth every shovel.", "Tell {by} the pond's a treat.", "{by}'s pond is my new favourite place.", "Did {by} do the pond? That's hard yakka.", "Thank {by} for the pond. So peaceful."]},
	"bbq": {"": ["{by} built the barbie? Legend.", "Three cheers for {by}'s barbie.", "Tell {by} that's a proper barbie.", "Did {by} do the barbecue? Good bricks.", "{by}'s barbie is calling my name."]},
}

# About a find nearby: {the} and {a} are what it is, and {by} who found it.
const FINDS := ["Who found {the}?", "Haven't seen {a} like that since I was a kid.", "Where'd you dig up {the}?", "You don't see one of those every day."]
const FINDS_BY := ["{by} found {the}? Good eye.", "Did {by} find {the}? Ripper."]

# Anything they might say as they go, mixed in once what there is to say about a seat has all been said lately.
const ANY := {
	"": ["That's better. I can feel my legs again.", "Right. Up we get.", "I could've stayed there all day.", "Good sit, that.", "That's the best five minutes I've had all week.", "Oof. I've set like concrete.", "Somebody else have a turn. It's a good one.",
		"I've left it nice and warm for you.", "I nearly nodded off.", "Well, I'm a new person.", "I solved three problems just then. Forgotten two.", "I needed that more than I knew.", "My foot's gone to sleep. Give me a sec.", "That's the ticket.",
		"Thanks for the seat.", "I've had a good think. No answers, but a good think.", "Back to the real world.", "I'll be thinking about that seat in an hour.", "That's my sitting done for the day.", "I'm ready for anything now. Nearly anything.",
		"I should do that more often.", "I got up too fast. Everything's sparkly.", "Look after that seat for me.", "I didn't look at my phone once.", "All good things have to stand up in the end."],
	"day dry !indoors": ["I had a magpie for company. Good listener.", "An ant and I shared a biscuit."],
	"sunny open": ["I've had my sun for the day.", "Beautiful spot on a day like this."],
	"rain covered": ["Nice and dry there. Shame I've got to go back out in it.", "That's a good spot to wait out the rain."],
	"rain open": ["I'm soaked, and I don't care.", "Well, that seat's clean now. So am I."],
	"after_rain open": ["I've got a wet bum. Worth it."],
	"after_rain !indoors": ["Everything's dripping. I like it."],
	"night": ["I'll sleep well tonight.", "Good place to break up the dark."],
	"stars": ["I've got a crick in my neck from looking up.", "I counted eleven satellites. Or one, eleven times."],
	"night dry !indoors": ["I fed every mozzie in the district."],
	"6-10": ["Now I'm awake.", "What a way to start the day."],
	"18.4-19.5 clear !indoors": ["That's one good sunset in the bag."],
	"busy": ["Good spot to watch the world go by."],
	"quiet": ["Peace and quiet. You can't buy that."],
}
