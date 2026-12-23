class_name SideMarks
extends Node3D

# The tiles beside something where people stand to use it, while it's being placed or moved. Green is for everyone and blue is
# only for whoever works here. A tile's grey if something's on it, which is fine, but nobody can use it from there. Something
# that's only used from some sides has an arrow pointing in at each. Anything else with a front has one pointing out from it.

const COLORS := {Things.ANYONE: Color("4fa75a"), Things.US: Color("3f7fd1")}
const NO_ROOM := Color("776794")
const EDGE := Color("fff3c4")
const ARROW := Color("17131f")
# Pointing out of the front, so it can't be taken for one pointing in at where to stand.
const FRONT := Color("fff3c4")
const FILL := 0.9
const LINE := 0.9
# How much of it shows through whatever it's behind.
const THROUGH := 0.22
const INSET := 0.06
const THICK := 0.07
const HIGH := 0.05
# The arrow, from its tail at the far edge of the tile to its point, in units.
const ARROW_LONG := 0.8
const ARROW_HEAD := 0.45
const ARROW_WIDE := 0.8
const ARROW_STEM := 0.28
const NUDGES := 0.06
const NUDGE_SPEED := 5.0
# How far from a seat its arrow is, on the side you sit down from.
const SEAT_ARROW := 0.75
# The near lane's row, where cars come from to pull into a bay on the strip.
const ENTRY_ROW := -4

var _tiles := MeshInstance3D.new()
var _arrows: Array[MeshInstance3D] = []
var _shown := []
var _time := 0.0
var _left := 0.0
var _paint := make_paint(false)
# Arrows go over the tiles they're on.
var _arrow_paint := make_paint(false)


func _init() -> void:
	_paint.next_pass = make_paint(true)
	_arrow_paint.render_priority = 1
	_arrow_paint.next_pass = make_paint(true)
	_arrow_paint.next_pass.render_priority = 1
	_tiles.material_override = _paint
	_tiles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tiles)
	visible = false


# Every frame it's wanted, or for a moment.
func show_for(build: Dictionary, blocked: Obstacles, seconds := 0.0) -> void:
	_left = seconds
	var tiles := tiles_for(build, blocked)
	var arrows := arrows_for(build)
	visible = not tiles.is_empty() or not arrows.is_empty()
	var now := [build.what, build.cell, build.turn, build.get("at"), build.get("angle"), _zone_here(build, Session.state), tiles, arrows]
	if now == _shown:
		return
	_shown = now
	_draw_tiles(tiles)
	for arrow in _arrows:
		arrow.queue_free()
	_arrows.clear()
	for one in arrows:
		_add_arrow(one.at, one.way, one.color)


# The tiles to stand on to use it, and the colour of each: {cell: color}. The map draws them flat from this too.
static func tiles_for(build: Dictionary, blocked: Obstacles) -> Dictionary:
	if Parking.is_bay(build.what):
		return _bay_marks(build)
	var is_counter := Dishes.is_serving_spot(Session.state, build)
	var front_shut := is_counter and not Dishes.has_open_front(Session.state, build)
	var access := _counter_marks(build) if is_counter else Plot.access(build, is_back(build))
	var out := {}
	for cell in access:
		out[cell] = COLORS[access[cell]]
		# A counter's customers can be served through a serving window.
		if not Plot.can_walk_on(cell) or blocked.is_taken(cell) or not is_counter and blocked.edges.has(Edges.between(cell, Plot.next_to(build, cell))):
			out[cell] = NO_ROOM
		elif front_shut and access[cell] == Things.ANYONE:
			out[cell] = NO_ROOM
	return out


# Whether it's storage in the back store, which only we use. One being placed or moved (with no left), or still being
# built, is when it's in no shop and isn't going to join one where it is, so a crate being placed beside a shop shows the
# shop's sides. A finished one goes by its own zone, and a fridge or prep table by the zone it works for.
static func is_back(build: Dictionary, state := Session.state) -> bool:
	if not Things.BUILDS[build.what].has("slots") or Things.is_loose(build.what) or not build.has("cell") or not state.has("builds"):
		return false
	if build.get("left", 1) > 0:
		return _zone_here(build, state) == 0 and Zones.joins(state, build) == 0
	return (Zones.kitchen_zone(state, build) if Zones.is_kitchen(build) else _zone_here(build, state)) == 0


# The zone it's in, or 0.
static func _zone_here(build: Dictionary, state: Dictionary) -> int:
	if not build.has("cell") or not state.has("builds"):
		return 0
	return Zones.zone_at(state, Zones.cell_of(state, build))


# Where cars come in to a bay on the strip: the near lane beside it, green.
static func _bay_marks(build: Dictionary) -> Dictionary:
	var out := {}
	if Parking.is_on_strip(build):
		var area := Plot.area(build)
		for x in range(area.position.x, area.end.x):
			out[Vector2i(x, ENTRY_ROW)] = COLORS[Things.ANYONE]
	return out


# Where a counter's or bell's queue goes, green, and where whoever serves stands, blue.
static func _counter_marks(build: Dictionary) -> Dictionary:
	var out := {}
	for spot in Dishes.queue_spots(Session.state, build):
		out[Vector2i(spot.floor())] = Things.ANYONE
	out[Vector2i(Dishes.behind(Session.state, build).floor())] = Things.US
	return out


# Arrows pointing in at the sides it's used from, or one pointing out of its front, or the way each seat faces:
# [{at, way, color}], on the ground.
static func arrows_for(build: Dictionary, state := Session.state) -> Array:
	if Parking.is_bay(build.what):
		return [{"at": Parking.drawn_middle(build), "way": Parking.nose(build), "color": FRONT}]
	if Things.BUILDS[build.what].has("seats"):
		return _seat_arrows(build, state)
	var out := []
	var sides := Things.sides_of(build, is_back(build, state))
	if sides.is_empty() or sides.size() == Things.SIDES.size():
		if Things.has_front(build.what):
			var front := Vector2.UP.rotated(Plot.angle_of(build))
			var deep: float = Things.BUILDS[build.what].foot.y if build.has("at") else Vector2(Plot.area(build).size).dot(front.abs())
			out.append({"at": Plot.middle_of(build) + front * (deep / 2.0 + 0.5), "way": front, "color": FRONT})
		return out
	var area := Plot.area(build)
	for side in sides:
		var way := Vector2(Plot.side_way(side, build.turn))
		out.append({"at": Plot.middle(area) + way * (Vector2(area.size).dot(way.abs()) / 2.0 + 0.5), "way": -way, "color": ARROW})
	return out


# Where you stand to sit on each seat, pointing the way you'll face. A seat with no back faces the nearest fire, and with
# none it faces either way, so there's an arrow each way.
static func _seat_arrows(build: Dictionary, state: Dictionary) -> Array:
	var kind: Dictionary = Things.BUILDS[build.what]
	var turns := [false]
	if not kind.get("has_back", false) and not kind.has("turned"):
		var fire: Variant = Homestead.nearest_fire(state, build) if state.has("builds") else null
		turns = [false, true] if fire == null else [Homestead.is_behind_of(build, fire)]
	var out := []
	for place in kind.seats.size():
		for is_turned in turns:
			var seat := Plot.seat(build, place, is_turned)
			out.append({"at": Plot.off_seat(build, seat, SEAT_ARROW), "way": Vector2.from_angle(seat.facing), "color": FRONT})
	return out


func step(seconds: float) -> void:
	_time += seconds
	for arrow in _arrows:
		arrow.position = arrow.get_meta("at") + arrow.get_meta("way") * sin(_time * NUDGE_SPEED) * NUDGES
	_left -= seconds
	if _left <= 0.0:
		visible = false


static func make_paint(is_through: bool) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	out.vertex_color_use_as_albedo = true
	out.cull_mode = BaseMaterial3D.CULL_DISABLED
	out.no_depth_test = is_through
	if is_through:
		out.albedo_color = Color(1.0, 1.0, 1.0, THROUGH)
	return out


func _draw_tiles(tiles: Dictionary) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in tiles:
		var box := Rect2(Vector2(cell), Vector2.ONE).grow(-INSET)
		add_box(tool, box, Color(tiles[cell], FILL))
		for edge in [Rect2(box.position, Vector2(box.size.x, THICK)), Rect2(box.position + Vector2(0.0, box.size.y - THICK), Vector2(box.size.x, THICK)),
				Rect2(box.position + Vector2(0.0, THICK), Vector2(THICK, box.size.y - THICK * 2.0)), Rect2(box.position + Vector2(box.size.x - THICK, THICK), Vector2(THICK, box.size.y - THICK * 2.0))]:
			add_box(tool, edge, Color(EDGE, LINE))
	_tiles.mesh = tool.commit()


func _add_arrow(at: Vector2, way: Vector2, color := ARROW) -> void:
	var arrow := MeshInstance3D.new()
	arrow.mesh = _arrow(way, color)
	arrow.material_override = _arrow_paint
	arrow.sorting_offset = 1.0
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow.set_meta("at", Vector3(at.x, 0.02, at.y))
	arrow.set_meta("way", Vector3(way.x, 0.0, way.y))
	arrow.position = arrow.get_meta("at")
	add_child(arrow)
	_arrows.append(arrow)


static func _arrow(way: Vector2, color: Color) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := arrow_shape(way)
	# The head, and the stem as two triangles.
	for i in [0, 1, 6, 2, 5, 3, 3, 5, 4]:
		tool.set_color(color)
		tool.add_vertex(Vector3(outline[i].x, HIGH, outline[i].y))
	return tool.commit()


# Round the edge of an arrow pointing this way, with its middle at 0, 0, in units of the ground. The point comes first.
static func arrow_shape(way: Vector2) -> PackedVector2Array:
	var across := way.orthogonal()
	var tip := way * ARROW_LONG / 2.0
	var neck := tip - way * ARROW_HEAD
	var tail := -tip
	return PackedVector2Array([tip, neck + across * ARROW_WIDE / 2.0, neck + across * ARROW_STEM / 2.0, tail + across * ARROW_STEM / 2.0,
		tail - across * ARROW_STEM / 2.0, neck - across * ARROW_STEM / 2.0, neck - across * ARROW_WIDE / 2.0])


# A flat box on the ground.
static func add_box(tool: SurfaceTool, box: Rect2, color: Color) -> void:
	for spot in [box.position, Vector2(box.end.x, box.position.y), box.end, box.position, box.end, Vector2(box.position.x, box.end.y)]:
		tool.set_color(color)
		tool.add_vertex(Vector3(spot.x, HIGH, spot.y))


# What the colors mean, for whatever this is. "" if nobody uses it. Once there's parking, anything near the road also says how
# many can park tonight. id is the build if it's being moved.
static func words(build: Dictionary, state := Session.state, id := 0) -> String:
	if Parking.is_car_park(build.what):
		return _car_park_words(build, state, id)
	if Parking.is_bay(build.what):
		return _bay_words(build, state, id)
	var out := _words(build, state)
	if not build.has("cell") or not state.has("builds"):
		return out
	var is_by_road := Plot.cells_of(build).any(func(cell: Vector2i) -> bool: return cell.y >= 0 and cell.y < Parking.BEHIND_ROWS)
	if is_by_road and not Parking.usable(state, "car").is_empty():
		out = ". ".join([out, Parking.count_words(state, build, id)].filter(func(one: String) -> bool: return one != ""))
	return out


# What the last car park words were worked out from, and what they were: counting the roadside is too slow for every frame.
static var _car_park_said := []
static var _car_park_builds: Variant = null
static var _car_park_words_were := ""


# Why cars won't use it, first, then for driveway on the strip what it costs the roadside.
static func _car_park_words(build: Dictionary, state: Dictionary, id: int) -> String:
	if not build.has("cell") or not state.has("builds"):
		return ""
	var asked := [LaneMap.layout(), Plot.place_of(build), id, Hands.roadside_changes]
	if asked == _car_park_said and is_same(state.builds, _car_park_builds):
		return _car_park_words_were
	var map := LaneMap.preview(state, [build], id)
	var out: Array[String] = [CarParkRoute.why_not(map, Vector2i(build.cell)) if build.what == Parking.SPACE else map.why_of(build)]
	if build.cell.y < 0:
		var now := Parking.with_builds(state, [build], id)
		out.append(Parking.count_change(state, now))
		out.append(Parking.big_rig_words(state, now))
	_car_park_said = asked
	_car_park_builds = state.builds
	_car_park_words_were = "\n".join(out.filter(func(one: String) -> bool: return one != ""))
	return _car_park_words_were


# "Parallel. Anyone. Parks 6 (was 10)".
static func _bay_words(build: Dictionary, state: Dictionary, id: int) -> String:
	if not Parking.is_on_strip(build):
		return ""
	var out := [Parking.kind_words(build), Parking.NAMES[Parking.setting(build)]]
	if Parking.setting(build) == "deliveries" and not Orders.has_pallet_room(state, build):
		out.append(Parking.NO_PALLET)
	out.append(Parking.count_words(state, build, id))
	return ". ".join(out)


static func _words(build: Dictionary, state: Dictionary) -> String:
	if Dishes.is_serving_spot(state, build):
		return "Customers line up on the green, and you serve from the blue"
	if Things.BUILDS[build.what].has("seats"):
		var arrows := arrows_for(build, state)
		if arrows.size() > Things.BUILDS[build.what].seats.size():
			return "You face the side you sit down from, or a lit fire if there's one near. The pale arrows show both ways"
		return "The pale arrows show which way you'll face"
	var sides := Things.sides_of(build, is_back(build, state))
	var faces := Things.has_front(build.what) and (sides.is_empty() or sides.size() == Things.SIDES.size())
	var uses := _uses(sides)
	if not faces:
		return uses
	var points := "The pale arrow points out the head end" if Things.BUILDS[build.what].get("is_bed", false) else "The pale arrow points out the front"
	return points if uses == "" else uses + ". " + points


static func _uses(sides: Dictionary) -> String:
	if sides.is_empty():
		return ""
	var is_round := sides.size() == Things.SIDES.size()
	if sides.values().all(func(who): return who == Things.US):
		return "You can use it from any side" if is_round else "You use it from the blue side"
	if sides.values().all(func(who): return who == Things.ANYONE):
		return "Anyone can use it from any side" if is_round else "Everyone uses it from the green side"
	return "Customers on the green side, you on the blue side"
