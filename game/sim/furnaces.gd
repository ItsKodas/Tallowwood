class_name Furnaces
extends RefCounted

# Furnaces, on the host (see Smelting). One person works at one at a time (state.hands_on, with no piece): they load it, melt it a
# quarter at a time and fill the moulds one at a time. What's in the pot and the moulds is only ever changed here, a step at a
# time, so whoever leaves partway leaves it for anyone to carry on with. Cool bars can be taken by anyone, whoever's working. A
# tool's whoever's put its mould in, however much of the work somebody else does, and anyone else has to mean it to take it.

var _land: WeakRef
# {furnace id: cook clock} of the last quarter melted, or load put in, and the last mould filled at each. By the furnace and not
# who's there, so two people taking turns are no quicker. Only the host's, so neither's saved or sent.
var _melted := {}
var _poured := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func _clock() -> float:
	return _home().state.get("cook_clock", 0.0)


# Why someone can't do anything at it, or "".
func _why_not(name: String, id: int) -> String:
	var home := _home()
	var build: Variant = home.state.builds.get(id)
	return home.why_not_reach(name, build) if Smelting.is_furnace(build) else Homestead.NONSENSE


# The same for the work itself, which only whoever's at it can do.
func _why_not_work(name: String, id: int) -> String:
	var why := _why_not(name, id)
	if why != "":
		return why
	var by := Homestead.hands_on_by(_home().state, id)
	return "" if by == name else Homestead.NONSENSE if by == "" else Smelting.ON_IT % by


func start(name: String, id: int) -> String:
	var why := _why_not(name, id)
	if why != "":
		return why
	var home := _home()
	if home.is_seated(name):
		return Homestead.GET_UP_FIRST
	var by := Homestead.hands_on_by(home.state, id)
	if by not in ["", name]:
		return Smelting.ON_IT % by
	home.take_in_hand(name, id)
	return ""


# Bits or ore for this many bars of one metal, and what melts them, from what they carry and then the storage in reach.
func load_up(name: String, id: int, bars: int, item: String) -> String:
	var why := _why_not_work(name, id)
	if why != "":
		return why
	var home := _home()
	var build: Dictionary = home.state.builds[id]
	if bars < 1 or bars > Smelting.MOST or not Smelting.MAKES.has(item) or not Smelting.pot(build).is_empty():
		return Homestead.NONSENSE
	why = Smelting.why_not_bars(build, item)
	if why != "":
		return why
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(build))
	var takes := Smelting.takes(bars, pockets.count, item)
	if not pockets.take(takes):
		return Carpentry.still_needs(takes, pockets.count)
	pockets.keep()
	_melted[id] = _clock()
	home.set_build(id, {"pot": {"item": item, "bars": bars, "melted": 0}.merged(Smelting.ore_in(takes)), "bars_of": item})
	home.still_at_it(name)
	_tell(name, id, "load", bars)
	return ""


# One of Bert's moulds, with the copper and tin for its tool. It's theirs from here on.
func load_mould(name: String, id: int, mould: String) -> String:
	var why := _why_not_work(name, id)
	if why != "":
		return why
	var home := _home()
	var build: Dictionary = home.state.builds[id]
	if not mould in Things.MOULDS or not Smelting.pot(build).is_empty():
		return Homestead.NONSENSE
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(build))
	why = Smelting.why_not_cast(build, mould, pockets.count)
	if why != "":
		return why
	var takes := Smelting.cast_takes(mould, pockets.count)
	if not pockets.take(takes):
		return Homestead.NONSENSE
	pockets.keep()
	_melted[id] = _clock()
	home.set_build(id, {"pot": {"item": Bronze.rough_of(mould), "bars": 1, "melted": 0, "by": name}.merged(Smelting.ore_in(takes))})
	home.still_at_it(name)
	_tell(name, id, "load", 1)
	return ""


func melt(name: String, id: int) -> String:
	var why := _why_not_work(name, id)
	if why != "":
		return why
	var home := _home()
	var pot := Smelting.pot(home.state.builds[id])
	if pot.is_empty() or pot.melted >= Smelting.QUARTERS or _clock() - _melted.get(id, -INF) < Smelting.MELT_LEAST:
		return Homestead.NONSENSE
	_melted[id] = _clock()
	home.set_build(id, {"pot": pot.merged({"melted": pot.melted + 1}, true)})
	home.still_at_it(name)
	_tell(name, id, "melt", 1)
	return ""


# One mould filled.
func pour(name: String, id: int) -> String:
	var why := _why_not_work(name, id)
	if why != "":
		return why
	var home := _home()
	var build: Dictionary = home.state.builds[id]
	if Smelting.next(build) != "pour" or _clock() - _poured.get(id, -INF) < Smelting.POUR_LEAST:
		return Homestead.NONSENSE
	_poured[id] = _clock()
	var pot := Smelting.pot(build)
	var cool_at := _clock() + Smelting.COOLS
	if Smelting.is_for_tool(build):
		home.set_build(id, {"pot": {}, "casting": {"item": pot.item, "by": pot.by, "at": cool_at}})
		home.still_at_it(name)
		_tell(name, id, "pour", 1, Metals.BARS if Bronze.metal_of(pot.item) == "iron" else Smelting.BARS, home.miners.melted(pot.get("ore", {})))
		return ""
	# Whoever's have gone cool since has been told.
	var whose := Smelting.whose(build)
	for who in whose.keys():
		if whose[who] <= _clock():
			whose.erase(who)
	whose[name] = cool_at
	var ore := Smelting.ore_out(pot)
	var after: Dictionary = pot.merged({"bars": pot.bars - 1, "ore": ore[1]}, true)
	if ore[1].is_empty():
		after.erase("ore")
	home.set_build(id, {
		"pot": after if pot.bars > 1 else {},
		"moulds": Smelting.moulds(build) + [cool_at],
		"cools_for": whose,
	})
	home.still_at_it(name)
	home.today.poured = home.today.get("poured", 0) + 1
	_tell(name, id, "pour", 1, Smelting.bars_of(home.state.builds[id]), home.miners.melted(ore[0]))
	return ""


# As many cool bars as there's room for, and the rest stay in their moulds.
func take(name: String, id: int) -> String:
	var why := _why_not(name, id)
	if why != "":
		return why
	var home := _home()
	var build: Dictionary = home.state.builds[id]
	var cool := Smelting.cool_ones(build, _clock())
	if cool <= 0:
		return Homestead.NONSENSE
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(build))
	var bars := Smelting.bars_of(build)
	var many: int = cool - pockets.give_what_fits({bars: cool}).get(bars, 0)
	if many <= 0:
		return home.no_room()
	pockets.keep()
	# The first poured are the first cool.
	home.set_build(id, {"moulds": Smelting.moulds(build).slice(many)})
	_tell(name, id, "take", many, bars)
	return ""


# The tool broken out of its mould, once it's cool. sure is whether they've been told it's someone else's and want it anyway.
func take_cast(name: String, id: int, sure: bool) -> String:
	var why := _why_not(name, id)
	if why != "":
		return why
	var home := _home()
	var build: Dictionary = home.state.builds[id]
	if not Smelting.is_cast_cool(build, _clock()):
		return Homestead.NONSENSE
	var casting := Smelting.casting(build)
	if casting.by != name and not sure:
		return Smelting.IS_THEIRS % [casting.by, Smelting.tool_word(casting.item)]
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(build))
	if not pockets.give({casting.item: 1}):
		return home.no_room()
	pockets.keep()
	home.set_build(id, {"casting": {}})
	_tell(name, id, "break", 1, casting.item)
	return ""


# from is the ids of whoever dug what was poured.
func _tell(name: String, id: int, did: String, many: int, item := Smelting.BARS, from := []) -> void:
	var home := _home()
	home.change({"do": "furnace", "id": id, "did": did, "by": name, "many": many, "item": item, "at": Plot.middle_of(home.state.builds[id])}.merged({"from": from} if not from.is_empty() else {}))


# Every bar and tool's cool by dawn. The pot stays as it is.
func end_of_day() -> void:
	var home := _home()
	for id in home.state.builds.keys():
		var build: Dictionary = home.state.builds[id]
		if build.what == Smelting.FURNACE and Smelting.cool_ones(build, _clock()) < Smelting.moulds(build).size():
			home.set_build(id, {"moulds": Smelting.moulds(build).map(func(at): return minf(at, _clock())), "cools_for": {}})
		if build.what == Smelting.FURNACE and not Smelting.casting(build).is_empty() and not Smelting.is_cast_cool(build, _clock()):
			home.set_build(id, {"casting": Smelting.casting(build).merged({"at": _clock()}, true)})
