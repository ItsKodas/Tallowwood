class_name Lines
extends RefCounted

const ORDERS := {
	"smoky": [
		"Something that tastes like a campfire, ta.",
		"Been thinking about a proper wood fire all day.",
		"Whatever's been hanging over the fire longest, thanks.",
		"I want to smell it on my shirt tomorrow.",
	],
	"hearty": [
		"Haven't stopped since breakfast. Fill me up.",
		"Something that'll stick to the ribs, thanks.",
		"Long way to go tonight. Don't be shy with it.",
		"I could eat a horse and chase the jockey.",
	],
	"mild": [
		"Something the kids would eat, thanks.",
		"Go easy on me. Nothing too strong.",
		"Something soft and sweet, like Nan used to make.",
		"Keep it gentle, ta. Dicky tummy.",
	],
	"light": [
		"Something fresh, thanks. I've been sitting all day.",
		"Something crisp and juicy, ta.",
		"Not after a big feed. What's straight out of the garden?",
		"Just something to wake me up a bit. Nothing heavy.",
	],
}

const HIT := {
	"smoky": "Tastes like a campfire. Beauty.",
	"hearty": "That'll keep me going till morning.",
	"mild": "Lovely and sweet, that.",
	"light": "Nice and sharp.",
}
const FLAWED := {
	"cold": "Gone cold, mate.",
	"heavy": "Sits heavy.",
	"harsh": "Leaves a bitter taste, that.",
	"watery": "Bit watery, mate.",
}
const MISSED := {
	"smoky": "Couldn't taste the fire in it.",
	"hearty": "Could've done with a bit more to it.",
	"mild": "Was after something gentler.",
	"light": "Wanted something fresher.",
}
const SMOKED := "Bit smoky, that."
const BURNT := "Bit burnt, that."
const TOO_RICH := "Too rich for me."
const NOT_SWEET := "Could've been sweeter, that."
const NOT_THE_SIGN := "That's not what the Sign said."
const REMEMBERED := "You remembered."

const TASTED := {
	"cold": "Gone cold.",
	"heavy": "That's heavy. Needs something sharp.",
	"harsh": "Harsh. Needs something sweet.",
	"watery": "A bit watery.",
}


static func order(want: String, pick: int) -> String:
	return ORDERS[want][pick % ORDERS[want].size()]


# What a diner says after eating: a cause, never a person.
static func after(verdict: Dictionary, want: String, taste: Dictionary) -> String:
	match verdict.result:
		"hit":
			return HIT[want]
		"flawed":
			return FLAWED[verdict.flaw]
		"refused":
			return _bitter_line(taste) if _is_bitter(taste) else TOO_RICH
	if want == "hearty" and _is_bitter(taste):
		return _bitter_line(taste)
	if want == "mild" and taste.sweet < Tuning.MILD_SWEET - Tuning.TOLERANCE:
		return NOT_SWEET
	return MISSED[want]


static func _is_bitter(taste: Dictionary) -> bool:
	return taste.bitter >= Tuning.BITTER_PRESENT - Tuning.TOLERANCE


static func _bitter_line(taste: Dictionary) -> String:
	return SMOKED if taste.smoke_bitter * 2.0 >= taste.bitter else BURNT
