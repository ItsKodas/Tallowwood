class_name ScrapBoard
extends MetalBoard

# One piece of scrap on the bench, taken apart in three short parts: its bolts are undone (or its cover cut off, for wiring),
# the copper or tin's pulled off along its length, and the bits are sorted from the rust. How well it goes only changes how long it
# takes. It works on its own: ScrapStrip gives it a piece and hears when it's all apart.

signal finished
signal part_done

const LOOSEN := 0
const PULL := 1
const SORT := 2
const DONE := 3

# How far round a bolt goes before it drops, and as fast as it can be turned, a second.
const TURNS := 1.5 * TAU
const TURN_SPEED := 1.8 * TAU
# More than this in one frame is the mouse flicked across the middle, not a turn. This near the middle, the angle means nothing.
const JUMP := 2.4
const NEAR_MIDDLE := 1.5
const GRABS := 9.0
# How fast the copper or a cover comes off, in dots a second.
const PULL_SPEED := 34.0
const FROM := 28.0
const TO := 92.0
# How quickly a bit let go of slows down, and the fastest it's flicked.
const DRAG := 3.2
const FASTEST := 260.0
const TRAY := Vector2(27.0, 34.0)
const TRAYS_Y := 4.0

# What the metal in it's painted with.
const METALS := {Scrap.BITS: [GoodsLook.COPPER, GoodsLook.COPPER_SHADE, GoodsLook.COPPER_SHINE], Bronze.TIN: [GoodsLook.TIN, GoodsLook.TIN_SHADE, GoodsLook.TIN_SHINE],
	Metals.BITS: [GoodsLook.IRON, GoodsLook.IRON_SHADE, GoodsLook.IRON_SHINE]}
# What each iron one's drawn as, in iron: a drum's round like a plate, and a camp oven's a big pot with a handle.
const SHAPED := {"brake_drum": "plate", "camp_oven": "mug"}
const IRON := Color("6f7f88")
const IRON_LIGHT := Color("a9b6ba")
const IRON_DARK := Color("46525c")
const RUST := Color("6e4334")
const RUST_DARK := Color("4a2c25")
const RUST_SPOT := Color("9a6147")
const COVER := Color("b8433a")
const COVER_LIGHT := Color("dc6a55")

var kind := ""
var _metal: Color = METALS[Scrap.BITS][0]
var _shade: Color = METALS[Scrap.BITS][1]
var _shine: Color = METALS[Scrap.BITS][2]
var part := DONE
# {at, turned, fall}: how far round each bolt has gone, and once it's off, how fast it's falling.
var bolts: Array = []
# How far along the cutter or the pliers have got, from FROM.
var along := 0.0
# {at, home, speed, is_metal, look, is_in}
var bits: Array = []
var _bolt := -1
var _bit := -1
var _angle := 0.0
var _was_near := false
var _offset := Vector2.ZERO
var _last_mouse := Vector2.ZERO
var _speed := Vector2.ZERO
var _is_pulling := false
var _since_sound := 0.0
var _pause := 0.0


func start(piece: Dictionary) -> void:
	kind = piece.kind
	var paint: Array = METALS[Scrap.of(kind)]
	_metal = paint[0]
	_shade = paint[1]
	_shine = paint[2]
	part = LOOSEN
	along = 0.0
	_bolt = -1
	_bit = -1
	_is_pulling = false
	_pause = 0.0
	bolts = []
	var spots: Array = {"radiator": [Vector2(32, 11), Vector2(88, 11), Vector2(32, 31), Vector2(88, 31)], "pipe": [Vector2(42, 21), Vector2(78, 21)], "mug": [Vector2(42, 21), Vector2(78, 21)], "plate": [Vector2(38, 21), Vector2(82, 21)],
		"brake_drum": [Vector2(42, 13), Vector2(78, 13), Vector2(42, 29), Vector2(78, 29)], "camp_oven": [Vector2(42, 21), Vector2(78, 21)]}.get(kind, [])
	for at: Vector2 in spots:
		bolts.append({"at": at, "turned": 0.0, "fall": 0.0})
	bits = []
	var many: int = piece.bits + Scrap.KINDS[kind].rust
	# The same piece is always in the same bits, mixed up by its number.
	var luck := RandomNumberGenerator.new()
	luck.seed = piece.n * 31 + 7
	var is_metal := []
	for i in many:
		is_metal.append(i < piece.bits)
	for i in range(many - 1, 0, -1):
		var other := luck.randi_range(0, i)
		var one: bool = is_metal[i]
		is_metal[i] = is_metal[other]
		is_metal[other] = one
	for i in many:
		var at := Vector2(40.0 + (i % 3) * 20.0 + luck.randf_range(-3.0, 3.0), 13.0 + (i / 3) * 15.0 + luck.randf_range(-2.0, 2.0))
		bits.append({"at": at, "home": at, "speed": Vector2.ZERO, "is_metal": is_metal[i], "look": luck.randi() % 3, "is_in": false})


func clear() -> void:
	kind = ""
	part = DONE
	bits = []
	bolts = []


# Whether there's a hand on something, for my character to show.
func is_busy() -> bool:
	return is_held and part != DONE


func says() -> String:
	match part:
		LOOSEN:
			return "Hold a bolt and drag round it, or back and forth, until it drops" if not bolts.is_empty() else "Hold the cutter and drag it along the cover"
		PULL:
			return "Hold the pliers and drag the %s off" % _called()
		SORT:
			return "Flick %s into the left tray and rust into the right" % _called()
	return ""


# What's in it, in words.
func _called() -> String:
	return {Bronze.TIN: "tin", Metals.BITS: "iron"}.get(Scrap.of(kind) if kind != "" else "", "copper")


# Wiring's pulled from the end the cutter got to, so it goes there and back.
func _is_back() -> bool:
	return part == PULL and kind == "wiring"


func _grip() -> Vector2:
	return Vector2(TO - along if _is_back() else FROM + along, 21.0)


func _pressed() -> void:
	match part:
		LOOSEN when not bolts.is_empty():
			var nearest := GRABS
			for i in bolts.size():
				if bolts[i].turned < TURNS and bolts[i].at.distance_to(mouse) < nearest:
					nearest = bolts[i].at.distance_to(mouse)
					_bolt = i
			if _bolt >= 0:
				_angle = (mouse - bolts[_bolt].at).angle()
		LOOSEN, PULL:
			_is_pulling = mouse.distance_to(_grip()) < GRABS + 3.0
			_offset = _grip() - mouse
		SORT:
			var nearest := GRABS
			for i in bits.size():
				if not bits[i].is_in and bits[i].at.distance_to(mouse) < nearest:
					nearest = bits[i].at.distance_to(mouse)
					_bit = i
			if _bit >= 0:
				_offset = bits[_bit].at - mouse
				_last_mouse = mouse
				_speed = Vector2.ZERO
				bits[_bit].speed = Vector2.ZERO


func _let_go() -> void:
	_bolt = -1
	_is_pulling = false
	if _bit >= 0:
		bits[_bit].speed = _speed.limit_length(FASTEST)
	_bit = -1


func _work(delta: float) -> void:
	_since_sound += delta
	for bolt in bolts:
		if bolt.turned >= TURNS:
			bolt.fall += 160.0 * delta
			bolt.at.y += bolt.fall * delta
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0:
			_next_part()
		return
	match part:
		LOOSEN when not bolts.is_empty():
			_turn_bolt(delta)
		LOOSEN, PULL:
			_pull(delta)
		SORT:
			_sort(delta)


func _next_part() -> void:
	part += 1
	along = 0.0
	_bolt = -1
	_is_pulling = false
	if part == DONE:
		finished.emit()
	else:
		part_done.emit()


func _turn_bolt(delta: float) -> void:
	if _bolt < 0:
		return
	var bolt: Dictionary = bolts[_bolt]
	var is_near: bool = mouse.distance_to(bolt.at) < NEAR_MIDDLE
	var angle: float = (mouse - bolt.at).angle()
	if not is_near and not _was_near:
		var turn := absf(wrapf(angle - _angle, -PI, PI))
		if turn < JUMP and turn > 0.0:
			bolt.turned += minf(turn, TURN_SPEED * delta)
			_creak("chisel", 0.14, 0.32)
	_was_near = is_near
	_angle = angle
	if bolt.turned >= TURNS:
		_bolt = -1
		bolt.fall = -30.0
		heard.emit("hammer", 0.3)
		if bolts.all(func(one): return one.turned >= TURNS):
			_pause = 0.45


func _pull(delta: float) -> void:
	if not _is_pulling:
		return
	var to := mouse.x + _offset.x
	var wants := (TO - to if _is_back() else to - FROM) - along
	if wants > 0.0:
		along += minf(wants, PULL_SPEED * delta)
		_creak("saw" if part == LOOSEN else "cloth", 0.16, 0.4)
	if along >= TO - FROM - 0.5:
		along = TO - FROM
		_is_pulling = false
		_pause = 0.35
		heard.emit("put_stone", 0.35)


func _sort(delta: float) -> void:
	if _bit >= 0:
		var one: Dictionary = bits[_bit]
		one.at = (mouse + _offset).clamp(Vector2(4, 4), Vector2(WIDE - 4, HIGH - 4))
		# A flick is how fast the mouse was going just before it let go.
		_speed = _speed.lerp((mouse - _last_mouse) / maxf(delta, 0.001), minf(delta * 18.0, 1.0))
		_last_mouse = mouse
	for i in bits.size():
		var one: Dictionary = bits[i]
		if one.is_in or i == _bit:
			continue
		one.at += one.speed * delta
		one.speed = one.speed.lerp(Vector2.ZERO, minf(DRAG * delta, 1.0))
		if one.at.y < 5.0 or one.at.y > HIGH - 5.0:
			one.at.y = clampf(one.at.y, 5.0, HIGH - 5.0)
			one.speed.y *= -0.5
		var is_left: bool = one.at.x < TRAY.x + 3.0
		if not is_left and one.at.x <= WIDE - TRAY.x - 3.0:
			continue
		if is_left == one.is_metal:
			one.is_in = true
			one.speed = Vector2.ZERO
			var before := bits.filter(func(other): return other.is_in and other.is_metal == one.is_metal).size() - 1
			one.at = Vector2(9.0 + (before % 2) * 11.0, 19.0 + (before / 2) * 9.0) + Vector2(0.0 if is_left else WIDE - TRAY.x - 1.0, 0.0)
			heard.emit("tick" if one.is_metal else "put_stone", 0.45 if one.is_metal else 0.3)
		else:
			# The wrong tray: it bounces off the rim, back to the middle.
			one.at.x = clampf(one.at.x, TRAY.x + 4.0, WIDE - TRAY.x - 4.0)
			one.speed = (one.home - one.at) * DRAG
			heard.emit("cant", 0.25)
	if bits.all(func(one): return one.is_in):
		_pause = 0.3


func _creak(name: String, loud: float, every: float) -> void:
	if _since_sound > every:
		_since_sound = 0.0
		heard.emit(name, loud)


func _draw() -> void:
	bench()
	match part:
		LOOSEN:
			_draw_frame()
			_draw_copper(0.0)
			if bolts.is_empty():
				_draw_cover()
				_draw_cutter(_grip())
				if not _is_pulling and _pause <= 0.0:
					arrow(_grip() + Vector2(0, -6))
			else:
				_draw_bolts()
		PULL:
			_draw_frame()
			_draw_copper(along)
			_draw_pliers(_grip())
			if not _is_pulling and _pause <= 0.0:
				arrow(_grip() + Vector2(0, -6))
			_draw_way()
		SORT, DONE when not bits.is_empty():
			_draw_trays()
			for i in bits.size():
				if i != _bit:
					_draw_bit(bits[i], false)
			if _bit >= 0:
				_draw_bit(bits[_bit], true)


# What the copper's on: a radiator's iron frame, a pipe's brackets, or the board some wiring's tacked to.
func _draw_frame() -> void:
	match kind:
		"radiator":
			px(24, 5, 72, 32, IRON_DARK)
			px(25, 6, 70, 29, IRON)
			px(25, 6, 70, 1, IRON_LIGHT)
			px(29, 9, 62, 23, IRON_DARK)
			for x in range(38, 86, 5):
				px(x, 9, 1, 23, IRON)
		"pipe":
			px(18, 14, 84, 15, IRON_DARK)
			px(18, 14, 84, 13, IRON)
			px(18, 14, 84, 1, IRON_LIGHT)
			for x in [22, 58, 95]:
				px(x, 19, 3, 3, IRON_DARK)
		"brake_drum", "camp_oven":
			# On the bench as it is, with the rust coming off it.
			for i in 26:
				px(24 + (i * 29) % 72, 6 + (i * 17) % 30, 2 + i % 3, 1, RUST_SPOT)
		"mug", "plate":
			# Screwed to a board, as they hung on some pub's wall.
			px(20, 6, 80, 31, IRON_DARK)
			px(20, 6, 80, 29, Color("8a6a52"))
			for y in [6, 16, 26]:
				px(20, y, 80, 1, Color("a98668"))
		"wiring":
			px(20, 11, 80, 21, IRON_DARK)
			px(20, 11, 80, 19, Color("8a6a52"))
			px(20, 11, 80, 1, Color("a98668"))


# The copper itself. What's been pulled is up off the frame, with a gap of shadow under it.
func _draw_copper(gone: float) -> void:
	if shape() in ["mug", "plate"]:
		_draw_pewter(gone)
		return
	var rows: Array = {"radiator": [12, 18, 24], "pipe": [18], "wiring": [19]}[kind]
	var thick: int = {"radiator": 4, "pipe": 7, "wiring": 4}[kind]
	for y: int in rows:
		var left := FROM + (0.0 if _is_back() else gone)
		px(left, y, TO - FROM - gone, thick, _shade)
		px(left, y, TO - FROM - gone, thick - 1, _metal)
		px(left, y + 1, TO - FROM - gone, 1, _shine)
		if gone > 1.0:
			var from := TO - gone if _is_back() else FROM
			px(from, y + 1, gone, thick, Color(0.0, 0.0, 0.0, 0.35))
			for x in range(0, int(gone), 2):
				# It bows up from the pliers, further the more that's off.
				var share := x / maxf(gone, 1.0)
				var up := (1.0 - share if not _is_back() else share) * minf(gone * 0.18, 6.0) + 1.0
				px(from + x, y - up, 2, thick, _shade)
				px(from + x, y - up, 2, thick - 1, _shine if x % 8 < 2 else _metal)
	if kind == "radiator" and gone <= 0.0:
		# The bends that join one row to the next.
		px(TO - 3, 12, 3, 10, _metal)
		px(FROM, 18, 3, 10, _metal)


func shape() -> String:
	return SHAPED.get(kind, kind)


# How far up and down from the middle a mug lying on its side goes, or a plate, at so far along it from FROM.
func _half(x: float) -> float:
	if shape() == "mug":
		return 11.0 if x < 4.0 or x > TO - FROM - 5.0 else 9.0
	var off := (x - (TO - FROM) / 2.0) / ((TO - FROM) / 2.0)
	return roundf(12.5 * sqrt(maxf(1.0 - off * off, 0.06)))


# A mug's side, or a plate, a column at a time. What's been pulled curls up over what's left.
func _draw_pewter(gone: float) -> void:
	var long := TO - FROM
	if shape() == "mug" and gone <= 0.0:
		# Its handle, over the top.
		px(FROM + 18, 7, 28, 3, _shade)
		px(FROM + 18, 7, 28, 1, _metal)
	for i in int(long):
		var half := _half(i)
		if i < gone:
			px(FROM + i, 21 - half, 1, half * 2.0, Color(0.0, 0.0, 0.0, 0.3))
			if i % 2 == 0:
				var up := roundf((1.0 - i / maxf(gone, 1.0)) * 5.0) + 2.0
				px(FROM + i, 21 - half * 0.6 - up, 2, half * 1.2, _shine if i % 8 < 2 else _metal)
			continue
		px(FROM + i, 21 - half, 1, half * 2.0, _shade)
		px(FROM + i, 21 - half, 1, half * 2.0 - 2.0, _metal)
		if shape() == "mug":
			px(FROM + i, 15, 1, 2, _shine)
			if i in [3, 4, int(long) - 6]:
				px(FROM + i, 21 - half, 1, half * 2.0, _shade)
		else:
			px(FROM + i, 21 - half, 1, 1, _shine)
	if shape() == "plate" and gone <= 0.0:
		# The dip in the middle of it.
		for i in range(12, int(long) - 12):
			var half := roundf(_half(i) * 0.62)
			px(FROM + i, 21 - half, 1, 1, _shade)
			px(FROM + i, 20 + half, 1, 1, _shine)


func _draw_cover() -> void:
	var left := FROM + along
	px(left, 17, TO - left, 8, COVER)
	px(left, 18, TO - left, 2, COVER_LIGHT)
	for x in range(int(left) + 6, int(TO), 12):
		px(x, 17, 2, 8, COVER.darkened(0.35))
	# What's cut falls open either side.
	if along > 2.0:
		px(FROM, 14, along, 2, COVER)
		px(FROM, 27, along, 2, COVER)


func _draw_bolts() -> void:
	var is_first := true
	for i in bolts.size():
		var bolt: Dictionary = bolts[i]
		if kind == "pipe":
			# The clamp it holds on goes with it.
			px(bolt.at.x - 5, bolt.at.y - 9, 11, 19, IRON_DARK)
			px(bolt.at.x - 5, bolt.at.y - 9, 10, 18, IRON_LIGHT)
		disc(bolt.at + Vector2(1, 1), 4.0, Color(0.0, 0.0, 0.0, 0.4))
		disc(bolt.at, 4.0, IRON_DARK)
		disc(bolt.at, 3.0, IRON_LIGHT)
		var slot := Vector2.from_angle(bolt.turned + 0.6) * 3.0
		rod(bolt.at - slot, bolt.at + slot, 1, IRON_DARK)
		if bolt.turned >= TURNS:
			continue
		if bolt.turned > 0.0:
			ring(bolt.at, 6.5, bolt.turned / TURNS)
		if is_first and _bolt < 0:
			arrow(bolt.at + Vector2(0, -4) if bolt.at.y > 12.0 else bolt.at + Vector2(0, -1))
		is_first = false


func _draw_cutter(at: Vector2) -> void:
	rod(at + Vector2(-9, 13), at, 3, Brush.DARK)
	rod(at + Vector2(-9, 13), at + Vector2(-4, 6), 3, Paint.BLANKET)
	rod(at + Vector2(-3, 4), at + Vector2(1, -3), 2, IRON_LIGHT)


func _draw_pliers(at: Vector2) -> void:
	var way := -1.0 if _is_back() else 1.0
	for side in [-1.0, 1.0]:
		rod(at + Vector2(way * 5.0, side * 1.0), at + Vector2(way * 16.0, side * 4.0 + 6.0), 3, Paint.BLANKET)
		rod(at + Vector2(-way * 1.0, side * 3.0), at + Vector2(way * 5.0, side * 1.0), 3, IRON_DARK)
		rod(at + Vector2(-way * 1.0, side * 3.0), at + Vector2(way * 4.0, side * 1.0), 1, IRON_LIGHT)
	disc(at + Vector2(way * 5.0, 0), 1.0, IRON_LIGHT)


# Which way to drag, in little marks running along under it.
func _draw_way() -> void:
	var way := -1.0 if _is_back() else 1.0
	for i in 3:
		var x := (fposmod(_time * 1.2 + i / 3.0, 1.0) - 0.5) * 30.0 * way + WIDE / 2.0
		for k in 3:
			px(x - way * k, 38 - k, 1, 1, Brush.DARK)
			px(x - way * k, 38 + k, 1, 1, Brush.DARK)


func _draw_trays() -> void:
	for is_left in [true, false]:
		var x := 1.0 if is_left else WIDE - TRAY.x - 1.0
		var rim := _metal if is_left else RUST_SPOT
		px(x, TRAYS_Y, TRAY.x, TRAY.y, Brush.DARK)
		px(x, TRAYS_Y, TRAY.x, TRAY.y - 1.0, rim)
		px(x + 2, TRAYS_Y + 2, TRAY.x - 4, TRAY.y - 5, IRON_DARK)
		px(x + 2, TRAYS_Y + 2, TRAY.x - 4, 1, Brush.DARK)
		words(_called().capitalize() if is_left else "Rust", Vector2(x + 3.0, TRAYS_Y + 7.0), _shine if is_left else Brush.LIGHT)


# Copper and tin are clean cut, bright and square. Rust is dark, ragged and spotted, so they're told apart by shape too.
func _draw_bit(one: Dictionary, is_up: bool) -> void:
	var at: Vector2 = one.at.round()
	var lift := 2.0 if is_up else 0.0
	px(at.x - 3, at.y + 3, 8, 2, Color(0.0, 0.0, 0.0, 0.35))
	at.y -= lift
	if one.is_metal:
		match one.look:
			0:
				px(at.x - 4, at.y - 2, 9, 6, _shade)
				px(at.x - 4, at.y - 2, 9, 5, _metal)
				px(at.x - 3, at.y - 1, 6, 1, _shine)
			1:
				px(at.x - 3, at.y - 3, 7, 7, _shade)
				px(at.x - 3, at.y - 3, 7, 6, _metal)
				px(at.x - 1, at.y - 1, 3, 2, _shade)
				px(at.x - 3, at.y - 3, 7, 1, _shine)
			_:
				px(at.x - 4, at.y - 3, 4, 7, _metal)
				px(at.x - 4, at.y, 9, 4, _metal)
				px(at.x - 4, at.y + 3, 9, 1, _shade)
				px(at.x - 3, at.y - 3, 1, 5, _shine)
		return
	px(at.x - 2, at.y - 3, 4, 1, RUST_DARK)
	px(at.x - 4, at.y - 2, 7, 2, RUST)
	px(at.x - 3, at.y, 8, 2, RUST)
	px(at.x - 4, at.y + 2, 4, 1, RUST_DARK)
	px(at.x + 1, at.y + 2, 3, 2, RUST_DARK)
	px(at.x - 2 + one.look, at.y - 1, 2, 1, RUST_SPOT)
	px(at.x + 1 - one.look, at.y + 1, 1, 1, RUST_SPOT)
