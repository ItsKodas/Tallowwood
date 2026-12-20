class_name MillStrip
extends ChunkyPanel

# Milling by hand at a hand mill, in a strip along the bottom of the screen like the prep table's. Hold the handle and drag
# it round and round, either way, to turn the top stone. Every Baking.TURNS turns grind two sheaves of wheat into a bag of
# flour, which the host takes from what I carry (then the storage by the mill) and hands me. A steady turn is quickest:
# turned faster than the stones can grind, they slip and the extra does nothing.

signal closed

const WIDE := 620.0
const HIGH := 190.0
const STONE_SIZE := Vector2(170.0, 150.0)
const ICON_DOTS := 4.0
const START_WORDS := "Hold the handle and drag it round"
const TURNING_WORDS := "Keep it turning. Each bag takes %d turns"

var id: int
var stone := Stone.new()
var _play: Callable
var _wheat := TextureRect.new()
var _flour := TextureRect.new()
var _wheat_count := Chunky.label("", Brush.WORDS)
var _flour_count := Chunky.label("", Brush.WORDS)
var _words := Chunky.paragraph(START_WORDS, 200.0, Brush.WORDS - 1, Chunky.FAINT)
var _has := 0
# A bag's been asked for and the host hasn't answered yet, and for how long. An answer that never comes is given up on.
var _waiting := false
var _waited := 0.0
var _bump := 0.0
var _said_for := 0.0
var _made := 0


func _init(build_id: int, play := Callable()) -> void:
	id = build_id
	_play = play
	for pair in [[_wheat, "wheat"], [_flour, "flour"]]:
		var picture: TextureRect = pair[0]
		picture.texture = Icons.texture(pair[1])
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = picture.texture.get_size() * ICON_DOTS
	var left := Chunky.stack([Chunky.label("Hand mill"), Chunky.row([_wheat, _wheat_count], 6), _words], 8)
	left.custom_minimum_size.x = 200.0
	stone.custom_minimum_size = STONE_SIZE
	stone.ground.connect(_ground)
	stone.slipped.connect(func(): _say(Baking.TOO_FAST))
	stone.grinding.connect(func(): _sound("crush", 0.25))
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	var right := Chunky.stack([Chunky.row([_flour, _flour_count], 6), done], 8)
	super([Chunky.row([left, stone, right], 14)], 12.0)
	custom_minimum_size.y = HIGH
	refresh()


func _ready() -> void:
	Session.answered.connect(_hear_answer)


func _exit_tree() -> void:
	if Session.answered.is_connected(_hear_answer):
		Session.answered.disconnect(_hear_answer)


# Main calls this on changes anywhere: what there is to grind and what's been ground.
func refresh() -> void:
	if not Session.state.get("builds", {}).has(id) or not Session.state.get("people", {}).has(Session.me):
		return
	var spot := Plot.middle_of(Session.state.builds[id])
	_has = Homestead.has_of(Session.state, Session.me, spot, "wheat", true)
	_wheat_count.text = "%d wheat" % _has
	_flour_count.text = "%d made" % _made
	stone.can_grind = _has >= Baking.MILL_TAKES.wheat
	if not stone.can_grind and not _waiting:
		_say(Baking.NO_WHEAT)


# A bag's worth of turns: the host's asked for it, unless one's still on its way.
func _ground() -> void:
	if _waiting or _has < Baking.MILL_TAKES.wheat:
		return
	stone.share = 0.0
	# Set first: the host answers before ask returns.
	_waiting = true
	_waited = 0.0
	if not Session.ask("mill", {"id": id}):
		_waiting = false


# Main tells me the host gave me a bag.
func milled() -> void:
	_waiting = false
	_made += 1
	_bump = 1.0
	_sound("put_leafy", 0.45)
	_say(TURNING_WORDS % int(Baking.TURNS))
	refresh()


func _hear_answer(action: String, why: String) -> void:
	if action != "mill":
		return
	_waiting = false
	if why != "":
		_say(why)
		_sound("cant", 0.3)


func _say(words: String) -> void:
	_words.text = words
	_said_for = 0.0


func _process(delta: float) -> void:
	_said_for += delta
	_waited += delta
	if _waiting and _waited > 3.0:
		_waiting = false
	if _said_for > 3.0 and stone.can_grind and _words.text != START_WORDS:
		_words.text = TURNING_WORDS % int(Baking.TURNS) if stone.is_turning() else START_WORDS
		_said_for = 0.0
	if _bump > 0.0:
		_bump = maxf(_bump - delta * 5.0, 0.0)
		_flour.pivot_offset = _flour.size / 2.0
		_flour.scale = Vector2.ONE * (1.0 + 0.15 * _bump)


func _sound(name: String, loud: float) -> void:
	if _play.is_valid():
		_play.call(name, loud)


# The two millstones from above on their timber stand, with the handle on the top one. Drag the handle round: the top stone
# follows as fast as it can grind, and a ring round it fills up for each bag.
class Stone extends Control:
	# A bag's worth of turns, said each frame until the strip starts the ring again.
	signal ground
	# Turned faster than the stones can grind.
	signal slipped
	# Now and then as it grinds, for the sound.
	signal grinding

	# As fast as the stones grind: two turns a second.
	const MOST_SPEED := TAU * 2.0
	const BIG := 2.0
	const RADIUS := 26.0
	const WOOD := Color("d9a074")
	const WOOD_EDGE := Color("a5673d")
	const STONE_DARK := Color("8d8a84")
	const STONE := Color("b9b4aa")
	const STONE_LIGHT := Color("d4cfc4")
	const GROOVE := Color("6f6b66")
	const HANDLE := Color("6b4128")
	const KNOB := Color("3a2418")
	const FLOUR := Color("f4ecd8")
	const RING := Color("ffd45c")

	# How far one way the handle has to go before it grinds, and how near the middle the mouse is ignored, in big dots.
	const RUN_FIRST := PI / 2.0
	const NEAR_MIDDLE := 4.0
	# More than this in one frame is a jump, far faster than any hand turns.
	const JUMP := 2.4
	var can_grind := true
	# Where the handle is, and how far the top stone has turned, in radians.
	var handle := -PI / 2.0
	var turned := 0.0
	# Of the bag under way, from 0 to 1.
	var share := 0.0
	var _held := false
	var _last := 0.0
	# Which way the handle's going, and how far it's gone that way without turning back. Wiggling it to and fro grinds
	# nothing: only a quarter turn or more one way counts.
	var _way := 0.0
	var _run := 0.0
	# The mouse was over the middle, where the handle doesn't follow it.
	var _was_near := false
	var _slip := 0.0
	var _since_turn := 10.0
	var _since_sound := 0.0
	var _dust: Array = []
	# Both stones, drawn once.
	static var _stones: ImageTexture = null

	func _init() -> void:
		mouse_default_cursor_shape = Control.CURSOR_DRAG
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func is_turning() -> bool:
		return _since_turn < 0.5

	# Which way it's turning: 1 clockwise from above, as drawn here, and -1 the other way.
	func way() -> float:
		return _way

	func _dot() -> float:
		return Pixels.of(self) * BIG if is_inside_tree() else 4.0

	func _middle() -> Vector2:
		return (size / 2.0 / _dot()).floor() * _dot()

	func _angle_at(spot: Vector2) -> float:
		return (spot - _middle()).angle()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_held = event.pressed
			# Picked up where the mouse is, so grabbing it never counts as a turn, and starting afresh.
			handle = _angle_at(event.position)
			_last = handle
			_run = 0.0
			_way = 0.0
			accept_event()
		elif event is InputEventMouseMotion and _held:
			# Right over the middle the angle jumps about with the smallest shake, so there the handle stays put.
			# Coming out of it, the handle jumps to where the mouse is: that's a fresh start, not a turn.
			var is_near: bool = (event.position - _middle()).length() <= _dot() * NEAR_MIDDLE
			if not is_near:
				handle = _angle_at(event.position)
				if _was_near:
					_last = handle
					_run = 0.0
			_was_near = is_near
			accept_event()

	func _process(delta: float) -> void:
		_since_turn += delta
		_since_sound += delta
		_slip = maxf(_slip - delta * 3.0, 0.0)
		if _held and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_held = false
		if _held:
			# Either way round counts, but only as fast as the stones grind. The top stone turns the way the handle goes.
			var way := wrapf(handle - _last, -PI, PI)
			_last = handle
			# A jump that far in one frame is the mouse flicked across the middle, not a turn: it starts afresh.
			if absf(way) > JUMP:
				way = 0.0
				_way = 0.0
				_run = 0.0
			if way != 0.0 and signf(way) != _way:
				_way = signf(way)
				_run = 0.0
			_run += absf(way)
			var moved := absf(way) if _run >= RUN_FIRST else 0.0
			if moved > 0.0:
				var can := MOST_SPEED * delta
				if moved > can * 1.6 and _slip <= 0.0:
					slipped.emit()
					_slip = 1.0
				var gone := minf(moved, can)
				turned += gone * signf(way)
				_since_turn = 0.0
				if can_grind:
					share += gone / (TAU * Baking.TURNS)
					if _since_sound > 0.35:
						_since_sound = 0.0
						grinding.emit()
					if randf() < 0.5:
						_dust.append({"x": randf_range(-1.0, 1.0), "t": 0.0})
		# A full ring waits there until the strip asks for the bag, so turns made while one's on its way aren't lost.
		if share >= 1.0:
			share = 1.0
			ground.emit()
		for one in _dust:
			one.t += delta
		_dust = _dust.filter(func(one): return one.t < 0.6)
		queue_redraw()

	# A chunky pixel at this many of them from the middle.
	func _px(at: Vector2, color: Color, many := Vector2.ONE) -> void:
		var dot := _dot()
		draw_rect(Rect2(_middle() + (at).round() * dot, many * dot), color)

	# The bottom stone, a little bigger, then the top one, shaded from the top left, with the eye in the middle.
	static func _stones_picture() -> ImageTexture:
		if _stones != null:
			return _stones
		var r := int(RADIUS)
		var image := Image.create_empty(r * 2 + 5, r * 2 + 5, false, Image.FORMAT_RGBA8)
		for y in range(-r - 2, r + 3):
			for x in range(-r - 2, r + 3):
				var far := Vector2(x, y).length()
				if far > r + 2:
					continue
				var color := STONE_DARK
				if far <= r:
					color = STONE_LIGHT if x + y < -r * 0.6 else STONE
				if far <= 3.0:
					color = GROOVE
				image.set_pixel(x + r + 2, y + r + 2, color)
		_stones = ImageTexture.create_from_image(image)
		return _stones

	func _draw() -> void:
		var dot := _dot()
		var shake := Vector2((1.0 if int(_slip * 20.0) % 2 == 0 else -1.0) if _slip > 0.0 else 0.0, 0.0)
		# The stand.
		draw_rect(Rect2(Vector2.ZERO, size), WOOD_EDGE)
		draw_rect(Rect2(Vector2.ONE * dot, size - Vector2.ONE * dot * 2.0), WOOD)
		var r := int(RADIUS)
		var stones := _stones_picture()
		draw_texture_rect(stones, Rect2(_middle() + (shake - Vector2.ONE * (r + 2)) * dot, stones.get_size() * dot), false)
		# Furrows cut in the top stone, turning with it.
		for i in 6:
			var along := turned + i * TAU / 6.0
			for k in range(6, r - 3, 3):
				_px(Vector2.from_angle(along + k * 0.02) * k + shake, GROOVE)
		# The ring of what's ground of this bag.
		var steps := int(TAU * (r + 4))
		for i in int(steps * share):
			_px(Vector2.from_angle(-PI / 2.0 + i * TAU / steps) * (r + 4), RING)
		# The arm and the handle's knob.
		var arm := r * 0.72
		for k in range(0, int(arm), 2):
			_px(Vector2.from_angle(handle) * k + shake, HANDLE, Vector2(2.0, 2.0))
		_px(Vector2.from_angle(handle) * arm - Vector2(2.0, 2.0) + shake, KNOB, Vector2(4.0, 4.0))
		# Flour sifting out of the spout at the bottom.
		for one in _dust:
			_px(Vector2(one.x * 3.0, r + 3 + one.t * 14.0), FLOUR)
		if not can_grind:
			Brush.write(self, "No wheat", Vector2(dot * 2.0, size.y - dot * 3.0), Brush.LIGHT, Brush.WORDS - 1)
