class_name MetalBoard
extends Control

# What the scrap bay's and the furnace's strips are worked on: a small picture in big dots, always WIDE by HIGH of them
# however big the window is, with the mouse in the same dots. A part of a strip is drawn and played on top of this.

# A sound for the strip to play.
signal heard(name: String, loud: float)

const WIDE := 120
const HIGH := 42
# A canvas sheet over the bench: pale, so copper, iron and rust all show up on it.
const CLOTH := Color("d3c7ae")
const CLOTH_SHADE := Color("c2b59a")
const CLOTH_EDGE := Color("9d8f78")
const RING := Color("ffd45c")
# A fire from cold to white, what's melted, and a gauge's dull part.
const HEATS := [Color("5a2430"), Color("a3312c"), Color("ef7d2a"), Color("ffb13d"), Color("fff3c8")]
const HOT := Color("ff9a33")
const DULL := Color("46525c")

# Where the mouse is, in dots, and whether the left button is held on the board.
var mouse := Vector2(-99.0, -99.0)
var is_held := false
var _time := 0.0


func _init() -> void:
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


# A dot is as big as fits, in whole pixels of the window, so every one is the same size and has straight edges.
func dot() -> float:
	if not is_inside_tree():
		return 3.0
	var scale_now := get_window().size.y / get_viewport_rect().size.y
	return maxf(floorf(minf(size.x / WIDE, size.y / HIGH) * scale_now + 0.01), 1.0) / scale_now


# Where the picture's top left corner is, on a whole pixel.
func corner() -> Vector2:
	var each := dot()
	return ((size - Vector2(WIDE, HIGH) * each) / 2.0 / each).floor() * each


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		mouse = (event.position - corner()) / dot()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			is_held = true
			_pressed()
		else:
			_release()
		accept_event()
	elif event is InputEventMouseMotion:
		accept_event()


func _process(delta: float) -> void:
	_time += delta
	# Let go of outside the window, which nothing here is told about.
	if is_held and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_release()
	_work(delta)
	queue_redraw()


func _release() -> void:
	if is_held:
		is_held = false
		_let_go()


# What each board does with it.
func _pressed() -> void:
	pass


func _let_go() -> void:
	pass


func _work(_delta: float) -> void:
	pass


# Drawing, all in dots.

# The sheet it's all on, right to the edges of the board, with a stitched hem along the top and bottom.
func bench() -> void:
	var each := dot()
	draw_rect(Rect2(Vector2.ZERO, size), CLOTH_EDGE)
	draw_rect(Rect2(Vector2.ONE * each, size - Vector2.ONE * each * 2.0), CLOTH)
	for y in [2, HIGH - 3]:
		for x in range(-12, WIDE + 12, 4):
			px(x, y, 2, 1, CLOTH_SHADE)
	for i in 14:
		px((i * 47) % WIDE, 6 + (i * 17) % (HIGH - 12), 3, 1, CLOTH_SHADE)


func px(x: float, y: float, wide: float, high: float, color: Color) -> void:
	var each := dot()
	draw_rect(Rect2(corner() + Vector2(roundf(x), roundf(y)) * each, Vector2(roundf(wide), roundf(high)) * each), color)


# A round shape, a row at a time.
func disc(middle: Vector2, radius: float, color: Color) -> void:
	for y in range(-int(radius), int(radius) + 1):
		var half := int(sqrt(maxf(radius * radius + radius * 0.6 - y * y, 0.0)))
		px(roundf(middle.x) - half, roundf(middle.y) + y, half * 2 + 1, 1, color)


# A thick line, a dot at a time.
func rod(from: Vector2, to: Vector2, thick: int, color: Color) -> void:
	var steps := maxi(int((to - from).abs()[(to - from).abs().max_axis_index()]), 1)
	for i in steps + 1:
		var at := from.lerp(to, float(i) / steps) - Vector2.ONE * floorf(thick / 2.0)
		px(at.x, at.y, thick, thick, color)


# How much of something's done, as a ring round it from the top.
func ring(middle: Vector2, radius: float, share: float, color := RING) -> void:
	var steps := int(TAU * radius)
	for i in int(steps * clampf(share, 0.0, 1.0)):
		var at := middle + Vector2.from_angle(-PI / 2.0 + i * TAU / steps) * radius
		px(at.x, at.y, 2, 2, color)


# A little arrow bobbing where the next thing to take hold of is, pointing down at it.
func arrow(at: Vector2) -> void:
	var up := roundf(1.0 + sin(_time * 5.0))
	for row in 5:
		var half := 4 - row
		px(at.x - half - 1, at.y - 8 - up + row, half * 2 + 3, 2, Brush.DARK)
	for row in 4:
		var half := 3 - row
		px(at.x - half, at.y - 8 - up + row, half * 2 + 1, 1, RING)


func words(text: String, at: Vector2, color := Brush.LIGHT) -> void:
	Brush.write_edged(self, text, corner() + at * dot(), color, Brush.WORDS - 1)


# How hot, as a colour.
static func heat_color(at: float) -> Color:
	var along := clampf(at, 0.0, 1.0) * (HEATS.size() - 1)
	var low := mini(int(along), HEATS.size() - 2)
	return HEATS[low].lerp(HEATS[low + 1], along - low)


# How hot, or how far over, along a bar, with the part that's right marked off at both ends as well as coloured in.
func gauge(at: float, band: Vector2, is_heat: bool, y := 15.0) -> void:
	var left := 84.0
	var wide := 30.0
	px(left - 1, y - 1, wide + 2, 8, Brush.DARK)
	for i in int(wide):
		var along := i / wide
		var is_right := along >= band.x and along <= band.y
		px(left + i, y, 1, 6, heat_color(along) if is_heat else HOT if is_right else DULL)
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
