class_name PhoneLines
extends RefCounted

# What's said when we ring a regular (sim/phone.gd). {name} is their first name. As in CustomerLines, each lot has what has to be
# true for it to be said, and it's true wherever they are, as the weather's the same all over.

const ASKS := {
	"": ["G'day, {name}. Fancy dropping in today?", "{name}! It's us at the stop. Hungry?", "G'day, {name}. We've got a seat with your name on it.", "Hi, {name}. Coming past today at all?", "{name}, it's us. Got time to call in?"],
	"rain": ["G'day, {name}. Fancy getting out of the rain?"],
	"6-10": ["Morning, {name}. Dropping in today?"],
	"night": ["Evening, {name}. Fancy a late one?"],
}
const WORK := ["G'day, {name}. Got some work going, if you're keen.", "{name}, you don't want a job, do you?", "G'day, {name}. We could use another pair of hands.", "Hi, {name}. We're looking for someone. We thought of you."]
const ANSWERS := {
	"yes": {
		"": ["Yeah, I could do with a feed. See you in a bit.", "Go on, then. You've twisted my arm.", "I was hoping you'd ring. On my way soon.", "Too easy. See you in a while.", "Yep. Save me a seat.", "I'll find my keys and I'm there."],
		"rain": ["In this? Go on, then. I'll bring a towel.", "I'll be the soggy one. See you soon."],
		"hot": ["If there's something cold, I'm already in the car."],
	},
	"later": ["Not in the rush, mate. I'll come by after eight.", "Flat out right now. After eight suit you?", "Later on, yeah. After eight, when it's calmed down.", "I'll let the crowd go first. See you after eight."],
	"no": ["Can't today, sorry. Try us another time.", "Not today, mate. Next time.", "I'd love to, but I'm stuck at home. Sorry.", "Ah, bad timing. Ring me again, but.", "Not today. I've promised to clean the shed.", "Can't make it, sorry. Say g'day to everyone."],
	"work": ["Work? Too right. I'll come by the sign.", "Are you serious? I'll meet you at the sign.", "I thought you'd never ask. See you at the sign.", "Yes! I'll come by the sign before you change your mind."],
}
