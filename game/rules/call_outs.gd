class_name CallOuts
extends RefCounted

# What Shell or Davo from the ambulance says to whoever a car knocked over, once they've come round. {paid} is what it cost, and
# when is what has to be true, in TrueNow's words. Whoever it was stays right here in the grass, so it's about that and the road.

const LINES := [
	{"id": "c_1", "when": "", "lines": [{"who": "Shell", "mood": "surprised", "says": "There you are. You had a bit of a lie down in front of a car."}, {"who": "Shell", "mood": "cheeky", "says": "Be careful next time, hey? Look both ways. {paid}"}]},
	{"id": "c_2", "when": "", "lines": [{"who": "Davo", "mood": "unsure", "says": "Easy, {me}. How many fingers? Good. They're all thumbs, but good."}, {"who": "Davo", "mood": "plain", "says": "Be careful next time. The road's for cars. {paid}"}]},
	{"id": "c_3", "when": "", "lines": [{"who": "Shell", "mood": "plain", "says": "Nothing broken. You've got a good thick head on you."}, {"who": "Shell", "mood": "happy", "says": "Be careful next time, so you get to keep it. {paid}"}]},
	{"id": "c_4", "when": "", "lines": [{"who": "Davo", "mood": "surprised", "says": "Mate. The car came off worse than you did. It's got a dent shaped like your bum."}, {"who": "Davo", "mood": "laugh", "says": "Be careful next time, all right? {paid}"}]},
	{"id": "c_5", "when": "", "lines": [{"who": "Shell", "mood": "unsure", "says": "Shh, take it slow. You're all right, {me}."}, {"who": "Shell", "mood": "plain", "says": "They come along here quicker than you'd think. Be careful next time. {paid}"}]},
	{"id": "c_6", "when": "dry !after_rain", "lines": [{"who": "Davo", "mood": "thinking", "says": "Lucky there's a nice bit of grass here. Very soft. I've been lying on it."}, {"who": "Davo", "mood": "cheeky", "says": "Be careful next time, and let the car go first. {paid}"}]},
	{"id": "c_7", "when": "", "lines": [{"who": "Shell", "mood": "cheeky", "says": "You were snoring. I nearly left you to it."}, {"who": "Shell", "mood": "happy", "says": "Be careful next time. Roads aren't for napping. {paid}"}]},
	{"id": "c_8", "when": "", "lines": [{"who": "Davo", "mood": "plain", "says": "What's your name? What day is it? Don't worry, I don't know either."}, {"who": "Davo", "mood": "cheeky", "says": "Be careful next time. You bounce, but not that well. {paid}"}]},
	{"id": "c_9", "when": "rain", "lines": [{"who": "Shell", "mood": "unsure", "says": "Up you get, {me}. You're soaked. So am I."}, {"who": "Shell", "mood": "plain", "says": "Be careful next time. Nobody stops quickly in the wet. {paid}"}]},
	{"id": "c_10", "when": "night", "lines": [{"who": "Davo", "mood": "unsure", "says": "Found you with the torch. You were easier to find than the last one."}, {"who": "Davo", "mood": "plain", "says": "Be careful next time. They can't see you in the dark. {paid}"}]},
]
