class_name WedgeBoard
extends MetalBoard

# A slab's face up close, with its crack across it. Dragged along, each marked spot rings or knocks as I pass: solid or hollow. A click
# at a solid one sets a wedge, and once they're all in they're struck, a click for a light blow or a hold for a heavy one, until
# each sits flush and sings. WedgeStrip shows it the slab as the host has it, and hears what I want done.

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
const ROCKS := [Color("6d5450"), Color("7b605a"), Color("8a6e65")]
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
const PICTURE := Vector2i(168, 64)
const LUMPS := 12

# {a slab's number: its rock}. Only the last few are kept.
static var _rocks := {}

# What's shown: the slab and what it's like inside, whether a friend's light shows the hollows, and what there is to do.
var slab := {}
var shape := {}
var is_lit := false
var stage := ""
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
# Asked for before I'd recovered from the last one. If the wedge sings by the time it would land, it was a click too many.
var _was_early := false
var _rests := 0.0
# The hammer coming down: the spot it's on, and since when.
var _fell_on := -1
var _fell_since := 9.0
var _has_struck := false


# From WedgeStrip, whenever the slab changes. did is what happened to it (see Digging._show), or {}.
func show_slab(now: Dictionary, about: Dictionary, doing: String, did := {}) -> void:
	slab = now
	shape = about
	if doing != stage:
		_spot = -1
		_press_spot = -1
	stage = doing
	for one in slab.wedges:
		_out.get_or_add(one.spot, 1.0)
	for spot in _out.keys():
		if Slabs.wedge_at(slab, spot) < 0:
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
			var i := Slabs.wedge_at(slab, did.spot)
			if i >= 0 and Slabs.sings(slab.wedges[i], shape):
				_ripples.append({"at": spot_at(did.spot), "t": 0.0, "color": GOLD})
			if did.groaned or slab.is_down:
				_shakes = 0.45


# How long since my hammer last came down.
func since_blow() -> float:
	return _fell_since


func is_busy() -> bool:
	return _spot >= 0 or _fell_since < 0.35


# At most four lines each, which is what WedgeStrip has room for, so it never changes size under the mouse.
func says() -> String:
	if slab.is_empty():
		return ""
	match stage:
		Slabs.WEDGE:
			if slab.wedges.any(func(one): return one.jam > 0):
				return "Stuck in a hollow! Click it till it comes loose"
			if slab.wedges.is_empty() and known.is_empty() and not is_lit:
				return "Drag along the crack. A ring is solid, a dull knock is hollow"
			return "Click a solid spot to set a wedge"
		Slabs.STRIKE:
			if slab.groans > 0:
				return "It groaned! Once more and it snaps. Go gently, and keep them even"
			if range(slab.wedges.size()).any(func(i): return not Slabs.sings(slab.wedges[i], shape) and Slabs.lead(slab, shape, i, slab.wedges[i].driven) >= Slabs.AHEAD - 1):
				return "One's well ahead. Do the next, or the slab will groan"
			if slab.wedges.all(func(one): return one.driven == 0):
				return "Click to tap one. Hold to hit as hard as three taps"
			return "Gold lines are its last three taps. Stop when it sings"
		Slabs.BREAK:
			return "It snapped short. Break it up with your pickaxe" if slab.is_short else "A clean split! Break it up with your pickaxe"
	return ""


# Where a spot is on the board, in dots.
func spot_at(spot: int) -> Vector2:
	var across: float = shape.spots[spot].at
	return Vector2(roundf(across * WIDE), _crack_y(across))


func _crack_y(across: float) -> float:
	return roundf(CRACK_TOP + CRACK_HIGH * Slabs.crack_at(shape, across))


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
	var i := Slabs.wedge_at(slab, spot) if spot >= 0 else -1
	return slab.wedges[i] if i >= 0 else {}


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
	if stage == Slabs.STRIKE:
		_wind_up(false)
		return
	_press_spot = -1
	if stage != Slabs.WEDGE:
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
	if stage == Slabs.STRIKE:
		_was_let_go = true
		return
	if stage != Slabs.WEDGE or _press_spot < 0 or _is_drag:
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
	if stage != Slabs.STRIKE or one.is_empty() or _spot >= 0:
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
	_shakes = maxf(_shakes - delta, 0.0)
	_split_since = _split_since + delta if stage == Slabs.BREAK else 0.0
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
	for one in slab.get("wedges", []):
		var still: float = 1.0 - float(one.driven) / shape.spots[one.spot].needs
		_out[one.spot] = move_toward(_out.get(one.spot, 1.0), still, delta * 5.0)
	if stage == Slabs.WEDGE and is_held:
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
	if one.is_empty() or _was_early and Slabs.sings(one, shape):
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
	var worth := Slabs.HEAVY if is_heavy else Slabs.LIGHT
	var after := Slabs.blow(slab, shape, Slabs.wedge_at(slab, spot), worth)
	rang.emit("wedge", 1.0 if is_heavy else 0.6, high_of(after.driven, shape.spots[spot].needs))
	struck.emit(spot, is_heavy, one.driven)


# How high a wedge rings: up as it goes in, and well up once it sings.
static func high_of(driven: int, needs: int) -> float:
	return 1.7 if driven >= needs else lerpf(0.7, 1.3, float(driven) / needs)


func _puff(at: Vector2, many: int) -> void:
	for i in many:
		_dusts.append({"at": at + Vector2(randf_range(-3.0, 3.0), 0.0), "speed": Vector2(randf_range(-16.0, 16.0), randf_range(-26.0, -6.0)), "t": 0.0, "ends": randf_range(0.25, 0.55)})


# Drawing.

func _draw() -> void:
	if slab.is_empty() or shape.is_empty():
		return
	var shake := Vector2(roundf(sin(_time * 90.0)), 0.0) if _shakes > 0.0 else Vector2.ZERO
	_draw_rock(shake)
	_draw_crack(shake)
	if stage == Slabs.BREAK:
		_draw_dust()
		return
	for i in shape.spots.size():
		if _wedge(i).is_empty():
			_draw_spot(i)
	if stage == Slabs.STRIKE:
		_draw_strain()
	for one in slab.wedges:
		_draw_wedge(one, shake)
	for one in _ripples:
		_draw_ripple(one)
	_draw_dust()
	for name in _friends:
		var one: Dictionary = _friends[name]
		if not _wedge(one.spot).is_empty():
			_draw_hammer(_top_of(one.spot), 0.0 if one.since > FALLS else 0.5, FRIENDS)
	_draw_mine()


# Rough rock right to the board's edges, with copper showing in it, some of it twinkling.
func _draw_rock(shake: Vector2) -> void:
	var each := dot()
	draw_rect(Rect2(Vector2.ZERO, size), ROCKS[0])
	var from := (Vector2(WIDE, HIGH) - Vector2(PICTURE)) / 2.0
	draw_texture_rect(_rock_of(slab.n), Rect2(corner() + (from + shake) * each, Vector2(PICTURE) * each), false)
	for i in 10:
		if int(_time * 1.6 + i * 1.7) % 4 == 0:
			var at := _fleck(slab.n, i) + from + shake
			px(at.x + 1, at.y, 1, 1, FLECK)


static func _fleck(n: int, i: int) -> Vector2:
	return Vector2((i * 53 + n * 17) % (PICTURE.x - 8) + 4, (i * 29 + n * 11) % (PICTURE.y - 20) + 10)


# A picture of a slab's rock, always the same for the same one: lumps with a light side and a dark one, each shaded in dots.
static func _rock_of(n: int) -> Texture2D:
	if _rocks.has(n):
		return _rocks[n]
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
			var color: Color = ROCKS[shades[which]]
			if next - near < 1.1:
				color = ROCK_DARK if slope > -1.5 else ROCK_LIGHT if is_dot else color
			elif slope > 3.0 and is_dot:
				color = ROCK_DARK
			elif slope < -3.5 and is_dot:
				color = ROCK_LIGHT
			image.set_pixel(x, y, color)
	for i in 10:
		var at := Vector2i(_fleck(n, i))
		image.fill_rect(Rect2i(at, Vector2i(3, 2)), GREEN)
		image.fill_rect(Rect2i(at + Vector2i(1, -1), Vector2i(2, 1)), GREEN.lightened(0.25))
	_rocks[n] = ImageTexture.create_from_image(image)
	return _rocks[n]


func _draw_crack(shake: Vector2) -> void:
	# Once it's come away, the lower part drops and there's copper all along the break.
	var gap := roundf(minf(_split_since * 26.0, 9.0)) if stage == Slabs.BREAK else 0.0
	var from := -int(corner().x / dot()) - 1
	for x in range(from, WIDE - from):
		var across := float(x) / WIDE
		var y := _crack_y(across) + shake.y
		if slab.is_short and gap > 0.0:
			# Short, it's broken off in steps, not along the crack.
			y += float(absi((int(x / 9.0) * 37 + slab.n) % 9)) - 4.0
		px(x + shake.x, y, 1, 2 + gap, DEEP)
		px(x + shake.x, y + 2 + gap, 1, 1, LIP)
		# In clumps, more of them in a clean one.
		var clump := posmod(int(x / 4.0) * 5 + slab.n, 9)
		if gap > 3.0 and clump < (2 if slab.is_short else 5):
			var tall := minf(gap - 2.0, 2.0 + clump % 3)
			px(x, y + 2 + gap - tall, 1, tall, GREEN if clump != 1 else GoodsLook.COPPER_SHINE)
			px(x, y + 2 + gap - tall, 1, 1, GREEN.lightened(0.3) if clump != 1 else FLECK)
		if stage in [Slabs.WEDGE, Slabs.STRIKE] and posmod(x, 5) < 3 and not _is_near_spot(x):
			px(x + shake.x, y - 2, 1, 1, CHALK)
	# A groan leaves short cracks running down from the main one.
	for g in slab.groans:
		for k in 3:
			var x := float((slab.n * 23 + g * 41 + k * 31) % (WIDE - 16) + 8)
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
	elif i == 0 and known.is_empty() and slab.wedges.is_empty() and not is_held:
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
	if Slabs.sings(one, shape) and tall <= 1.0:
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


# Between one wedge and a next that it's a long way ahead of, the rock's under strain: one hairline, then two before it groans.
func _draw_strain() -> void:
	for i in slab.wedges.size() - 1:
		var one: Dictionary = slab.wedges[i]
		var other: Dictionary = slab.wedges[i + 1]
		var ahead: int = one.driven - other.driven if not Slabs.sings(other, shape) and one.driven > other.driven else other.driven - one.driven if not Slabs.sings(one, shape) else 0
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
	if stage != Slabs.STRIKE and not (stage == Slabs.WEDGE and _fell_since < 0.3):
		return
	if _fell_since < 0.25 and not _wedge(_fell_on).is_empty():
		_draw_hammer(_top_of(_fell_on), 0.45 if _fell_since < FALLS * 0.4 else 0.0, GOLD)
		return
	var spot := _spot if _spot >= 0 else _spot_under()
	var one := _wedge(spot)
	if one.is_empty():
		if stage == Slabs.STRIKE and not _has_struck:
			arrow(_top_of(slab.wedges[0].spot) + Vector2(0, -3))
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
