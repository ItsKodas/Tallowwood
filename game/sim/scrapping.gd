class_name Scrapping
extends RefCounted

# Scrap bays, on the host: drivers leaving old copper and pewter on them, and people taking it apart (see Scrap). Who's on which piece is in
# state.hands_on. A piece only ever goes as its bits are given, so one left half done, for whatever reason, is still all there.

var _land: WeakRef
var _luck := RandomNumberGenerator.new()
# {name: cook clock} of when each person started on the piece they're on. Only the host's, so it isn't saved or sent.
var _started := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_luck.randomize()


func _home() -> Homestead:
	return _land.get_ref()


# A driver who stopped is off back to their car, and may leave a piece at a bay, of each metal the stop's got to: a scrap bay needs
# Copper, and tin comes with it. Iron comes once there's been some home from the mine.
func leave(id: int, vehicle_kind: String) -> void:
	for what: String in Scrap.whats(_home().state):
		if _luck.randf() < Scrap.LEAVES:
			put(id, vehicle_kind, what)


# They leave one, if there's a bay and room in the day. It goes on the bay with the least on it. Whether they did.
func put(id: int, vehicle_kind: String, what := Scrap.BITS) -> bool:
	var home := _home()
	var state := home.state
	# One about to be moved is let go empty, or the move could never be finished.
	var bays: Array = state.builds.keys().filter(func(bay): return Scrap.is_bay(state.builds[bay]) and not Shifts.is_moving(state, bay) \
		and Homestead.carried_by(state, bay) == "")
	if bays.is_empty():
		return false
	var piece := Scrap.draw(Scrap.room(state, what), vehicle_kind, _luck, what)
	if piece.is_empty():
		return false
	var emptiest: int = bays[0]
	for bay: int in bays:
		if Scrap.on(state.builds[bay]).size() < Scrap.on(state.builds[emptiest]).size():
			emptiest = bay
	var build: Dictionary = state.builds[emptiest]
	var n: int = build.get("scrap_n", 0) + 1
	piece.merge({"n": n, "from": Scrap.off(state, id, vehicle_kind)})
	var came := {}
	for one: String in Scrap.COUNTS:
		came[one] = Scrap.came(state, one)
	var is_first: bool = came.values().all(func(many): return many == 0)
	came[what] += piece.bits
	home.set_build(emptiest, {"scrap": Scrap.on(build) + [piece], "scrap_n": n})
	# Only the day's first is news.
	home.change({"do": "scrap_left", "id": emptiest, "kind": piece.kind, "from": piece.from, "at": Plot.middle_of(build), "came": came[Scrap.BITS], "tin": came[Bronze.TIN], "iron": came[Metals.BITS], "is_first": is_first})
	return true


# Starts on the first piece nobody's on.
func start(name: String, id: int) -> String:
	var home := _home()
	var bay: Variant = home.state.builds.get(id)
	if not Scrap.is_bay(bay):
		return Homestead.NONSENSE
	var off := home.why_not_reach(name, bay)
	if off != "":
		return off
	if home.is_seated(name):
		return Homestead.GET_UP_FIRST
	var why := Scrap.why_not(home.state, id, name)
	if why != "":
		return why
	for piece: Dictionary in Scrap.on(bay):
		if Homestead.hands_on_by(home.state, id, piece.n) in ["", name]:
			_started[name] = home.state.get("cook_clock", 0.0)
			home.take_in_hand(name, id, piece.n)
			break
	return ""


# They've got through a part of the piece they're on, so they haven't wandered off. See Homestead.take_in_hand.
func keep_on(name: String, id: int) -> String:
	var home := _home()
	if home.state.get("hands_on", {}).get(name, {}).get("id", 0) == id:
		home.still_at_it(name)
	return ""


# All apart: the bits go into my hands, or the storage in reach when they're full, and the piece goes.
func done(name: String, id: int, n: int) -> String:
	var home := _home()
	var state := home.state
	var bay: Variant = state.builds.get(id)
	if not Scrap.is_bay(bay):
		return Homestead.NONSENSE
	var piece := Scrap.piece(bay, n)
	var by := Homestead.hands_on_by(state, id, n)
	if by != name:
		return Homestead.NONSENSE if by == "" or piece.is_empty() else Scrap.ON_IT % by
	var off := home.why_not_reach(name, bay)
	if off != "":
		return off
	if piece.is_empty() or state.get("cook_clock", 0.0) - float(_started.get(name, INF)) < Scrap.LEAST:
		return Homestead.NONSENSE
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(bay))
	var gives := Scrap.of(piece.kind)
	if not pockets.give({gives: piece.bits}):
		home.still_at_it(name)
		return home.no_room()
	pockets.keep()
	home.set_build(id, {"scrap": Scrap.on(bay).filter(func(one): return one.n != n)})
	# The deeds count copper.
	if gives == Scrap.BITS:
		home.today.scrapped = home.today.get("scrapped", 0) + piece.bits
	_started.erase(name)
	home.put_out_of_hand(name)
	home.change({"do": "scrapped", "id": id, "n": n, "by": name, "item": gives, "many": piece.bits, "at": Plot.middle_of(bay)})
	return ""
