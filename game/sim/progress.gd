class_name Progress
extends RefCounted

# The host's side of Unlocks: sends today's deeds about every 5 seconds, folds them in each morning, and opens what
# they've earned. Land without state.open (tests, and land made by hand) has everything open, and this does nothing.

const SEND_SECONDS := 5.0

var _land: WeakRef
var _until := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func step(seconds: float) -> void:
	_until -= seconds
	if _until > 0.0:
		return
	_until = SEND_SECONDS
	send()


# Today's so far, whole, to everyone, and whatever it opens.
func send() -> void:
	var home := _home()
	if not Unlocks.is_on(home.state):
		return
	var now := Unlocks.of_today(home.today)
	if now != home.state.get("deeds_today", {}):
		home.change({"do": "deeds", "today": now})
	check()


# At the end of the day, before today's cleared.
func fold() -> void:
	var home := _home()
	if not Unlocks.is_on(home.state):
		return
	home.change({"do": "deeds", "today": Unlocks.of_today(home.today)})
	home.change({"do": "deeds", "deeds": Unlocks.folded(home.state), "today": {}})
	check()


func check() -> void:
	var home := _home()
	var opened := Unlocks.newly_open(home.state)
	if not opened.is_empty():
		home.change({"do": "unlock"}.merged(opened))


# The console's unlock: everything, in the last chapter, with nobody told of each.
func open_all() -> void:
	var home := _home()
	home.change({"do": "unlock", "open": Unlocks.THINGS.keys(), "news": [], "chapter": Unlocks.CHAPTERS.size(), "from": int(home.state.get("chapter", 1))})
