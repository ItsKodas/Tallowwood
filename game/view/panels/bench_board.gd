class_name BenchBoard
extends MetalBoard

# What's being made at a bench, up close, for working at with the mouse. There are three ways, and each just goes round for as long as there's more
# to do: a saw dragged left and right, a hammer clicked, and bellows dragged up and down. Faster gets more done, up to a top. Nothing's ever missed or
# spoilt. Holding the button still does it too, slowly. It works on its own: BenchStrip says what's left, and hears each stroke.

signal stroked

# How far a pull has to go to be one, in dots, along the saw and up and down the bellows.
const PULLS := 10.0
const PUMPS := 7.0
# How far either side of the middle the saw goes, and the bellows' handle.
const SAWS := 17.0
const HANDLE := Vector2(9.0, 27.0)
# The mouse has to have been still this long for holding the button to do it instead.
const STILL := 0.3
# How far it can go, in dots, and still not be going anywhere.
const NUDGE := 1.5
const BLOW := 0.16
# As many as this can come at once before they're only for show.
const SPARE := 1.6
# How quickly what's drawn catches up with what's been done.
const CATCHES_UP := 9.0
const SLOWS := 1.4
# "Flat out" is from this much of the most I can do.
const NEARLY := 0.8
const MIDDLE := Vector2(56.0, 23.0)
const FLOOR := 35.0
const MOST_BITS := 40

const BARK := Color("6b4532")
const BARK_DARK := Color("4e3227")
const WOOD := Color("d9a066")
const WOOD_LIGHT := Color("ecc48a")
const WOOD_DARK := Color("b57d4b")
const STEEL := Color("c9d2d6")
const STEEL_DARK := Color("87949c")
const HANDLE_WOOD := Color("a8623c")
const ROCK := Color("9b938c")
const ROCK_LIGHT := Color("b8aea4")
const ROCK_DARK := Color("6d6765")
const CRACK := Color("4a4648")
const LEATHER := Color("7c4a35")
const LEATHER_DARK := Color("593326")
const COALS := Color("3a2c33")
# How far across the big rock is, a row at a time from the top, out of 1, so it's no ball.
const ROCK_SHAPE := [0.38, 0.55, 0.66, 0.8, 0.84, 0.93, 0.96, 1.0, 0.98, 1.0, 0.95, 0.97, 0.9]
# It's down to its last after this many lots, and the next one's rolled in.
const ROCK_LOTS := 6

var item := ""
var motion := Benches.HAMMER
# How many strokes have counted, in all.
var strokes := 0
# As fast as I can go now, in Benches' speeds: less when I'm worn out.
var top := Benches.FLAT_OUT
# Whether there's anything to do.
var is_on := true
# How many lots of this are left, with part of one for how far it's got. It's drawn as shown, which catches up.
var left := 0.0
var shown := 0.0
# The fewest lots it's shown, so one that's put back a little by the host's news isn't finished twice.
var _lowest := 0
# How fast I'm going, evened out, in Benches' speeds.
var speed := 0.0
# The same before it's evened out, up with each stroke and down between them.
var _beat := 0.0
var _spare := SPARE
var _since := 9.0
var _still := 9.0
# Where the mouse was when it last went anywhere.
var _was := Vector2.ZERO
# Which way the pull I'm on goes, 1 or -1, where it started and how far it's got, and whether it's counted.
var _way := 0.0
var _from := 0.0
var _far := 0.0
var _is_counted := false
# Where the saw is, across, or the handle, down. _goes_to is where it's off to by itself while the button's held still.
var _at := 0.0
var _goes_to := 1.0
var _blow := 0.0
var _hits_at := MIDDLE
var _heat := 0.3
# {at, going, color, t} for each bit that's flying.
var _bits: Array = []
# {t} for each lot that's just been finished, hopping off to the right.
var _hops: Array = []
var _luck := RandomNumberGenerator.new()


# What's on the bench now, and how many lots of it are left, or nothing with "".
func show_work(what: String, lots: float) -> void:
	if what != item:
		item = what
		motion = Benches.motion_of(what) if what != "" else motion
		shown = lots
		_lowest = ceili(lots)
		_way = 0.0
		_at = MIDDLE.x if motion == "saw" else HANDLE.x
	elif lots > left + 0.5:
		# More's been put in the queue.
		shown += roundf(lots - left)
		_lowest += roundi(lots - left)
	left = lots


# Whether I'm working away, for my character to show.
func is_busy() -> bool:
	return _since < 1.5 or is_held and is_on and _still > STILL


# As words, for how fast.
func pace_words() -> String:
	return "" if speed < 0.3 else "Taking it easy" if speed < 1.35 else "A steady pace" if speed < NEARLY * top else "Flat out!"


func how() -> String:
	return {"saw": "Hold and drag left and right", "bellows": "Hold and pump up and down"}.get(motion, "Click to hit it")


func _pressed() -> void:
	_still = 0.0
	_was = mouse
	if motion == Benches.HAMMER:
		_hit(mouse)
	else:
		_way = 0.0
		_from = _along()
		_far = _from


# Where the mouse is along the way it's dragged.
func _along() -> float:
	return mouse.x if motion == "saw" else mouse.y


func _work(delta: float) -> void:
	var rate: float = Benches.TOP[motion]
	_spare = minf(_spare + rate * top / Benches.FLAT_OUT * delta, SPARE)
	_since += delta
	_beat *= exp(-delta * SLOWS)
	speed = lerpf(speed, minf(_beat, top), 1.0 - exp(-delta * 4.0))
	_blow = maxf(_blow - delta / BLOW, 0.0)
	_heat = move_toward(_heat, clampf(0.25 + speed / Benches.FLAT_OUT * 0.7, 0.0, 1.0) if is_on else 0.1, delta * 0.8)
	_still += delta
	if mouse.distance_to(_was) > NUDGE:
		_was = mouse
		_still = 0.0
	if is_held and motion != Benches.HAMMER:
		_drag()
	if is_held and is_on and _still > STILL:
		_by_itself(delta, rate)
	elif is_held and motion == "saw":
		_at = lerpf(_at, clampf(mouse.x, MIDDLE.x - SAWS, MIDDLE.x + SAWS), 1.0 - exp(-delta * 40.0))
	elif is_held and motion == "bellows":
		_at = lerpf(_at, clampf(mouse.y, HANDLE.x, HANDLE.y), 1.0 - exp(-delta * 40.0))
	_catch_up(delta)
	for bit in _bits:
		bit.t += delta
		bit.going.y += delta * 90.0 * (-0.35 if bit.floats else 1.0)
		bit.at += bit.going * delta
	_bits = _bits.filter(func(bit): return bit.t < 0.7 and bit.at.y < FLOOR + 1.0)
	for hop in _hops:
		hop.t += delta * 1.7
	_hops = _hops.filter(func(hop): return hop.t < 1.0)


# A pull counts once it's gone far enough, and the next has to go the other way.
func _drag() -> void:
	var now := _along()
	if _way == 0.0:
		if absf(now - _from) > 1.5:
			_way = signf(now - _from)
			_far = now
			_is_counted = false
		return
	if (now - _far) * _way > 0.0:
		_far = now
	elif (_far - now) * _way > 2.0:
		_way = -_way
		_from = _far
		_far = now
		_is_counted = false
	if not _is_counted and absf(_far - _from) >= (PULLS if motion == "saw" else PUMPS):
		_is_counted = true
		_stroke()


# The button's held, and the mouse isn't going anywhere.
func _by_itself(delta: float, rate: float) -> void:
	var every := 1.0 / (rate * Benches.HELD * top / Benches.FLAT_OUT / Benches.FLAT_OUT)
	if motion == "saw":
		_at = move_toward(_at, MIDDLE.x + SAWS * 0.7 * _goes_to, SAWS * 1.4 / every * delta)
	elif motion == "bellows":
		_at = move_toward(_at, HANDLE.y if _goes_to > 0.0 else HANDLE.x, (HANDLE.y - HANDLE.x) / every * delta)
	if _since >= every:
		_goes_to = -_goes_to
		if motion == Benches.HAMMER:
			_hit(mouse)
		else:
			_stroke()


func _hit(at: Vector2) -> void:
	_blow = 1.0
	var room := Vector2(17.0, 11.0)
	_hits_at = at.clamp(MIDDLE - room, MIDDLE + Vector2(room.x, 4.0))
	_stroke()


# Any quicker than the top is for show.
func _stroke() -> void:
	if not is_on or item == "":
		return
	_since = 0.0
	_sound_of_it()
	_fly()
	if _spare < 1.0:
		return
	_spare -= 1.0
	strokes += 1
	# So that a steady lot of them comes to how fast they are.
	_beat += Benches.worth(motion) * SLOWS
	stroked.emit()


func _sound_of_it() -> void:
	match motion:
		"saw":
			heard.emit("saw", 0.4)
		"bellows":
			heard.emit("cloth", 0.4)
		_:
			heard.emit("chisel" if item == "bricks" else "crush" if item == "gravel" else "mallet", 0.4)


func _catch_up(delta: float) -> void:
	shown = lerpf(shown, left, 1.0 - exp(-delta * CATCHES_UP))
	if absf(shown - left) < 0.005:
		shown = left
	shown = minf(shown, _lowest)
	if ceili(shown - 0.02) < _lowest and item != "":
		_lowest = ceili(shown - 0.02)
		_hops.append({"t": 0.0})
		heard.emit("put_wood" if motion == "saw" else "put_stone" if item in ["gravel", "bricks"] else "stacked", 0.22)
		if item == "gravel":
			_chip(MIDDLE + Vector2(0, 4), [ROCK, ROCK_DARK, ROCK_LIGHT], 9, 34.0)


# How far through the lot on the bench it is.
func through() -> float:
	return clampf(ceilf(shown) - shown, 0.0, 1.0) if shown > 0.0 else 0.0


func _fly() -> void:
	match motion:
		"saw":
			_chip(Vector2(MIDDLE.x + _luck.randf_range(-9, 9), _cut() + 2.0), [WOOD_LIGHT, WOOD], 4, 12.0)
		"bellows":
			for i in 5:
				_bits.append({"at": Vector2(33.0 + _luck.randf_range(-9, 9), 22.0), "going": Vector2(_luck.randf_range(-6, 6), _luck.randf_range(-26, -12)), "color": HEATS[_luck.randi_range(2, 3)], "t": _luck.randf_range(0.0, 0.2), "floats": true})
		_:
			_chip(_hits_at, [ROCK, ROCK_LIGHT, ROCK_DARK] if item in ["gravel", "bricks"] else [HEATS[4], HEATS[3], HOT], 6, 30.0)
	if _bits.size() > MOST_BITS:
		_bits = _bits.slice(_bits.size() - MOST_BITS)


func _chip(at: Vector2, colors: Array, many: int, quick: float) -> void:
	for i in many:
		_bits.append({"at": at, "going": Vector2(_luck.randf_range(-quick, quick), _luck.randf_range(-quick, -4.0)), "color": colors[i % colors.size()], "t": _luck.randf_range(0.0, 0.15), "floats": false})


# How far down the saw's got.
func _cut() -> float:
	return MIDDLE.y - 11.0 + through() * 19.0


func _draw() -> void:
	bench()
	if item == "":
		return
	match motion:
		"saw":
			_draw_saw()
		"bellows":
			_draw_bellows()
		_:
			_draw_hammering()
	for bit in _bits:
		px(bit.at.x, bit.at.y, 1, 1, bit.color)
	_draw_hops()
	_draw_speed()


# The end of a log, or a couple of planks, and the saw going down through it.
func _draw_saw() -> void:
	px(MIDDLE.x - 15, FLOOR - 1, 30, 2, WOOD_DARK.darkened(0.3))
	px(MIDDLE.x - 12, FLOOR + 1, 3, 4, WOOD_DARK.darkened(0.45))
	px(MIDDLE.x + 9, FLOOR + 1, 3, 4, WOOD_DARK.darkened(0.45))
	if item == "planks":
		var middle := Vector2(MIDDLE.x, FLOOR - 12.0)
		disc(middle, 11.0, BARK_DARK)
		disc(middle, 10.0, BARK)
		disc(middle, 9.0, WOOD)
		disc(middle, 6.0, WOOD_DARK)
		disc(middle, 5.0, WOOD)
		disc(middle, 3.0, WOOD_DARK)
		disc(middle, 2.0, WOOD_LIGHT)
	else:
		for i in 3:
			px(MIDDLE.x - 13, FLOOR - 7 - i * 6, 26, 6, WOOD_DARK)
			px(MIDDLE.x - 13, FLOOR - 7 - i * 6, 26, 5, WOOD if i % 2 == 0 else WOOD_LIGHT)
			px(MIDDLE.x - 8 + i * 5, FLOOR - 5 - i * 6, 7, 1, WOOD_DARK)
	var y := roundf(_cut())
	var x := roundf(_at)
	# What's cut already, above the teeth.
	px(MIDDLE.x - 13, MIDDLE.y - 13, 26, maxf(y - MIDDLE.y + 13.0, 0.0), CLOTH)
	for i in 3:
		px(MIDDLE.x - 9 + i * 7, y - 1, 3, 1, WOOD_LIGHT)
	px(x - 26, y - 6, 50, 1, Brush.DARK)
	px(x - 26, y - 5, 50, 5, STEEL)
	px(x - 26, y - 1, 50, 1, STEEL_DARK)
	for i in 25:
		px(x - 26 + i * 2, y, 1, 1, STEEL_DARK)
	px(x + 22, y - 9, 11, 10, Brush.DARK)
	px(x + 23, y - 8, 9, 8, HANDLE_WOOD)
	px(x + 26, y - 6, 3, 4, CLOTH)


# A rock that crumbles, a block that's split into bricks, or whatever else it is, coming up from the bench as it's made.
func _draw_hammering() -> void:
	var jolt := Vector2(0.0, 1.0) if _blow > 0.45 and _blow < 0.75 else Vector2.ZERO
	match item:
		"gravel":
			_draw_rock(jolt)
		"bricks":
			_draw_block(jolt)
		_:
			_draw_made(jolt)
	# Down onto it, and back up beside where the mouse is.
	var rests := mouse.clamp(MIDDLE - Vector2(18, 10), MIDDLE + Vector2(22, 6)) if is_mouse_near() else MIDDLE + Vector2(16, -4)
	var up := 1.0 - _blow if _blow < 0.6 else (_blow - 0.6) / 0.4
	var head := _hits_at.lerp(rests + Vector2(5, -10), up)
	var hand := head + Vector2(14, 9).lerp(Vector2(17, 1), 1.0 - up)
	rod(head, hand, 3, Brush.DARK)
	rod(head, hand, 2, HANDLE_WOOD)
	px(head.x - 6, head.y - 4, 11, 8, Brush.DARK)
	px(head.x - 5, head.y - 3, 9, 6, STEEL)
	px(head.x - 5, head.y + 1, 9, 2, STEEL_DARK)


func is_mouse_near() -> bool:
	return mouse.x > 0.0 and mouse.x < WIDE and mouse.y > 0.0 and mouse.y < HIGH


# It gets smaller with every lot out of it, till the next is rolled in. What's come off lies round it.
func _draw_rock(jolt: Vector2) -> void:
	var gone := posmod(-ceili(shown), ROCK_LOTS) + through()
	var share := 1.0 - gone / ROCK_LOTS * 0.5
	var wide := 19.0 * share
	var high := roundf(26.0 * share)
	for i in 16:
		var x := MIDDLE.x - 25 + (i * 23) % 51
		if i < gone * 2.5 + 2.0:
			px(x, FLOOR - 1 - (i % 3), 3, 2, [ROCK, ROCK_DARK, ROCK_LIGHT][i % 3])
	for row in int(high):
		var along := row / high
		var half: float = roundf(wide * ROCK_SHAPE[mini(int(along * ROCK_SHAPE.size()), ROCK_SHAPE.size() - 1)])
		var y := FLOOR - high + row + jolt.y
		px(MIDDLE.x - half, y, half * 2.0, 1, ROCK_DARK if row == 0 or row > high - 4 else ROCK)
		if row > 0 and row < high * 0.45:
			px(MIDDLE.x - half + 2, y, half * 0.9, 1, ROCK_LIGHT)
		px(MIDDLE.x + half - 3, y, 3, 1, ROCK_DARK)
	# Cracks run out from the middle as it's hit.
	for i in int(through() * 5.0 + 1.0):
		var way := Vector2.from_angle(i * 2.3 + ceilf(shown))
		var from := Vector2(MIDDLE.x, FLOOR - high * 0.5) + way * 2.0
		var bend := from + way.rotated(0.5) * wide * 0.3
		rod(from, bend, 1, CRACK)
		rod(bend, bend + way.rotated(-0.4) * wide * 0.25, 1, CRACK)


func _draw_block(jolt: Vector2) -> void:
	var at := Vector2(MIDDLE.x - 18, FLOOR - 19) + jolt
	px(at.x - 1, at.y - 1, 38, 21, ROCK_DARK)
	px(at.x, at.y, 36, 18, ROCK)
	px(at.x, at.y, 36, 3, ROCK_LIGHT)
	for i in 7:
		px(at.x + 3 + (i * 11) % 31, at.y + 5 + (i * 5) % 11, 2, 1, ROCK_DARK)
	# Two lines cut through it, one after the other, for three bricks.
	for i in 2:
		var done := clampf(through() * 2.0 - i, 0.0, 1.0)
		px(at.x + 11 + i * 12, at.y, 2, roundf(18.0 * done), CRACK)
		if done <= 0.0:
			for dot_at in 5:
				px(at.x + 11 + i * 12, at.y + 2 + dot_at * 4, 1, 1, CRACK)


# Its picture, a row more of it for every bit that's done.
func _draw_made(jolt: Vector2) -> void:
	var is_on_anvil := Things.made_at(item) == "anvil"
	if is_on_anvil:
		px(MIDDLE.x - 22, FLOOR - 6, 44, 5, STEEL_DARK.darkened(0.45))
		px(MIDDLE.x - 22, FLOOR - 6, 44, 1, STEEL_DARK)
		px(MIDDLE.x - 9, FLOOR - 1, 18, 6, STEEL_DARK.darkened(0.55))
	else:
		px(MIDDLE.x - 24, FLOOR - 3, 48, 4, WOOD_DARK)
		px(MIDDLE.x - 24, FLOOR - 3, 48, 1, WOOD)
	var picture := Icons.texture(item)
	var of := picture.get_size()
	var big := maxf(floorf(28.0 / of.y), 1.0)
	var at := Vector2(roundf(MIDDLE.x - of.x * big / 2.0), FLOOR - (6.0 if is_on_anvil else 3.0) - of.y * big) + jolt
	var each := dot()
	draw_texture_rect(picture, Rect2(corner() + at * each, of * big * each), false, Color(0.16, 0.13, 0.17, 0.75))
	var rows := roundf(of.y * through())
	if rows > 0.0:
		var from := Vector2(0.0, of.y - rows)
		draw_texture_rect_region(picture, Rect2(corner() + (at + from * big) * each, Vector2(of.x, rows) * big * each), Rect2(from, Vector2(of.x, rows)))


# The forge's coals with the wood in them, and the bellows blowing in from the side.
func _draw_bellows() -> void:
	var glow := heat_color(clampf(_heat + sin(_time * 7.0) * 0.04, 0.0, 1.0))
	px(14, FLOOR - 9, 40, 12, ROCK_DARK)
	px(16, FLOOR - 7, 36, 8, COALS)
	for i in 22:
		var x := 17 + (i * 13) % 33
		var y := FLOOR - 9 - (i * 7) % 6
		px(x, y, 4, 3, COALS if (i + int(_time * 3.0)) % 4 == 0 else glow.darkened(0.12 * (i % 3)))
	# The wood going black from one end.
	for i in 3:
		var at := Vector2(20 + i * 10, FLOOR - 17 + (i % 2) * 2)
		px(at.x, at.y, 9, 5, BARK_DARK)
		px(at.x + 1, at.y + 1, 7, 3, BARK)
		px(at.x, at.y, roundf(9.0 * through()), 5, COALS)
	for i in 6:
		var tall := (3.0 + 7.0 * _heat) * (0.6 + 0.4 * sin(_time * 9.0 + i * 2.1))
		px(18 + i * 6, FLOOR - 13 - tall, 2, tall, HEATS[3] if i % 2 == 0 else HEATS[2])
	# Its nose, its two boards and the leather between them.
	var y_top := roundf(_at)
	var low := FLOOR - 2.0
	px(54, low - 5, 10, 3, STEEL_DARK)
	for i in 5:
		var along := i / 4.0
		var x := 63.0 + i * 5.0
		var roof := lerpf(low - 7.0, y_top + 3.0, along)
		px(x, roof, 5, low - roof, LEATHER if i % 2 == 0 else LEATHER_DARK)
	px(62, low, 30, 3, HANDLE_WOOD)
	rod(Vector2(63, low - 8), Vector2(91, y_top + 1), 3, HANDLE_WOOD)
	px(90, y_top - 1, 9, 4, Brush.DARK)
	px(90, y_top, 8, 2, WOOD)


func _draw_hops() -> void:
	if item == "" or _hops.is_empty():
		return
	var picture := Icons.texture(item)
	for hop in _hops:
		var at := MIDDLE.lerp(Vector2(WIDE - 18.0, 6.0), hop.t) + Vector2(0.0, -sin(hop.t * PI) * 13.0)
		draw_texture_rect(picture, Rect2(corner() + (at - picture.get_size() / 2.0).round() * dot(), picture.get_size() * dot()), false)


# How fast I'm going, up the right side, with a mark where it can't go any faster.
func _draw_speed() -> void:
	var high := 32.0
	var y := 5.0
	px(WIDE - 7, y - 1, 5, high + 2, Brush.DARK)
	px(WIDE - 6, y, 3, high, DULL)
	var fill := roundf(high * clampf(speed / Benches.FLAT_OUT, 0.0, 1.0))
	px(WIDE - 6, y + high - fill, 3, fill, HEATS[3] if speed < NEARLY * top else HOT)
	if top < Benches.FLAT_OUT:
		px(WIDE - 8, y + high - roundf(high * top / Benches.FLAT_OUT), 7, 1, Brush.LIGHT)
