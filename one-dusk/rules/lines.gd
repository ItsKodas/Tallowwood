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
const GOOD_SMOKE := "Good smoke, but I was after something beefier."
const MORE_SMOKE := "Could've done with more smoke."
const NO_SMOKE := "Couldn't taste any smoke in it."
const MORE_TO_IT := "Could've done with a bit more to it."
const SWEETER := "Could've been sweeter, that."
const GENTLER := "Was after something gentler."
const CHEESIER := "Good and sweet, but I was after something cheesier."
const FRESHER := "Wanted something fresher."
const SMOKED := "Bit smoky, that."
const BURNT := "Bit burnt, that."
const TOO_RICH := "Too rich for me."
const NOT_THE_SIGN := "That's not what the Sign said."
const SIGN_LET_DOWN := "The Sign promised better."
const REMEMBERED := "You remembered."

const SMOKY_ENOUGH := "Smoky enough."
const BOILED_DOWN := "Boiled right down."
const CATCHING := "Catching on the bottom. Give it a stir."
const TASTED := {
	"cold": "Gone cold.",
	"heavy": "That's heavy. Needs something sharp.",
	"harsh": "Harsh. Needs something sweet.",
	"watery": "A bit watery.",
}


static func order(want: String, pick: int) -> String:
	return ORDERS[want][pick % ORDERS[want].size()]


# What a diner says after eating: a cause that's true of the plate, never a person.
static func after(verdict: Dictionary, want: String, taste: Dictionary) -> String:
	match verdict.result:
		"hit":
			return HIT[want]
		"flawed":
			return FLAWED[verdict.flaw]
		"refused":
			return _bitter_line(taste) if _reaches(taste.bitter, Tuning.BITTER_PRESENT) else TOO_RICH
	return _why_missed(want, taste)


static func _why_missed(want: String, taste: Dictionary) -> String:
	match want:
		"smoky":
			if _reaches(taste.smoke_bitter, Tuning.SMOKY_BITTER):
				return GOOD_SMOKE
			return MORE_SMOKE if _reaches(taste.smoke_bitter, Tuning.BITTER_PRESENT) else NO_SMOKE
		"hearty":
			return _bitter_line(taste) if _reaches(taste.bitter, Tuning.BITTER_PRESENT) else MORE_TO_IT
		"mild":
			if not _reaches(taste.sweet, Tuning.MILD_SWEET):
				return SWEETER
			return GENTLER if _reaches(taste.savoury, Tuning.MILD_SAVOURY_UNDER) else CHEESIER
	return FRESHER


static func _bitter_line(taste: Dictionary) -> String:
	return SMOKED if taste.smoke_bitter >= taste.burnt else BURNT


static func _reaches(value: float, threshold: float) -> bool:
	return value >= threshold - Tuning.TOLERANCE
