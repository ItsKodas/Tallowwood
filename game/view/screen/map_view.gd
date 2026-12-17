class_name MapView
extends Control

# A flat plan of the whole place from above, so the layout is easy to see. It's drawn from the state in whole window
# pixels and never turns: the highway runs along the bottom, x grows to the left and y grows upwards, the same way round as
# the default view. Each player has their own, and it sends nothing.

signal closed
# A left or right click on it, for my hands. The wheel and the middle button are the map's own.
signal clicked(event: InputEventMouseButton)

# The plot, the highway and the strip across it that players can walk to, in tiles.
const AREA := Rect2(0, -Plot.WANDERS - 1, Plot.SIZE.x, Plot.SIZE.y + Plot.WANDERS + 1)
# Seeing the whole plot at once comes first, so in a small window tiles go down to this. The wheel zooms in for detail.
const SMALLEST_TILE := 4
const STEPS := 3
const KEY := "M or Esc to close\nB to build\nWheel to zoom\nWASD to look around"
# From the window's edges, in units, as the hud's.
const MARGIN := 12.0
const PAN_TILES := 16.0
# People move, so it's drawn again this often even when nothing else changes.
const REDRAW_SECONDS := 0.2

# Where the ground is drawn like the 3D one: see ground.gdshader.
const GRAVEL_FROM := -7.6
const GRAVEL_TO := -0.35
const ROAD_FROM := -7.0
const ROAD_TO := -2.9
const ROAD_MIDDLE := -4.95
const ROAD_LINES := 1.7
const DASH := Vector2(1.6, 3.0)
# The strip that's tinted where it's marked No parking.
const NO_PARKING_FROM := -2.6

const BACK := Color("17131f")
# What changes the ground and what grows on it, as Homestead.apply has them.
const UNDER_CHANGES := ["wild", "build", "piece", "soil", "garden", "morning"]
const GRASS := Color(0.43, 0.57, 0.30)
# Every other tile, so each one can be counted.
const GRASS_ALT := Color(0.40, 0.535, 0.28)
const GRAVEL := Color(0.76, 0.67, 0.56)
const TAR := Color(0.46, 0.44, 0.49)
const LINES := Color(0.91, 0.86, 0.75)
const SOIL := Color("7f3d2d")
# Car parks: packed gravel, and the lines of spaces cars use, or won't.
const DRIVEWAY := Color("8d8172")
const SPACE_UNUSED := Color("6b6661")
const CROP := Color("a9bd62")
const WATER := Color("48669f")
const GLASS := Color("96bcd0")
# What it's made of, from Paint, so they look the same as in the world.
const GROUND := {"timber_floor": Paint.SLATS, "stone_floor": Paint.STONES[1], "gravel_path": GRAVEL, "stone_path": Paint.STONES[0],
	"deck": Paint.TIMBER}
# What can be cleared: a colour and how far across, in tiles.
const WILD := {"gum": [Color("32483f"), 0.84], "wattle": [Color("4b6147"), 0.7], "sapling": [Paint.STALK, 0.4],
	"log": [Paint.BARK, 0.6], "gum_stump": [Paint.BARK, 0.4], "wattle_stump": [Paint.BARK, 0.4],
	"bush": [Color("4b6147"), 0.5], "rock": [Paint.STONES[0], 0.3], "boulder": [Paint.STONES[2], 0.7]}
# By build-menu category.
const KINDS := {"Storage": Color("c06c43"), "Selling": Color("fbb54a"), "Kitchen": Color("6a92bf"), "Sleeping": Color("8d5bc1"),
	"Making": Color("e8662c"), "Fences": Color("ded0bb"), "Comforts": Color("cf7a78"), "Parking": Color("8a7f74"), "": Color("b39d8c")}
# A bay's arrow says who it's for. A closed one is hatched over too.
const PARKS := {"anyone": PlainLook.CREAM, "big_rigs": Color("fbb54a"), "deliveries": Color("6a92bf"), "closed": Color("8a7f74")}
const INK := PlainLook.DUSK
const FRONT := PlainLook.CREAM
# The same pale blue as plans in the world.
const PLAN := Color(0.72, 0.86, 1.0)
const PLAN_SHARE := 0.62
# The surveyors' tape.
const EDGE := Color("d9689a")
# Something smaller than this, like a lamp post, shows all the room it fills.
const POSTS_ONLY := 0.5
# How close to a planned wall's line a right click has to be to clear it, in tiles.
const ON_A_LINE := 0.25
# What I'm placing, as it's drawn in the world: fine there, and not there.
const GHOST := Color("fff3c4")
const GHOST_OFF := Color("ff8a75")
const GHOST_FILL := 0.4
const SIDE_FILL := 0.75

# Window pixels a tile, now.
var tile := SMALLEST_TILE
# The window it's laid out for, in pixels.
var window := Vector2i(1090, 617)
# {name: where}, for everyone who can be seen.
var places := func() -> Dictionary: return {}
# Somewhere for the build menu's pictures to be drawn, or null for none.
var shots: Node = null
# Whose placing is drawn over the map, or null.
var hands: Hands = null
# For beside the pointer, as Overlay has it, because the map covers that.
var note := ""
var pointer := Vector2.ZERO

# Window pixels to a unit.
var _scale := 1.0
var _fit := SMALLEST_TILE
# Where ground 0, 0 is in the window. Always whole, so every tile is.
var _origin := Vector2.ZERO
# What's left of a pan that wasn't a whole pixel.
var _pan_left := Vector2.ZERO
var _room := Rect2()
var _key := Rect2()
var _is_dragging := false
var _until_redraw := 0.0
# Whether what I was placing was drawn last frame, so it's gone as soon as I stop.
var _was_placing := false
# The ground and what grows on it are most of the drawing, so they're drawn on their own behind the rest, only again when
# they change, the map zooms or the window changes. Panning slides them. Off for a map that draws itself some other way.
var draws_under := true
var _under: Control = null
var _under_origin := Vector2.ZERO
var _under_drawn := []
var _is_under_stale := true
# Where each build was when the ground was drawn, {id: Plot.place_of}, so one that's only been filled or emptied
# doesn't draw it all again.
var _under_places := {}
# What the drawing goes on: this, or _under while it's drawn.
var _canvas: CanvasItem = self


func _init() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	Session.changed.connect(_on_changed)
	if draws_under:
		_under = Control.new()
		_under.show_behind_parent = true
		_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_under.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_under.draw.connect(_draw_under)
		add_child(_under)


# The tile size, the room for the map and where the key goes, in window pixels. scale is window pixels to a unit, or the
# window's own if it's left out.
static func layout(window_size: Vector2i, scale := -1.0) -> Dictionary:
	if scale <= 0.0:
		scale = UiSize.pixels(Vector2(window_size))
	var margin := roundf(MARGIN * scale)
	var key_room := key_size(scale)
	# Under the music note in the top right.
	var key_top := roundf(MusicButton.MARGIN * scale + IconButton.ROOM * _chunky(scale) + Hud.GAP * scale)
	var key := Rect2(Vector2(window_size.x - margin - key_room.x, key_top), key_room)
	var room := Rect2(margin, margin, window_size.x - margin * 2.0, window_size.y - margin * 2.0 - bar_height(scale))
	# It's in the middle, so it keeps as far from the other side as from the key.
	var wide := room.size.x - (key_room.x + margin) * 2.0
	var fits := maxi(mini(floori(wide / AREA.size.x), floori(room.size.y / AREA.size.y)), SMALLEST_TILE)
	var whole := AREA.size * fits
	return {"tile": fits, "room": room, "key": key, "area": Rect2((room.get_center() - whole / 2.0).round(), whole)}


static func fit_tile(window_size: Vector2i) -> int:
	return layout(window_size).tile


# As Brush.note_size works it out, in window pixels.
static func key_size(scale: float) -> Vector2:
	var dot := maxi(roundi(Brush.WORDS * Brush.CAPITALS / PixelFont.TALL * scale), Brush.SMALLEST_DOT)
	var words := Brush.font().get_multiline_string_size(KEY, HORIZONTAL_ALIGNMENT_LEFT, -1, dot * PixelFont.DOTS)
	return (words + Brush.PAD * 2.0 * scale).ceil() + Vector2.ONE * 2.0


# The hotbar along the bottom stays usable, so the map keeps above it.
# The line of hints above it too, which would hide the road and my dot.
static func bar_height(scale: float) -> float:
	return SlotRow.CELL * _chunky(scale) + Hud.GAP * scale + hint_height(scale) + Hud.GAP * scale


# One line of words in a note, as key_size works it out, in window pixels.
static func hint_height(scale: float) -> float:
	var dot := maxi(roundi(Brush.WORDS * Brush.CAPITALS / PixelFont.TALL * scale), Brush.SMALLEST_DOT)
	var words := Brush.font().get_multiline_string_size("A", HORIZONTAL_ALIGNMENT_LEFT, -1, dot * PixelFont.DOTS)
	return ceilf(words.y + Brush.PAD.y * 2.0 * scale) + 2.0


# Window pixels to a chunky pixel, as Pixels has it.
static func _chunky(scale: float) -> float:
	return maxf(roundf(Pixels.UNITS * scale + 0.01), PixelScreen.SHRINK)


func to_window(at: Vector2) -> Vector2:
	return _origin - at * tile


func to_ground(window_at: Vector2) -> Vector2:
	return (_origin - window_at) / tile


# Where the pointer is on the ground, as PixelScreen.on_ground has it for the 3D view. pointer is in units, as the hud's.
func on_ground(pointer: Vector2) -> Vector2:
	return to_ground(pointer * _scale)


# Laid out for a window, as far out as it goes, with me in the middle as near as it can.
func fit_to(window_size: Vector2i, me: Vector2, scale := -1.0) -> void:
	var room := layout(window_size, scale)
	window = window_size
	_fit = room.tile
	_room = room.room
	_key = room.key
	tile = _fit
	_look_at(me)


func open(me: Vector2) -> void:
	_scale = Brush.screen_scale()
	fit_to(get_window().size, me, _scale)
	_is_dragging = false
	_is_under_stale = true
	visible = true
	queue_redraw()


func close() -> void:
	if not visible:
		return
	visible = false
	_is_dragging = false
	closed.emit()


# Closer in or further out a step, keeping what's under the pointer where it is.
func zoom(by: int, around: Variant = null) -> void:
	var step := clampi(roundi(float(tile) / _fit) - 1 + by, 0, STEPS - 1)
	var middle: Vector2 = _room.get_center() if around == null else around
	var spot := to_ground(middle)
	tile = _fit * (step + 1)
	_origin = (middle + spot * tile).round()
	_keep_in()
	queue_redraw()


# Moves the picture this many window pixels.
func pan(by: Vector2) -> void:
	var all := _pan_left + by
	_pan_left = all - all.round()
	_origin += all.round()
	_keep_in()
	queue_redraw()


func _look_at(spot: Vector2) -> void:
	_origin = (_room.get_center() + spot * tile).round()
	_keep_in()


# Small enough to fit, it stays in the middle. Bigger, it always fills the room.
func _keep_in() -> void:
	var area := Rect2(to_window(AREA.end), AREA.size * tile)
	var shift := Vector2.ZERO
	for axis in 2:
		if area.size[axis] <= _room.size[axis]:
			shift[axis] = roundf(_room.get_center()[axis] - area.get_center()[axis])
		else:
			shift[axis] = minf(_room.position[axis] - area.position[axis], 0.0) + maxf(_room.end[axis] - area.end[axis], 0.0)
	_origin += shift


func _on_changed(change: Dictionary) -> void:
	if change.get("do") == "build":
		if Plot.place_of(change.build) != _under_places.get(change.id, []):
			_is_under_stale = true
	elif change.get("do") in UNDER_CHANGES:
		_is_under_stale = true
	if visible:
		queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_refit()
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if keys != Vector2.ZERO:
		pan(-keys * PAN_TILES * tile * delta)
	_until_redraw -= delta
	# What I'm placing follows the pointer, and goes as soon as I stop.
	var is_placing := hands != null and (hands.mode != "" or note != "")
	if is_placing or _was_placing:
		_until_redraw = 0.0
	_was_placing = is_placing
	if _until_redraw <= 0.0:
		_until_redraw = REDRAW_SECONDS
		queue_redraw()


# When the window or the size of words changes, at the same zoom and looking at the same place.
func _refit() -> void:
	var scale := Brush.screen_scale()
	if get_window().size == window and is_equal_approx(scale, _scale):
		return
	var step := roundi(float(tile) / _fit) - 1
	var middle := to_ground(_room.get_center())
	_scale = scale
	fit_to(get_window().size, middle, scale)
	tile = _fit * (step + 1)
	_look_at(middle)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var at: Vector2 = event.position * _scale
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1, at)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_is_dragging = event.pressed
		elif event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			clicked.emit(event)
		accept_event()
	elif event is InputEventMouseMotion and _is_dragging:
		pan(event.relative * _scale)
		accept_event()


# Clears my own plan under the pointer. Someone else's needs walking over to, so nobody's plans vanish from across the
# plot. Gives whether there was one of mine.
func clear_plan_at(pointer: Vector2) -> bool:
	var plan := plan_at(Session.state, on_ground(pointer), Session.me)
	if plan.has("want"):
		Session.ask("unwant", {"id": plan.want})
	elif plan.has("piece"):
		Session.ask("unplan", {"from": plan.piece, "to": plan.piece})
	return not plan.is_empty()


# The plan at this spot on the ground: {"want": id}, {"piece": at}, or {}. A planned build comes first, then a planned wall
# whose line it's on, then a planned floor. Given a name, only that person's plans count.
static func plan_at(state: Dictionary, spot: Vector2, by := "") -> Dictionary:
	var counts := func(plan: Dictionary) -> bool: return by == "" or plan.get("by", "") == by
	for id in state.wanted:
		if _is_on(state.wanted[id], spot) and counts.call(state.wanted[id]):
			return {"want": id}
	var edge := Edges.nearest(spot)
	if state.plans.has(edge) and _off_line(edge, spot) < ON_A_LINE and counts.call(state.plans[edge]):
		return {"piece": edge}
	var here := Edges.of_cell(Vector2i(spot.floor()))
	return {"piece": here} if state.plans.has(here) and counts.call(state.plans[here]) else {}


# Whether there's anything at all here that a click could have been meant for, built or growing.
static func is_on_something(state: Dictionary, spot: Vector2) -> bool:
	var cell := Vector2i(spot.floor())
	if state.wild.has(cell) or state.floors.has(cell) or state.soil.has(cell) or not plan_at(state, spot).is_empty():
		return true
	var edge := Edges.nearest(spot)
	return state.walls.has(edge) and _off_line(edge, spot) < ON_A_LINE or state.builds.values().any(func(build): return _is_on(build, spot))


static func _is_on(build: Dictionary, spot: Vector2) -> bool:
	return Plot.box_of(build).far_from(spot) < 0.05 if build.has("at") else Plot.area(build).has_point(Vector2i(spot.floor()))


static func _off_line(edge: Vector2i, spot: Vector2) -> float:
	var along := Vector2(0.0, 0.5) if edge.x & 1 == 0 else Vector2(0.5, 0.0)
	return Geometry2D.get_closest_point_to_segment(spot, Edges.middle(edge) - along, Edges.middle(edge) + along).distance_to(spot)


# Drawing, in window pixels.

func _draw() -> void:
	if not Session.is_in():
		return
	var state := Session.state
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / _scale)
	_keep_under()
	_draw_road()
	_draw_strip_driveway(state)
	_draw_no_parking(state.get("no_parking", {}))
	for id in state.builds:
		_draw_build(state.builds[id], false)
	_draw_pieces(state.walls, state.floors, false)
	_draw_plans(state)
	_draw_edge()
	_draw_ghost(state)
	_draw_people(state)
	draw_set_transform(Vector2.ZERO)
	_draw_key()
	if note != "":
		var room := Brush.note_size(note, Overlay.NOTE_WIDTH)
		Brush.new(self).note(note, Rect2((pointer + Overlay.NOTE_OFF).min(size - room).round(), room))


# The ground under everything is only drawn again when it's out of date, and otherwise slid to where the map is now.
func _keep_under() -> void:
	if _is_under_stale or _under_drawn != [tile, _scale, window]:
		_under.queue_redraw()
	_under.position = (_origin - _under_origin) / _scale


func _draw_under() -> void:
	_is_under_stale = false
	_under_drawn = [tile, _scale, window]
	_under_origin = _origin
	_under.position = Vector2.ZERO
	if not Session.is_in():
		return
	_under_places = {}
	for id in Session.state.builds:
		_under_places[id] = Plot.place_of(Session.state.builds[id])
	_canvas = _under
	_under.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / _scale)
	# Wide enough to still fill the window wherever it's slid.
	_under.draw_rect(Rect2(-Vector2(window) * 2.0, Vector2(window) * 5.0), BACK)
	_draw_ground(Session.state)
	_draw_wild(Session.state.wild)
	_canvas = self


# A rectangle of ground, filled to whole pixels.
func _fill(rect: Rect2, color: Color) -> void:
	var corner := to_window(rect.end).round()
	_canvas.draw_rect(Rect2(corner, to_window(rect.position).round() - corner), color)


# shown is the tiles that can be seen, if not all of them.
func _draw_ground(state: Dictionary, shown := Rect2i(Vector2i.ZERO, Plot.SIZE)) -> void:
	_fill(AREA, GRASS)
	for cell in Plot.cells(shown.intersection(Rect2i(Vector2i.ZERO, Plot.SIZE))):
		if (cell.x + cell.y) % 2 == 1:
			_fill(Rect2(Vector2(cell), Vector2.ONE), GRASS_ALT)
	for cell in state.soil:
		_fill(Rect2(Vector2(cell), Vector2.ONE), SOIL)
		if Garden.is_planted(state.soil[cell]):
			_fill(Rect2(Vector2(cell) + Vector2.ONE * 0.3, Vector2.ONE * 0.4), CROP)
	for cell in state.floors:
		_fill(Rect2(Vector2(cell), Vector2.ONE), GROUND.get(state.floors[cell].what, GROUND.timber_floor))
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if _is_ground(build.what):
			_fill(Rect2(Plot.area(build)), GROUND[build.what])
		elif build.what == Parking.DRIVEWAY and build.cell.y >= 0:
			_fill(Rect2(Plot.area(build)), DRIVEWAY)
	var lanes := LaneMap.of(state)
	for cell: Vector2i in lanes.spaces:
		var space: Dictionary = lanes.spaces[cell]
		var turn := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT].find(space.faces)
		var is_used := CarParkRoute.why_not(lanes, cell) == ""
		for line in CarParkLook.space_lines({"what": Parking.SPACE, "cell": cell, "turn": turn}, is_used):
			_fill(_thick(line), LINES if is_used else SPACE_UNUSED)


# At least a pixel wide, so thin lines show however far out the map is.
func _thick(line: Rect2) -> Rect2:
	var least := 1.0 / tile
	return Rect2(line.position, line.size.max(Vector2.ONE * least))


# Driveway across the roadside, drawn after the road because the road covers the ground. The front row reaches the tarmac.
func _draw_strip_driveway(state: Dictionary) -> void:
	for build: Dictionary in state.builds.values():
		if build.what == Parking.DRIVEWAY and build.cell.y < 0:
			var top := ROAD_TO if build.cell.y == LaneMap.GRID.position.y else float(build.cell.y)
			_fill(Rect2(build.cell.x, top, 1.0, build.cell.y + 1 - top), DRIVEWAY)


static func _is_ground(what: String) -> bool:
	return Things.BUILDS[what].in == "Ground" and GROUND.has(what)


func _draw_wild(wild: Dictionary, shown := Rect2i()) -> void:
	var cells: Array = Plot.cells(shown.intersection(Rect2i(Vector2i.ZERO, Plot.SIZE))) if shown.has_area() else wild.keys()
	for cell in cells:
		if not wild.has(cell):
			continue
		var dot: Array = WILD.get(wild[cell], [])
		if dot.is_empty():
			continue
		var across := maxf(roundf(dot[1] * tile), 2.0)
		var middle := to_window(Vector2(cell) + Vector2.ONE * 0.5).round()
		if across < 5.0:
			_canvas.draw_rect(Rect2(middle - Vector2.ONE * floorf(across / 2.0), Vector2.ONE * across), dot[0])
		else:
			_canvas.draw_circle(middle, across / 2.0, dot[0], true, -1.0, false)


func _draw_road() -> void:
	var width := float(Plot.SIZE.x)
	_fill(Rect2(0, GRAVEL_FROM, width, GRAVEL_TO - GRAVEL_FROM), GRAVEL)
	_fill(Rect2(0, ROAD_FROM, width, ROAD_TO - ROAD_FROM), TAR)
	var line := maxf(roundf(tile * 0.14), 1.0) / tile
	for side in [-1.0, 1.0]:
		_fill(Rect2(0, ROAD_MIDDLE + side * ROAD_LINES - line / 2.0, width, line), LINES)
	var x := 0.0
	while x < width:
		_fill(Rect2(x, ROAD_MIDDLE - line / 2.0, minf(DASH.x, width - x), line), LINES)
		x += DASH.y


# The yellow line along the tarmac where nobody may stop, as it's painted in the world, and the strip behind it tinted.
func _draw_no_parking(marks: Dictionary) -> void:
	for run in NoParkingLook.runs(marks):
		_fill(Rect2(run.x, NO_PARKING_FROM, run.y - run.x, -NO_PARKING_FROM + GRAVEL_TO), Color(GHOST_OFF, 0.45))
		var line := maxf(roundf(tile * 0.3), 2.0) / tile
		_fill(Rect2(run.x, NoParkingLook.AT - line / 2.0, run.y - run.x, line), NoParkingLook.YELLOW)


# Turned the way it stands. Something tilted is drawn tilted.
func _draw_build(build: Dictionary, is_plan: bool) -> void:
	# Built car parks are on the ground already.
	if Parking.is_car_park(build.what):
		if is_plan:
			_fill(Rect2(Plot.area(build)), Color(DRIVEWAY.lerp(PLAN, PLAN_SHARE), 0.7))
		return
	if _is_ground(build.what):
		if is_plan:
			_fill(Rect2(Plot.area(build)), Color(GROUND[build.what].lerp(PLAN, PLAN_SHARE), 0.7))
		return
	if Parking.is_bay(build.what):
		_draw_bay(build, is_plan)
		return
	var corners := _corners(build)
	var color: Color = WATER if build.what == "pond" else KINDS.get(Things.BUILDS[build.what].in, KINDS[""])
	var line := INK
	if is_plan:
		color = Color(color.lerp(PLAN, PLAN_SHARE), 0.7)
		line = PLAN
	draw_colored_polygon(corners, color)
	if not is_plan and build.get("left", 0) > 0:
		_hatch(corners)
	draw_polyline(corners + PackedVector2Array([corners[0]]), line, 1.0)
	if Things.has_front(build.what):
		var box := _box_of(build)
		var ahead := Vector2(0.0, -1.0).rotated(box.angle)
		var edge := box.middle + ahead * box.half.y
		draw_line(to_window(edge), to_window(edge + ahead * 0.3), PLAN if is_plan else FRONT, maxf(roundf(tile / 6.0), 2.0))
	if not is_plan:
		_draw_picture(build.what, corners)


# Its painted lines, where cars stop, with an arrow the way they face.
func _draw_bay(build: Dictionary, is_plan: bool) -> void:
	var rect := Parking.drawn_rect(build)
	var corners := PackedVector2Array()
	for corner in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		corners.append(to_window(corner).round())
	var color: Color = KINDS["Parking"]
	var line := INK
	if is_plan:
		color = Color(color.lerp(PLAN, PLAN_SHARE), 0.7)
		line = PLAN
	draw_colored_polygon(corners, color)
	if not is_plan and (build.get("left", 0) > 0 or Parking.setting(build) == "closed"):
		_hatch(corners)
	draw_polyline(corners + PackedVector2Array([corners[0]]), line, 1.0)
	var points := PackedVector2Array()
	for point in SideMarks.arrow_shape(Parking.nose(build)):
		points.append(to_window(Parking.drawn_middle(build) + point))
	draw_colored_polygon(points, PLAN if is_plan else PARKS[Parking.setting(build)])
	draw_polyline(points + PackedVector2Array([points[0]]), INK, 1.0)


func _box_of(build: Dictionary) -> Box:
	var kind: Dictionary = Things.BUILDS[build.what]
	var size := Vector2(kind.size)
	if build.has("at") and kind.has("foot") and (kind.foot.x > POSTS_ONLY or kind.foot.y > POSTS_ONLY):
		size = kind.foot
	return Box.of(Plot.middle_of(build), size, Plot.angle_of(build))


func _corners(build: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner in _box_of(build).corners():
		out.append(to_window(corner) if build.has("at") else to_window(corner).round())
	return out


# Half-built.
func _hatch(corners: PackedVector2Array) -> void:
	var around := Rect2(corners[0], Vector2.ZERO)
	for corner in corners:
		around = around.expand(corner)
	var gap := maxf(roundf(tile / 4.0), 3.0)
	var along := -around.size.y
	while along < around.size.x:
		var stroke := PackedVector2Array([around.position + Vector2(along, around.size.y), around.position + Vector2(along + around.size.y, 0.0)])
		for part in Geometry2D.intersect_polyline_with_polygon(stroke, corners):
			draw_polyline(part, Color(INK, 0.6), 1.0)
		along += gap


# The build menu's picture, once there's room for it at its own size or twice that.
func _draw_picture(what: String, corners: PackedVector2Array) -> void:
	if shots == null or tile < _fit * 2:
		return
	var around := Rect2(corners[0], Vector2.ZERO)
	for corner in corners:
		around = around.expand(corner)
	var picture := BuildShot.of(what, shots)
	var shown := Vector2(picture.get_size())
	var times := mini(floori(minf(around.size.x / shown.x, around.size.y / shown.y)), 2)
	if times >= 1:
		draw_texture_rect(picture, Rect2((around.get_center() - shown * times / 2.0).round(), shown * times), false)


# Walls are thick lines, doors are gaps with the way they swing, and windows are thin double lines.
func _draw_pieces(pieces: Dictionary, floors: Dictionary, is_plan: bool) -> void:
	var thick := maxf(roundf(tile * 0.22), 2.0)
	var color := PLAN if is_plan else INK
	for at in pieces:
		if not Edges.is_edge(at):
			continue
		var what: String = pieces[at].what
		var along := Vector2(0.0, 0.5) if at.x & 1 == 0 else Vector2(0.5, 0.0)
		var one := to_window(Edges.middle(at) - along).round()
		var other := to_window(Edges.middle(at) + along).round()
		var low := one.min(other)
		var high := one.max(other)
		var half := floorf(thick / 2.0)
		if what == "door":
			_draw_door(at, floors, one, other, color)
		elif what.ends_with("_window"):
			var across := Vector2(1.0, 0.0) if at.x & 1 == 0 else Vector2(0.0, 1.0)
			var gap := PLAN if is_plan else GLASS if what.contains("glass") else LINES
			draw_rect(Rect2(low - across * half, high - low + across * thick), Color(gap, 0.6) if is_plan else gap)
			for side in [-half, thick - half - 1.0]:
				draw_rect(Rect2(low + across * side, high - low + across), color)
		else:
			draw_rect(Rect2(low - Vector2.ONE * half, high - low + Vector2.ONE * thick), color)


# Hung on one end, and opening into the room.
func _draw_door(at: Vector2i, floors: Dictionary, hinge: Vector2, other: Vector2, color: Color) -> void:
	var rooms := Edges.sides(at)
	var room: Vector2i = rooms[0] if floors.has(rooms[0]) and not floors.has(rooms[1]) else rooms[1]
	var inward := to_window(Vector2(room) + Vector2.ONE * 0.5) - to_window(Edges.middle(at))
	var leaf := hinge + inward.normalized() * hinge.distance_to(other)
	draw_line(hinge, leaf, color, 1.0)
	var from := (other - hinge).angle()
	draw_arc(hinge, hinge.distance_to(other), from, from + wrapf((leaf - hinge).angle() - from, -PI, PI), maxi(roundi(tile / 2.0), 6), Color(color, 0.7), 1.0)


# Pale, as in the world.
func _draw_plans(state: Dictionary) -> void:
	for at in state.plans:
		if Edges.is_cell(at):
			_fill(Rect2(Vector2(Edges.cell_of(at)), Vector2.ONE), Color(PLAN, 0.45))
	_draw_pieces(state.plans, state.floors, true)
	for id in state.wanted:
		_draw_build(state.wanted[id], true)


# What I'm placing or drawing, flat, as the world shows it: its outline, the tiles it's used from, a counter's queue, and
# the arrows.
func _draw_ghost(state: Dictionary) -> void:
	if hands == null or not hands.is_on_map:
		return
	if hands.mode == Hands.DRAWING:
		var drawn := {}
		for at in hands.drafting.shown():
			drawn[at] = {"what": hands.what}
			if Edges.is_cell(at):
				_fill(Rect2(Vector2(Edges.cell_of(at)), Vector2.ONE), Color(PLAN, 0.6))
		_draw_pieces(drawn, state.floors, true)
		return
	var ghost := hands.ghost()
	if ghost.is_empty():
		return
	var build: Dictionary = ghost.build
	var tiles := SideMarks.tiles_for(build, ghost.blocked)
	var inset := maxf(roundf(tile * SideMarks.INSET), 1.0)
	for cell in tiles:
		var corner := to_window(Vector2(cell) + Vector2.ONE).round() + Vector2.ONE * inset
		var room := Vector2.ONE * (tile - inset * 2.0)
		draw_rect(Rect2(corner, room), Color(tiles[cell], SIDE_FILL))
		draw_rect(Rect2(corner, room), SideMarks.EDGE, false, 1.0)
	var corners := _corners(build)
	var color := GHOST if ghost.is_ok else GHOST_OFF
	draw_colored_polygon(corners, Color(color, GHOST_FILL))
	draw_polyline(corners + PackedVector2Array([corners[0]]), color, 2.0)
	for arrow in SideMarks.arrows_for(build):
		var points := PackedVector2Array()
		for point in SideMarks.arrow_shape(arrow.way):
			points.append(to_window(arrow.at + point))
		draw_colored_polygon(points, arrow.color)
		draw_polyline(points + PackedVector2Array([points[0]]), INK if arrow.color == SideMarks.FRONT else SideMarks.EDGE, 1.0)


func _draw_edge() -> void:
	var corners := [Vector2(0, 0), Vector2(Plot.SIZE.x, 0), Vector2(Plot.SIZE), Vector2(0, Plot.SIZE.y)].map(to_window)
	var dash := maxf(roundf(tile / 2.0), 3.0)
	for i in 4:
		draw_dashed_line(corners[i], corners[(i + 1) % 4], EDGE, 2.0, dash, true, false)


# A dot in each one's shirt colour, with their name over it. Mine has a ring round it.
func _draw_people(state: Dictionary) -> void:
	var seen: Dictionary = places.call()
	var names := seen.keys().filter(func(name): return state.people.has(name))
	names.sort()
	var dots := {}
	var radius := maxf(roundf(tile * 0.3), 3.0)
	for name in names:
		var at := to_window(seen[name]).round()
		dots[name] = at
		if name == Session.me:
			draw_arc(at, radius + 3.0, 0.0, TAU, 24, FRONT, 2.0, false)
		draw_circle(at, radius + 1.0, INK, true, -1.0, false)
		draw_circle(at, radius, _shirt(state.people[name]), true, -1.0, false)
	draw_set_transform(Vector2.ZERO)
	var brush := Brush.new(self)
	var taken: Array[Rect2] = []
	for name in names:
		var room := Brush.words_size(name, -1.0, Brush.WORDS - 1)
		var rect := Rect2(dots[name] / _scale - Vector2(room.x / 2.0, (radius + 4.0) / _scale + room.y), room)
		# Close together, names stack up instead of covering each other.
		for i in 8:
			var other := taken.filter(func(one): return one.intersects(rect))
			if other.is_empty():
				break
			rect.position.y = other[0].position.y - room.y - 1.0
		taken.append(rect)
		brush.words(name, rect.get_center(), Brush.WORDS - 1, _shirt(state.people[name]).lightened(0.35))


static func _shirt(person: Dictionary) -> Color:
	return PlainLook.PEOPLE.get(person.get("look", {}).get("color", ""), PlainLook.CREAM)


func _draw_key() -> void:
	var brush := Brush.new(self)
	var room := Brush.note_size(KEY, size.x)
	var rect := Rect2(Vector2(_key.end.x / _scale - room.x, _key.position.y / _scale).round(), room)
	brush.box(rect)
	brush.note_words(KEY, rect, Brush.LIGHT, HORIZONTAL_ALIGNMENT_LEFT)
