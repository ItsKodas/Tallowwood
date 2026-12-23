class_name FurnaceBoard
extends MetalBoard

# The furnace up close, in three parts: picking how many bars to load, or which of Bert's moulds, pumping the bellows to keep the fire orange while the copper
# melts, and tipping the pot over the moulds. FurnaceStrip says which part it's on, from what the host has in the furnace, and
# hears as a quarter melts or a mould fills. How well it goes only changes how long it takes: too cold or too hot just doesn't
# melt, and a spill runs back into the pot.

# Clicked to load this many bars, or this one of Bert's moulds.
signal picked(bars: int)
signal picked_mould(item: String)
# Said each frame until the strip starts the next.
signal quarter_melted
signal mould_filled

const LOAD := "load"
const MELT := "melt"
const POUR := "pour"
const WAIT := "wait"

# How hot the fire is runs from 0 to 1. It melts between these.
const BAND := Vector2(0.45, 0.72)
const STARTS_AT := 0.12
# How much a whole squeeze of the bellows heats it, how long one takes and how long they take to fill again, in seconds, and
# how fast it cools by itself.
const PUFF := 0.24
const SQUEEZE := 0.45
const REFILL := 0.35
const COOLING := 0.13
# How long a quarter takes to melt while it's right.
const MELTS_IN := 3.1

# How far over the pot is runs from 0 to 1 too. It pours steadily in a band this wide, which moves up as it empties.
const STEADY := 0.26
const STEADY_FROM := 0.26
const STEADY_TO := 0.48
const FILLS_IN := 1.9
# How far the mouse goes, in dots, to tip it right over, and how fast it can tip, a second.
const TIP_BY := 34.0
const TIP_SPEED := 1.6
const GLIDE := 90.0
# As good as upright.
const LEVEL := 0.12

const HEATS := [Color("5a2430"), Color("a3312c"), Color("ef7d2a"), Color("ffb13d"), Color("fff3c8")]
const HOT := Color("ff9a33")
const HOT_LIGHT := Color("ffe08a")
const COPPER := GoodsLook.COPPER
const SHADE := GoodsLook.COPPER_SHADE
const SHINE := GoodsLook.COPPER_SHINE
const BRICK := Color("b5583f")
const BRICK_LIGHT := Color("c46a4c")
const BRICK_DARK := Color("7d3a30")
const STONE := Color("9b938c")
const STONE_LIGHT := Color("b3a89c")
const STONE_DARK := Color("6d6765")
const IRON := Color("46525c")
const IRON_LIGHT := Color("7f8f98")
const LEATHER := Color("8a5236")
const LEATHER_DARK := Color("5f3627")
const INSIDE := Color("2a1d18")
const WOODEN := Color("c79a6b")
const CLAY := GoodsLook.CLAY
const CLAY_LIGHT := Color("e0ad86")
const CLAY_DARK := GoodsLook.CLAY_SHADE
# How many dots to one of HEADS' own measures.
const HEAD_DOTS := 66.0

var part := LOAD
# For loading: how many bars there's enough for, and how many are picked.
var most := 0
var bars := 0
# Bert's moulds that are to hand, and which is picked, or "" for bars.
var to_hand: Array = []
var mould := ""
# One that isn't to hand yet but the stop's after, shown dimmed with the others, or "".
var wanted := ""
# Which kind of tool's in the pot, or "", and what's in Bert's mould, as Smelting has it.
var tool := ""
var casting := {}
# What the host has in it.
var melted := 0
var in_pot := 0
var moulds: Array = []
var heat := STARTS_AT
# Of the quarter melting, or the mould filling, from 0 to 1.
var share := 0.0
var tip := 0.0
# The bellows, from 0 squeezed flat to 1 full of air.
var _air := 1.0
var _pot_x := -1.0
var _grab := Vector2.ZERO
var _drops: Array = []
var _since_sound := 0.0
var _was_held := false
# A mould's just filled with my hand still down, so the pot stays level till it's come back up, or let go. The next pour would
# start out too steep otherwise.
var _stays_level := false


# From FurnaceStrip, whenever what's in the furnace changes.
func show_part(now: String, build: Dictionary) -> void:
	var pot := Smelting.pot(build)
	if now != part:
		share = 0.0
		is_held = false
		if now == MELT:
			heat = STARTS_AT
		if now == POUR:
			tip = 0.0
			_pot_x = -1.0
			_stays_level = false
	elif now == MELT and pot.melted != melted or now == POUR and pot.bars != in_pot:
		share = 0.0
	part = now
	melted = pot.get("melted", 0)
	in_pot = pot.get("bars", 0)
	moulds = Smelting.moulds(build)
	casting = Smelting.casting(build)
	if not pot.is_empty():
		tool = Smelting.tool_word(pot.item) if Smelting.is_for_tool(build) else ""


func is_busy() -> bool:
	return is_held and part in [MELT, POUR]


func is_melting() -> bool:
	return heat >= BAND.x and heat <= BAND.y


# How far over it has to be to pour steadily just now.
func steady() -> Vector2:
	var from := lerpf(STEADY_FROM, STEADY_TO, share)
	return Vector2(from, from + STEADY)


func says() -> String:
	match part:
		LOAD:
			return "Pick how many bars to make, then load it" if _tiles().is_empty() else "Pick bars or a tool to make, then load it"
		MELT:
			return "Hold to pump the bellows, let go to refill. Stay between the marks"
		POUR:
			return "Hold the pot and drag down to tip it. Stay between the marks"
	return "The moulds are full. Pour the rest once a bar's cool" if tool == "" else "Take the tool out of its mould first"


# The moulds there are to see.
func _tiles() -> Array:
	return to_hand if wanted == "" else to_hand + [wanted]


# Loading's four piles. They squeeze up to leave room for the moulds, when there are any.
func _slot(i: int) -> Rect2:
	return Rect2(6 + i * 28, 5, 24, 32) if _tiles().is_empty() else Rect2(3 + i * 12, 5, 10, 32)


func _mould_slot(i: int) -> Rect2:
	return Rect2(51 + i * 23, 5, 21, 32)


# Where the copper's going: the next bar's mould, or the middle of Bert's.
func _pours_at() -> Vector2:
	return mould_at(moulds.size()) if tool == "" else Vector2(38, 24)


static func mould_at(i: int) -> Vector2:
	return Vector2(6 + i * 19, 29)


func _pressed() -> void:
	if part == LOAD:
		for i in Smelting.MOST:
			if _slot(i).has_point(mouse) and i < most:
				picked.emit(i + 1)
		var tiles := _tiles()
		for i in tiles.size():
			if _mould_slot(i).has_point(mouse):
				picked_mould.emit(tiles[i])
	_grab = mouse - Vector2(0.0, tip * TIP_BY)


func _work(delta: float) -> void:
	_since_sound += delta
	match part:
		MELT:
			_melt(delta)
		POUR:
			_pour(delta)
	_was_held = is_held
	for one in _drops:
		one.t += delta
		one.at += one.speed * delta
		one.speed.y += 140.0 * delta
	_drops = _drops.filter(func(one): return one.t < one.ends)


func _melt(delta: float) -> void:
	if is_held and _air > 0.0:
		var blown := minf(delta / SQUEEZE, _air)
		_air -= blown
		heat += blown * PUFF
		if not _was_held:
			heard.emit("cloth", 0.4)
	elif not is_held:
		_air = minf(_air + delta / REFILL, 1.0)
	heat = clampf(heat - COOLING * delta * lerpf(0.6, 1.3, heat), 0.04, 1.0)
	if is_melting() and share < 1.0:
		share = minf(share + delta / MELTS_IN, 1.0)
	if share >= 1.0:
		quarter_melted.emit()


func _pour(delta: float) -> void:
	var to := _pours_at().x + 1.0
	if _pot_x < 0.0:
		_pot_x = to
	_pot_x = move_toward(_pot_x, to, GLIDE * delta)
	var wants := clampf((mouse.y - _grab.y) / TIP_BY, 0.0, 1.0) if is_held else 0.0
	if share >= 1.0:
		_stays_level = true
	elif not is_held or wants <= LEVEL and tip <= LEVEL:
		_stays_level = false
	if _stays_level:
		wants = 0.0
	tip = move_toward(tip, wants, TIP_SPEED * delta * (1.0 if is_held and not _stays_level else 2.0))
	if _pot_x != to or share >= 1.0:
		if share >= 1.0:
			mould_filled.emit()
		return
	var band := steady()
	if tip >= band.x and tip <= band.y:
		share = minf(share + delta / FILLS_IN, 1.0)
		if _since_sound > 0.45:
			_since_sound = 0.0
			heard.emit("plunge", 0.12)
	elif tip > band.y:
		# Too steep: it splashes over the mould and runs back along the channel to the pot.
		if randf() < delta * 40.0:
			_drops.append({"at": _lip() + Vector2(randf_range(0.0, 3.0), 2.0), "speed": Vector2(randf_range(10.0, 55.0), randf_range(-30.0, 10.0)), "t": 0.0, "ends": 0.45})
		if _since_sound > 0.5:
			_since_sound = 0.0
			heard.emit("plunge", 0.3)


# Where it comes out of the pot.
func _lip() -> Vector2:
	return Vector2(_pot_x + 9.0, 13.0 + tip * 5.0)


# How hot, as a colour.
static func heat_color(at: float) -> Color:
	var along := clampf(at, 0.0, 1.0) * (HEATS.size() - 1)
	var low := mini(int(along), HEATS.size() - 2)
	return HEATS[low].lerp(HEATS[low + 1], along - low)


func _draw() -> void:
	match part:
		LOAD:
			bench()
			_draw_load()
		MELT:
			_draw_bricks()
			_draw_fire()
			_draw_bellows()
			_draw_quarters()
			_draw_gauge(heat, BAND, true)
			words("Too cold" if heat < BAND.x else "Too hot" if heat > BAND.y else "Melting", Vector2(83, 9), HOT_LIGHT if is_melting() else Brush.LIGHT)
		_:
			_draw_stones()
			if tool != "":
				_draw_cast(tool, share if casting.is_empty() else 1.0, 0.0)
			else:
				for i in Smelting.MOST:
					_draw_mould(i)
			if part == POUR:
				_draw_pour()
				_draw_gauge(tip, steady(), false)
				var band := steady()
				words("Lift up" if _stays_level else "Tip more" if tip < band.x else "Too steep" if tip > band.y else "Steady", Vector2(83, 9), HOT_LIGHT if tip >= band.x and tip <= band.y else Brush.LIGHT)


func _draw_load() -> void:
	for i in Smelting.MOST:
		var slot := _slot(i)
		var is_on := i + 1 == bars
		var is_there := i < most
		px(slot.position.x - 1, slot.position.y - 1, slot.size.x + 2, slot.size.y + 2, PlainLook.HIGHLIGHT if is_on else Brush.DARK)
		px(slot.position.x, slot.position.y, slot.size.x, slot.size.y, STONE_DARK if is_there else CLOTH_EDGE)
		# As many bars as it makes, in a pile.
		for k in i + 1:
			var at := slot.position + (Vector2(4 + (k % 2) * 9, 26 - (k / 2) * 6) if _tiles().is_empty() else Vector2(2, 26 - k * 5))
			_bar(at, 7, 1.0 if is_there else -1.0)
		words("%d copper" % ((i + 1) * Smelting.NEEDS) if _tiles().is_empty() else "%d" % ((i + 1) * Smelting.NEEDS), slot.position + Vector2(2, 7), Brush.LIGHT if is_there else Chunky.FAINT)
	var tiles := _tiles()
	for i in tiles.size():
		var slot := _mould_slot(i)
		var is_there: bool = tiles[i] != wanted
		px(slot.position.x - 1, slot.position.y - 1, slot.size.x + 2, slot.size.y + 2, PlainLook.HIGHLIGHT if tiles[i] == mould else Brush.DARK)
		px(slot.position.x, slot.position.y, slot.size.x, slot.size.y, CLAY_DARK if is_there else CLOTH_EDGE)
		if is_there:
			px(slot.position.x + 1, slot.position.y + 1, slot.size.x - 2, slot.size.y - 3, CLAY)
		var kind := Bronze.kind_of(tiles[i])
		_draw_head(kind, slot.position + Vector2(10, 20), 0.5, func(_x, _y): return INSIDE if is_there else CLOTH_SHADE)
		words(kind.capitalize(), slot.position + Vector2(1, 7), Brush.LIGHT if is_there else Chunky.FAINT)


# A tool's head from above, a dot at a time, as each of GoodsLook.HEADS says. paint gives the colour of a dot from the middle, or null
# to leave it out. by is how big: 1 is about 40 dots across.
func _draw_head(kind: String, middle: Vector2, by: float, paint: Callable) -> void:
	for y in range(-14, 15):
		for x in range(-24, 25):
			if is_head(kind, Vector2(x, y) / by) != 0:
				var color: Variant = paint.call(x, y)
				if color != null:
					px(middle.x + x, middle.y + y, 1, 1, color)


# Whether a dot from the middle of a tool's head is on it: 0 not, 1 on it, 2 on the edge that's sharpened.
static func is_head(kind: String, at: Vector2) -> int:
	var out := 0
	for one: Array in GoodsLook.HEADS[kind]:
		var off := ((at / HEAD_DOTS) - Vector2(one[0], one[1])).rotated(one[4])
		if absf(off.x) <= one[2] / 2.0 and absf(off.y) <= one[3] / 2.0:
			out = maxi(out, 2 if one[5] else 1)
	return out


# Bert's mould on the stones, filled so far from one side to the other, and cooled so far.
func _draw_cast(kind: String, full: float, cooled: float) -> void:
	var at := Vector2(3, 20)
	px(at.x, at.y + 1, 72, 21, Brush.DARK)
	px(at.x, at.y, 72, 20, CLAY_DARK)
	px(at.x + 1, at.y, 70, 18, CLAY)
	px(at.x + 1, at.y, 70, 1, CLAY_LIGHT)
	var reach := lerpf(-25.0, 25.0, full)
	_draw_head(kind, at + Vector2(36, 9), 1.0, func(x, y):
		if full <= 0.0 or x > reach:
			return INSIDE
		return HOT_LIGHT if x > reach - 2.0 or (x + y * 3) % 11 == 0 else HOT.lerp(GoodsLook.ROUGH, cooled))


# A bar, or what there isn't enough for as an outline.
func _bar(at: Vector2, wide: int, cooled: float) -> void:
	if cooled < 0.0:
		px(at.x, at.y, wide, 4, CLOTH_SHADE)
		return
	var color := HOT.lerp(COPPER, cooled)
	px(at.x, at.y, wide, 4, HOT.lerp(SHADE, cooled))
	px(at.x, at.y, wide, 3, color)
	px(at.x + 1, at.y, wide - 2, 1, HOT_LIGHT.lerp(SHINE, cooled))


func _draw_bricks() -> void:
	var each := dot()
	draw_rect(Rect2(Vector2.ZERO, size), BRICK_DARK)
	for y in range(-1, HIGH / 6 + 2):
		for x in range(-2, WIDE / 12 + 3):
			var at := corner() + Vector2(x * 12 + (6 if y % 2 != 0 else 0), y * 6) * each
			draw_rect(Rect2(at, Vector2(11, 5) * each), BRICK_LIGHT if (x * 7 + y * 3) % 5 == 0 else BRICK)


# The mouth, with the fire in it and the pot on the fire.
func _draw_fire() -> void:
	px(43, 6, 37, 36, STONE_DARK)
	px(44, 5, 35, 37, STONE)
	px(47, 8, 29, 34, INSIDE)
	var glow := heat_color(heat)
	px(47, 30, 29, 12, glow.darkened(0.45))
	# Flames, taller the hotter it is, in steps.
	var beat := int(_time * 8.0)
	for i in 9:
		var tall := 3.0 + heat * 15.0 + float((beat * 7 + i * 5) % 5)
		px(48 + i * 3, 42 - tall, 3, tall, glow)
		px(48 + i * 3, 42 - tall * 0.5, 3, tall * 0.5, glow.lightened(0.3))
	# The pot, with what's in it seen through a cut in its side.
	px(51, 14, 21, 18, IRON)
	px(50, 13, 23, 3, IRON_LIGHT)
	px(53, 32, 17, 2, IRON)
	px(54, 17, 15, 13, INSIDE)
	var done := (melted + share) / Smelting.QUARTERS
	var deep := roundf(11.0 * done)
	# Bits not melted yet, sitting in what has.
	for i in 8:
		if i >= ceili(8.0 * (1.0 - done)):
			break
		var at := Vector2(55 + (i % 4) * 3.4, 26 - deep * 0.6 - (i / 4) * 4)
		px(at.x, at.y, 3, 3, COPPER.lerp(HOT, heat * 0.5))
		px(at.x, at.y, 3, 1, SHINE)
	px(54, 30 - deep, 15, deep, HOT)
	if deep > 0.0:
		px(54, 30 - deep, 15, 1, HOT_LIGHT)
		if is_melting():
			px(56 + (beat * 5) % 11, 29 - deep, 2, 1, HOT_LIGHT)


# From the side: two boards with leather between, the top one pressed down as it's squeezed, and a spout into the fire.
func _draw_bellows() -> void:
	var open := roundf(_air * 15.0)
	px(34, 29, 10, 4, IRON)
	px(34, 29, 10, 1, IRON_LIGHT)
	for x in range(6, 34, 1):
		# Wide at the handle, narrow at the spout.
		var high := roundf(open * (34 - x) / 28.0) + 2.0
		px(x, 32 - high, 1, high, LEATHER_DARK if int(x / 3.0) % 2 == 0 else LEATHER)
	rod(Vector2(34, 30), Vector2(3, 31 - open), 3, WOODEN)
	rod(Vector2(34, 29), Vector2(3, 30 - open), 1, WOODEN.lightened(0.25))
	px(2, 32, 33, 3, WOODEN.darkened(0.2))
	disc(Vector2(3, 30 - open), 2.0, Brush.DARK)
	if is_held and _air > 0.0:
		for i in 3:
			px(44 + (int(_time * 30.0) + i * 5) % 10, 29 + i, 3, 1, Brush.LIGHT)
	elif not is_held and heat < BAND.x and _air >= 1.0:
		arrow(Vector2(6, 27 - open))


# How many quarters have melted, and how far the next has, along the bottom.
func _draw_quarters() -> void:
	for i in Smelting.QUARTERS:
		px(84 + i * 7, 33, 6, 5, Brush.DARK)
		var full := 1.0 if i < melted else share if i == melted else 0.0
		px(85 + i * 7, 34, roundf(4.0 * full), 3, HOT)
		if full >= 1.0:
			px(85 + i * 7, 34, 4, 1, HOT_LIGHT)


# How hot, or how far over, along a bar, with the part that's right marked off at both ends as well as coloured in.
func _draw_gauge(at: float, band: Vector2, is_heat: bool) -> void:
	var left := 84.0
	var wide := 30.0
	var y := 15.0
	px(left - 1, y - 1, wide + 2, 8, Brush.DARK)
	for i in int(wide):
		var along := i / wide
		var is_right := along >= band.x and along <= band.y
		px(left + i, y, 1, 6, heat_color(along) if is_heat else HOT if is_right else IRON)
	for edge in [band.x, band.y]:
		var x := left + roundf(edge * wide)
		px(x - 1, y - 3, 3, 12, Brush.DARK)
		px(x, y - 2, 1, 10, Brush.LIGHT)
	# Where it is now: a pointer under the bar and a line across it.
	var here := left + roundf(clampf(at, 0.0, 1.0) * (wide - 1.0))
	px(here - 1, y - 1, 3, 8, Brush.DARK)
	px(here, y, 1, 6, Color.WHITE)
	for row in 3:
		px(here - row, y + 8 + row, row * 2 + 1, 1, Color.WHITE)


func _draw_stones() -> void:
	var each := dot()
	draw_rect(Rect2(Vector2.ZERO, size), STONE_DARK)
	for y in range(-1, HIGH / 10 + 2):
		for x in range(-2, WIDE / 20 + 3):
			var at := corner() + Vector2(x * 20 + (10 if y % 2 != 0 else 0), y * 10) * each
			draw_rect(Rect2(at, Vector2(19, 9) * each), STONE if (x * 5 + y * 3) % 4 != 0 else STONE_LIGHT)


# Full ones go from orange to copper as they cool, with a wisp of heat over them, and Cool written over them once they are.
func _draw_mould(i: int) -> void:
	var at := mould_at(i)
	px(at.x, at.y, 18, 12, Brush.DARK)
	px(at.x, at.y, 18, 10, IRON)
	px(at.x, at.y, 18, 1, IRON_LIGHT)
	px(at.x + 3, at.y + 2, 12, 6, INSIDE)
	if i < moulds.size():
		var cooled := Smelting.cooled(moulds[i], Ages.cook_now)
		px(at.x + 3, at.y + 2, 12, 6, HOT.lerp(SHADE, cooled))
		px(at.x + 3, at.y + 2, 12, 5, HOT.lerp(COPPER, cooled))
		px(at.x + 4, at.y + 2, 10, 1, HOT_LIGHT.lerp(SHINE, cooled))
		if cooled >= 1.0:
			words("Cool", at + Vector2(4, 0), SHINE)
		else:
			for k in 2:
				var up := fposmod(_time * 6.0 + k * 4.0, 8.0)
				px(at.x + 6 + k * 5 + roundf(sin(up)), at.y - 1 - up, 1, 2, HOT_LIGHT.lerp(STONE_LIGHT, cooled))
	elif i == moulds.size() and part == POUR and share > 0.0:
		var deep := maxf(roundf(6.0 * share), 1.0)
		px(at.x + 3, at.y + 8 - deep, 12, deep, HOT)
		px(at.x + 3, at.y + 8 - deep, 12, 1, HOT_LIGHT)


func _draw_pour() -> void:
	# The pot, turned as far as it's tipped, a row at a time so its dots stay square.
	var middle := Vector2(_pot_x + 1.0, 12.0)
	var turn := tip * 1.35
	var out := Vector2.RIGHT.rotated(turn)
	var down := Vector2.DOWN.rotated(turn)
	var full := clampf(float(in_pot) - share, 0.0, float(Smelting.MOST)) / (Smelting.MOST if tool == "" else 1)
	for y in range(-14, 15):
		for x in range(-14, 15):
			var spot := Vector2(x, y)
			var across := spot.dot(out)
			var along := spot.dot(down)
			if absf(across) > 8.0 - maxf(along, 0.0) * 0.18 or absf(along) > 8.0:
				continue
			var color := IRON
			if along < -6.0:
				color = IRON_LIGHT
			elif absf(across) < 5.5 and along < 6.0:
				# What's in it lies level however the pot is.
				color = HOT if y > 6.0 - 11.0 * full - tip * 4.0 else INSIDE
			px(middle.x + x, middle.y + y, 1, 1, color)
	var band := steady()
	if tip >= band.x and share < 1.0 and _pot_x == _pours_at().x + 1.0:
		var lip := _lip()
		var thick := 2.0 if tip <= band.y else 4.0
		var bottom := _pours_at().y + 7.0 - (6.0 * share if tool == "" else 0.0)
		px(lip.x, lip.y, thick, bottom - lip.y, HOT)
		px(lip.x, lip.y, 1, bottom - lip.y, HOT_LIGHT)
	for one in _drops:
		px(one.at.x, one.at.y, 2, 2, HOT)
	if not is_held and tip <= 0.05:
		arrow(middle + Vector2(0, -2))
