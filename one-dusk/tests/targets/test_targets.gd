# The targets that take too long to check with the other tests. Exits with 1 if one gets worse:
#   godot_console --headless --path one-dusk -s tests/run.gd -- res://tests/targets 400
# The numbers come from a few runs that are the same every time. tools/bot_evening.gd measures more of them.

const RUNS := 4
const MOST_UNFED := 3.0
const COOK_MOST_BUSY := 80
const LEAST_A_CHOICE_IS_WORTH := 10.0

# Targets this build misses, with what's measured here. The targets haven't moved.
const KNOWN_UNFED := {"a day": 4.04}
const KNOWN_BUSY := {}
const KNOWN_CHEAP := {"plain cook": 6.0, "plain fire": 4.0, "radio": 7.1}

static var _normal: Array[Dictionary] = []


func normal() -> Array[Dictionary]:
	if _normal.is_empty():
		_normal = BotEvening.uneven_days(5, RUNS)
	return _normal

func test_half_speed(t):
	var days := BotEvening.uneven_days(5, RUNS, {"slowness": 2.0})
	var unfed: float = snappedf(days.map(BotEvening.unfed).reduce(func(a, b): return a + b, 0.0) / days.size(), 0.01)
	t.eq(KnownMisses.surprises({"a day": unfed} if unfed > MOST_UNFED else {}, KNOWN_UNFED), [], "unfed")
	var busy := {}
	for player in days[0].crew:
		if days[0].crew[player].badge == "cook":
			for part in ["prep", "dusk"]:
				var share := ceili(100.0 * (1.0 - BotEvening.waiting_share(days, player, part)))
				if share > COOK_MOST_BUSY:
					busy[part] = share
	t.eq(KnownMisses.surprises(busy, KNOWN_BUSY), [], "the Cook is too busy")

# What each job's choices and the radio are worth, as a percentage of the takings.
func test_choices_are_worth_making(t):
	var worth := {}
	for job in BotEvening.JOBS:
		worth["plain " + job] = -BotEvening.change(BotEvening.uneven_days(5, RUNS, {"plain": job}), normal()).percent
	worth["radio"] = -BotEvening.change_from_ignoring_the_radio(BotEvening.uneven_days(5, RUNS, {"ignores_radio": true}), normal()).percent
	var cheap := {}
	for choice in worth:
		if worth[choice] < LEAST_A_CHOICE_IS_WORTH:
			cheap[choice] = snappedf(worth[choice], 0.1)
	t.eq(KnownMisses.surprises(cheap, KNOWN_CHEAP, true), [], "choices that cost too little to get wrong")
