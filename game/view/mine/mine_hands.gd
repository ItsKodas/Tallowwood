class_name MineHands
extends RefCounted

# What my hands can do in the mine, as TownHands is for town. Hands stands down away from the stop, so Main sends the F key and the
# mouse button here instead, except with the Off hand picked, when a click's for my light. The hint, F and a click all go by target(), so
# they always agree. F, a click, or Use ahead does the next thing there is to do at the deposit I'm facing: held down, the pickaxe
# keeps swinging, though one that's too soft for the rock only bounces off. With the mouse on any other rock it's that a click digs, and F takes down a lantern if one's more in front of me than
# the deposit is (see DigHands). Then the hint has both.

# F or a click at a deposit whose wedges can be set or struck: Main opens its strip.
signal wedges_asked(first: Vector2i)
# F or a click at the ore cart: Main asks where to, or goes.
signal ride_asked(from: Vector2i)
# Why something can't be done, for the news.
signal said(text: String)
# Good news.
signal cheered(text: String)
# A swing of mine's landed on a tile of rock, or bounced off one that's too hard: {"cell", "side"}, as DigHands has it.
signal struck(what: Dictionary, is_hard: bool)
# What the host's just put in my hands out of a deposit, and where it was.
signal got(gives: Dictionary, at: Vector2, grade: int)

const HOP_IN := "Hop in, to go home"
const NEEDS_PICKAXE := "You need your pickaxe"
const CLICK_TO := "Click to %s"
const LIGHT_LAMP := "Light the lamp"
const LIGHT_LANTERN := "Light the lantern"
const LOOK_IN_CART := "Take the ore out of the cart"
# What to do about it, for whoever's only got copper: while the way in's shut, and once it's open.
const ON_HOOK := "%s's pickaxe is on the hook by the mouth. You can borrow it."
const ASK_FRIEND := "%s can crack it with bronze, then you can help."
const NEXT_IS := "The Taxi page on your phone says what's next."
const NEEDS_BETTER := {Picks.BRONZE: "You'll need a bronze pickaxe to dig in here.", Picks.IRON: "You'll need an iron pickaxe to dig any deeper. The Taxi page on your phone says what's next."}
const USE_BETTER := "Your %s one will do it."
const STONE_LOST := "No room for all the stone, so some's lost."
# How near the mouse has to be to something up off the ground to be on it, in tiles.
const ON_IT := 0.45
const CLOSER := "Get closer"
const HANG_CLOSER := "Get closer to hang it there"
const LIGHT_ON := "Turn your light on to find its crack"
const SWEEP := "Run your light along the %s to find its crack"
const ORES := {Deposits.COPPER: "copper", Deposits.IRON: "iron", Deposits.EGG: "thunder egg"}
const THE_REST := "Run your light along the rest of its crack"
const SET_WEDGES := "Set the wedges"
const STRIKE_THEM := "Strike the wedges"
const COLLECT_IT := "Collect it"
const ENOUGH := "You've got your %d of %s for today. %s"
const FOR_OTHERS := "This one's for the others."
const TOMORROW := "There's more tomorrow."
const NO_ROOM := "No room for %s. %s yours when you've got space."
const HERE_IT_IS := "There's room now: you've got the %s you were owed."
# How many cracks I've to find before I'm not told how any more.
const LEARNS_IN := 2
# How much being further off counts, against being further round from the way I face, in picking which one I mean: radians a tile.
const FAR_COUNTS := 0.25
# Where the mouse is taken to be while a key's digging, wherever it really is.
const KEYED := Vector2(-1000.0, -1000.0)

static var _learnt := 0

# Where a spot in the window is in the mine's own cells, on the rock if that's in the way, or null with the mouse on something else. See
# MineLook.under.
var rock_under: Callable
# The line from a spot in the window into the mine, as PixelScreen.line_through has it, for what's up off the ground.
var line_under: Callable
var dig: DigHands
var _folks: Folks
# Whether the mouse button's down on the mine, and where the mouse is.
var _is_pressed := false
var _pointer := Vector2.ZERO
# The deposit I'm at, by its first tile, as F and a click would have it, or NOWHERE. Looked at once a frame.
var _first := Mine.NOWHERE
# A swing of my pickaxe, from 1 to 0, at which deposit, and whether it's landed.
var _swing := 0.0
var _swings_at := Mine.NOWHERE
var _has_hit := false
# Whether the button went down on rock, so that holding it digs, and which tile this swing's at, or {} for a deposit.
var _digs := false
# Whether I've been told there's a lantern on it, since the button went down.
var _has_told := false
var _digs_at := {}
# My pickaxe has bounced off since the button or key went down, so it doesn't go on and on.
var _has_bounced := false
# Which way I faced as a key was held down to dig ahead of me, or null.
var _key_way: Variant = null
# Whether F went down on nothing it could use, so holding it digs, or else the deposit it went down on to swing at, or NOWHERE. It's for nothing else
# till it's let go.
var _f_digs := false
var _f_first := Mine.NOWHERE
# F's been pressed for one swing, however quickly it's let go.
var _wants_one := false
# Whether I'm turning the old wheel: "click" or "f" for what's held down, or "", and how long till my next push.
var _turns_by := ""
var _until_push := 0.0
# What I'm owed, as I last looked, and which day I was last told I'd had enough of each ore.
var _owed := {}
# The landing I'd build, and what that was worked out from: see _landing.
var _landing_is := {}
var _landing_for := []
var _owed_eggs := []
var _told_on := {}


func _init(folks: Folks) -> void:
	_folks = folks
	dig = DigHands.new(folks)


# Whether I'm in the mine, so that any of this is for me.
func is_in() -> bool:
	return Session.is_in() and _folks.place == Mine.IN_MINE and Homestead.where_of(Session.state, Session.me) == Mine.IN_MINE


# What F does now: {"cab": true} to hop in and go home, {"first": which deposit}, {"lantern": which to light or take down}, one of
# {"lamp"}, {"cart"} and {"hook"} for what's in the yard, {"ride"} for the ore cart, {"bench"} to sit down and {"wheel"} for the old winding wheel, or {} for
# nothing, as there is while I'm sitting.
func target() -> Dictionary:
	if not is_in() or _folks.is_seated():
		return {}
	if can_hop_in():
		return {"cab": true}
	var best := pick(_folks.spot, _folks.facing)
	for other: Dictionary in [dig.lantern_ahead(), _thing_ahead()]:
		if not other.is_empty() and other.score < best.get("score", INF):
			best = other
	return best


# What there is to use near a spot that isn't rock, by where each is: {"lamp", "cart", "hook", "ride", "bench" or "wheel": where it is up off the ground}.
static func things(state: Dictionary, me: String, spot: Vector2) -> Dictionary:
	var out := {}
	var mine: Dictionary = state.get("mine", {})
	if not mine.get("lamp", false):
		out.lamp = Vector3(Mine.MOUTH_LAMP.x, MineLook.LAMP_HIGH, Mine.MOUTH_LAMP.y)
	if not mine.get("has_cart", false):
		var cart := Rect2(Mine.CART).get_center()
		out.cart = Vector3(cart.x, 0.4, cart.y)
	if CrewHook.does(state, me) != "":
		out.hook = Vector3(CrewHook.AT.x, CrewHook.HIGH, CrewHook.AT.y)
	var stop := Landings.at(state, spot, Landings.WAITS_FOR) if MineState.is_open(state) else Mine.NOWHERE
	if stop != Mine.NOWHERE:
		var ride := Landings.cart_at(state, stop)
		out.ride = Vector3(ride.x, 0.5, ride.y)
	var seats := Landings.bench_by(state, spot, Landings.SITS_WITHIN + ON_IT)
	if seats != Mine.NOWHERE:
		var bench := Landings.bench_at(state, seats).get_center()
		out.bench = Vector3(bench.x, Landings.SEAT_HIGH, bench.y)
	var winding := Winding.of(state)
	if winding.has("at") and not Winding.is_done(winding) and Plot.far_from(spot, Winding.shaft_of(winding.at)) < Landings.WAITS_FOR:
		var middle := Winding.middle_of(winding.at)
		out.wheel = Vector3(middle.x, LandingLook.AXLE_HIGH, middle.y)
	return out


# The one of those in reach that's most in front of me: {which: true, "score"}, or {}.
func _thing_ahead() -> Dictionary:
	var best := {}
	var all := things(Session.state, Session.me, _folks.spot)
	for which: String in all:
		var at := Vector2(all[which].x, all[which].z)
		var its_score := score(_folks.spot, _folks.facing, at)
		if _is_in_reach(which, at) and its_score < best.get("score", INF) \
				and (at.distance_to(_folks.spot) < DigHands.BY_ME or rad_to_deg(absf(angle_difference(_folks.facing, (at - _folks.spot).angle()))) < DigHands.TAKES_WITHIN):
			best = {which: true, "score": its_score}
	return best


func _is_in_reach(which: String, at: Vector2) -> bool:
	if which == "ride":
		return at.distance_to(_folks.spot) <= Landings.GETS_IN
	if which == "wheel":
		return Winding.can_push(Session.state, _folks.spot)
	if which == "bench":
		return Landings.bench_by(Session.state, _folks.spot) != Mine.NOWHERE
	return Plot.far_from(_folks.spot, Mine.CART) <= Digging.DIGS_WITHIN if which == "cart" else at.distance_to(_folks.spot) <= Homestead.REACH


# The one the mouse is on, {which: true} as target has them, or a dark lantern, or {}.
func _on_thing() -> Dictionary:
	var line: Variant = line_under.call(_pointer) if line_under.is_valid() else null
	if line == null:
		return {}
	var all := things(Session.state, Session.me, _folks.spot)
	for which: String in all:
		if _is_on(line, all[which], ON_IT * (1.8 if which in ["cart", "wheel", "bench"] else 1.4 if which == "ride" else 1.0)):
			return {which: true}
	var lanterns := Lanterns.all(Session.state)
	for cell in Lanterns.around(Session.state, _folks.spot, Homestead.REACH + 2.0):
		var at := Lanterns.spot_of(cell, lanterns[cell])
		if not Lanterns.is_lit(lanterns[cell]) and _is_on(line, Vector3(at.x, 0.2 if lanterns[cell] % Lanterns.DARK == Lanterns.STANDS else LanternLook.HANGS_AT + 0.25, at.y), ON_IT):
			return {"lantern": cell}
	return {}


# Whether one of those, as _on_thing gives it, is near enough to use.
func _is_thing_near(thing: Dictionary) -> bool:
	if thing.has("lantern"):
		return dig.is_in_reach(thing.lantern)
	var which: String = thing.keys()[0]
	var at: Vector3 = things(Session.state, Session.me, _folks.spot)[which]
	return _is_in_reach(which, Vector2(at.x, at.z))


# Whether the mouse is on the crew's hook, with nothing on it for me.
func _is_on_hook() -> bool:
	var line: Variant = line_under.call(_pointer) if line_under.is_valid() else null
	return line != null and _is_on(line, Vector3(CrewHook.AT.x, CrewHook.HIGH, CrewHook.AT.y), ON_IT)


static func _is_on(line: Array, at: Vector3, within: float) -> bool:
	var towards: Vector3 = line[1].normalized()
	var to: Vector3 = at - line[0]
	return (to - towards * to.dot(towards)).length() < within


# What using one of them does, for the hint, or "" for a deposit.
func _thing_words(now: Dictionary) -> String:
	if now.has("lantern"):
		return DigHands.TAKE_IT if Lanterns.is_lit(Lanterns.all(Session.state).get(now.lantern, Lanterns.STANDS)) else LIGHT_LANTERN
	if now.has("hook"):
		return CrewHook.words(Session.state, Session.me)
	if now.has("ride"):
		return _ride_words()
	if now.has("wheel"):
		return Winding.TURN_IT
	if now.has("bench"):
		return Landings.SIT_DOWN
	return LIGHT_LAMP if now.has("lamp") else LOOK_IN_CART if now.has("cart") else ""


# Whether it's the ore cart, and I'm in it already.
func _is_waiting(now: Dictionary) -> bool:
	return now.has("ride") and Session.me in Session.state.mine.ride.get(Landings.at(Session.state, _folks.spot), {}).get("by", [])


# What getting in the cart by me does.
func _ride_words() -> String:
	var state := Session.state
	var from := Landings.at(state, _folks.spot)
	var ride: Dictionary = state.mine.ride.get(from, {})
	if not ride.is_empty():
		return Landings.HOP_IN % [TownWords.names(ride.by), Landings.called(state, ride.to)]
	var stops := Landings.stops(state)
	if stops.size() < 2:
		return Landings.LOOKS
	return Landings.RIDES % Landings.called(state, stops[0] if from == stops[1] else stops[1]) if stops.size() == 2 and not CartPanel.can_send(state, from) else Landings.RIDE_TO


# Uses it. Whether it was one of them.
func _use_thing(now: Dictionary) -> bool:
	if now.has("lantern"):
		Session.ask("lantern_take" if Lanterns.is_lit(Lanterns.all(Session.state).get(now.lantern, Lanterns.STANDS)) else "lantern_light", {"cell": now.lantern})
	elif now.has("hook"):
		Session.ask({CrewHook.GIVES_BACK: "hook_put", CrewHook.LEAVES: "hook_leave", CrewHook.TAKES: "hook_have"}.get(CrewHook.does(Session.state, Session.me), "hook_take"))
	elif now.has("lamp"):
		Session.ask("lamp_light")
	elif now.has("cart"):
		Session.ask("cart_take")
	elif now.has("ride"):
		ride_asked.emit(Landings.at(Session.state, _folks.spot))
	elif now.has("bench"):
		_sit_down()
	elif now.has("wheel"):
		# Whichever's down, for as long as it is.
		_turns_by = "click" if _is_pressed else "f"
		_until_push = 0.0
	else:
		return false
	return true


# On the bench by me, on the end that's nearer.
func _sit_down() -> void:
	var stop := Landings.bench_by(Session.state, _folks.spot)
	var far := func(place: int) -> float: return Landings.seat(Session.state, stop, place).at.distance_to(_folks.spot)
	Session.ask("bench_sit", {"stop": stop, "place": 0 if far.call(0) <= far.call(1) else 1})


# Whether I've any pickaxe in my hands, and whether that gets anywhere with a tile of rock.
func _has_pick() -> bool:
	return Things.kind_of(_folks.held) == Things.PICKAXE


func _clears(cell: Vector2i) -> bool:
	return Picks.share_at(Session.state, Session.me, _folks.held, cell) > 0


# That a tile's too hard for what's in my hands, and what to do about that.
static func too_soft(state: Dictionary, me: String, held: String, cell: Vector2i) -> String:
	var wants := Picks.BRONZE if Mine.is_fallen(cell) else Picks.wanted(Mine.layer(cell))
	var on_hook := CrewHook.whose(state)
	var loan := CrewHook.loan(state)
	var more: String = NEEDS_BETTER[wants]
	if Picks.own(state.people[me]) >= wants:
		more = USE_BETTER % Picks.METALS[Picks.own(state.people[me])]
	elif on_hook != "" and Picks.own(state.people[on_hook]) >= wants:
		more = ON_HOOK % on_hook
	elif not loan.is_empty() and loan.by != me and Picks.own(state.people.get(loan.of, {})) >= wants:
		more = CrewHook.LENT % loan.by
	elif not MineState.is_open(state):
		var friends: Array = state.people.keys().filter(func(name: String) -> bool:
			return name != me and Homestead.where_of(state, name) == Mine.IN_MINE and Picks.best(state, name) >= Picks.BRONZE)
		more = NEXT_IS if friends.is_empty() else ASK_FRIEND % friends[0]
	return "%s %s" % [Digging.TOO_SOFT % Picks.METALS[maxi(Picks.in_hand(state, me, held), Picks.COPPER)], more]


# The deposit I'm at, or NOWHERE. A lantern that's more in front of me has F, but a click's still for the deposit.
func _at_first() -> Vector2i:
	return pick(_folks.spot, _folks.facing).get("first", Mine.NOWHERE) if _is_pressed and not can_hop_in() else target().get("first", Mine.NOWHERE)


# Whether F hops me into the cab in the yard.
func can_hop_in() -> bool:
	return is_in() and Taxi.by_the_rank(Session.state, Session.me, _folks.spot)


# The deposit there is to work at for someone standing at spot, in the mine's own cells, facing that way: the one in reach that's most in
# front of them, as {"first", "score"}, or {}.
static func pick(spot: Vector2, facing := 0.0, reach := Homestead.REACH) -> Dictionary:
	var best := {}
	for first in Mine.deposits_by(spot, reach):
		var way: Variant = Mine.way_to_deposit(spot, first)
		if way == null or Mine.far_from_deposit(spot, first) > reach:
			continue
		var its_score := score(spot, facing, way)
		if its_score < best.get("score", INF):
			best = {"first": first, "score": its_score}
	return best


# One my light could find some of the crack of from here, further off than I can reach, or NOWHERE.
func _one_ahead() -> Vector2i:
	var first: Vector2i = pick(_folks.spot, _folks.facing, Splitting.LIT_WITHIN).get("first", Mine.NOWHERE)
	return first if first != Mine.NOWHERE and Splitting.stage(Splitting.at(Session.state, first), Splitting.shape(Session.state, first)) == Splitting.READ else Mine.NOWHERE


# How far something is from being right in front of someone. The least is what they mean.
static func score(spot: Vector2, facing: float, at: Vector2) -> float:
	return absf(angle_difference(facing, (at - spot).angle())) + spot.distance_to(at) * FAR_COUNTS


# {name: {"at", "facing"}} for everyone who's here, as they're drawn, for WedgeStrip.
func people() -> Dictionary:
	var out := {}
	for name: String in _folks.places():
		out[name] = {"at": _folks.spot_of(name), "facing": _folks.facing if name == Session.me else _folks.person_of(name).aim()}
	return out


# That I can't have any more today.
static func had_enough(kind := Deposits.COPPER) -> String:
	var here := Session.people_here().filter(func(name): return Homestead.where_of(Session.state, name) == Mine.IN_MINE)
	return ENOUGH % [MineState.A_DAY, Deposits.METALS[kind], FOR_OTHERS if here.size() > 1 else TOMORROW]


func _work() -> Dictionary:
	return Splitting.at(Session.state, _first)


func _stage() -> String:
	return Splitting.stage(_work(), Splitting.shape(Session.state, _first)) if _first != Mine.NOWHERE else ""


# The middle of a deposit, on the ground.
static func middle_of(first: Vector2i) -> Vector2:
	return Rect2(Deposits.tiles(first, Mine.kind(first))).get_center()


# The line above the hotbar, or [].
func hint() -> Array:
	if _folks.is_seated():
		return [{"words": "Walk to get up"}]
	var now := target()
	if now.has("cab"):
		return [Keys.part("use_facing"), {"words": HOP_IN}]
	_look(now.get("first", Mine.NOWHERE))
	var by_f := _f_hint(now)
	var on := _on_thing()
	if not on.is_empty() and _is_thing_near(on):
		if _is_waiting(on):
			return [{"words": Landings.WAITING}]
		# What the mouse is right on is what a click's for. F does the same thing or another.
		var clicks := [{"words": Winding.TURN_IT if on.has("wheel") else CLICK_TO % _thing_words(on).left(1).to_lower() + _thing_words(on).substr(1)}]
		var is_same: bool = now.has(on.keys()[0]) and now.get("lantern") == on.get("lantern")
		return clicks if is_same or by_f.is_empty() or not by_f[0].has("key") else clicks + by_f
	var by_click := _click_hint()
	if by_click.is_empty():
		return by_f
	if by_click[0].words == DigHands.TAKE_FIRST:
		# What F does says it already.
		return [Keys.part("use_facing")] + by_click if now.has("lantern") else by_click
	# Both, if there's a key to press for the other. Anything else it has to say can wait.
	return by_click + by_f if not by_f.is_empty() and by_f[0].has("key") else by_click


# What F does, or what's wanted before it can.
func _f_hint(now: Dictionary) -> Array:
	if _is_waiting(now):
		return [{"words": Landings.WAITING}]
	if _thing_words(now) != "":
		return [Keys.part("use_facing"), {"words": _thing_words(now)}]
	var first := _first if _first != Mine.NOWHERE else _one_ahead()
	if first == Mine.NOWHERE:
		return []
	var words := ""
	match Splitting.stage(Splitting.at(Session.state, first), Splitting.shape(Session.state, first)):
		Splitting.COLLECT:
			if not _has_pick():
				return [{"words": NEEDS_PICKAXE}]
			words = COLLECT_IT
		Splitting.READ:
			var help := _help_to_read(first)
			# With my light off, Main has a line that says how to get it back on.
			return [{"words": help}] if help != LIGHT_ON and (_learnt < LEARNS_IN or help == THE_REST) else []
		Splitting.WEDGE, Splitting.STRIKE:
			var others := _too_many_at(first)
			if not others.is_empty():
				return [{"words": (Digging.NO_ROOM_AT_IT % TownWords.names(others)).get_slice(".", 0)}]
			words = SET_WEDGES if _stage() == Splitting.WEDGE else STRIKE_THEM
	return [Keys.part("use_facing"), {"words": words}] if words != "" else []


# What a click does to the rock the mouse is on, or with the lantern in my hand, or [] if it's the deposit's turn. A lantern that can't go
# there has nothing to say till I click, or it'd nag all the way past the last one.
func _click_hint() -> Array:
	if _folks.held == Lanterns.ITEM:
		var hang := dig.would_hang(_at())
		if hang.is_empty() or hang.why != "":
			return []
		return [{"words": DigHands.STAND_IT if hang.way == Lanterns.STANDS else DigHands.HANG_IT}]
	if _folks.held == Landings.PLANK:
		var landing := _landing()
		return [{"words": Landings.BUILD if landing.why == "" else landing.why.trim_suffix(".")}] if not landing.is_empty() else []
	if not _has_pick() or not _means_rock():
		return []
	if Lanterns.is_on(Session.state, dig.meant.cell):
		return [{"words": DigHands.TAKE_FIRST}] if _digs and dig.is_near() else []
	if dig.can_dig():
		return [{"words": DigHands.DIG if _clears(dig.meant.cell) else (Digging.TOO_SOFT % Picks.METALS[Picks.in_hand(Session.state, Session.me, _folks.held)]).trim_suffix(".")}]
	# The front of the hill is all round the mouth, so that it can't be dug is only said on a click.
	return [] if Mine.kind(dig.meant.cell) == Hill.HARD else [{"words": Digging.why_not_dig(dig.meant.cell, _folks.spot).get_slice(".", 0)}]


# Where the landing I'd build would go, with planks in my hands and the mouse on the ground of a tunnel: {"first", "way", "why"}, why being
# what's wrong with it, or {} for the mouse anywhere else. With no room for one there's no first.
func _landing() -> Dictionary:
	var at: Variant = _at()
	if at == null or _folks.held != Landings.PLANK or not Mine.is_underground(at) or not Mine.is_floor(Vector2i(at.floor())):
		return {}
	# With planks left over from the one that's here, nobody means another.
	if Landings.over(Session.state, Vector2i(at.floor()), 1) != Mine.NOWHERE:
		return {}
	var bag: Dictionary = Session.state.people[Session.me]
	var count := func(item: String) -> int: return Carry.count(bag, item)
	var now := [at.snapped(Vector2.ONE * 0.1), Mine.floors, Lanterns.all(Session.state).size(), _folks.spot.snapped(Vector2.ONE * 0.1), Landings.can_pay(count)]
	if now != _landing_for:
		_landing_for = now
		_landing_is = Landings.fit(Session.state, at)
		if _landing_is.is_empty():
			_landing_is = {"why": Landings.NEEDS_SPACE if Landings.can_pay(count) else Landings.TAKES}
		else:
			_landing_is.why = Landings.why_not(Session.state, _landing_is.first, _landing_is.way, count)
			if _landing_is.why == "" and Plot.far_from(_folks.spot, Landings.rect_of(_landing_is.first, _landing_is.way)) > Digging.DIGS_WITHIN:
				_landing_is.why = CLOSER + "."
	return _landing_is


# The outline of it, for LandingLook, and whether it's no good.
func landing_mark() -> Array:
	var landing := _landing() if is_in() else {}
	return [landing if landing.has("first") else {}, landing.get("why", "") != ""]


# Whether it's the rock a click's for. Turned to a deposit I'm at, rock out of reach past the edge of it isn't what I mean.
func _means_rock() -> bool:
	return dig.is_rock() and (dig.is_near() or _first == Mine.NOWHERE \
		or absf(angle_difference(_folks.facing, (middle_of(_first) - _folks.spot).angle())) > deg_to_rad(DigHands.TAKES_WITHIN))


# What DigLook marks now, and whether it's no good: the tile I'd dig, or where the lantern in my hand would go.
func marks() -> Array:
	if not is_in():
		return [{}, false]
	if _folks.held == Lanterns.ITEM:
		var hang := dig.would_hang(_at())
		return [hang.get("mark", {}), hang.get("why", "") != ""]
	return [dig.meant if _has_pick() and _means_rock() else {}, not dig.can_dig() or not _clears(dig.meant.cell)]


# Where the mouse is, or null while it's on something that isn't the mine. See rock_under.
func _at() -> Variant:
	return rock_under.call(_pointer) if rock_under.is_valid() else null


# How to find the crack, or the rest of it, for someone who's found one before. The hint says so till I've found a couple, and F always does.
func _help_to_read(first: Vector2i) -> String:
	if not Session.state.people[Session.me].get("light_on", false):
		return LIGHT_ON
	return SWEEP % ORES[Deposits.kind_of(Mine.kind(first))] if _learnt == 0 or Deposits.seen(Session.state, first).is_empty() else THE_REST


# The same, said out loud, or how to get a light for someone with none in their Off hand.
func _say_how_to_read(first: Vector2i) -> void:
	var why := Homestead.why_no_light(Session.state.people[Session.me])
	said.emit(why if why != "" else _help_to_read(first) + ".")


# Whoever's at one already, if that's as many as there's room for.
func _too_many_at(first: Vector2i) -> Array:
	var others := Splitting.on_it(Session.state, first).filter(func(name: String) -> bool: return name != Session.me)
	return others if others.size() >= Splitting.at_once(Splitting.shape(Session.state, first)) else []


func _look(first: Vector2i) -> void:
	_first = first


# F, with no panel open. Whether it did anything.
func use() -> bool:
	if _folks.is_seated():
		return true
	var now := target()
	_look(now.get("first", Mine.NOWHERE))
	_f_digs = false
	_f_first = Mine.NOWHERE
	_has_bounced = false
	if _use_thing(now):
		return true
	var ahead := _one_ahead() if _first == Mine.NOWHERE else Mine.NOWHERE
	if ahead != Mine.NOWHERE:
		_say_how_to_read(ahead)
		return true
	_f_digs = _first == Mine.NOWHERE or not _do_next()
	_f_first = _first if _wants_one else Mine.NOWHERE
	return not _f_digs


# Whatever's next at the deposit I'm at. Whether there was anything.
func _do_next() -> bool:
	match _stage():
		Splitting.COLLECT:
			if _has_pick():
				_wants_one = true
			else:
				said.emit(NEEDS_PICKAXE + ".")
			return true
		Splitting.READ:
			_say_how_to_read(_first)
			return true
		Splitting.WEDGE, Splitting.STRIKE:
			var others := _too_many_at(_first)
			if others.is_empty():
				wedges_asked.emit(_first)
			else:
				said.emit(Digging.NO_ROOM_AT_IT % TownWords.names(others))
			return true
	return false


# The left button going down or coming up on the mine.
func press(is_down: bool) -> void:
	_is_pressed = is_down
	if not is_down and _turns_by == "click":
		_turns_by = ""
	_digs = false
	_has_told = false
	_has_bounced = false
	if not is_down or not is_in() or _folks.is_seated():
		return
	dig.look(_at())
	_look(_at_first())
	var thing := _on_thing()
	if not thing.is_empty():
		if _is_thing_near(thing):
			_use_thing(thing)
			_is_pressed = false
		else:
			said.emit(CLOSER + ".")
		return
	if _is_on_hook():
		_is_pressed = false
		said.emit(CrewHook.NONE_THERE if CrewHook.whose(Session.state) == "" and CrewHook.loan(Session.state).is_empty() else CrewHook.why_not(Session.state, Session.me))
		return
	if _folks.held == Lanterns.ITEM:
		_press_lantern()
		return
	var landing := _landing()
	if not landing.is_empty():
		_is_pressed = false
		if landing.why == "":
			Session.ask("landing_build", {"first": landing.first, "way": landing.way})
		else:
			said.emit(landing.why)
		return
	if _has_pick() and _means_rock():
		_digs = true
		return
	# On a deposit itself, that's the one it's for, whichever I'm facing.
	var on := Mine.deposit_at(dig.meant.get("cell", Mine.NOWHERE))
	if on != Mine.NOWHERE and dig.is_near():
		_look(on)
		if _has_pick() and _stage() == Splitting.READ:
			struck.emit(dig.meant, true)
			said.emit(Digging.why_not_dig(dig.meant.cell, _folks.spot))
			return
	if _first != Mine.NOWHERE:
		_do_next()
	elif on != Mine.NOWHERE:
		said.emit(CLOSER + ".")
	elif not dig.meant.is_empty():
		said.emit(NEEDS_PICKAXE + ".")


# A click with a lantern in my hand hangs it, unless it's on a deposit, or on nothing by one.
func _press_lantern() -> void:
	var hang := dig.would_hang(_at())
	if hang.is_empty() and _first != Mine.NOWHERE:
		_do_next()
	elif hang.is_empty():
		said.emit(HANG_CLOSER + ".")
	elif hang.why != "":
		said.emit(hang.why)
	else:
		Session.ask("lantern_hang", {"cell": hang.cell, "way": hang.way})


# Once a frame while I'm in the mine, after Hands has let go of whatever I was working at and before Folks draws me, so what's set on
# Folks here stands. is_free is false while a panel or a box has the mouse.
func step(seconds: float, pointer: Vector2, is_free: bool) -> void:
	_pointer = pointer
	_folks.walks_on = Vector2.ZERO
	var mine: Dictionary = Session.state.get("mine", {})
	_owed = mine.get("owed", {}).get(Session.me, {})
	_owed_eggs = mine.get("owed_eggs", {}).get(Session.me, [])
	if not is_in():
		return
	if not is_free or _folks.is_asleep() or _folks.is_seated() or Larks.is_busy(Session.state, Session.me):
		_is_pressed = false
		_wants_one = false
		_swing = 0.0
		_digs = false
		_f_digs = false
		_f_first = Mine.NOWHERE
		_turns_by = ""
		dig.let_go()
		dig.meant = {}
		return
	_turn_wheel(seconds)
	if _swing <= 0.0:
		_look(_at_first())
	_tell_enough()
	_step_pickaxe(seconds)


# A push of the old wheel every so often while the button or F's held down, by it.
func _turn_wheel(seconds: float) -> void:
	if _turns_by == "f" and not (_folks.keys.are_free() and Input.is_action_pressed("use_facing")) or not Winding.can_push(Session.state, _folks.spot):
		_turns_by = ""
	if _turns_by == "":
		return
	_folks.look_towards(Winding.middle_of(Winding.of(Session.state).at), seconds)
	_until_push -= seconds
	if _until_push <= 0.0:
		_until_push = Winding.PUSH_EVERY
		_folks.reach_for(Session.me)
		Session.ask("wheel_push")


# The first lot of each ore I come to each day once I've had mine, I'm told so.
func _tell_enough() -> void:
	var kind := Deposits.kind_of(Mine.kind(_first)) if _first != Mine.NOWHERE else Deposits.EGG
	if Deposits.ORES.has(kind) and _told_on.get(kind) != Session.state.day and MineState.left_today(Session.state, Session.me, Deposits.ORES[kind]) <= 0:
		_told_on[kind] = Session.state.day
		said.emit(had_enough(kind))


# As Hands does it at the stop: the swing starts, lands part way, and goes on to the next while the button or a key's held.
func _step_pickaxe(seconds: float) -> void:
	var has_pickaxe := _has_pick()
	var by_f := _folks.keys.are_free() and Input.is_action_pressed("use_facing")
	_f_digs = _f_digs and by_f
	if not by_f:
		_f_first = Mine.NOWHERE
	var by_ahead := _folks.keys.are_free() and Input.is_action_pressed("use_ahead")
	if not (_is_pressed or by_ahead or by_f):
		_has_bounced = false
	var by_key := by_ahead or _f_first != Mine.NOWHERE and _f_first == _first
	var wants_ore: bool = (_wants_one or _is_pressed or by_key) and has_pickaxe and _stage() == Splitting.COLLECT and not _digs
	var wants_rock := has_pickaxe and not _has_bounced and _step_dig((by_ahead or _f_digs) and _first == Mine.NOWHERE, seconds)
	if _swing <= 0.0 and (wants_ore or wants_rock):
		_swing = 1.0
		_has_hit = false
		_swings_at = _first
		_digs_at = {} if wants_ore else dig.meant.duplicate()
		_wants_one = false
	if _swing <= 0.0:
		_wants_one = false
		return
	_folks.work = Things.PICKAXE
	_folks.pace = Homestead.swing_seconds(Session.state, Session.me)
	# A friend may have had the last of it as I swung.
	if not _digs_at.is_empty() or Mine.deposit_at(_swings_at) == _swings_at:
		_folks.look_towards(middle_of(_swings_at) if _digs_at.is_empty() else Vector2(_digs_at.cell) + Vector2.ONE * 0.5, seconds)
	_swing -= seconds / _folks.pace
	if not _has_hit and _swing <= 1.0 - Hands.HITS_AT:
		_has_hit = true
		_folks.land_mine()
		if _digs_at.is_empty():
			if Mine.deposit_at(_swings_at) == _swings_at and Mine.far_from_deposit(_folks.spot, _swings_at) <= Homestead.REACH:
				Session.ask("ore_collect", {"first": _swings_at})
		elif Mine.is_rock(_digs_at.cell) and dig.is_in_reach(_digs_at.cell):
			# Walked off mid-swing, it only hits air. Heard and seen as it lands, whatever the host thinks of it.
			if not _clears(_digs_at.cell):
				_has_bounced = true
				struck.emit(_digs_at, true)
				said.emit(too_soft(Session.state, Session.me, _folks.held, _digs_at.cell))
				return
			struck.emit(_digs_at, false)
			Session.ask("dig", {"cell": _digs_at.cell, "with": _folks.held})


# What the mouse or a key means to dig, and walking on after it. Whether there's a tile to swing at.
func _step_dig(by_key: bool, seconds: float) -> bool:
	var at: Variant = _at()
	if not by_key:
		_key_way = null
	elif not _is_pressed:
		# The way I faced as the key went down, or each swing turning me would turn the tunnel.
		if _key_way == null:
			_key_way = _folks.facing
		at = _folks.spot + Vector2.from_angle(_key_way) * DigHands.KEY_AHEAD
	if not _digs and _key_way == null:
		dig.let_go()
		dig.look(at)
		# The button's been held since it was on nothing, and now it's on rock. Swinging at a deposit, the mouse can slip off it.
		_digs = _is_pressed and _means_rock() and dig.can_dig() and _stage() != Splitting.COLLECT
		return false
	var can := dig.step(at, _pointer if _key_way == null else KEYED, seconds)
	_folks.walks_on = dig.walks
	if dig.meant.is_empty() or _swing > 0.0:
		return can
	if dig.is_near() and Lanterns.is_on(Session.state, dig.meant.cell):
		_folks.walks_on = Vector2.ZERO
		if not _has_told:
			_has_told = true
			said.emit(Lanterns.TAKE_DOWN_FIRST)
		return false
	if not can:
		var why := dig.why_not()
		if why != "":
			if dig.is_near():
				struck.emit(dig.meant, true)
			said.emit(why)
	return can


# Something in state.mine changed (see MineState.apply).
func heard(change: Dictionary) -> void:
	# As one of the rocks across the way in goes too, or holding the button would walk me on into the dark.
	if change.field == "hill" and (change.get("breaks_in", 0) > 0 or change.get("was", Hill.FLOOR) == Hill.FALLEN) and is_in() \
			and (change.get("by", "") == Session.me or change.get("key") == dig.meant.get("cell", Mine.NOWHERE)):
		dig.broke_through()
	if change.has("paid"):
		var gives: Dictionary = change.paid.get(Session.me, {})
		if is_in() and gives.values().any(func(many: int) -> bool: return many > 0):
			got.emit(_only_some(gives), Rect2(Deposits.tiles(change.gone, change.was)).get_center() if change.has("gone")
				else Rect2(Mine.CART).get_center() if change.field == "has_cart" else Vector2(change.value.at) + Vector2.ONE * 0.5 if change.field == "coal" else Vector2(change.key) + Vector2.ONE * 0.5,
				change.get("grades", {}).get(Session.me, 0))
		if change.get("was", Hill.FLOOR) == Hill.FALLEN and not gives.is_empty() and gives != Digging.ROCK_GIVES:
			said.emit(STONE_LOST)
	elif change.field == "deposits" and change.get("did", "") == "seen":
		if change.by == Session.me and change.value.seen.size() == Deposits.THIRDS:
			_learnt += 1
	elif change.field == "owed_eggs" and change.get("key", "") == Session.me:
		var eggs: Array = change.value if change.value != null else []
		var is_more := eggs.size() > _owed_eggs.size()
		var which := (eggs if is_more else _owed_eggs).duplicate()
		for item: String in _owed_eggs if is_more else eggs:
			which.erase(item)
		for item: String in which:
			if is_more:
				said.emit(NO_ROOM % [Things.some(item, 1), "It's"])
			else:
				cheered.emit(HERE_IT_IS % Things.some(item, 1).trim_prefix("1 "))
		_owed_eggs = eggs
	elif change.field == "owed" and change.get("key", "") == Session.me:
		var owed: Dictionary = change.value if change.value != null else {}
		for ore: String in Deposits.ORES.values():
			var over: int = owed.get(ore, 0) - _owed.get(ore, 0)
			if over > 0:
				said.emit(NO_ROOM % [Things.some(ore, over), "It's" if over == 1 else "They're"])
			elif over < 0:
				cheered.emit(HERE_IT_IS % Things.some(ore, -over))
		_owed = owed


static func _only_some(gives: Dictionary) -> Dictionary:
	var out := {}
	for item in gives:
		if gives[item] > 0:
			out[item] = gives[item]
	return out


# I've left the mine, or the game.
func let_go() -> void:
	_is_pressed = false
	_wants_one = false
	_swing = 0.0
	_digs = false
	_f_digs = false
	_f_first = Mine.NOWHERE
	_turns_by = ""
	dig.let_go()
	dig.meant = {}
	_folks.walks_on = Vector2.ZERO
	_first = Mine.NOWHERE
	_told_on = {}
