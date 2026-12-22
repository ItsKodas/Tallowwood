class_name MineHands
extends RefCounted

# What my hands can do in the mine, as TownHands is for town. Hands stands down away from the stop, so Main sends the F key and the
# mouse button here instead, except with the Off hand picked, when a click's for my light. The hint, F and a click all go by target(), so
# they always agree. F, a click, or Use ahead does the next thing there is to do at the slab I'm facing: held down, the pickaxe
# keeps swinging.

# F or a click at a slab whose wedges can be set or struck: Main opens its strip.
signal wedges_asked(face: int)
# Why something can't be done, for the news.
signal said(text: String)
# Good news.
signal cheered(text: String)
# What the host's just put in my hands out of a slab, and where it stood.
signal got(gives: Dictionary, at: Vector2)

const HOP_IN := "Hop in, to go home"
const CLEAR_IT := "Knock off the loose rock"
const NEEDS_PICKAXE := "You need your pickaxe"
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

static var _learnt := 0

# Where on the ground, in the mine's own cells, a spot in the window is. See Hands.ground_under.
var ground_under: Callable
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
# F's been pressed for one swing, however quickly it's let go.
var _wants_one := false
# What I'm owed, as I last looked, and which day I was last told I'd had enough.
var _owed := 0
var _told_on := 0


func _init(folks: Folks) -> void:
	_folks = folks


# Whether I'm in the mine, so that any of this is for me.
func is_in() -> bool:
	return Session.is_in() and _folks.place == Mine.IN_MINE and Homestead.where_of(Session.state, Session.me) == Mine.IN_MINE


# What F does now: {"cab": true} to hop in and go home, {"face": which slab}, or {} for nothing.
func target() -> Dictionary:
	if not is_in():
		return {}
	return {"cab": true} if can_hop_in() else pick(_folks.spot, _folks.facing, Session.state)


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
		var score := absf(angle_difference(facing, (about.at - spot).angle())) + far * FAR_COUNTS
		if score < least:
			least = score
			best = face
	return {"face": best} if best >= 0 else {}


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
	if _face < 0:
		return [{"words": CLOSER}] if _is_too_far() else []
	var words := ""
	match _stage():
		Slabs.CLEAR, Slabs.BREAK:
			if _folks.held != Things.PICKAXE:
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
	if _face < 0 and _is_too_far():
		said.emit(CLOSER + ".")
		return true
	return _face >= 0 and _do_next()


# Whatever's next at the slab I'm at. Whether there was anything.
func _do_next() -> bool:
	var slab := _slab()
	match _stage():
		Slabs.CLEAR, Slabs.BREAK:
			if _folks.held == Things.PICKAXE:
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
	if is_down and is_in():
		_look(target().get("face", -1))
		if _face >= 0:
			_do_next()
		elif _is_too_far():
			said.emit(CLOSER + ".")


# Once a frame while I'm in the mine, after Hands has let go of whatever I was working at and before Folks draws me, so what's set on
# Folks here stands. is_free is false while a panel or a box has the mouse.
func step(seconds: float, pointer: Vector2, is_free: bool) -> void:
	_pointer = pointer
	_owed = Session.state.get("mine", Slabs.none()).owed.get(Session.me, 0)
	if not is_in():
		return
	if not is_free or _folks.is_asleep() or Larks.is_busy(Session.state, Session.me):
		_is_pressed = false
		_wants_one = false
		_swing = 0.0
		return
	if _swing <= 0.0:
		_look(target().get("face", -1))
	_tell_enough()
	_step_pickaxe(seconds)


# The first slab I come to each day once I've had my lot, I'm told so.
func _tell_enough() -> void:
	if _face >= 0 and _told_on != Session.state.day and Slabs.left_today(Session.state, Session.me) <= 0:
		_told_on = Session.state.day
		said.emit(had_enough())


# As Hands does it at the stop: the swing starts, lands part way, and goes on to the next while the button or a key's held.
func _step_pickaxe(seconds: float) -> void:
	var is_held := _is_pressed or _folks.keys.are_free() and (Input.is_action_pressed("use_ahead") or Input.is_action_pressed("use_facing"))
	var wants: bool = (_wants_one or is_held) and _folks.held == Things.PICKAXE and _face >= 0 and _stage() in [Slabs.CLEAR, Slabs.BREAK]
	if _swing <= 0.0 and wants:
		_swing = 1.0
		_has_hit = false
		_swings_at = _face
		_wants_one = false
	if _swing <= 0.0:
		_wants_one = false
		return
	_folks.work = Things.PICKAXE
	_folks.pace = Homestead.swing_seconds(Session.state.people[Session.me], Session.state.hour)
	_folks.look_towards(Mine.FACES[_swings_at].at, seconds)
	_swing -= seconds / _folks.pace
	if not _has_hit and _swing <= 1.0 - Hands.HITS_AT:
		_has_hit = true
		_folks.land_mine()
		var slab := Slabs.at(Session.state, _swings_at)
		if not slab.is_empty():
			Session.ask("slab_hit", {"face": _swings_at, "n": slab.n})


# Something in state.mine changed (see Slabs.apply).
func heard(change: Dictionary) -> void:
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
	_face = -1
	_told_on = 0
