class_name Evenings
extends RefCounted

const WANTS := ["smoky", "hearty", "mild", "light"]
const FIVE_PLAYER_CROWD := 12
const ARRIVAL_ORDER := {
	false: {
		2: "s u2 c u1", 3: "s c u2 s c", 4: "s u2 c s u2 c",
		5: "s u2 c s u1 c u2 s", 6: "s u2 c u2 s u1 c u2 s",
	},
	true: {
		2: "s c s u1 s", 3: "s c s s c s", 4: "s u2 s c s c s",
		5: "s u2 s c s u1 s c s", 6: "s u2 s c s u2 s u1 c s",
	},
}
const VEHICLE := {
	"s": {"kind": "semi", "squares": 3, "diners": 1},
	"u1": {"kind": "ute", "squares": 1, "diners": 1},
	"u2": {"kind": "ute", "squares": 1, "diners": 2},
	"c": {"kind": "caravan", "squares": 2, "diners": 2},
}

# Counts are smoky, hearty, mild, light. Day 4 is the extra day (evening 1) or the bonus day (evening 2).
const DAYS := {
	[1, 1]: {
		"weather": "clear", "many": false, "guess": [4, 3, 4, 1], "crowd": [2, 5, 4, 1],
		"radio": "Burn-off smoke's still hanging over the range, so a lot fewer punters are after anything smoky tonight.\nAnd a lot more harvest crews are heading home starving.",
	},
	[1, 2]: {
		"weather": "storm", "many": true, "guess": [5, 3, 2, 2], "crowd": [6, 2, 3, 1],
		"radio": "Storm's closing in, and a few more drivers are chasing a campfire smell to warm up, plus a few more families on the road.\nA few fewer hungry crews tonight, and a few fewer after anything fresh.",
	},
	[1, 3]: {
		"weather": "hot", "many": false, "guess": [1, 3, 3, 5], "crowd": [1, 2, 4, 5],
		"radio": "What a scorcher. A few fewer hungry haulage crews on the road, and a few more nans and kids heading for the coast, wanting something gentle.",
	},
	[1, 4]: {
		"weather": "clear", "many": false, "guess": [2, 3, 2, 5], "crowd": [1, 4, 2, 5],
		"radio": "The smokehouse festival's wrapped up, so a few fewer folks are chasing smoke.\nA few more shearing gangs are heading home ravenous.",
	},
	[2, 1]: {
		"weather": "clear", "many": true, "guess": [4, 2, 4, 2], "crowd": [5, 1, 4, 2],
		"radio": "Bonfire season has a few more road-trippers hankering for a campfire taste.\nA few fewer hungry types about, with some off to the pub dinner in town.",
	},
	[2, 2]: {
		"weather": "hot", "many": false, "guess": [1, 4, 2, 5], "crowd": [1, 5, 1, 5],
		"radio": "The road gangs are back on the bitumen, a few more of them starving after a long shift.\nSchool's back, so a few fewer kids in the cars.",
	},
	[2, 3]: {
		"weather": "storm", "many": false, "guess": [4, 3, 4, 1], "crowd": [2, 4, 5, 1],
		"radio": "Rain's washed the smoke haze out of the valley, so a lot fewer are chasing it tonight.\nA few more want a proper feed, and a few more families are on the move.",
	},
	[2, 4]: {
		"weather": "clear", "many": false, "guess": [3, 3, 3, 3], "crowd": [4, 2, 4, 2],
		"radio": "Camp-oven smoke from the bush festival has a few more wanting some.\nA few fewer hungry workers about, a few more families, and a few fewer after anything fresh.",
	},
}


static func day(evening: int, day_number: int, players: int) -> Dictionary:
	var data: Dictionary = DAYS[[evening, day_number]]
	var crowd := _scale(data.crowd, players)
	return {
		"weather": data.weather,
		"guess": _scale(data.guess, players),
		"crowd": crowd,
		"vehicles": _vehicles(data.many, players, crowd, day_number == 1, evening * 10 + day_number),
		"radio": data.radio,
	}


@warning_ignore("integer_division")
static func _scale(counts: Array, players: int) -> Dictionary:
	var diners := players * 2 + 2
	var out := {}
	var left := diners
	var remainders: Array = []
	for i in WANTS.size():
		out[WANTS[i]] = counts[i] * diners / FIVE_PLAYER_CROWD
		left -= out[WANTS[i]]
		remainders.append([counts[i] * diners % FIVE_PLAYER_CROWD, i])
	remainders.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	for k in left:
		out[WANTS[remainders[k][1]]] += 1
	return out


static func _vehicles(many: bool, players: int, crowd: Dictionary, col_wants_hearty: bool, seed_value: int) -> Array:
	var codes: PackedStringArray = ARRIVAL_ORDER[many][players].split(" ")
	var seats := _shuffled_seats(crowd, seed_value + players * 100)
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
