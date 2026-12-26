class_name MapView
extends Control

# The stop from above, which the phone's maps, StorageMap and ParkingMap, are made from. The ground is a picture of the world itself, as on
# the M map (see StopPicture), or a flat plan drawn from the state when there's no picture to be had. It's in whole window pixels and never
# turns: the highway runs along the bottom, x grows to the left and y grows upwards, the same way round as the default view.

# The plot, the highway and the strip across it that players can walk to, in tiles.
const AREA := Rect2(0, -Plot.WANDERS - 1, Plot.SIZE.x, Plot.SIZE.y + Plot.WANDERS + 1)
# From the window's edges, in units, as the hud's.
const MARGIN := 12.0
const PAN_TILES := 16.0
# People move, so it's drawn again this often even when nothing else changes.
const REDRAW_SECONDS := 0.2

# Where the ground is drawn like the 3D one: see ground.gdshader.
const GRAVEL_FROM := Plot.ROAD_FROM - 0.6
const GRAVEL_TO := -0.35
const ROAD_FROM := Plot.ROAD_FROM
const ROAD_TO := Plot.ROAD_TO
const ROAD_MIDDLE := Plot.ROAD_MIDDLE
const ROAD_LINES := Plot.ROAD_LINES
const DASH := Vector2(1.6, 3.0)
# The strip that's tinted where it's marked No parking.
const NO_PARKING_FROM := -2.6

const BACK := Color("17131f")
const GRASS := Color(0.43, 0.57, 0.30)
# Every other tile, so each one can be counted.
const GRASS_ALT := Color(0.40, 0.535, 0.28)
const GRAVEL := Color(0.76, 0.67, 0.56)
const TAR := Color(0.46, 0.44, 0.49)
const LINES := Color(0.91, 0.86, 0.75)
const SOIL := Color("7f3d2d")
# A gravel road, packed darker than what's loose, as it is on the ground. Then the lines of spaces nobody will use.
const GRAVEL_ROAD := Color(0.70, 0.56, 0.44)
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
# By build-menu tab.
const KINDS := {"Storage": Color("c06c43"), "Shopfront": Color("fbb54a"), "Kitchen": Color("6a92bf"), "Sleep": Color("8d5bc1"),
	"Making": Color("e8662c"), "Land": Color("ded0bb"), "Seats": Color("cf7a78"), "Looks": Color("d79a6a"), "Parking": Color("8a7f74"), "": Color("b39d8c")}
# A bay's arrow says who it's for. A closed one is hatched over too.
const PARKS := {"anyone": PlainLook.CREAM, "big_rigs": Color("fbb54a"), "deliveries": Color("6a92bf"), "closed": Color("8a7f74")}
const INK := PlainLook.DUSK
const FRONT := PlainLook.CREAM
# The same pale blue as plans in the world.
const PLAN := Color(0.72, 0.86, 1.0)
# The surveyors' tape.
const EDGE := Color("d9689a")
# Something smaller than this, like a lamp post, shows all the room it fills.
const POSTS_ONLY := 0.5
# How big a lamp that hangs is drawn, in tiles, so what's under it still shows.
const HUNG_SIZE := 0.3
# What's picked, as the world marks it, and where parking's not allowed.
const GHOST := Color("fff3c4")
const GHOST_OFF := Color("ff8a75")

# The stop from above, as the M map shows it, to draw on. Main keeps it. While there isn't one, in town or the mine, the ground and
# everything on it is drawn flat.
static var picture: StopPicture = null

# The grid over the picture. A tile has to be more than this many dots for any of it, and this many more again for it in full.
const GRID := Color(PlainLook.DUSK, 0.3)
const GRID_FROM := 2.0
const GRID_OVER := 2.0

# Window pixels a tile, now.
var tile := 4
# The window it's laid out for, in pixels.
var window := Vector2i(1090, 617)

# Window pixels to a unit.
var _scale := 1.0
# Where ground 0, 0 is in the window. Always whole, so every tile is.
var _origin := Vector2.ZERO
# What's left of a pan that wasn't a whole pixel.
var _pan_left := Vector2.ZERO
var _room := Rect2()
var _is_dragging := false
var _until_redraw := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	Session.changed.connect(_on_changed)


# The hotbar along the bottom stays usable, so the map keeps above it.
# The line of hints above it too, which would hide the road and my dot.
static func bar_height(scale: float) -> float:
	return SlotRow.CELL * _chunky(scale) + Hud.GAP * scale + hint_height(scale) + Hud.GAP * scale


# One line of words in a note, as Brush.note_size works it out, in window pixels.
static func hint_height(scale: float) -> float:
	var dot := maxi(roundi(Brush.WORDS * Brush.CAPITALS / PixelFont.TALL * scale), Brush.SMALLEST_DOT)
	var words := Brush.font().get_multiline_string_size("A", HORIZONTAL_ALIGNMENT_LEFT, -1, dot * PixelFont.DOTS)
	return ceilf(words.y + Brush.PAD.y * 2.0 * scale) + 2.0


# Window pixels to a chunky pixel, as Pixels has it.
static func _chunky(scale: float) -> float:
	return maxf(roundf(Pixels.UNITS * scale + 0.01), PixelScreen.SHRINK)


# The nearest size for a tile that's whole dots of the world's own, so the picture's as chunky as the world and never blurred.
static func whole_dots(about: float) -> int:
	return maxi(roundi(about / PixelScreen.SHRINK), 1) * PixelScreen.SHRINK


# How many of the world's dots a tile is.
func picture_dots() -> int:
	return maxi(tile / PixelScreen.SHRINK, 1)


# The stop's own picture, all of it, or false if there isn't one that's right for now.
func _draw_picture() -> bool:
	if not is_instance_valid(picture) or picture.dots * PixelScreen.SHRINK != tile:
		return false
	draw_texture_rect(picture.get_texture(), Rect2(to_window(AREA.end), AREA.size * tile), false)
	return true


# A faint line on every tile's edge over the picture, to count tiles by as the flat plan's chequers are. Fainter once tiles are small, and
# none when they're so small it would be all lines.
func _draw_grid() -> void:
	var much := clampf(picture_dots() - GRID_FROM, 0.0, GRID_OVER) / GRID_OVER
	if much == 0.0:
		return
	var wide := maxf(roundf(_scale), 1.0)
	var plot := Rect2(to_window(Vector2(Plot.SIZE)), Vector2(Plot.SIZE) * tile)
	var seen := plot.intersection(Rect2(Vector2.ZERO, Vector2(window)))
	if not seen.has_area():
		return
	# Down the map then across, each its own whole pixels, and only those that can be seen.
	var points := PackedVector2Array()
	for axis in 2:
		for i in range(ceili((seen.position[axis] - plot.position[axis]) / tile), floori((seen.end[axis] - plot.position[axis]) / tile) + 1):
			var from := seen.position
			from[axis] = plot.position[axis] + i * tile
			var to := from
			to[1 - axis] = seen.end[1 - axis]
			# In the middle of a line an odd number of pixels wide.
			var off := Vector2.ZERO
			off[axis] = fmod(wide, 2.0) / 2.0
			points.append(from + off)
			points.append(to + off)
	draw_multiline(points, Color(GRID, GRID.a * much), wide)


# Only what's in this much of the picture, in window pixels, over whatever's been drawn on it.
func _draw_again(rect: Rect2) -> void:
	var from := (rect.position - to_window(AREA.end)) / PixelScreen.SHRINK
	draw_texture_rect_region(picture.get_texture(), rect, Rect2(from, rect.size / PixelScreen.SHRINK))


func to_window(at: Vector2) -> Vector2:
	return _origin - at * tile


func to_ground(window_at: Vector2) -> Vector2:
	return (_origin - window_at) / tile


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


func _on_changed(_change: Dictionary) -> void:
	if visible:
		queue_redraw()


static func _is_on(build: Dictionary, spot: Vector2) -> bool:
	return Plot.box_of(build).far_from(spot) < 0.05 if build.has("at") else Plot.area(build).has_point(Vector2i(spot.floor()))


# A rectangle of ground, filled to whole pixels.
func _fill(rect: Rect2, color: Color) -> void:
	var corner := to_window(rect.end).round()
	draw_rect(Rect2(corner, to_window(rect.position).round() - corner), color)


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
		elif Parking.is_road(build.what) and build.cell.y >= 0:
			_fill(Rect2(Plot.area(build)), _road_color(build))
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


static func _road_color(build: Dictionary) -> Color:
	return TAR if build.what == Parking.ASPHALT else GRAVEL_ROAD


# Roads across the roadside, drawn after the road because the road covers the ground. The front row reaches the tarmac.
func _draw_strip_driveway(state: Dictionary) -> void:
	for build: Dictionary in state.builds.values():
		if Parking.is_road(build.what) and build.cell.y < 0:
			var top := ROAD_TO if build.cell.y == LaneMap.GRID.position.y else float(build.cell.y)
			_fill(Rect2(build.cell.x, top, 1.0, build.cell.y + 1 - top), _road_color(build))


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
			draw_rect(Rect2(middle - Vector2.ONE * floorf(across / 2.0), Vector2.ONE * across), dot[0])
		else:
			draw_circle(middle, across / 2.0, dot[0], true, -1.0, false)


func _draw_road() -> void:
	var width := float(Plot.SIZE.x)
	_fill(Rect2(0, GRAVEL_FROM, width, GRAVEL_TO - GRAVEL_FROM), GRAVEL)
	_fill(Rect2(0, ROAD_FROM, width, ROAD_TO - ROAD_FROM), TAR)
	_draw_road_lines()


# From far out the picture's own are about a dot thick, so they'd come and go. These go over them.
func _draw_road_lines() -> void:
	var width := float(Plot.SIZE.x)
	var line := maxf(roundf(tile * 0.14), 1.0) / tile
	_fill(Rect2(0, ROAD_MIDDLE - ROAD_LINES - line / 2.0, width, line), LINES)
	for part in LaneMap.of(Session.state).edge_line(0.0, width):
		_fill(Rect2(part.x, ROAD_MIDDLE + ROAD_LINES - line / 2.0, part.y - part.x, line), LINES)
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
func _draw_build(build: Dictionary) -> void:
	# Car parks and paths are on the ground already.
	if Parking.is_car_park(build.what) or _is_ground(build.what):
		return
	if Parking.is_bay(build.what):
		_draw_bay(build)
		return
	var corners := _corners(build)
	var color: Color = WATER if build.what == "pond" else KINDS.get(Things.BUILDS[build.what].get("tab", ""), KINDS[""])
	draw_colored_polygon(corners, color)
	if build.get("left", 0) > 0:
		_hatch(corners)
	draw_polyline(corners + PackedVector2Array([corners[0]]), INK, 1.0)
	if Things.has_front(build.what):
		var box := _box_of(build)
		var ahead := Vector2(0.0, -1.0).rotated(box.angle)
		var edge := box.middle + ahead * box.half.y
		draw_line(to_window(edge), to_window(edge + ahead * 0.3), FRONT, maxf(roundf(tile / 6.0), 2.0))


# Its painted lines, where cars stop, with an arrow the way they face. On the stop's own picture it needn't be filled in.
func _draw_bay(build: Dictionary, is_filled := true) -> void:
	var rect := Parking.drawn_rect(build)
	var corners := PackedVector2Array()
	for corner in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		corners.append(to_window(corner).round())
	if is_filled:
		draw_colored_polygon(corners, KINDS["Parking"])
	if build.get("left", 0) > 0 or Parking.setting(build) == "closed":
		_hatch(corners)
	draw_polyline(corners + PackedVector2Array([corners[0]]), INK, 1.0)
	var points := PackedVector2Array()
	for point in SideMarks.arrow_shape(Parking.nose(build)):
		points.append(to_window(Parking.drawn_middle(build) + point))
	draw_colored_polygon(points, PARKS[Parking.setting(build)])
	draw_polyline(points + PackedVector2Array([points[0]]), INK, 1.0)


func _box_of(build: Dictionary) -> Box:
	var kind: Dictionary = Things.BUILDS[build.what]
	var size := Vector2(kind.size)
	if Hung.is_hung(build.what):
		return Box.of(Hung.spot_of(build), Vector2.ONE * HUNG_SIZE, Plot.angle_of(build))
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


# Walls are thick lines, doors are gaps with the way they swing, and windows are thin double lines.
func _draw_pieces(pieces: Dictionary, floors: Dictionary) -> void:
	var thick := maxf(roundf(tile * 0.22), 2.0)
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
			_draw_door(at, floors, one, other)
		elif what.ends_with("_window"):
			var across := Vector2(1.0, 0.0) if at.x & 1 == 0 else Vector2(0.0, 1.0)
			var gap := GLASS if what.contains("glass") else LINES
			draw_rect(Rect2(low - across * half, high - low + across * thick), gap)
			for side in [-half, thick - half - 1.0]:
				draw_rect(Rect2(low + across * side, high - low + across), INK)
		else:
			draw_rect(Rect2(low - Vector2.ONE * half, high - low + Vector2.ONE * thick), INK)


# Hung on one end, and opening into the room.
func _draw_door(at: Vector2i, floors: Dictionary, hinge: Vector2, other: Vector2) -> void:
	var rooms := Edges.sides(at)
	var room: Vector2i = rooms[0] if floors.has(rooms[0]) and not floors.has(rooms[1]) else rooms[1]
	var inward := to_window(Vector2(room) + Vector2.ONE * 0.5) - to_window(Edges.middle(at))
	var leaf := hinge + inward.normalized() * hinge.distance_to(other)
	draw_line(hinge, leaf, INK, 1.0)
	var from := (other - hinge).angle()
	draw_arc(hinge, hinge.distance_to(other), from, from + wrapf((leaf - hinge).angle() - from, -PI, PI), maxi(roundi(tile / 2.0), 6), Color(INK, 0.7), 1.0)


func _draw_edge() -> void:
	var corners := [Vector2(0, 0), Vector2(Plot.SIZE.x, 0), Vector2(Plot.SIZE), Vector2(0, Plot.SIZE.y)].map(to_window)
	var dash := maxf(roundf(tile / 2.0), 3.0)
	for i in 4:
		draw_dashed_line(corners[i], corners[(i + 1) % 4], EDGE, 2.0, dash, true, false)
