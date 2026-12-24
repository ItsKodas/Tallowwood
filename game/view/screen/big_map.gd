class_name BigMap
extends Control

# The big map, on M: the whole of wherever I am, from straight above, and never turned with my own camera. At the stop and in town it's the
# world itself that's seen, through the same camera and finish as the game (Main points it: see shows_world), and in the mine, which is
# black and only there near me, MineMap paints it. This draws what goes on top, in dots as big as the world's own: everyone's place, plans,
# the edge of the land and names of places. Each player has their own, and it sends nothing.

signal closed

# The hour it's always lit for, whatever the time and the weather.
const MIDDAY := 12.0
# Window pixels to a dot, as the world's are.
const DOT := PixelScreen.SHRINK
# How much closer each step of the wheel is than the whole of the place, and from which step on the roofs are off.
const STEPS := {Town.STOP: [1.0, 1.6, 2.5, 3.8, 5.5], Town.IN_TOWN: [1.0, 1.7, 2.6]}
# In the mine it's how many dots a tile is, as that has no end. The furthest out that's any use is the first that has all of it in.
const MINE_STEPS := [1.0, 2.0, 3.0, 5.0, 8.0, 12.0]
# How far past what's been dug the mine's map goes, in tiles.
const MINE_MARGIN := 6.0
# The step each opens at first. After that it opens as it was left, till the game's closed.
const OPENS_AT := {Town.STOP: 1, Town.IN_TOWN: 0, Mine.IN_MINE: 3}
const LIFTS_FROM := {Town.STOP: 2, Town.IN_TOWN: 1}
# Of the window's height, each second a key's held.
const PANS := 0.75
# How far it can be moved past where it would stop, of what's in view, so it always gives when it's dragged.
const GIVES := 0.25
# The stop goes up the screen away from the highway, and so x grows to the left. Town and the mine open the other way up: the street's
# seen from the front, and in is up.
const TURNS := {Town.STOP: 0, Town.IN_TOWN: 4, Mine.IN_MINE: 4}
# Everything that can move is looked at again this often. In between it only slides with the map.
const LOOKS_EVERY := 0.2
# With all of the stop in view it's more to draw than play ever is, and all that moves is a dot or two at a time, so it's only drawn this often.
const WHOLE_EVERY := 1.0 / 15.0

const EDGE := MapView.EDGE
const PLAN := MapView.PLAN
const NO_PARKING := MapView.GHOST_OFF
const INK := PlainLook.DUSK
# Closer in than this many dots a tile, the road's own painted lines show.
const LINES_TO := 12.0
# A bay's arrow is only drawn once a tile's this many dots.
const ARROWS_FROM := 4.0

var place := Town.STOP
# The ground in the middle of the room there is for the map, in the place's own tiles.
var eye := Vector2.ZERO
# Dots a tile, now.
var tile := 4.0
# The window it's laid out for, in pixels.
var window := Vector2i(1090, 617)
# {name: where}, for everyone who can be seen.
var places := func() -> Dictionary: return {}
# The boxes there are over it, such as the clock, in units.
var covers := func() -> Array[Rect2]: return []

# Window pixels to a unit.
var _scale := 1.0
var _step := 0
# {place: the step it was left at}.
var _left_at := {}
var _room := Rect2()
var _key := Rect2()
# The mouse button it's being dragged with.
var _dragged_by := MOUSE_BUTTON_NONE
var _until_look := 0.0
# Where it was and what was over it when everyone was last looked at.
var _looked_from := []
# How long till the world's drawn again, and what it was last drawn from.
var _until_drawn := 0.0
var _drawn_from := []
var _is_still := false
var _marks := MapMarks.new()
var _mine := MineMap.new()
# Two dots by two with one filled, for tinting without hiding what's under it.
var _weave: ImageTexture


func _init() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var weave := Image.create_empty(2, 2, false, Image.FORMAT_LA8)
	weave.set_pixel(0, 0, Color.WHITE)
	weave.set_pixel(1, 1, Color.WHITE)
	_weave = ImageTexture.create_from_image(weave)
	add_child(_mine)


# Whether the world's own picture shows through it now, for Main to light it and point the camera.
func shows_world() -> bool:
	return visible and place != Mine.IN_MINE


# Whether the world's picture can stay as it is for this frame.
func holds_still() -> bool:
	return shows_world() and _is_still


func lifts_roofs() -> bool:
	return shows_world() and _step >= LIFTS_FROM[place]


# Which way up it is, as one of the camera's turns.
func turn() -> int:
	return TURNS[place]


# Which way x and y on the ground go in the window.
func _way() -> Vector2:
	return -Vector2.ONE if place == Town.STOP else Vector2.ONE


# All of the place there is to see, in tiles. The mine's is whatever's been dug: see _area.
static func area_of(where: String) -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(Town.SIZE)).grow(1.0) if where == Town.IN_TOWN else MapView.AREA


func _area() -> Rect2:
	return Rect2(_mine.reach()).grow(MINE_MARGIN) if place == Mine.IN_MINE else area_of(place)


# The room for the map in a window, clear of the hotbar and the hints over it, and where the key goes, in window pixels. scale is window
# pixels to a unit.
static func layout(window_size: Vector2i, where: String, scale: float) -> Dictionary:
	var margin := roundf(MapView.MARGIN * scale)
	var words := key_size(where, scale)
	return {"room": Rect2(0.0, 0.0, window_size.x, window_size.y - margin - MapView.bar_height(scale)),
		"key": Rect2(Vector2(window_size.x - margin - words.x, margin), words)}


# How many dots a tile is with the whole place in the room.
static func fit_tile(room: Vector2, where: String) -> float:
	var whole := area_of(where).size
	return minf(room.x / whole.x, room.y / whole.y) / DOT


# The same for all of a window.
static func whole_tile(where: String, window_size: Vector2i) -> float:
	return fit_tile(Vector2(window_size), where)


# What the map says of its keys, as I have them now.
static func key(where := Town.STOP) -> String:
	var build := "%s for build mode\n" % Keys.cap("build_mode") if where == Town.STOP else ""
	return "%s or Esc to close\n%sWheel to zoom\nDrag or %s to look around" % [Keys.cap("map"), build, Keys.walk_caps()]


# As Brush.note_size works it out, in window pixels.
static func key_size(where: String, scale: float) -> Vector2:
	var dot := maxi(roundi(Brush.WORDS * Brush.CAPITALS / PixelFont.TALL * scale), Brush.SMALLEST_DOT)
	var words := Brush.font().get_multiline_string_size(key(where), HORIZONTAL_ALIGNMENT_LEFT, -1, dot * PixelFont.DOTS)
	return (words + Brush.PAD * 2.0 * scale).ceil() + Vector2.ONE * 2.0


# Laid out for a window, at the step it's at.
func fit_to(window_size: Vector2i, scale: float) -> void:
	window = window_size
	_scale = scale
	var laid := layout(window_size, place, scale)
	_room = laid.room
	_key = laid.key
	_set_tile()


func _steps() -> Array:
	return MINE_STEPS if place == Mine.IN_MINE else STEPS[place]


# The furthest out it goes. There's no more to see from further.
func _furthest() -> int:
	if place != Mine.IN_MINE:
		return 0
	for i in range(OPENS_AT[place], 0, -1):
		var seen: Vector2 = _room.size / (MINE_STEPS[i] * DOT)
		if seen.x >= _area().size.x and seen.y >= _area().size.y:
			return i
	return 0


# All but the furthest out are whole dots, so every tile's the same.
func _set_tile() -> void:
	if place == Mine.IN_MINE:
		_step = maxi(_step, _furthest())
		tile = MINE_STEPS[_step]
		_keep_in()
		return
	var fit := fit_tile(_room.size, place)
	tile = fit if _step == 0 else roundf(fit * _steps()[_step])
	_keep_in()


# With me in the middle as near as can be.
func open(where: String, me: Vector2) -> void:
	place = where
	eye = me
	_step = _left_at.get(where, OPENS_AT[where])
	_dragged_by = MOUSE_BUTTON_NONE
	_marks.forget()
	visible = true
	if where == Mine.IN_MINE:
		_mine.look()
	fit_to(get_window().size, Brush.screen_scale())
	_until_look = 0.0
	_drawn_from = []
	_is_still = false


func close() -> void:
	if not visible:
		return
	visible = false
	_dragged_by = MOUSE_BUTTON_NONE
	_left_at[place] = _step
	closed.emit()


# Closer in or further out a step, keeping what's under the pointer where it is. around is in window pixels.
func zoom(by: int, around: Variant = null) -> void:
	var to := clampi(_step + by, _furthest(), _steps().size() - 1)
	if to == _step:
		return
	var at: Vector2 = _room.get_center() if around == null else around
	var spot := to_ground(at)
	_step = to
	_set_tile()
	eye += spot - to_ground(at)
	_keep_in()
	_until_look = 0.0


# Moves the picture this many window pixels.
func pan(by: Vector2) -> void:
	eye -= by * _way() / (tile * DOT)
	_keep_in(GIVES)


# Small enough to fit, it goes in the middle. Bigger, it fills the room. Moving it can go past that by this much of what's in view. The
# mine's has only rock past the end of it, so closer in I'm in the middle of that wherever I am.
func _keep_in(gives := 0.0) -> void:
	var area := _area()
	var seen := _room.size / (tile * DOT)
	if place == Mine.IN_MINE and _step > _furthest():
		eye = eye.clamp(area.position - seen * gives, area.end + seen * gives)
		return
	for axis in 2:
		var from := area.get_center()[axis]
		var to := from
		if area.size[axis] > seen[axis] + 0.001:
			from = area.position[axis] + seen[axis] / 2.0
			to = area.end[axis] - seen[axis] / 2.0
		eye[axis] = clampf(eye[axis], from - seen[axis] * gives, to + seen[axis] * gives)


# The ground in the middle of the window, for the camera.
func looks_at() -> Vector2:
	return eye - (_room.get_center() - _middle()) * _way() / (tile * DOT)


# Where the camera's spot is in the window, as PixelScreen lays its picture out.
func _middle() -> Vector2:
	return (Vector2(window) / DOT).ceil() * DOT / 2.0


func to_window(at: Vector2) -> Vector2:
	return _middle() + (at - looks_at()) * _way() * tile * DOT


func to_ground(window_at: Vector2) -> Vector2:
	return looks_at() + (window_at - _middle()) * _way() / (tile * DOT)


# The same in units, for whatever's as big as words are.
func to_units(at: Vector2) -> Vector2:
	return to_window(at) / _scale


func from_units(at: Vector2) -> Vector2:
	return to_ground(at * _scale)


func units() -> float:
	return _scale


func units_a_tile() -> float:
	return tile * DOT / _scale


# Which dot a place on the screen is, in units, on the same grid as to_dot.
func dot_at(at: Vector2) -> Vector2:
	return ((at * _scale - _first_dot()) / DOT).floor()


# From here on it's drawn in dots.
func in_dots() -> void:
	draw_set_transform(_first_dot() / _scale, 0.0, Vector2.ONE * DOT / _scale)


# Where the pointer is on the ground. pointer is in units, as the hud's.
func on_ground(pointer: Vector2) -> Vector2:
	return to_ground(pointer * _scale)


# Which dot of the ground a spot's on. They're counted from the ground's 0, 0, right and down, so they stay on the ground as it's panned.
func to_dot(at: Vector2) -> Vector2:
	return (at * _way() * tile).round()


# Where dot 0, 0 starts in the window, on the grid the world's own small pixels are on.
func _first_dot() -> Vector2:
	var dots := (Vector2(window) / DOT).ceil()
	return to_window(Vector2.ZERO) + Vector2(fmod(dots.x, 2.0), fmod(dots.y, 2.0)) * DOT / 2.0


# Main calls it once a frame, before it points the camera, so the marks and the world never come apart.
func step(delta: float) -> void:
	if not visible:
		return
	if get_window().size != window or not is_equal_approx(Brush.screen_scale(), _scale):
		fit_to(get_window().size, Brush.screen_scale())
		_until_look = 0.0
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if keys != Vector2.ZERO:
		pan(-keys * PANS * window.y * delta)
	if place == Mine.IN_MINE:
		# There's less of it once the console's xray is off, so this may be further out than it goes.
		if _step < _furthest():
			_set_tile()
		_paint_mine()
	var from := [eye, tile, window, ConsoleCommands.is_fine]
	_until_drawn -= delta
	_is_still = place == Town.STOP and _step == 0 and _until_drawn > 0.0 and from == _drawn_from
	if not _is_still:
		_until_drawn = WHOLE_EVERY
		_drawn_from = from
	_until_look -= delta
	var under := [eye, tile, window, covered()]
	if _until_look <= 0.0 or under != _looked_from:
		_until_look = LOOKS_EVERY
		_looked_from = under
		_look()
	queue_redraw()


# From the first of the ground's dots that's in the window.
func _paint_mine() -> void:
	_mine.show_from(_first_seen(), Vector2i((Vector2(window) / DOT).ceil()) + Vector2i.ONE, tile)


func _first_seen() -> Vector2:
	return (-_first_dot() / DOT).floor()


# Painted once where nobody sees it, for the first time is a moment longer.
func paint_ahead(me: Vector2) -> void:
	if visible:
		return
	open(Mine.IN_MINE, me)
	_paint_mine()
	visible = false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1, event.position * _scale)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			if _dragged_by == MOUSE_BUTTON_NONE:
				_dragged_by = event.button_index
		elif event.button_index == _dragged_by:
			_dragged_by = MOUSE_BUTTON_NONE
		accept_event()
	elif event is InputEventMouseMotion and _dragged_by != MOUSE_BUTTON_NONE:
		# It can be let go where nobody hears, such as over another window.
		if event.button_mask & (1 << (_dragged_by - 1)):
			pan(event.relative * _scale)
		else:
			_dragged_by = MOUSE_BUTTON_NONE
		accept_event()


# Everyone, and where their names go now.
func _look() -> void:
	if not Session.is_in():
		return
	var state := Session.state
	var seen: Dictionary = places.call()
	var people := []
	for name: String in seen:
		if state.people.has(name):
			people.append({"name": name, "at": seen[name], "look": state.people[name].get("look", {}), "is_me": name == Session.me})
	_marks.look(self, people, state)


# Drawing. In dots of the ground until the marks, which are in units.

func _draw() -> void:
	if not Session.is_in():
		return
	in_dots()
	if place == Mine.IN_MINE:
		draw_texture_rect(_mine.get_texture(), Rect2(_first_seen(), Vector2(_mine.size)), false)
	elif place == Town.STOP:
		_draw_road_lines()
		_draw_no_parking(Session.state.get("no_parking", {}))
		_draw_bays(Session.state)
		_draw_plans(Session.state)
		_draw_edge()
	elif place == Town.IN_TOWN and tile < LINES_TO:
		_draw_dashes(Rect2(Town.BITUMEN).get_center().y, Rect2(Town.BITUMEN))
	draw_set_transform(Vector2.ZERO)
	_marks.draw(self)
	_draw_key()


# A rectangle of the ground, in whole dots.
func dots_of(rect: Rect2) -> Rect2:
	var one := to_dot(rect.position)
	var other := to_dot(rect.end)
	return Rect2(one.min(other), (one - other).abs())


# Every other dot of it.
func _tint(rect: Rect2, color: Color) -> void:
	draw_texture_rect(_weave, rect, true, color)


# A line one dot thick just inside it.
func _outline(rect: Rect2, color: Color) -> void:
	if rect.size.x < 3.0 or rect.size.y < 3.0:
		draw_rect(rect, color)
		return
	for side in [Rect2(rect.position, Vector2(rect.size.x, 1.0)), Rect2(rect.position + Vector2(0.0, rect.size.y - 1.0), Vector2(rect.size.x, 1.0)),
			Rect2(rect.position + Vector2(0.0, 1.0), Vector2(1.0, rect.size.y - 2.0)), Rect2(rect.position + Vector2(rect.size.x - 1.0, 1.0), Vector2(1.0, rect.size.y - 2.0))]:
		draw_rect(side, color)


# From far out they're about a dot thick or thinner, so they'd come and go. They're drawn over here, where the world has them.
func _draw_road_lines() -> void:
	if tile >= LINES_TO:
		return
	# Only as far as there's ground.
	var seen := _seen().intersection(Rect2(-Vector2.ONE * Land.AROUND, Vector2(Plot.SIZE) + Vector2.ONE * Land.AROUND * 2.0))
	if not seen.has_area():
		return
	_draw_line(-MapView.ROAD_LINES, Vector2(seen.position.x, seen.end.x))
	for part in LaneMap.of(Session.state).edge_line(seen.position.x, seen.end.x):
		_draw_line(MapView.ROAD_LINES, part)
	_draw_dashes(MapView.ROAD_MIDDLE, seen)


# One of the highway's edge lines, this far from its middle, between these columns.
func _draw_line(off: float, between: Vector2) -> void:
	draw_rect(dots_of(Rect2(between.x, MapView.ROAD_MIDDLE + off, between.y - between.x, 0.0)).grow_individual(0.0, _line_up(), 0.0, 1.0), MapView.LINES)


# Down the middle of a road, between the ends of a rectangle.
func _draw_dashes(y: float, between: Rect2) -> void:
	for i in range(floori(between.position.x / MapView.DASH.y), ceili(between.end.x / MapView.DASH.y)):
		draw_rect(dots_of(Rect2(i * MapView.DASH.y, y, MapView.DASH.x, 0.0)).grow_individual(0.0, _line_up(), 0.0, 1.0), MapView.LINES)


# One's a dot thick, or two once the world's own might be on either side of where it goes.
func _line_up() -> float:
	return 1.0 if tile >= LINES_TO / 2.0 else 0.0


# The ground that's in the window.
func _seen() -> Rect2:
	var one := to_ground(Vector2.ZERO)
	var other := to_ground(Vector2(window))
	return Rect2(one.min(other), (one - other).abs())


# The yellow line's painted in the world. The strip behind it is tinted as well.
func _draw_no_parking(marks: Dictionary) -> void:
	for run in NoParkingLook.runs(marks):
		_tint(dots_of(Rect2(run.x, MapView.NO_PARKING_FROM, run.y - run.x, MapView.GRAVEL_TO - MapView.NO_PARKING_FROM)), NO_PARKING)
		draw_rect(dots_of(Rect2(run.x, NoParkingLook.AT, run.y - run.x, 0.0)).grow_individual(0.0, 0.0, 0.0, 1.0), NoParkingLook.YELLOW)


# Who each bay's for: an arrow the way they face in its colour, and a closed one tinted over.
func _draw_bays(state: Dictionary) -> void:
	if tile < ARROWS_FROM:
		return
	for build: Dictionary in state.builds.values():
		if not Parking.is_bay(build.what):
			continue
		var setting := Parking.setting(build)
		if setting == "closed":
			_tint(dots_of(Parking.drawn_rect(build)), INK)
		var nose := Vector2(Parking.nose(build)) * _way()
		var middle := to_dot(Parking.drawn_middle(build))
		var big := maxi(roundi(tile * 0.4), 2)
		# A solid head, a dot narrower each row, with a dark edge under it.
		for is_edge in [true, false]:
			for row in big:
				var half := row
				var from := middle + nose * (big / 2 - row) - nose.orthogonal().abs() * half
				var run := Rect2(from, nose.orthogonal().abs() * (half * 2) + Vector2.ONE)
				draw_rect(run.grow(1.0) if is_edge else run, INK if is_edge else MapView.PARKS[setting])


# The world has them too, pale and often under a tree or a roof. Here they're over everything.
func _draw_plans(state: Dictionary) -> void:
	# Floors have a line round the lot of them, and a dot in each.
	for at: Vector2i in state.plans:
		if not Edges.is_cell(at):
			continue
		var cell := Edges.cell_of(at)
		var rect := dots_of(Rect2(Vector2(cell), Vector2.ONE))
		draw_rect(Rect2(rect.get_center().floor(), Vector2.ONE), PLAN)
		for side: Vector2i in Plot.SIDES:
			if not state.plans.has(Edges.of_cell(cell + side)):
				var way := Vector2(side) * _way()
				var line := Rect2(rect.position, rect.size)
				var axis := 0 if way.x != 0.0 else 1
				line.size[axis] = 1.0
				if way[axis] > 0.0:
					line.position[axis] = rect.end[axis] - 1.0
				draw_rect(line, PLAN)
	for at: Vector2i in state.plans:
		if Edges.is_edge(at):
			var along := Vector2(0.0, 0.5) if at.x & 1 == 0 else Vector2(0.5, 0.0)
			draw_rect(dots_of(Rect2(Edges.middle(at) - along, along * 2.0)).grow_individual(0.0, 0.0, 1.0, 1.0), PLAN)
	for id in state.wanted:
		var rect := dots_of(_ground_of(state.wanted[id]))
		_tint(rect, PLAN)
		_outline(rect, PLAN)


# The box round what a build takes up, turned or not.
static func _ground_of(build: Dictionary) -> Rect2:
	if not build.has("at"):
		return Rect2(Plot.area(build))
	var corners: Array = Array(Plot.box_of(build).corners())
	var out := Rect2(corners[0], Vector2.ZERO)
	for corner in corners:
		out = out.expand(corner)
	return out


# The surveyors' tape round the land, in dashes.
func _draw_edge() -> void:
	var around := dots_of(Rect2(Vector2.ZERO, Vector2(Plot.SIZE)))
	var dash := maxf(roundf(tile), 3.0)
	for axis in 2:
		var at := 0.0
		while at < around.size[axis]:
			var long := minf(dash, around.size[axis] - at)
			for is_far in [false, true]:
				var from := around.position
				from[axis] += at
				from[1 - axis] = around.end[1 - axis] - 1.0 if is_far else around.position[1 - axis]
				var size_of := Vector2.ONE
				size_of[axis] = long
				draw_rect(Rect2(from + Vector2.ONE, size_of), INK)
				draw_rect(Rect2(from, size_of), EDGE)
			at += dash * 2.0


func key_room() -> Rect2:
	return Rect2(_key.position / _scale, _key.size / _scale)


# Its own key, and whatever's over it, in units.
func covered() -> Array[Rect2]:
	var out: Array[Rect2] = [key_room()]
	for box: Rect2 in covers.call():
		if box.intersects(room()):
			out.append(box)
	return out


func room() -> Rect2:
	return Rect2(_room.position / _scale, _room.size / _scale)


func _draw_key() -> void:
	var brush := Brush.new(self)
	var words := key(place)
	var note := Brush.note_size(words, size.x)
	var rect := Rect2(Vector2(_key.end.x / _scale - note.x, _key.position.y / _scale).round(), note)
	brush.box(rect)
	brush.note_words(words, rect, Brush.LIGHT, HORIZONTAL_ALIGNMENT_LEFT)
