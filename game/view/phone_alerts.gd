class_name PhoneAlerts
extends RefCounted

# What's new on my phone: a number for each app that's got something for me, which goes on its tile and, added up, on the
# Phone button. It buzzes once when there's more. Research's is the points the stop's been paid since I last had a look
# at it, as long as they're still there to spend. Farming's is how many kinds of seed are running low (SeedOrders), till somebody orders
# them, or till morning if I say not today, which only quietens mine.

signal buzzed
# I've said not today, so it's to be counted again.
signal quietened

# {app: how many}, for those with any.
var numbers := {}
# The points the stop had been paid in all when I last looked at Research.
var _paid := 0
# And when I last counted: only being paid more buzzes, not a friend taking some back out.
var _was_paid := 0
# {seed: the day I was last told it's low}, so each buzzes once, and again in the morning after a day I said not today.
var _told := {}
# No more than one buzz about seeds in this long, however many kinds a friend's setting up a field with.
const SEEDS_BUZZ_EVERY := 180000
# When it last buzzed about them, in ms, or -1.
var _buzzed_at := -1
# The day I said not today, or 0.
var _quiet_on := 0
# Nothing's been counted in this game yet, so what's there as I come in doesn't buzz.
var _is_new := true


# Another game.
func forget() -> void:
	numbers = {}
	_paid = 0
	_was_paid = 0
	_told = {}
	_quiet_on = 0
	_buzzed_at = -1
	_is_new = true


func total() -> int:
	return numbers.values().reduce(func(sum, many): return sum + many, 0)


# Counts them again. looking_at is the app I've got open, or "", which has nothing new in it for me.
func count(state: Dictionary, looking_at: String) -> void:
	var now := {}
	if looking_at == PhonePanel.TREE:
		_paid = Unlocks.earned(state)
	var points := _points(state)
	if points > 0:
		now[PhonePanel.TREE] = points
	var paid := Unlocks.earned(state)
	var is_more: bool = points > 0 and paid > _was_paid
	_was_paid = paid
	var low := seeds_low(state)
	if not low.is_empty():
		now[PhonePanel.FARMING] = low.size()
	if _tell(low, int(state.get("day", 1))) and looking_at != PhonePanel.FARMING and not _is_new and (_buzzed_at < 0 or Time.get_ticks_msec() - _buzzed_at >= SEEDS_BUZZ_EVERY):
		_buzzed_at = Time.get_ticks_msec()
		is_more = true
	numbers = now
	if is_more and not _is_new:
		buzzed.emit()
	_is_new = false


# Which seeds I'm to be told are low.
func seeds_low(state: Dictionary) -> Dictionary:
	return {} if _quiet_on == state.get("day", 1) else state.get("seeds_low", {})


func not_today(state: Dictionary) -> void:
	_quiet_on = int(state.get("day", 1))
	quietened.emit()


# Whether any of these are news to me, and they aren't from now on.
func _tell(low: Dictionary, today: int) -> bool:
	var is_news := false
	for seed: String in low:
		is_news = is_news or not _told.has(seed) or _told[seed] == _quiet_on
		_told[seed] = today
	# One that's been bought is news again another day.
	for seed: String in _told.keys():
		if not low.has(seed) and _told[seed] != today and _told[seed] != _quiet_on:
			_told.erase(seed)
	return is_news


# Not once there's nothing left to put them in.
func _points(state: Dictionary) -> int:
	if not Unlocks.is_on(state):
		return 0
	var many := mini(Unlocks.earned(state) - _paid, Unlocks.balance(state))
	return many if many > 0 and Unlocks.NODES.keys().any(func(node): return Unlocks.why_not(state, node, {}) == "") else 0
