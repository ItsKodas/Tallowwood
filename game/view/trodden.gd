class_name Trodden
extends RefCounted

# Where people have just walked, so grass is pushed aside there and stands back up after a while. It's one picture of the ground
# near the camera, and it moves along with the view. Each dot of it has which way the grass is pushed and how hard, and when. It's all
# worked out from where this PC can see people already, so nothing's sent.

const TILES := 64
# The same as in wind.gdshaderinc, as is RECOVERS.
const DOTS := 6
const RECOVERS := 26.0
# How far from someone's middle the grass is pushed: about as wide as they are.
const FEET := 0.42
# How far someone goes before the grass is marked again, and how often it's marked under anyone standing still.
const MARKS_EVERY := 0.16
const STANDS_EVERY := 3.0
# Further than anyone walks in a frame: they've travelled, or woken up in bed.
const JUMPS := 3.0
# The picture goes to the graphics card this often at most.
const SENDS_EVERY := 1.0 / 12.0
# How far the view goes before the picture moves with it.
const STRAYS := 10

var _picture := Image.create_empty(TILES * DOTS, TILES * DOTS, false, Image.FORMAT_RGBAH)
var _texture: ImageTexture
# The cell at the picture's corner.
var _from := Vector2i.ZERO
# {who: [where they were last marked, when]}
var _walked := {}
var _is_old := false
# Whether there's nothing on the picture. Whoever was walking may be long gone, but not what they left.
var _is_blank := true
var _until_sent := 0.0


func _init() -> void:
	_texture = ImageTexture.create_from_image(_picture)
	RenderingServer.global_shader_parameter_set("trodden", _texture)
	_send()


func clear() -> void:
	_walked.clear()
	if _is_blank:
		return
	_is_blank = true
	_picture.fill(Color(0.0, 0.0, 0.0, 0.0))
	_send()


# walkers is {who: where they are}, by anything that stays the same while they're about. clock is the wind's.
func step(seconds: float, clock: float, middle: Vector2, walkers: Dictionary) -> void:
	_follow(Vector2i(middle.floor()) - Vector2i.ONE * TILES / 2)
	for who in _walked.keys():
		if not walkers.has(who):
			_walked.erase(who)
	for who in walkers:
		var at: Vector2 = walkers[who]
		var last: Array = _walked.get(who, [])
		if last.is_empty() or last[0].distance_to(at) > JUMPS:
			_tread(at, at, clock)
		elif last[0].distance_to(at) >= MARKS_EVERY or clock - last[1] >= STANDS_EVERY:
			_tread(last[0], at, clock)
		else:
			continue
		_walked[who] = [at, clock]
	_until_sent -= seconds
	if _is_old and _until_sent <= 0.0:
		_send()


func _send() -> void:
	_is_old = false
	_until_sent = SENDS_EVERY
	_texture.update(_picture)
	RenderingServer.global_shader_parameter_set("trodden_from", Vector2(_from))


# Moves the picture along, with what's on it kept where it is on the ground.
func _follow(from: Vector2i) -> void:
	var by := from - _from
	if maxi(absi(by.x), absi(by.y)) < STRAYS:
		return
	var moved := Image.create_empty(TILES * DOTS, TILES * DOTS, false, Image.FORMAT_RGBAH)
	if maxi(absi(by.x), absi(by.y)) < TILES:
		var kept := Rect2i(by * DOTS, _picture.get_size()).intersection(Rect2i(Vector2i.ZERO, _picture.get_size()))
		moved.blit_rect(_picture, kept, kept.position - by * DOTS)
	_picture = moved
	_from = from
	_is_old = true
	_until_sent = 0.0


# Pushes the grass out to both sides of someone's feet, and over the way they're going.
func _tread(was: Vector2, at: Vector2, clock: float) -> void:
	var going := (at - was).normalized()
	# As big a number as the clock gets to wouldn't fit in a dot to the fraction of a second, so its minutes go on their own.
	var minutes := floorf(clock / 60.0)
	var into := clock - minutes * 60.0
	var middle := (at - Vector2(_from)) * DOTS
	var reach := FEET * DOTS
	var rect := Rect2i(Vector2i((middle - Vector2.ONE * reach).floor()), Vector2i.ONE * (ceili(reach * 2.0) + 1)).intersection(Rect2i(Vector2i.ZERO, _picture.get_size()))
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			var out := (Vector2(x + 0.5, y + 0.5) - middle) / reach
			var far := out.length()
			if far >= 1.0:
				continue
			var hard := 1.0 - smoothstep(0.5, 1.0, far) * 0.8
			var way := out.normalized() * hard
			if going != Vector2.ZERO:
				var side := out - going * out.dot(going)
				way = (side.normalized() * smoothstep(0.0, 0.35, side.length()) + going * 0.75).normalized() * hard
			# The edge of this step never lifts what an earlier one, or this one's middle, has pressed flatter.
			var old := _picture.get_pixel(x, y)
			var left := Vector2(old.r, old.g).length() * (1.0 - smoothstep(RECOVERS * 0.3, RECOVERS, clock - old.b * 60.0 - old.a))
			if left > hard:
				if going != Vector2.ZERO:
					continue
				way = Vector2(old.r, old.g)
			_picture.set_pixel(x, y, Color(way.x, way.y, minutes, into))
	_is_blank = false
	_is_old = true
