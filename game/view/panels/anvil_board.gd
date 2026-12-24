class_name AnvilBoard
extends MetalBoard

# A rough bronze tool on the anvil, up close along its edge. The mark goes along it a spot at a time, twice over: the first time
# knocks each spot flat, and the second brings it up sharp. A tap on the mark does a spot, and one beside it only does some of it, so
# sloppy work takes longer and spoils nothing. An iron one's worked hot: it goes in the fire, comes out once it's orange, and goes back when it's dulled. It works on its own: AnvilStrip gives it a tool and hears as each spot's done.

signal tapped(taps: int)
# An iron one's come out of the fire hot enough.
signal lifted

# The edge runs between these, in dots, a spot every STEP of them.
const FROM := 11.0
const STEP := 8.0
# How near the mark a tap has to land to do the whole of it, and to do any.
const TRUE := 3.0
const NEAR := 8.0
# How much of a spot a tap beside the mark does.
const SLOPPY := 0.34
# How far above and below the edge still counts.
const HIGH_ENOUGH := 13.0
# How long a tap takes to land and come back up.
const TAP_IN := 0.24
const LANDS_AT := 0.35

const STONE := Color("9b938c")
const STONE_LIGHT := Color("b3a89c")
const STONE_DARK := Color("6d6765")
const BODY := GoodsLook.ROUGH
const BODY_DARK := GoodsLook.ROUGH_SHADE
const BODY_LIGHT := Color("d9b25c")
const EDGE := GoodsLook.BRONZE
const EDGE_LIGHT := GoodsLook.BRONZE_SHINE

# How hot iron is runs from 0 to 1. It has to be this hot to come out of the fire, any hotter than the second has to cool to that before it's hit,
# and it's dull once it's down to the last. How fast it heats and cools is a second.
const ORANGE := Vector2(0.55, 0.85)
const DULL_AT := 0.36
const HEATS_UP := 0.24
const COOLS := 0.052
const SETTLES := 0.25
const COLD_IRON := 0.0
const FIRE := Color("d8501f")

# Which kind of tool, and how many taps have landed on it in all.
var kind := ""
var taps := 0
# Whether the host has said it's sharp. Until then the last of the edge isn't.
var is_sharp := false
# How much of the spot under the mark sloppy taps have done.
var share := 0.0
# Whether it's iron, how hot it is, whether it's in the fire, and how many taps in all the host has this heat good for.
var is_iron := false
var heat := COLD_IRON
var is_in_fire := false
var until := 0
# Out of the fire, and the host hasn't said yet that it's paid for.
var waits := false
# How far through a tap the hammer is, from 1 down to 0, and where it's coming down.
var _swing := 0.0
var _has_landed := true
var _hits_at := Vector2.ZERO
# Where I clicked while the hammer was still going, for it to hit next, or null.
var _then: Variant = null
# {at, speed, t} for each spark, and what to say about the last tap, for a moment.
var _sparks: Array = []
var _said := ""
var _said_for := 0.0
var _since_tap := 9.0


func start(of_kind: String, landed: int, iron := false) -> void:
	is_iron = iron
	if kind == of_kind and taps >= landed:
		return
	kind = of_kind
	taps = landed
	share = 0.0


# The host's had the heat, and it's good for this many taps in all.
func heated(good_for: int) -> void:
	waits = false
	until = good_for


# It couldn't: there's nothing to burn.
func went_cold() -> void:
	waits = false
	heat = COLD_IRON
	is_in_fire = false


# Whether iron's too cold to hit, or has had all it'll take of this heat.
func is_dull() -> bool:
	return is_iron and not is_done() and not is_in_fire and not waits and (heat < DULL_AT or taps >= until)


func is_done() -> bool:
	return taps >= Sharpening.TAPS


# Whether I'm tapping away, for my character to show.
func is_busy() -> bool:
	return _since_tap < 1.1 or is_in_fire


func says() -> String:
	if is_done():
		return ("Sharp all the way along" if not is_iron else "Hammered out, and sharp") if is_sharp else "Nearly there"
	if is_in_fire:
		return "Click to take it out once it's orange"
	if is_dull():
		return "Click to put it in the fire" if taps == 0 else "Gone dull. Click to heat it again"
	return "Tap on the mark to knock the edge flat" if taps < Sharpening.ALONG else "Along it once more, to bring it up sharp"


# Where a spot is along the edge, its middle.
func _spot(i: int) -> Vector2:
	var x := FROM + (i + 0.5) * STEP
	return Vector2(x, _edge(x))


# The spot under the mark. It sits a little to one side or the other of the middle, so each is aimed at afresh.
func mark() -> Vector2:
	var at := _spot(taps % Sharpening.ALONG)
	var x: float = at.x + [0.0, -2.0, 1.0, 2.0, -1.0][taps % 5]
	return Vector2(x, _edge(x))


# How far down the edge is at x, and how far up the back of the tool is.
func _edge(x: float) -> float:
	var off := (x - WIDE / 2.0) / (WIDE / 2.0)
	match kind:
		"axe":
			return roundf(33.0 - 5.0 * off * off)
		"scythe":
			return roundf(26.0 + 6.0 * cos(off * 1.9))
	return roundf(31.0 - 3.0 * absf(off))


func _back(x: float) -> float:
	var off := (x - WIDE / 2.0) / (WIDE / 2.0)
	match kind:
		"axe":
			return roundf(5.0 + 7.0 * off * off)
		"scythe":
			return roundf(17.0 + 5.0 * cos(off * 1.9) - 2.0 * off)
	# A pickaxe comes to a point at each end.
	return roundf(11.0 + 15.0 * pow(absf(off), 1.6))


func _pressed() -> void:
	if is_done() or kind == "" or waits:
		return
	if is_in_fire:
		_lift()
		return
	if is_dull():
		is_in_fire = true
		_then = null
		heard.emit("cloth", 0.5)
		return
	if is_iron and heat > ORANGE.y:
		_say("Too hot yet")
		return
	if _swing > 0.0:
		_then = mouse
		return
	_hit(mouse)


func _lift() -> void:
	if heat < ORANGE.x:
		_say("Not yet")
		return
	is_in_fire = false
	waits = true
	heard.emit("tick", 0.5)
	lifted.emit()


func _hit(at: Vector2) -> void:
	_swing = 1.0
	_has_landed = false
	_hits_at = at
	_since_tap = 0.0


func _work(delta: float) -> void:
	_since_tap += delta
	_said_for = maxf(_said_for - delta, 0.0)
	_swing = maxf(_swing - delta / TAP_IN, 0.0)
	if is_iron and is_in_fire:
		heat = minf(heat + HEATS_UP * delta, 1.0)
	elif is_iron and not waits:
		heat = maxf(heat - (SETTLES if heat > ORANGE.y else COOLS) * delta, COLD_IRON)
	if not _has_landed and _swing <= 1.0 - LANDS_AT:
		_has_landed = true
		_land()
	if _swing <= 0.0 and _then != null:
		var next: Vector2 = _then
		_then = null
		if not is_done() and not is_dull():
			_hit(next)
	for one in _sparks:
		one.t += delta
		one.at += one.speed * delta
		one.speed.y += 160.0 * delta
	_sparks = _sparks.filter(func(one): return one.t < 0.35)


func _land() -> void:
	var at := mark()
	var off := absf(_hits_at.x - at.x)
	if off > NEAR or absf(_hits_at.y - at.y) > HIGH_ENOUGH:
		_say("On the mark")
		heard.emit("put_stone", 0.35)
		return
	var is_true := off <= TRUE
	share += 1.0 if is_true else SLOPPY
	_say("Good" if is_true else "A bit off")
	heard.emit("mallet" if is_true else "chisel", 0.5 if is_true else 0.3)
	for i in 5 if is_true else 2:
		_sparks.append({"at": Vector2(_hits_at.x, at.y), "speed": Vector2(randf_range(-45.0, 45.0), randf_range(-55.0, -15.0)), "t": 0.0})
	if share >= 1.0:
		share = 0.0
		taps += 1
		tapped.emit(taps)


func _say(what: String) -> void:
	_said = what
	_said_for = 0.7


func _draw() -> void:
	if is_in_fire:
		_draw_coals()
	else:
		_draw_stone()
	if kind == "":
		return
	_draw_tool()
	if is_in_fire:
		_draw_flames()
		gauge(heat, ORANGE, true, 4.0)
		words("Take it out" if heat >= ORANGE.x else "Heating", Vector2(3, 8), Color("ffe08a") if heat >= ORANGE.x else Brush.LIGHT)
		if heat >= ORANGE.x:
			arrow(Vector2(WIDE / 2.0, 14.0))
		return
	_draw_far()
	if is_dull():
		arrow(Vector2(WIDE / 2.0, 14.0))
	elif not is_done():
		_draw_mark()
	for one in _sparks:
		px(one.at.x, one.at.y, 1, 1, EDGE_LIGHT)
	if not is_done() and not is_dull():
		_draw_hammer()
	if _said_for > 0.0 and not is_done():
		words(_said, Vector2(3, 8), Color("ffe08a") if _said == "Good" else Brush.LIGHT)


# The top of the anvil, one big flat stone.
func _draw_stone() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), STONE)
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for i in 46:
		px(luck.randi_range(-10, WIDE + 6), luck.randi_range(-2, HIGH), luck.randi_range(2, 6), 1, STONE_LIGHT if i % 3 != 0 else STONE_DARK)


# The forge's bed of coals, right under it, brighter the longer it's in.
func _draw_coals() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("2a1d18"))
	var luck := RandomNumberGenerator.new()
	luck.seed = 9
	var beat := int(_time * 5.0)
	for i in 90:
		var at := Vector2(luck.randi_range(-6, WIDE + 2), luck.randi_range(-2, HIGH))
		var glow := float((i * 7 + beat) % 11) / 10.0
		var color := FIRE.darkened(0.55).lerp(HOT, glow * 0.75) if i % 4 != 0 else Color("3a2a2c")
		px(at.x, at.y, luck.randi_range(5, 9), luck.randi_range(3, 5), color)
		px(at.x, at.y, 4, 1, color.lightened(0.2))


# Over the front of it.
func _draw_flames() -> void:
	var beat := int(_time * 9.0)
	for i in 30:
		var tall := 3.0 + float((beat * 5 + i * i * 7 + i * 3) % 9)
		px(i * 4, HIGH - tall, 4, tall, FIRE)
		px(i * 4 + 1, HIGH - roundf(tall * 0.6), 2, roundf(tall * 0.6), HOT)


# What the tool's painted with: its body, shade, light, edge and the edge's light. Iron glows over its own colour, more the hotter it is.
func _paint() -> Array:
	if not is_iron:
		return [BODY, BODY_DARK, BODY_LIGHT, EDGE, EDGE_LIGHT]
	var out := [GoodsLook.ROUGH_IRON, GoodsLook.ROUGH_IRON_SHADE, GoodsLook.IRON, GoodsLook.IRON, GoodsLook.IRON_SHINE]
	if is_done():
		return out
	var hot := heat_color(heat)
	var glows := smoothstep(0.08, 0.4, heat)
	for i in out.size():
		out[i] = out[i].lerp([hot, hot.darkened(0.3), hot.lightened(0.15), hot.lightened(0.1), hot.lightened(0.4)][i], glows)
	return out


# How many times over a spot has been done: 0 rough, 1 flat, 2 sharp.
func _times(i: int) -> int:
	return int(i < _shown()) + int(i + Sharpening.ALONG < _shown())


# How many taps show. The last one only once the host has it.
func _shown() -> int:
	return taps if is_sharp else mini(taps, Sharpening.TAPS - 1)


# A column at a time: its back, its dull middle, and the edge, which is ragged until it's knocked flat and bright once it's sharp.
func _draw_tool() -> void:
	var till := FROM + STEP * Sharpening.ALONG
	var paint := _paint()
	for x in range(int(FROM) - 6, int(till) + 6):
		var top := _back(x)
		var low := _edge(x)
		if low - top < 2.0:
			top = low - 2.0
		px(x + 1, low, 1, 3, STONE_DARK)
		var i := clampi(int((x - FROM) / STEP), 0, Sharpening.ALONG - 1)
		var times := _times(i)
		# Lumps and nicks, the same ones every time.
		var ragged: float = [0.0, 2.0, 1.0, -1.0, 1.0, 3.0, 0.0][(x * 5 + x / 3) % 7] if times == 0 else 0.0
		var end := low + 1.0 - ragged
		px(x, top, 1, maxf(end - top, 1.0), paint[0])
		px(x, top, 1, 1, paint[2])
		if (x * 7) % 11 == 0:
			px(x, top + 3 + (x * 3) % 5, 1, 2, paint[1])
		if times == 0:
			px(x, end - 2.0, 1, 2, paint[1])
		else:
			# Hammered in, with the bevel showing.
			px(x, end - 5.0, 1, 5, paint[3] if times == 2 else paint[2])
			px(x, end - 6.0, 1, 1, paint[1])
			px(x, end - 1.0, 1, 1, paint[4] if times == 2 else paint[3])
	if is_sharp:
		# A glint going along it.
		var at := FROM + fposmod(_time * 60.0, STEP * Sharpening.ALONG + 30.0)
		if at < till:
			px(at, _edge(at) - 5.0, 2, 6, Color.WHITE)


# How far there is to go, a dot to each tap.
func _draw_far() -> void:
	for i in Sharpening.TAPS:
		px(47 + i * 3, 2, 3, 4, Brush.DARK)
		px(48 + i * 3 - 1, 3, 2, 2, EDGE_LIGHT if i < _shown() else STONE_DARK)


func _draw_mark() -> void:
	var at := mark()
	for side in [-1.0, 1.0]:
		px(at.x + side * 4.0 - 1, at.y - 7, 3, 10, Brush.DARK)
		px(at.x + side * 4.0, at.y - 6, 1, 8, RING)
	# How much of it sloppy taps have done.
	if share > 0.0:
		px(at.x - 3, at.y + 3, roundf(7.0 * share), 1, RING)
	if _since_tap > 1.5:
		arrow(at + Vector2(0, -7))


# The stone hammer, over the mouse and down where it was clicked.
func _draw_hammer() -> void:
	var at := _hits_at if _swing > 0.0 else mouse
	if at.x < 0.0 or at.x > WIDE or at.y < 0.0 or at.y > HIGH:
		return
	var up := 7.0
	if _swing > 0.0:
		var gone := 1.0 - _swing
		up = lerpf(7.0, 0.0, gone / LANDS_AT) if gone < LANDS_AT else lerpf(0.0, 7.0, (gone - LANDS_AT) / (1.0 - LANDS_AT))
	at.y -= roundf(up) + 4.0
	rod(at + Vector2(3, -1), at + Vector2(17, -9), 3, Brush.DARK)
	rod(at + Vector2(3, -1), at + Vector2(17, -9), 1, Paint.SLATS)
	px(at.x - 4, at.y - 6, 9, 11, Brush.DARK)
	px(at.x - 3, at.y - 5, 7, 9, STONE_LIGHT)
	px(at.x - 3, at.y + 2, 7, 2, STONE_DARK)
	px(at.x - 3, at.y - 2, 7, 2, Paint.HAY)
