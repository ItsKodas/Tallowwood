class_name MineHands
extends RefCounted

# What my hands can do in the mine, as TownHands is for town. Hands stands down away from the stop, so Main sends the F key and the
# mouse button here instead, except with the Off hand picked, when a click's for my light. The hint, F and a click all go by target(), so
# they always agree. F, a click, or Use ahead does the next thing there is to do at the slab I'm facing: held down, the pickaxe
# keeps swinging. With the mouse on any other rock it's that a click digs, and F takes down a lantern if one's more in front of me than
# the slab is (see DigHands). Then the hint has both.

# F or a click at a slab whose wedges can be set or struck: Main opens its strip.
signal wedges_asked(face: int)
# Why something can't be done, for the news.
signal said(text: String)
# Good news.
signal cheered(text: String)
# A swing of mine's landed on a tile of rock, or bounced off one that's too hard: {"cell", "side"}, as DigHands has it.
signal struck(what: Dictionary, is_hard: bool)
# What the host's just put in my hands out of a slab, and where it stood.
signal got(gives: Dictionary, at: Vector2)

const HOP_IN := "Hop in, to go home"
const CLEAR_IT := "Knock off the loose rock"
const NEEDS_PICKAXE := "You need your pickaxe"
const CLOSER_TO_IT := "Get closer to the slab"
const HANG_CLOSER := "Get closer to hang it there"
const POINT := "Point your light at the slab"
const CLOSER := "Get closer to mark the crack"
const LIGHT_ON := "Turn your light on to find the crack"
const NEARLY := "Something's showing. A bit further round"
const HOLD_IT := "Hold your light there"
const FURTHER := "The rest shows further round this side"
const BACK_A_BIT := "Too far round. Come back a bit"
const OTHER_SIDE := "The rest shows from the other side"
const MARK_IT := "Mark the crack"
const SET_WEDGES := "Set the wedges"
const STRIKE_THEM := "Strike the wedges"
const BREAK_IT := "Break it up"
const ENOUGH := "You've got your %d for today. %s"
const FOR_OTHERS := "This one's for the others."
const TOMORROW := "There's more tomorrow."
const NO_ROOM := "No room for %s. %s yours when you've got space."
const HERE_IT_IS := "There's room now: you've got the %s you were owed."
# How many slabs I've to chalk before I'm not told how any more.
const LEARNS_IN := 2
# How much being further off counts, against being further round from the way I face, in picking which slab I mean: radians a tile.
const FAR_COUNTS := 0.25
# Where the mouse is taken to be while a key's digging, wherever it really is.
const KEYED := Vector2(-1000.0, -1000.0)

static var _learnt := 0

# Where a spot in the window is in the mine's own cells, on the rock if that's in the way, or null with the mouse on something else. See
# MineLook.under.
var rock_under: Callable
var dig: DigHands
var _folks: Folks
# Whether the mouse button's down on the mine, and where the mouse is.
var _is_pressed := false
var _pointer := Vector2.ZERO
# The slab I'm at, as F and a click would have it, and what shows of its crack. Looked at once a frame.
var _face := -1
var _lit := {"left": 0.0, "right": 0.0}
# A swing of my pickaxe, from 1 to 0, at which face, and whether it's landed.
var _swing := 0.0
var _swings_at := -1
var _has_hit := false
# Whether the button went down on rock, so that holding it digs, and which tile this swing's at, or {} for a slab.
var _digs := false
# Whether I've been told there's a lantern on it, since the button went down.
var _has_told := false
var _digs_at := {}
# Which way I faced as a key was held down to dig ahead of me, or null.
var _key_way: Variant = null
# Whether F went down on nothing it could use, so holding it digs, or else the slab it went down on to swing at, or -1. It's for nothing else
# till it's let go.
var _f_digs := false
var _f_slab := -1
# F's been pressed for one swing, however quickly it's let go.
var _wants_one := false
# What I'm owed, as I last looked, and which day I was last told I'd had enough.
var _owed := 0
var _told_on := 0


func _init(folks: Folks) -> void:
	_folks = folks
	dig = DigHands.new(folks)


# Whether I'm in the mine, so that any of this is for me.
func is_in() -> bool:
	return Session.is_in() and _folks.place == Mine.IN_MINE and Homestead.where_of(Session.state, Session.me) == Mine.IN_MINE


# What F does now: {"cab": true} to hop in and go home, {"face": which slab}, {"lantern": which to take down}, or {} for nothing.
func target() -> Dictionary:
	if not is_in():
		return {}
	if can_hop_in():
		return {"cab": true}
	var slab := pick(_folks.spot, _folks.facing, Session.state)
	var lantern := dig.lantern_ahead()
	if not lantern.is_empty() and lantern.score < slab.get("score", INF):
		return lantern
	return slab


# The slab I'm at, or -1. A lantern that's more in front of me has F, but a click's still for the slab.
func _at_face() -> int:
	return pick(_folks.spot, _folks.facing, Session.state).get("face", -1) if _is_pressed and not can_hop_in() else target().get("face", -1)


# Whether F hops me into the cab in the yard.
func can_hop_in() -> bool:
	return is_in() and Taxi.by_the_rank(Session.state, Session.me, _folks.spot)


# Whether there's a crack showing on the slab my light's on, too far off to mark.
func _is_too_far() -> bool:
	if not Session.state.people[Session.me].get("light_on", false):
		return false
	var face: int = pick(_folks.spot, _folks.facing, Session.state, Slabs.LIT_WITHIN).get("face", -1)
	if face < 0 or absf(angle_difference(_folks.facing, (Mine.FACES[face].at - _folks.spot).angle())) > deg_to_rad(Slabs.LIT_AHEAD):
		return false
	var slab := Slabs.at(Session.state, face)
	return not Slabs.showing(slab).is_empty()


# What there is to work at for someone standing at spot, in the mine's own cells, facing that way: the slab in reach that's most in front of them.
static func pick(spot: Vector2, facing := 0.0, state := {}, reach := Homestead.REACH) -> Dictionary:
	var best := -1
	var least := INF
	for face in Mine.FACES.size():
		var about: Dictionary = Mine.FACES[face]
		var far := spot.distance_to(about.at)
		if far > reach or Slabs.at(state, face).is_empty() or not Mine.clear_line(spot, about.at + about.out * Slabs.OFF_WALL):
			continue
		var its_score := score(spot, facing, about.at)
		if its_score < least:
			least = its_score
			best = face
	return {"face": best, "score": least} if best >= 0 else {}


# How far something is from being right in front of someone. The least is what they mean.
static func score(spot: Vector2, facing: float, at: Vector2) -> float:
	return absf(angle_difference(facing, (at - spot).angle())) + spot.distance_to(at) * FAR_COUNTS


# {name: {"at", "facing"}} for everyone who's here, as they're drawn, for Slabs.raked.
func people() -> Dictionary:
	var out := {}
	for name: String in _folks.places():
		out[name] = {"at": _folks.spot_of(name), "facing": _folks.facing if name == Session.me else _folks.person_of(name).aim()}
	return out


# That I can't have any more today.
static func had_enough() -> String:
	var here := Session.people_here().filter(func(name): return Homestead.where_of(Session.state, name) == Mine.IN_MINE)
	return ENOUGH % [Slabs.A_DAY, FOR_OTHERS if here.size() > 1 else TOMORROW]


func _slab() -> Dictionary:
	return Slabs.at(Session.state, _face) if _face >= 0 else {}


func _about() -> Dictionary:
	return Slabs.shape(Session.state, _face, _slab().n)


func _stage() -> String:
	var slab := _slab()
	return "" if slab.is_empty() else Slabs.stage(slab, _about())


# The line above the hotbar, or [].
func hint() -> Array:
	var now := target()
	if now.has("cab"):
		return [Keys.part("use_facing"), {"words": HOP_IN}]
	_look(now.get("face", -1))
	var by_f := _f_hint(now)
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
	if now.has("lantern"):
		return [Keys.part("use_facing"), {"words": DigHands.TAKE_IT}]
	if _face < 0:
		return [{"words": CLOSER}] if _is_too_far() else []
	var words := ""
	match _stage():
		Slabs.CLEAR, Slabs.BREAK:
			if Things.kind_of(_folks.held) != Things.PICKAXE:
				return [{"words": NEEDS_PICKAXE}]
			words = CLEAR_IT if _stage() == Slabs.CLEAR else BREAK_IT
		Slabs.READ:
			if not Slabs.showing(_slab()).is_empty():
				# In the dark, how to get my light back on comes first.
				if not Session.state.people[Session.me].get("light_on", false) and not _lit.values().any(func(shows): return shows > 0.0):
					return []
				words = MARK_IT
			elif _learnt < LEARNS_IN or _lit.values().any(func(shows): return shows > 0.0):
				var help := _help_to_read()
				# With my light off, Main has a line that says how to get it back on.
				return [{"words": help}] if help != LIGHT_ON else []
		Slabs.WEDGE, Slabs.STRIKE:
			var others := _busy_with()
			if others.size() >= Slabs.AT_ONCE:
				return [{"words": Digging.HOLD_LIGHT % TownWords.names(others)}]
			words = SET_WEDGES if _stage() == Slabs.WEDGE else STRIKE_THEM
	return [Keys.part("use_facing"), {"words": words}] if words != "" else []


# What a click does to the rock the mouse is on, or with the lantern in my hand, or [] if it's the slab's turn. A lantern that can't go
# there has nothing to say till I click, or it'd nag all the way past the last one.
func _click_hint() -> Array:
	if _folks.held == Lanterns.ITEM:
		var hang := dig.would_hang(_at())
		if hang.is_empty() or hang.why != "":
			return []
		return [{"words": DigHands.STAND_IT if hang.way == Lanterns.STANDS else DigHands.HANG_IT}]
	if Things.kind_of(_folks.held) != Things.PICKAXE:
		return []
	if dig.is_bare():
		return [{"words": Digging.SLABS_COME.trim_suffix(".")}]
	if not _means_rock():
		return []
	if Lanterns.is_on(Session.state, dig.meant.cell):
		return [{"words": DigHands.TAKE_FIRST}] if _digs and dig.is_near() else []
	return [{"words": DigHands.DIG if dig.can_dig() else Digging.why_not_dig(dig.meant.cell).get_slice(".", 0)}]


# Whether it's the rock a click's for. Turned to a slab I'm at, rock out of reach past the edge of it isn't what I mean.
func _means_rock() -> bool:
	return dig.is_rock() and (dig.is_near() or _face < 0 \
		or absf(angle_difference(_folks.facing, (Mine.FACES[_face].at - _folks.spot).angle())) > deg_to_rad(DigHands.TAKES_WITHIN))


# What DigLook marks now, and whether it's no good: the tile I'd dig, or where the lantern in my hand would go.
func marks() -> Array:
	if not is_in():
		return [{}, false]
	if _folks.held == Lanterns.ITEM:
		var hang := dig.would_hang(_at())
		return [hang.get("mark", {}), hang.get("why", "") != ""]
	return [dig.meant if Things.kind_of(_folks.held) == Things.PICKAXE and (_means_rock() or dig.is_bare()) else {}, not dig.can_dig()]


# Where the mouse is, or null while it's on something that isn't the mine. See rock_under.
func _at() -> Variant:
	return rock_under.call(_pointer) if rock_under.is_valid() else null


# How to find the crack, or the rest of it. The hint says so till I've found a couple, and F always does.
func _help_to_read() -> String:
	# I'm looking past this one at another.
	if _is_too_far():
		return CLOSER
	if not Session.state.people[Session.me].get("light_on", false):
		return LIGHT_ON
	var slab := _slab()
	var about := _about()
	for i in about.stretches.size():
		if not slab.chalked.has(i) and _lit[about.stretches[i].side] > 0.0:
			return HOLD_IT if _lit[about.stretches[i].side] >= 1.0 else NEARLY
	# Round at a side with more to see already, it's only my light that's off it.
	var away: Vector2 = _folks.spot - Mine.FACES[_face].at
	var out: Vector2 = Mine.FACES[_face].out
	var side := "left" if away.dot(Vector2(-out.y, out.x)) > 0.0 else "right"
	var has_more := range(about.stretches.size()).any(func(i): return not slab.chalked.has(i) and about.stretches[i].side == side)
	if has_more:
		var round_it := absf(rad_to_deg(out.angle_to(away)))
		if round_it > Slabs.SHOWS_TO:
			return BACK_A_BIT
		if round_it < Slabs.SHOWS_FROM:
			return Digging.NO_CRACK if slab.chalked.is_empty() else FURTHER
		return POINT
	return Digging.NO_CRACK if slab.chalked.is_empty() else OTHER_SIDE


func _busy_with() -> Array:
	return Slabs.on_it(Session.state, _face).filter(func(name): return name != Session.me)


func _look(face: int) -> void:
	_face = face
	_lit = Slabs.raked(Session.state, people(), face) if face >= 0 and _stage() == Slabs.READ else {"left": 0.0, "right": 0.0}


# F, with no panel open. Whether it did anything.
func use() -> bool:
	var now := target()
	_look(now.get("face", -1))
	_f_digs = false
	_f_slab = -1
	if now.has("lantern"):
		Session.ask("lantern_take", {"cell": now.lantern})
		return true
	if _face < 0 and _is_too_far():
		said.emit(CLOSER + ".")
		return true
	_f_digs = _face < 0 or not _do_next()
	_f_slab = _face if _wants_one else -1
	return not _f_digs


# Whatever's next at the slab I'm at. Whether there was anything.
func _do_next() -> bool:
	var slab := _slab()
	match _stage():
		Slabs.CLEAR, Slabs.BREAK:
			if Things.kind_of(_folks.held) == Things.PICKAXE:
				_wants_one = true
			else:
				said.emit(NEEDS_PICKAXE + ".")
			return true
		Slabs.READ:
			if Slabs.showing(slab).is_empty():
				said.emit(_help_to_read().trim_suffix(".") + ".")
				return true
			Session.ask("slab_chalk", {"face": _face, "n": slab.n})
			return true
		Slabs.WEDGE, Slabs.STRIKE:
			var others := _busy_with()
			if others.size() >= Slabs.AT_ONCE:
				said.emit(Digging.HOLD_LIGHT % TownWords.names(others))
			else:
				wedges_asked.emit(_face)
			return true
	return false


# The left button going down or coming up on the mine.
func press(is_down: bool) -> void:
	_is_pressed = is_down
	_digs = false
	_has_told = false
	if not is_down or not is_in():
		return
	dig.look(_at())
	_look(_at_face())
	if _folks.held == Lanterns.ITEM:
		_press_lantern()
		return
	if Things.kind_of(_folks.held) == Things.PICKAXE and _means_rock():
		_digs = true
	elif Things.kind_of(_folks.held) == Things.PICKAXE and dig.is_bare():
		if dig.is_near():
			struck.emit(dig.meant, true)
		said.emit(Digging.SLABS_COME)
	elif _face >= 0:
		_do_next()
	elif _is_too_far():
		said.emit(CLOSER + ".")
	elif not dig.meant.is_empty():
		said.emit((CLOSER_TO_IT if not dig.is_rock() else NEEDS_PICKAXE) + ".")


# A click with a lantern in my hand hangs it, unless it's on a slab, or on nothing by one.
func _press_lantern() -> void:
	var hang := dig.would_hang(_at())
	if _face >= 0 and hang.get("why", Lanterns.SLAB_THERE) == Lanterns.SLAB_THERE:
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
	_owed = Session.state.get("mine", Slabs.none()).owed.get(Session.me, 0)
	if not is_in():
		return
	if not is_free or _folks.is_asleep() or Larks.is_busy(Session.state, Session.me):
		_is_pressed = false
		_wants_one = false
		_swing = 0.0
		_digs = false
		_f_digs = false
		_f_slab = -1
		dig.let_go()
		dig.meant = {}
		return
	if _swing <= 0.0:
		_look(_at_face())
	_tell_enough()
	_step_pickaxe(seconds)


# The first slab I come to each day once I've had my lot, I'm told so.
func _tell_enough() -> void:
	if _face >= 0 and _told_on != Session.state.day and Slabs.left_today(Session.state, Session.me) <= 0:
		_told_on = Session.state.day
		said.emit(had_enough())


# As Hands does it at the stop: the swing starts, lands part way, and goes on to the next while the button or a key's held.
func _step_pickaxe(seconds: float) -> void:
	var has_pickaxe := Things.kind_of(_folks.held) == Things.PICKAXE
	var by_f := _folks.keys.are_free() and Input.is_action_pressed("use_facing")
	_f_digs = _f_digs and by_f
	if not by_f:
		_f_slab = -1
	var by_ahead := _folks.keys.are_free() and Input.is_action_pressed("use_ahead")
	var by_key := by_ahead or _f_slab >= 0 and _f_slab == _face
	var at_slab: bool = _face >= 0 and _stage() in [Slabs.CLEAR, Slabs.BREAK] and not _digs
	var wants_slab: bool = (_wants_one or _is_pressed or by_key) and has_pickaxe and at_slab
	var wants_rock := has_pickaxe and _step_dig((by_ahead or _f_digs) and _face < 0, seconds)
	if _swing <= 0.0 and (wants_slab or wants_rock):
		_swing = 1.0
		_has_hit = false
		_swings_at = _face
		_digs_at = {} if wants_slab else dig.meant.duplicate()
		_wants_one = false
	if _swing <= 0.0:
		_wants_one = false
		return
	_folks.work = Things.PICKAXE
	_folks.pace = Homestead.swing_seconds(Session.state.people[Session.me], Session.state.hour)
	_folks.look_towards(Mine.FACES[_swings_at].at if _digs_at.is_empty() else Vector2(_digs_at.cell) + Vector2.ONE * 0.5, seconds)
	_swing -= seconds / _folks.pace
	if not _has_hit and _swing <= 1.0 - Hands.HITS_AT:
		_has_hit = true
		_folks.land_mine()
		if _digs_at.is_empty():
			var slab := Slabs.at(Session.state, _swings_at)
			if not slab.is_empty() and _folks.spot.distance_to(Mine.FACES[_swings_at].at) <= Homestead.REACH:
				Session.ask("slab_hit", {"face": _swings_at, "n": slab.n})
		elif Mine.is_rock(_digs_at.cell) and dig.is_in_reach(_digs_at.cell):
			# Walked off mid-swing, it only hits air. Heard and seen as it lands, whatever the host thinks of it.
			struck.emit(_digs_at, false)
			Session.ask("dig", {"cell": _digs_at.cell})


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
		# The button's been held since it was on nothing, and now it's on rock. Swinging at a slab, the mouse can slip off it.
		_digs = _is_pressed and _means_rock() and dig.can_dig() and not (_face >= 0 and _stage() in [Slabs.CLEAR, Slabs.BREAK])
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
	# Stopped by a slab that's there, there's nothing to say: it says what to do itself.
	if not can and (dig.is_rock() or dig.is_bare() or _face < 0):
		var why := dig.why_not()
		if why != "":
			if dig.is_near():
				struck.emit(dig.meant, true)
			said.emit(why)
	return can


# Something in state.mine changed (see Slabs.apply).
func heard(change: Dictionary) -> void:
	if change.field == "hill" and change.get("breaks_in", 0) > 0 and is_in() \
			and (change.get("by", "") == Session.me or change.key == dig.meant.get("cell", Mine.NOWHERE)):
		dig.broke_through()
	if change.field == "slabs" and change.has("key"):
		var gives: Dictionary = change.get("paid", {}).get(Session.me, {})
		if is_in() and gives.values().any(func(many): return many > 0):
			var about: Dictionary = Mine.FACES[change.key]
			got.emit(_only_some(gives), about.at + about.out * 0.6)
		if change.get("did", "") == "chalk" and change.by == Session.me \
				and change.value.chalked.size() == Slabs.shape(Session.state, change.key, change.value.n).stretches.size():
			_learnt += 1
	elif change.field == "owed" and change.get("key", "") == Session.me:
		var owed: int = change.value if change.value != null else 0
		if owed > _owed:
			var over := owed - _owed
			said.emit(NO_ROOM % [_lumps(over), "It's" if over == 1 else "They're"])
		elif owed < _owed:
			cheered.emit(HERE_IT_IS % _lumps(_owed - owed))
		_owed = owed


static func _lumps(many: int) -> String:
	return "%d %s" % [many, "lump" if many == 1 else "lumps"]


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
	_f_slab = -1
	dig.let_go()
	dig.meant = {}
	_folks.walks_on = Vector2.ZERO
	_face = -1
	_told_on = 0
