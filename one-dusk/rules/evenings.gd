class_name Evenings
extends RefCounted

const WANTS := ["smoky", "hearty", "mild", "light"]
const TABLE_CROWD := 12
const DINERS := {2: 6, 3: 8, 4: 10, 5: 12, 6: 14}
const FIRST_DAY_DINERS := {2: 4, 3: 6, 4: 6, 5: 8, 6: 10}
# By how many diners are coming, and whether it's a day with many vehicles.
const ARRIVAL_ORDER := {
	false: {
		4: "s c u1", 6: "s u2 c u1", 8: "s c u2 s c", 10: "s u2 c s u2 c",
		12: "s u2 c s u1 c u2 s", 14: "s u2 c u2 s u1 c u2 s",
	},
	true: {
		6: "s c s u1 s", 8: "s c s s c s", 10: "s u2 s c s c s",
		12: "s u2 s c s u1 s c s", 14: "s u2 s c s u2 s u1 c s",
	},
}
const VEHICLE := {
	"s": {"kind": "semi", "squares": 3, "diners": 1},
	"u1": {"kind": "ute", "squares": 1, "diners": 1},
	"u2": {"kind": "ute", "squares": 1, "diners": 2},
	"c": {"kind": "caravan", "squares": 2, "diners": 2},
}

# Counts are smoky, hearty, mild, light, out of 12, and get scaled to the crew.
# Day 4 is the extra day (evening 1) or the bonus day (evening 2).
const DAYS := {
	[1, 1]: {
		"weather": "clear", "many": false, "guess": [4, 3, 4, 1], "crowd": [2, 5, 4, 1],
		"radio": "Burn-off smoke's been hanging over the range for a week, and plenty of drivers have had enough of it.\nThe harvest crews knocked off early, and they're coming through starving.",
	},
	[1, 2]: {
		"weather": "storm", "many": true, "guess": [5, 3, 2, 2], "crowd": [6, 2, 3, 1],
		"radio": "Storm's closing in, so a few more drivers want a campfire feed to warm up, and some families have set off early to beat the rain.\nSome of the work crews are sitting it out in town, and it's not really the weather for fresh stuff.",
	},
	[1, 3]: {
		"weather": "hot", "many": false, "guess": [1, 3, 3, 5], "crowd": [1, 2, 4, 5],
		"radio": "What a scorcher. Some of the haulage crews are waiting for it to cool down.\nA few more nans and kids are heading for the coast, after something gentle.",
	},
	[1, 4]: {
		"weather": "clear", "many": false, "guess": [2, 3, 2, 5], "crowd": [1, 4, 2, 5],
		"radio": "The smokehouse festival's wrapped up, and some folks have had their fill.\nA shearing gang's on its way home, and they're ravenous.",
	},
	[2, 1]: {
		"weather": "clear", "many": true, "guess": [4, 2, 4, 2], "crowd": [5, 1, 4, 2],
		"radio": "It's bonfire season, and a few more road-trippers are hankering for that campfire taste.\nSome of the big eaters have stopped at the pub in town.",
	},
	[2, 2]: {
		"weather": "hot", "many": false, "guess": [1, 4, 2, 5], "crowd": [1, 5, 1, 5],
		"radio": "The road gangs are back on the bitumen, and they'll be starving after a long shift.\nSchool's back, so there aren't as many kids in the cars.",
	},
	[2, 3]: {
		"weather": "storm", "many": false, "guess": [4, 3, 4, 1], "crowd": [2, 4, 5, 1],
		"radio": "Rain's washed the smoke out of the valley, and plenty of drivers are glad to see the back of it.\nSome extra hungry crews tonight, and a few more families on the move.",
	},
	[2, 4]: {
		"weather": "clear", "many": false, "guess": [3, 3, 3, 3], "crowd": [4, 2, 4, 2],
		"radio": "The camp ovens are going at the bush festival, and a few more people want some of that smoke.\nThere's less work on, so not as many hungry crews. A few more families about, and it's turned a bit cool for fresh stuff.",
	},
}

# Before evening 1. Six diners, so even six players can serve one each, and nobody smoky or light,
# because the board is parmy and roll and the beef isn't smoked.
const PRACTICE := {
	"weather": "clear", "guess": {"smoky": 0, "hearty": 3, "mild": 3, "light": 0},
	"vehicles": [
		{"kind": "caravan", "squares": 2, "wants": ["mild", "hearty", "mild"], "arrives": 0.0},
		{"kind": "caravan", "squares": 2, "wants": ["hearty", "mild", "hearty"], "arrives": 30.0},
	],
}


static func day(evening: int, day_number: int, players: int) -> Dictionary:
	var data: Dictionary = DAYS[[evening, day_number]]
	var is_first := evening == 1 and day_number == 1
	var diners: int = (FIRST_DAY_DINERS if is_first else DINERS)[players]
	var guess := _scale(data.guess, diners)
	var crowd := _scale(data.crowd, diners)
	_turn_away_surprises(data, guess, crowd)
	return {
		"weather": data.weather,
		"guess": guess,
		"crowd": crowd,
		"vehicles": _vehicles(ARRIVAL_ORDER[data.many][diners], crowd, day_number == 1, evening * 10 + day_number + players * 100),
		"radio": data.radio,
	}


@warning_ignore("integer_division")
static func _scale(counts: Array, diners: int) -> Dictionary:
	var out := {}
	var left := diners
	var remainders: Array = []
	for i in WANTS.size():
		out[WANTS[i]] = counts[i] * diners / TABLE_CROWD
		left -= out[WANTS[i]]
		remainders.append([counts[i] * diners % TABLE_CROWD, i])
	remainders.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	for k in left:
		out[WANTS[remainders[k][1]]] += 1
	return out


# Scaling down can bring in someone neither the forecast nor the radio mentioned. A hearty diner comes instead (R48).
static func _turn_away_surprises(data: Dictionary, guess: Dictionary, crowd: Dictionary) -> void:
	for i in WANTS.size():
		var want: String = WANTS[i]
		var is_on_the_radio: bool = data.guess[i] != data.crowd[i]
		if want != "hearty" and guess[want] == 0 and not is_on_the_radio:
			crowd.hearty += crowd[want]
			crowd[want] = 0


static func _vehicles(order: String, crowd: Dictionary, col_wants_hearty: bool, seed_value: int) -> Array:
	var codes := order.split(" ")
	var seats := _shuffled_seats(crowd, seed_value)
	if col_wants_hearty and seats.has("hearty"):
		seats.erase("hearty")
		seats.push_front("hearty")
	var out: Array = []
	var next_seat := 0
	for i in codes.size():
		var shape: Dictionary = VEHICLE[codes[i]]
		out.append({
			"kind": shape.kind, "squares": shape.squares,
			"wants": seats.slice(next_seat, next_seat + shape.diners),
			"arrives": i * Tuning.ARRIVAL_SECONDS / (codes.size() - 1),
		})
		next_seat += shape.diners
	return out


static func _shuffled_seats(crowd: Dictionary, seed_value: int) -> Array:
	var seats: Array = []
	for want in WANTS:
		for i in crowd[want]:
			seats.append(want)
	var state := seed_value
	for i in range(seats.size() - 1, 0, -1):
		state = (state * 1103515245 + 12345) % 2147483648
		var j := (state >> 8) % (i + 1)
		var swap = seats[i]
		seats[i] = seats[j]
		seats[j] = swap
	return seats
