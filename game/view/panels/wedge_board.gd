class_name WedgeBoard
extends MetalBoard

# A deposit up close, with its crack across it. Dragged along, each marked spot rings or knocks as I pass: solid or hollow. A click
# at a solid one sets a wedge, and once they're all in they're struck, a click for a light blow or a hold for a heavy one, until
# each sits flush and turns gold. WedgeStrip shows it the deposit as the host has it, and hears what I want done.

# At a spot, by its place along the crack.
signal wedge_wanted(spot: int)
signal loosen_wanted(spot: int)
# saw is how deep the wedge was as I struck.
signal struck(spot: int, is_heavy: bool, saw: int)
# I'm still here: the mouse is doing something, though nothing's been asked.
signal stirred
# A sound with how high it's played.
signal rang(name: String, loud: float, high: float)

# How long a heavy blow's wound up for, and how long after any blow the next can start.
const WINDS_UP := 0.4
const RECOVERS := Digging.BLOW_EVERY
# How long the hammer takes to come down, for show.
const FALLS := 0.09
# How far from a spot the mouse can be and still be at it, and how far it goes before it's a drag, in dots.
const NEAR := 8.0
const DRAGS := 4.0

# Where the crack runs, in dots, and how high every wedge stands to begin with.
const CRACK_TOP := 20.0
const CRACK_HIGH := 14.0
const STANDS := 15.0
const ROCKS := {
	Deposits.COPPER: [Color("6d5450"), Color("7b605a"), Color("8a6e65")],
	Deposits.EGG: [Color("6f6764"), Color("7d7470"), Color("8d837e")],
	Deposits.IRON: [Color("565a6e"), Color("666a80"), Color("747890")],
}
# The ore showing in it, and where it catches the light. There's nothing to see on the outside of an egg.
const ORES := {Deposits.COPPER: [GREEN, GoodsLook.COPPER_SHINE], Deposits.IRON: [GoodsLook.IRON_RED, GoodsLook.IRON_SHINE]}
const ROCK_LIGHT := Color("a38577")
const ROCK_DARK := Color("533f41")
const DEEP := Color("271a22")
const LIP := Color("bd9f8d")
const CHALK := Color("efe6d2")
const DUST := Color("cdbda8")
const STEEL := Color("8b99a0")
const STEEL_LIGHT := Color("c9d4d6")
const STEEL_DARK := Color("46525c")
const HANDLE := Color("a86f42")
const HANDLE_DARK := Color("75482c")
const GOLD := Color("ffd45c")
const GREEN := GoodsLook.COPPER_GREEN
const FLECK := Color("f3dcc0")
const FRIENDS := Color("9fd0e6")

# How big the picture of the rock is, in dots, to go right to the edges of the widest board, and how big each lump in it is.
# What was wrong, by Splitting.trouble: when the rock groans, and when it's cracked for it.
const GROANED := {
	Splitting.TOO_HARD: "Too hard! That one was nearly in.",
	Splitting.ALREADY_IN: "That one was in already!",
	Splitting.TOO_FAR_AHEAD: "Too far ahead of the next one!",
}
const CRACKED := {
	Splitting.TOO_HARD: "It cracked. Too hard, and that one was nearly in.",
	Splitting.ALREADY_IN: "It cracked. That one was in already.",
	Splitting.TOO_FAR_AHEAD: "It cracked. That one was too far ahead of the next.",
	Splitting.OUT_OF_BLOWS: "It cracked. Out of blows, with a wedge still to go in.",
	Splitting.ONE_BENT: "All in, but one was hit too hard and bent.",
}
const PICTURE := Vector2i(168, 64)
const LUMPS := 12

# {[a deposit's number, its kind]: its rock}. Only the last few are kept.
static var _rocks := {}

# What's shown: what's been done to the deposit, what it's like inside, a number of its own, whether a friend's light shows the hollows, and what there is to do.
var work := {}
var shape := {}
var number := 0
var is_lit := false
# Whether each wedge says how many more light taps it wants (Perks.COUNTS).
var counts := false
var stage := ""
# What was wrong with the last blow, if anything: see Splitting.trouble.
var _trouble := ""
# {spot: whether it's hollow} for what I've heard so far.
var known := {}
# Which wedge each friend's just struck: {name: {"spot", "since"}}.
var _friends := {}
# Where each wedge's top is drawn, on its way to where it should be, as how much of it's still out from 0 to 1.
var _out := {}
var _dusts: Array = []
var _ripples: Array = []
var _shakes := 0.0
var _split_since := 0.0
var _since_stir := 0.0
# The left button: where it went down, whether it's a drag since, and the last x that was listened at.
var _pressed_at := Vector2.ZERO
var _press_spot := -1
var _knew := false
var _is_drag := false
var _heard_x := 0.0
# The blow being wound up: its spot or -1, for how long, and whether it's the right button's, which needs no holding.
var _spot := -1
var _wound := 0.0
var _is_right := false
var _was_let_go := false
# Asked for before I'd recovered from the last one. If the wedge is gold by the time it would land, it was a click too many.
var _was_early := false
var _rests := 0.0
# How long till I can strike again, after I've made it groan.
var _waits := 0.0
# The hammer coming down: the spot it's on, and since when.
var _fell_on := -1
var _fell_since := 9.0
var _has_struck := false


# From WedgeStrip, whenever it changes. did is what happened to it (see Digging._show), or {}.
func show_work(now: Dictionary, about: Dictionary, its_number: int, doing: String, did := {}) -> void:
	work = now
	number = its_number
	shape = about
	if doing != stage:
		_spot = -1
		_press_spot = -1
	stage = doing
	for one in work.wedges:
		_out.get_or_add(one.spot, 1.0)
	for spot in _out.keys():
		if Splitting.wedge_at(work, spot) < 0:
			_out.erase(spot)
	match did.get("did", ""):
		"wedge":
			var is_stuck: bool = shape.spots[did.spot].is_hollow
			known[did.spot] = is_stuck
			_puff(spot_at(did.spot), 7 if is_stuck else 3)
		"loosen":
			_puff(spot_at(did.spot), 3)
		"strike":
			if did.by != Session.me:
				_friends[did.by] = {"spot": did.spot, "since": 0.0}
			_puff(spot_at(did.spot), 3 + did.worth)
			_trouble = did.trouble
			var i := Splitting.wedge_at(work, did.spot)
			if i >= 0 and Splitting.is_right(work.wedges[i], shape):
				_ripples.append({"at": spot_at(did.spot), "t": 0.0, "color": GOLD})
			if did.groaned or work.is_down:
				_shakes = 0.45
			if did.groaned and did.by == Session.me:
				_waits = Splitting.WAITS
				_spot = -1


# How long since my hammer last came down.
func since_blow() -> float:
	return _fell_since


func is_busy() -> bool:
	return _spot >= 0 or _fell_since < 0.35


# At most four lines each, which is what WedgeStrip has room for, so it never changes size under the mouse.
func says() -> String:
	if work.is_empty():
		return ""
	match stage:
		Splitting.WEDGE:
			if work.wedges.any(func(one): return one.jam > 0):
				return "Stuck in a hollow! Click it till it comes loose"
			if work.wedges.is_empty() and known.is_empty() and not is_lit:
				return "Drag along the crack. A ring is solid, a dull knock is hollow"
			return "Click a solid spot to set a wedge"
		Splitting.STRIKE:
			if _waits > 0.0:
				return GROANED.get(_trouble, "It groaned!") + " Hold off till it settles"
			if work.groans > 0:
				return "Once more and it cracks. Go gently, and keep them even"
			if range(work.wedges.size()).any(func(i): return not Splitting.is_gold(work.wedges[i], shape) and Splitting.lead(work, shape, i, work.wedges[i].driven) >= Splitting.AHEAD - 1):
				return "One's well ahead. Do the next, or the rock will groan"
			if work.blows == 0:
				return "The rock only takes %d blows. Click for a light one, hold for one worth three" % shape.blows
			return "Gold lines are its last three taps. Stop when it's gold"
		Splitting.COLLECT:
			return "A clean split! Collect it with your pickaxe" if Splitting.is_clean(work, shape) else CRACKED.get(_trouble, "It's cracked.") + " Collect what's there"
	return ""


# Where a spot is on the board, in dots.
func spot_at(spot: int) -> Vector2:
	var across: float = shape.spots[spot].at
	return Vector2(roundf(across * WIDE), _crack_y(across))


func _crack_y(across: float) -> float:
	return roundf(CRACK_TOP + CRACK_HIGH * Splitting.crack_at(shape, across))


# The spot the mouse is at, or -1. Anywhere up or down the board counts, as only one's that far along.
func _spot_under() -> int:
	var best := -1
	var least := NEAR
	for i in shape.get("spots", []).size():
		var far := absf(spot_at(i).x - mouse.x)
		if far < least:
			least = far
			best = i
	return best if mouse.y >= 0.0 and mouse.y <= HIGH else -1


func _wedge(spot: int) -> Dictionary:
	var i := Splitting.wedge_at(work, spot) if spot >= 0 else -1
	return work.wedges[i] if i >= 0 else {}


func _gui_input(event: InputEvent) -> void:
	super(event)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			_wind_up(true)
		accept_event()
	elif event is InputEventMouse and _since_stir > Digging.QUIET / 4.0:
		_since_stir = 0.0
		stirred.emit()


func _pressed() -> void:
	if stage == Splitting.STRIKE:
		_wind_up(false)
		return
	_press_spot = -1
	if stage != Splitting.WEDGE:
		return
	_pressed_at = mouse
	_heard_x = mouse.x
	_is_drag = false
	var spot := _spot_under()
	if spot < 0:
		return
	_press_spot = spot
	_knew = known.has(spot) or is_lit
	if _wedge(spot).is_empty():
		_listen(spot)


# A click that never moved sets a wedge where it was, unless I've heard already that it's hollow. Hearing it as I press, there's time
# to slide off before letting go.
func _let_go() -> void:
	if stage == Splitting.STRIKE:
		_was_let_go = true
		return
	if stage != Splitting.WEDGE or _press_spot < 0 or _is_drag:
		return
	var one := _wedge(_press_spot)
	if one.get("jam", 0) > 0:
		if _rests <= 0.0:
			_rests = RECOVERS
			_fell_on = _press_spot
			_fell_since = 0.0
			rang.emit("hollow", 0.7, 1.2)
			loosen_wanted.emit(_press_spot)
	elif one.is_empty() and not (_knew and shape.spots[_press_spot].is_hollow):
		wedge_wanted.emit(_press_spot)


# One tap at a spot, to hear what's behind it.
func _listen(spot: int) -> void:
	var is_hollow: bool = shape.spots[spot].is_hollow
	known[spot] = is_hollow
	if is_hollow:
		rang.emit("hollow", 0.9, 1.0)
		_puff(spot_at(spot), 5)
	else:
		rang.emit("wedge", 0.5, 1.15)
		_ripples.append({"at": spot_at(spot), "t": 0.0, "color": CHALK})


func _wind_up(is_right: bool) -> void:
	var one := _wedge(_spot_under())
	if stage != Splitting.STRIKE or one.is_empty() or _spot >= 0 or _waits > 0.0:
		return
	_spot = one.spot
	_was_early = _rests > 0.0
	_wound = 0.0
	_is_right = is_right
	_was_let_go = false


func _work(delta: float) -> void:
	_since_stir += delta
	_fell_since += delta
	_rests = maxf(_rests - delta, 0.0)
	_waits = maxf(_waits - delta, 0.0)
	_shakes = maxf(_shakes - delta, 0.0)
	_split_since = _split_since + delta if stage == Splitting.COLLECT else 0.0
	for name in _friends.keys():
		_friends[name].since += delta
		if _friends[name].since > 0.5:
			_friends.erase(name)
	for list: Array in [_dusts, _ripples]:
		for one in list:
			one.t += delta
	for one in _dusts:
		one.at += one.speed * delta
		one.speed.y += 60.0 * delta
	_dusts = _dusts.filter(func(one): return one.t < one.ends)
	_ripples = _ripples.filter(func(one): return one.t < 0.5)
	for one in work.get("wedges", []):
		var still: float = 1.0 - float(one.driven) / shape.spots[one.spot].needs
		_out[one.spot] = move_toward(_out.get(one.spot, 1.0), still, delta * 5.0)
	if stage == Splitting.WEDGE and is_held:
		_drag_along()
	if _spot >= 0 and _rests <= 0.0:
		_swing(delta)


# Every spot the mouse has gone past since I last looked is listened at.
func _drag_along() -> void:
	if not _is_drag and mouse.distance_to(_pressed_at) > DRAGS:
		_is_drag = true
	if not _is_drag:
		return
	for i in shape.spots.size():
		var x := spot_at(i).x
		if i != _press_spot and _wedge(i).is_empty() and x != _heard_x and (x - _heard_x) * (x - mouse.x) <= 0.0:
			_listen(i)
	if mouse.x != _heard_x:
		_press_spot = -1
	_heard_x = mouse.x


# Let go early it's a light blow. Held, or with the right button, it comes down hard by itself once it's wound right up.
func _swing(delta: float) -> void:
	var one := _wedge(_spot)
	if one.is_empty() or _was_early and Splitting.is_gold(one, shape):
		_spot = -1
		return
	_wound += delta
	var is_heavy := _wound >= WINDS_UP
	if not is_heavy and (_is_right or not _was_let_go):
		return
	var spot := _spot
	_spot = -1
	_rests = RECOVERS
	_fell_on = spot
	_fell_since = 0.0
	_has_struck = true
	var worth := Splitting.HEAVY if is_heavy else Splitting.LIGHT
	var after := Splitting.blow(work, shape, Splitting.wedge_at(work, spot), worth)
	rang.emit("wedge", 1.0 if is_heavy else 0.6, high_of(after.driven, shape.spots[spot].needs, after.is_over))
	struck.emit(spot, is_heavy, one.driven)


# How high a wedge rings: up as it goes in, and well up once it's gold. One that's gone past gold thuds.
static func high_of(driven: int, needs: int, is_over := false) -> float:
	return 0.5 if is_over else 1.7 if driven >= needs else lerpf(0.7, 1.3, float(driven) / needs)


func _puff(at: Vector2, many: int) -> void:
	for i in many:
		_dusts.append({"at": at + Vector2(randf_range(-3.0, 3.0), 0.0), "speed": Vector2(randf_range(-16.0, 16.0), randf_range(-26.0, -6.0)), "t": 0.0, "ends": randf_range(0.25, 0.55)})


# Drawing.

func _draw() -> void:
	if work.is_empty() or shape.is_empty():
		return
	var shake := Vector2(roundf(sin(_time * 90.0)), 0.0) if _shakes > 0.0 else Vector2.ZERO
	_draw_rock(shake)
	_draw_crack(shake)
	if stage == Splitting.COLLECT:
		_draw_dust()
		return
	for i in shape.spots.size():
		if _wedge(i).is_empty():
			_draw_spot(i)
	if stage == Splitting.STRIKE:
		_draw_strain()
	for one in work.wedges:
		_draw_wedge(one, shake)
	for one in _ripples:
		_draw_ripple(one)
	_draw_dust()
	for one in work.wedges if counts else []:
		_draw_count(one)
	for name in _friends:
		var one: Dictionary = _friends[name]
		if not _wedge(one.spot).is_empty():
			_draw_hammer(_top_of(one.spot), 0.0 if one.since > FALLS else 0.5, FRIENDS)
	_draw_mine()


# Rough rock right to the board's edges, with the ore showing in it, some of it twinkling.
func _draw_rock(shake: Vector2) -> void:
	var each := dot()
	draw_rect(Rect2(Vector2.ZERO, size), ROCKS[shape.kind][0])
	var from := (Vector2(WIDE, HIGH) - Vector2(PICTURE)) / 2.0
	draw_texture_rect(_rock_of(number, shape.kind), Rect2(corner() + (from + shake) * each, Vector2(PICTURE) * each), false)
	for i in 10 if ORES.has(shape.kind) else 0:
		if int(_time * 1.6 + i * 1.7) % 4 == 0:
			var at := _fleck(number, i) + from + shake
			px(at.x + 1, at.y, 1, 1, FLECK)


static func _fleck(n: int, i: int) -> Vector2:
	return Vector2(posmod(i * 53 + n * 17, PICTURE.x - 8) + 4, posmod(i * 29 + n * 11, PICTURE.y - 20) + 10)


# A picture of its rock, always the same for the same one: lumps with a light side and a dark one, each shaded in dots.
static func _rock_of(n: int, kind: int) -> Texture2D:
	var key := Vector2i(n, kind)
	if _rocks.has(key):
		return _rocks[key]
	if _rocks.size() > 6:
		_rocks.clear()
	var luck := RandomNumberGenerator.new()
	luck.seed = n * 7919 + 3
	var across := PICTURE.x / LUMPS + 3
	var down := PICTURE.y * 3 / (LUMPS * 2) + 3
	var middles := PackedVector2Array()
	var shades := PackedInt32Array()
	for i in across * down:
		middles.append(Vector2((i % across - 0.5 + luck.randf_range(-0.42, 0.42)) * LUMPS, (i / across - 0.5 + luck.randf_range(-0.42, 0.42)) * LUMPS * 2 / 3.0))
		shades.append(luck.randi() % 3)
	var image := Image.create(PICTURE.x, PICTURE.y, false, Image.FORMAT_RGB8)
	for y in PICTURE.y:
		for x in PICTURE.x:
			var spot := Vector2(x, y)
			var home := x / LUMPS + 1 + (y * 3 / (LUMPS * 2) + 1) * across
			# The nearest middle and the next. Between them is a lump's edge.
			var near := INF
			var next := INF
			var which := 0
			for off_y in [-across, 0, across]:
				for off_x in [-1, 0, 1]:
					var i: int = home + off_y + off_x
					if i < 0 or i >= middles.size():
						continue
					var away: Vector2 = (middles[i] - spot) * Vector2(1.0, 1.5)
					var far := away.length()
					if far < near:
						next = near
						near = far
						which = i
					elif far < next:
						next = far
			var from := spot - middles[which]
			var slope := from.x * 0.5 + from.y
			var is_dot := (x + y) % 2 == 0
			var color: Color = ROCKS[kind][shades[which]]
			if next - near < 1.1:
				color = ROCK_DARK if slope > -1.5 else ROCK_LIGHT if is_dot else color
			elif slope > 3.0 and is_dot:
				color = ROCK_DARK
			elif slope < -3.5 and is_dot:
				color = ROCK_LIGHT
			image.set_pixel(x, y, color)
	for i in 10 if ORES.has(kind) else 0:
		var at := Vector2i(_fleck(n, i))
		image.fill_rect(Rect2i(at, Vector2i(3, 2)), ORES[kind][0])
		image.fill_rect(Rect2i(at + Vector2i(1, -1), Vector2i(2, 1)), ORES[kind][0].lightened(0.25))
	_rocks[key] = ImageTexture.create_from_image(image)
	return _rocks[key]


func _draw_crack(shake: Vector2) -> void:
	# Once it's come away, the lower part drops and there's what's in it all along the break.
	var gap := roundf(minf(_split_since * 26.0, 9.0)) if stage == Splitting.COLLECT else 0.0
	var from := -int(corner().x / dot()) - 1
	var is_clean := Splitting.is_clean(work, shape)
	var bands: Array = ORES[shape.kind] if ORES.has(shape.kind) else EggLook.BANDS[ThunderEggs.COLORINGS[shape.coloring]].slice(1, 3)
	for x in range(from, WIDE - from):
		var across := float(x) / WIDE
		var y := _crack_y(across) + shake.y
		if not is_clean and gap > 0.0:
			# Short, it's broken off in steps, not along the crack.
			y += float(posmod(int(x / 9.0) * 37 + number, 9)) - 4.0
		px(x + shake.x, y, 1, 2 + gap, DEEP)
		px(x + shake.x, y + 2 + gap, 1, 1, LIP)
		# In clumps, more of them in a clean one.
		var clump := posmod(int(x / 4.0) * 5 + number, 9)
		if gap > 3.0 and clump < (2 if not is_clean else 5):
			var tall := minf(gap - 2.0, 2.0 + clump % 3)
			px(x, y + 2 + gap - tall, 1, tall, bands[0] if clump != 1 else bands[1])
			px(x, y + 2 + gap - tall, 1, 1, bands[0].lightened(0.3) if clump != 1 else FLECK)
		if stage in [Splitting.WEDGE, Splitting.STRIKE] and posmod(x, 5) < 3 and not _is_near_spot(x):
			px(x + shake.x, y - 2, 1, 1, CHALK)
	# A groan leaves short cracks running down from the main one.
	for g in work.groans:
		for k in 3:
			var x := float(posmod(number * 23 + g * 41 + k * 31, WIDE - 16) + 8)
			var y := _crack_y(x / WIDE) + 3.0 + gap
			for step in 9:
				px(x + shake.x, y + step, 1 if step > 5 else 2, 1, DEEP)
				x += float((step * 5 + k * 3 + g) % 3 - 1)


# The chalk along the crack stops short of each spot's ring, so the rings are clear.
func _is_near_spot(x: int) -> bool:
	return range(shape.spots.size()).any(func(i): return absf(spot_at(i).x - x) < 7.0)


# Where a wedge could go: a chalk ring. Once it's heard, or a friend's light shows it, a hollow's a dark gap and a solid one has a
# bright middle.
func _draw_spot(i: int) -> void:
	var at := spot_at(i) + Vector2(0, 1)
	var is_known := known.has(i) or is_lit
	var is_hollow: bool = shape.spots[i].is_hollow
	if is_known and is_hollow:
		disc(at, 4.0, DEEP)
		px(at.x - 3, at.y + 4, 7, 1, LIP)
		px(at.x - 2, at.y - 1, 2, 1, ROCK_DARK)
		return
	for k in 28:
		var around := at + Vector2.from_angle(k * TAU / 28.0) * 4.6
		px(around.x, around.y + 1, 1, 1, ROCK_DARK)
	for k in 28:
		var around := at + Vector2.from_angle(k * TAU / 28.0) * 4.6
		px(around.x, around.y, 1, 1, CHALK)
	if is_known:
		px(at.x - 1, at.y - 1, 3, 3, GOLD)
		px(at.x, at.y - 1, 1, 1, Color.WHITE)
	elif i == 0 and known.is_empty() and work.wedges.is_empty() and not is_held:
		arrow(at + Vector2(0, -3))


func _top_of(spot: int) -> Vector2:
	return spot_at(spot) + Vector2(0, 1 - roundf(STANDS * _out.get(spot, 1.0)))


# It stands as high whatever it needs, and is flush once it's had it, so the lower its marks are down its side the less each blow
# moves it. There's one for each of its last three blows: while the lowest still shows, there's room for a heavy one.
func _draw_wedge(one: Dictionary, shake: Vector2) -> void:
	var at := spot_at(one.spot) + Vector2(0, 1) + shake
	if one.jam > 0:
		# Stuck crooked, with a dot for each click it still wants.
		disc(at, 4.0, DEEP)
		rod(at + Vector2(1, 1), at + Vector2(5, -11), 5, STEEL_DARK)
		rod(at + Vector2(1, 0), at + Vector2(5, -11), 3, STEEL)
		px(at.x + 2, at.y - 14, 8, 2, STEEL_LIGHT)
		for i in one.jam:
			px(at.x - 6 + i * 4, at.y - 19, 3, 3, DEEP)
			px(at.x - 6 + i * 4, at.y - 19, 2, 2, DUST)
		return
	var needs: int = shape.spots[one.spot].needs
	var tall := roundf(STANDS * _out.get(one.spot, 1.0))
	if one.is_over and tall <= 1.0:
		# In too far, and bent: dull, with its head knocked over to one side.
		px(at.x - 6, at.y - 2, 12, 5, DEEP)
		px(at.x - 5, at.y, 9, 2, STEEL_DARK)
		px(at.x - 2, at.y - 2, 8, 2, STEEL_DARK)
		px(at.x + 2, at.y - 4, 5, 2, STEEL)
		px(at.x + 5, at.y - 3, 3, 2, STEEL_DARK)
		return
	if Splitting.is_gold(one, shape) and tall <= 1.0:
		# Flush, and shining.
		px(at.x - 5, at.y - 2, 11, 5, DEEP)
		px(at.x - 4, at.y - 1, 9, 3, GOLD)
		px(at.x - 3, at.y - 1, 6, 1, Color.WHITE)
		var beat := int(_time * 3.0 + one.spot) % 4
		for k in 4:
			var way := Vector2.from_angle(k * TAU / 4.0 + PI / 4.0) * (6.0 + beat % 2)
			px(at.x + way.x, at.y + way.y * 0.8, 1, 1, GOLD)
		return
	var top := at.y - tall
	px(at.x + 4, top + 2, 2, tall, Color(0.0, 0.0, 0.0, 0.3))
	px(at.x - 4, top, 9, tall + 1, DEEP)
	px(at.x - 3, top, 7, tall, STEEL)
	px(at.x - 3, top, 2, tall, STEEL_LIGHT)
	px(at.x + 2, top, 2, tall, STEEL_DARK)
	for k in [1, 2, 3]:
		var down := roundf(STANDS * k / needs)
		if down <= tall:
			px(at.x - 3, top + down - 1, 7, 1, GOLD)
	px(at.x - 5, top - 2, 11, 3, DEEP)
	px(at.x - 4, top - 2, 9, 2, STEEL_LIGHT)
	# The rock it's gone into, over its foot.
	px(at.x - 5, at.y + 1, 11, 1, LIP)


# How many more light taps it wants, under it, where no hammer's in the way. None for one that's in, or stuck.
func _draw_count(one: Dictionary) -> void:
	var left: int = shape.spots[one.spot].needs - one.driven
	if left <= 0 or one.jam > 0 or one.is_over:
		return
	var words := str(left)
	var wide := Brush.words_size(words, -1.0, Brush.WORDS).x
	var at := corner() + (spot_at(one.spot) + Vector2(0.5, 7.0)) * dot() + Vector2(-wide / 2.0, Brush.capital(Brush.WORDS))
	draw_rect(Rect2(at - Vector2(5.0, Brush.capital(Brush.WORDS) + 4.0), Vector2(wide + 10.0, Brush.capital(Brush.WORDS) + 8.0)), DEEP)
	Brush.write(self, words, at, CHALK, Brush.WORDS)


# Between one wedge and a next that it's a long way ahead of, the rock's under strain: one hairline, then two before it groans.
func _draw_strain() -> void:
	for i in work.wedges.size() - 1:
		var one: Dictionary = work.wedges[i]
		var other: Dictionary = work.wedges[i + 1]
		var ahead: int = one.driven - other.driven if not Splitting.is_gold(other, shape) and one.driven > other.driven else other.driven - one.driven if not Splitting.is_gold(one, shape) else 0
		var from := spot_at(one.spot).x + 6.0
		var to := spot_at(other.spot).x - 6.0
		for line in clampi(ahead - 1, 0, 2):
			for x in range(int(from), int(to)):
				var y := _crack_y(float(x) / WIDE) + 5.0 + line * 3.0 + float(absi(x * 7 + line * 3) % 3)
				px(x, y, 1, 1, DEEP)


func _draw_ripple(one: Dictionary) -> void:
	var wide: float = 4.0 + one.t * 22.0
	for k in 16:
		if k % 2 == 0 or one.t < 0.2:
			var at: Vector2 = one.at + Vector2(0, 1) + Vector2.from_angle(k * TAU / 16.0) * Vector2(wide, wide * 0.7)
			px(at.x, at.y, 2 if one.t < 0.25 else 1, 1, one.color)


func _draw_dust() -> void:
	for one in _dusts:
		px(one.at.x, one.at.y, 2 if one.t < one.ends * 0.6 else 1, 2 if one.t < one.ends * 0.6 else 1, DUST)


# My hammer: over the wedge I'm at, up behind as it's wound up, and down on its head. A ring fills as it winds up.
func _draw_mine() -> void:
	if stage != Splitting.STRIKE and not (stage == Splitting.WEDGE and _fell_since < 0.3):
		return
	if _waits > 0.0 and _fell_since > 0.3:
		# How long there still is to wait, where the hammer would be.
		ring(mouse.clamp(Vector2.ONE * 10.0, Vector2(WIDE, HIGH) - Vector2.ONE * 10.0), 7.0, 1.0 - _waits / Splitting.WAITS, STEEL_LIGHT)
		return
	if _fell_since < 0.25 and not _wedge(_fell_on).is_empty():
		_draw_hammer(_top_of(_fell_on), 0.45 if _fell_since < FALLS * 0.4 else 0.0, GOLD)
		return
	var spot := _spot if _spot >= 0 else _spot_under()
	var one := _wedge(spot)
	if one.is_empty():
		if stage == Splitting.STRIKE and not _has_struck:
			arrow(_top_of(work.wedges[0].spot) + Vector2(0, -3))
		return
	var top := _top_of(spot)
	var up := clampf(_wound / WINDS_UP, 0.0, 1.0) if _spot >= 0 and _rests <= 0.0 else 0.0
	_draw_hammer(top, 0.4 + 0.6 * up, GOLD)
	if up > 0.15:
		ring(top + Vector2(0, -1), 8.0, up)


# Its head's square on the wedge at lift 0, and swung up and back by 1. The handle runs down to the right, with a band in whose it is.
func _draw_hammer(top: Vector2, lift: float, whose: Color) -> void:
	var turn := -lift * 0.9
	var hands := top + Vector2(17, 3)
	var head := hands + Vector2(-17, -6).rotated(-turn)
	rod(hands, head, 3, HANDLE_DARK)
	rod(hands + Vector2(0, -1), head + Vector2(0, -1), 1, HANDLE)
	disc(hands.lerp(head, 0.35), 1.0, whose)
	var down := Vector2(0, 3).rotated(-turn)
	rod(head - down, head + down, 6, DEEP)
	rod(head - down * 0.9, head + down * 0.9, 4, STEEL_DARK)
	rod(head - down * 0.9 + Vector2(-1, 0), head + down * 0.9 + Vector2(-1, 0), 1, STEEL_LIGHT)
