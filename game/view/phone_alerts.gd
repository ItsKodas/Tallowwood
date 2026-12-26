class_name PhoneAlerts
extends RefCounted

# What's new on my phone: a number for each app that's got something for me, which goes on its tile and, added up, on the
# Phone button. It buzzes once as a number goes up. Research's is the points the stop's been paid since I last had a look
# at it, as long as they're still there to spend.

signal buzzed

# {app: how many}, for those with any.
var numbers := {}
# The points the stop had been paid in all when I last looked at Research.
var _paid := 0
# Nothing's been counted in this game yet, so what's there as I come in doesn't buzz.
var _is_new := true


# Another game.
func forget() -> void:
	numbers = {}
	_paid = 0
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
	var is_more := now.keys().any(func(app): return now[app] > numbers.get(app, 0))
	numbers = now
	if is_more and not _is_new:
		buzzed.emit()
	_is_new = false


# Not once there's nothing left to put them in.
func _points(state: Dictionary) -> int:
	if not Unlocks.is_on(state):
		return 0
	var many := mini(Unlocks.earned(state) - _paid, Unlocks.balance(state))
	return many if many > 0 and Unlocks.NODES.keys().any(func(node): return Unlocks.why_not(state, node, {}) == "") else 0
