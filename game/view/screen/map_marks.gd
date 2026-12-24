class_name MapMarks
extends RefCounted

# Everyone on the big map: a dot where they are, and a tag with their face and name standing off to the side, joined to it by a line, where it
# covers nobody else's and as little as can be of what's been built. Mine's ringed and edged in cream. Whoever's off the edge, or under the
# clock or any other box on the screen, has an arrow beside it instead. Names of places go down first, and tags and lines keep off those too.

const BLOCKED := "Blocked by rocks"
# From its dot to the middle of a tag's near side, in units, nearest first, and the ways round it's tried: over it first.
const FAR: Array[float] = [9.0, 20.0, 34.0, 50.0, 70.0, 95.0, 125.0, 160.0]
const WAYS := 12
# How much further off, in units, a tag would rather be than be somewhere worse: for each eighth of a turn off straight up, for covering
# nothing but what's built, and for moving from where it was.
const OFF_UP := 3.0
const COVERS_BUILT := 110.0
const MOVES := 16.0
const NUDGES := 12.0
const PAD := Vector2(5.0, 3.0)
const WORDS := Brush.WORDS - 1
# Clear of the edges of the room, in units.
const KEEPS_IN := 6.0
const ARROW := 9
# Arrows on the edge are this far apart, in units: room for a tag between them.
const APART := 40.0
# Mine's ring goes from cream to orange and back this often.
const BLINKS := 1.2
const DOT_SHAPE: Array[String] = [
	".###.",
	"#lcc#",
	"#ccc#",
	"#ccd#",
	".###."]
const MY_SHAPE: Array[String] = [
	"..#####..",
	".#wwwww#.",
	"#ww###ww#",
	"#w#lcc#w#",
	"#w#ccc#w#",
	"#w#ccd#w#",
	"#ww###ww#",
	".#wwwww#.",
	"..#####.."]
const LABEL_EDGE := Color("b59b6a")

# How near a box a dot can be before it's as good as under it, and how far from one an arrow stands, in units.
const UNDER := 8.0
const BESIDE := 16.0
# The way out's name beside the mouth: how far along from its timbers, and how far up the rock, in units, nearest first.
const ALONG: Array[float] = [14.0, 24.0, 36.0, 52.0, 74.0, 100.0, 130.0]
const UP_THE_ROCK: Array[float] = [5.0, 14.0, 26.0, 40.0]

# [{name, at, dot, is_me, is_off, arrow, color, face, size, off}]. dot is where theirs is, in units, and off is from there to the tag's middle.
var _people := []
# [{rect, parts}], names of places, in units. The way out's has a line from it to the mouth too, or an arrow on a dot when that's off the edge.
var _places := []
# What's over the map now, in units, that nothing here goes under.
var _covers: Array[Rect2] = []
# Where the way out's name was, from the mouth or its arrow.
var _way_was := Vector2.INF
# {name: off}, where each tag was, so they don't jump about.
var _were := {}
# How many built tiles there are up and left of each corner, for counting them in any box at once. Made again when what's built changes.
var _built := PackedInt32Array()
var _built_for := []
const BUILT := Rect2i(0, -2, Plot.SIZE.x, Plot.SIZE.y + 2)


func forget() -> void:
	_people = []
	_places = []
	_were = {}
	_way_was = Vector2.INF
	_built_for = []


# people is [{name, at, look, is_me}], on the ground. It's all worked out again whenever the map moves, so none of it's ever left behind.
func look(map: BigMap, people: Array, state: Dictionary) -> void:
	var mine := people.filter(func(one: Dictionary) -> bool: return one.is_me)
	_covers = map.covered()
	if map.place == Town.STOP:
		_count_built(state)
	else:
		_built = PackedInt32Array()
	# Mine's placed first, so it's nearest.
	people.sort_custom(func(a, b): return a.is_me if a.is_me != b.is_me else a.name < b.name)
	var room := map.room().grow(-KEEPS_IN)
	var each := BigMap.DOT / map.units()
	var dots: Array[Vector2] = []
	for one: Dictionary in people:
		var color: Color = PlainLook.PEOPLE.get(one.look.get("color", ""), PlainLook.CREAM)
		var dot := map.to_units(one.at)
		one.merge({"dot": dot, "color": color, "face": Faces.of(one.look), "is_off": _is_off(map, dot), "size": _tag_size(one.name, each)})
		if not one.is_off:
			dots.append(dot)
	_places = _places_on(map, mine[0].at if not mine.is_empty() else map.eye, dots)
	var keeps_off: Array[Rect2] = []
	for box in _covers:
		keeps_off.append(box.grow(4.0))
	var never := keeps_off.duplicate()
	for one: Dictionary in _places:
		keeps_off.append(one.rect.grow(3.0))
		if one.has("line") or one.has("arrow"):
			never.append(one.rect)
		if one.has("line"):
			keeps_off.append(Rect2(one.line[0], Vector2.ZERO).expand(one.line[1]).grow(2.0))
		if one.has("arrow"):
			dots.append(one.dot)
	for one: Dictionary in people:
		if one.is_off:
			var at: Vector2 = one.dot
			one.dot = _hold(map, at, dots)
			one.arrow = _arrow(one.dot, at, one.color)
			dots.append(one.dot)
	var taken: Array[Rect2] = []
	var were := {}
	for one: Dictionary in people:
		one.off = _find_room(map, one.dot, one.size, dots, keeps_off, never, taken, room, _were.get(one.name, Vector2.INF))
		were[one.name] = one.off
		taken.append(Rect2(one.dot + one.off - one.size / 2.0, one.size))
	_were = were
	_people = people


static func _tag_size(name: String, each: float) -> Vector2:
	var words := Brush.words_size(name, -1.0, WORDS)
	return (Vector2(11.0 * each + 5.0 + words.x, maxf(11.0 * each, words.y)) + PAD * 2.0).ceil()


# Where the middle of a tag this big goes, from its dot. Cheap ways are tried first, and it stops once nothing left could be better. In a
# crowd with no room for it, it goes over lines and dots, and then over other tags, but never under a box on the
# screen or over the way out's name.
func _find_room(map: BigMap, dot: Vector2, size: Vector2, dots: Array[Vector2], keeps_off: Array[Rect2], never: Array[Rect2], taken: Array[Rect2], room: Rect2, was: Vector2) -> Vector2:
	var best := Vector2(0.0, -size.y / 2.0 - FAR[0])
	for crowd in 3:
		var least := INF
		for far in FAR:
			if far >= least:
				break
			for i in WAYS:
				var turned := (i + 1) / 2 * (1 if i % 2 == 0 else -1)
				var way := Vector2.UP.rotated(turned * TAU / WAYS)
				var cost := far + absf(turned) * OFF_UP
				# Out to where its edge is that way, and as far again as asked.
				var off := (way * (_to_edge(size, way) + far)).round()
				# A little off the edge, it's moved in.
				var corner := dot + off - size / 2.0
				var inside := corner.clamp(room.position, room.end - size)
				if inside.distance_to(corner) > NUDGES:
					continue
				off += inside - corner
				if was.is_finite() and off.distance_to(was) > 2.0:
					cost += MOVES
				if cost >= least:
					continue
				var rect := Rect2(inside, size)
				if _hits(keeps_off if crowd < 2 else never, rect.grow(3.0)) or crowd < 2 and _hits(taken, rect.grow(3.0)):
					continue
				if crowd == 0 and (_has_any(rect.grow(8.0), dots) or _crosses(keeps_off, dot, _near_side(dot, rect))):
					continue
				cost += _covers_built(map, rect) * COVERS_BUILT
				if cost < least:
					least = cost
					best = off
		if least < INF:
			break
	return best


# From the middle of a box this big to its edge, going this way.
static func _to_edge(size: Vector2, way: Vector2) -> float:
	return minf(size.x / 2.0 / maxf(absf(way.x), 0.001), size.y / 2.0 / maxf(absf(way.y), 0.001))


static func _hits(boxes: Array[Rect2], rect: Rect2) -> bool:
	for box in boxes:
		if box.intersects(rect):
			return true
	return false


static func _has_any(rect: Rect2, dots: Array[Vector2]) -> bool:
	for dot in dots:
		if rect.has_point(dot):
			return true
	return false


# Whether a line goes over any of these boxes. One that does crosses one of its diagonals.
static func _crosses(boxes: Array[Rect2], from: Vector2, to: Vector2) -> bool:
	for box in boxes:
		if Geometry2D.segment_intersects_segment(from, to, box.position, box.end) != null \
				or Geometry2D.segment_intersects_segment(from, to, Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y)) != null:
			return true
	return false


# How much of a box is over something built, from 0 to 1.
func _covers_built(map: BigMap, rect: Rect2) -> float:
	if _built.is_empty():
		return 0.0
	var one := map.from_units(rect.position)
	var other := map.from_units(rect.end)
	var low := Vector2i((one.min(other) - Vector2(BUILT.position)).round()).clamp(Vector2i.ZERO, BUILT.size)
	var high := Vector2i((one.max(other) - Vector2(BUILT.position)).round()).clamp(Vector2i.ZERO, BUILT.size)
	var wide := BUILT.size.x + 1
	var count := _built[high.y * wide + high.x] - _built[low.y * wide + high.x] - _built[high.y * wide + low.x] + _built[low.y * wide + low.x]
	return count / maxf((one - other).abs().x * (one - other).abs().y, 1.0)


func _count_built(state: Dictionary) -> void:
	var now := [state.builds.size(), state.floors.size(), state.get("next_id", 0), state.soil.size()]
	if now == _built_for:
		return
	_built_for = now
	var wide := BUILT.size.x + 1
	_built.resize(wide * (BUILT.size.y + 1))
	_built.fill(0)
	var cells := {}
	cells.merge(state.floors)
	cells.merge(state.soil)
	for build in state.builds.values():
		for cell in Plot.cells_of(build):
			cells[cell] = true
	for cell: Vector2i in cells:
		if BUILT.has_point(cell):
			var at := cell - BUILT.position + Vector2i.ONE
			_built[at.y * wide + at.x] = 1
	for y in range(1, BUILT.size.y + 1):
		var along := 0
		for x in range(1, wide):
			along += _built[y * wide + x]
			_built[y * wide + x] = along + _built[(y - 1) * wide + x]


# In town, each shop's name over it, and where Wal's cab waits. In the mine, the way out, how far that is for me, the cab there, and each landing.
func _places_on(map: BigMap, me: Vector2, dots: Array[Vector2]) -> Array:
	var out := []
	if map.place == Mine.IN_MINE:
		out.append(_way_out(map, me, dots))
		var is_near := map.tile >= MineMap.SHAPES_FROM
		if is_near or not Landings.all(Session.state).is_empty() or Winding.is_found(Session.state):
			var taken: Array[Rect2] = [out[0].rect]
			for stop in Landings.stops(Session.state):
				if stop == Landings.MOUTH and not is_near:
					continue
				var name := Landings.called(Session.state, stop)
				# From further out there's only room for which one it is.
				if not is_near:
					name = name.trim_prefix("landing ")
				var one := _by(map, Mine.RANK if stop == Landings.MOUTH else Rect2(Landings.rect_of(stop, Landings.all(Session.state)[stop])).get_center(),
					_parts("Taxi", "taxi") if stop == Landings.MOUTH else _parts(name.left(1).to_upper() + name.substr(1)), dots, taken)
				if not one.is_empty():
					taken.append(one.rect)
					out.append(one)
			# Named from when it's found, so everyone can find it again. It's a stop too once its wheel's turned.
			var winding := Winding.of(Session.state)
			if winding.has("at") and not Winding.is_done(winding):
				out.append(_by(map, Rect2(winding.at, Winding.SIZE).get_center(), _parts("The winding house"), dots, taken))
	elif map.place == Town.IN_TOWN:
		for shop: Dictionary in Town.SHOPS.values():
			out.append(_shop(map, shop, dots))
		out.append(_by(map, Town.RANK, _parts("Taxi", "taxi"), dots))
	return out.filter(func(one: Dictionary) -> bool: return not one.is_empty())


# Beside the mouth, over rock, with a line to its timbers. Till one of the rocks
# across it's gone, it says so. With the mouth off the edge, or no room there, by an arrow to it.
func _way_out(map: BigMap, me: Vector2, dots: Array[Vector2]) -> Dictionary:
	var steps := Mine.steps_out(Vector2i(me.floor()))
	var parts := _parts(BLOCKED if Mine.is_shut() else "Way in" if steps == 0 or steps >= Mine.FAR else Overlay.WAY_OUT % steps)
	var size := _label_size(map, parts)
	var room := map.room().grow(-KEEPS_IN)
	var mouth := map.to_units(Vector2(Mine.MOUTH_LAMP.x, Mine.MOUTH_Y))
	if not _is_off(map, mouth):
		var least := INF
		var best := {}
		var best_off := Vector2.INF
		for side in [-1.0, 1.0]:
			var post := map.to_units(Vector2(Mine.MOUTH_FROM if side < 0.0 else Mine.MOUTH_TO, Mine.MOUTH_Y))
			for along in ALONG:
				for up in UP_THE_ROCK:
					var rect := Rect2(post + Vector2(along if side > 0.0 else -along - size.x, -up - size.y), size)
					var cost := along + up + (MOVES if _way_was.is_finite() and _way_was.distance_to(rect.position - mouth) > 2.0 else 0.0)
					if cost >= least or not room.encloses(rect) or _hits(_covers, rect.grow(4.0)) or _has_any(rect.grow(8.0), dots):
						continue
					cost += _dug_under(map, rect) * COVERS_BUILT
					if cost < least:
						least = cost
						best_off = rect.position - mouth
						best = {"rect": rect, "parts": parts, "line": [Vector2(rect.position.x if side > 0.0 else rect.end.x, rect.get_center().y), post - Vector2(0.0, BigMap.DOT * 2.0 / map.units())]}
		if not best.is_empty():
			_way_was = best_off
			return best
	var dot := _hold(map, mouth, dots)
	var all := dots.duplicate()
	all.append(dot)
	var keeps_off: Array[Rect2] = []
	for box in _covers:
		keeps_off.append(box.grow(4.0))
	_way_was = _find_room(map, dot, size, all, keeps_off, keeps_off, [], room, _way_was)
	return {"rect": Rect2(dot + _way_was - size / 2.0, size), "parts": parts, "dot": dot, "arrow": _arrow(dot, mouth, PlainLook.HIGHLIGHT)}


# How much of a box is over what's been dug or found, or outside, from 0 to 1.
static func _dug_under(map: BigMap, rect: Rect2) -> float:
	var many := (rect.size / maxf(map.units_a_tile(), 6.0)).ceil() + Vector2.ONE
	var dug := 0
	for x in int(many.x):
		for y in int(many.y):
			var cell := Vector2i(map.from_units(rect.position + rect.size * Vector2(x, y) / (many - Vector2.ONE)).floor())
			if cell.y >= int(Mine.MOUTH_Y) or Mine.is_open(cell):
				dug += 1
	return dug / (many.x * many.y)


# A shop's name goes over its back wall. With that off the edge, or under a box or someone's dot, it goes as near there as it can on what can
# be seen of the shop, and shorter if that's what fits. {} for a shop there's too little of.
func _shop(map: BigMap, shop: Dictionary, dots: Array[Vector2]) -> Dictionary:
	var room := map.room().grow(-KEEPS_IN)
	var one := map.to_units(Vector2(shop.rect.position))
	var all := Rect2(one, Vector2(shop.rect.size) * map.units_a_tile())
	var seen := all.intersection(room)
	if not seen.has_area():
		return {}
	var nobody: Array[Vector2] = []
	for others: Array[Vector2] in [dots, nobody]:
		for words: String in [shop.name, shop.short]:
			var parts := _parts(words)
			var size := _label_size(map, parts)
			# It can stick out a little either side of a shop that's all there.
			var is_cut := seen.size.x < all.size.x - 1.0
			if size.x > (seen.size.x if is_cut else all.size.x + map.units_a_tile() * 1.4):
				continue
			var at := _shop_spot(size, all, seen, room, others)
			if at.is_finite():
				return {"rect": Rect2(at, size), "parts": parts}
	return {}


# The nearest to the middle of a shop's back wall that a name this big can go, down it or along it, or INF.
func _shop_spot(size: Vector2, all: Rect2, seen: Rect2, room: Rect2, dots: Array[Vector2]) -> Vector2:
	var spare := maxf(seen.size.x - size.x, 0.0)
	var from := Vector2(all.get_center().x - size.x / 2.0, maxf(all.position.y - size.y, room.position.y))
	if spare > 0.0:
		from.x = clampf(from.x, seen.position.x, seen.position.x + spare)
	var least := INF
	var best := Vector2.INF
	var down := 0.0
	while down < least and (down == 0.0 or from.y + down + size.y <= seen.end.y):
		for i in range(0, ceili(spare / 6.0) + 1):
			if down + i * 12.0 >= least:
				break
			for way in [-12.0, 12.0]:
				var at := from + Vector2(way * i, down)
				if i > 0 and (at.x < seen.position.x or at.x > seen.position.x + spare):
					continue
				var rect := Rect2(at, size)
				if room.encloses(rect) and not _hits(_covers, rect.grow(4.0)) and not _has_any(rect.grow(8.0), dots):
					least = down + i * 12.0
					best = at
					break
		down += 6.0
	return best


# Under where the cab waits or a landing is, or over it or to either side.
func _by(map: BigMap, spot: Vector2, parts: Array, dots: Array[Vector2], keeps_off: Array[Rect2] = []) -> Dictionary:
	var size := _label_size(map, parts)
	var at := map.to_units(spot)
	var off := 1.2 * map.units_a_tile()
	var room := map.room().grow(-KEEPS_IN)
	var nobody: Array[Vector2] = []
	if not room.has_point(at):
		return {}
	for others: Array[Vector2] in [dots, nobody]:
		for from: Vector2 in [Vector2(-size.x / 2.0, off), Vector2(-size.x / 2.0, -off - size.y), Vector2(off * 2.0, -size.y / 2.0), Vector2(-off * 2.0 - size.x, -size.y / 2.0)]:
			var rect := Rect2(at + from, size)
			if room.encloses(rect) and not _hits(_covers, rect.grow(4.0)) and not _hits(keeps_off, rect) and not _has_any(rect.grow(8.0), others):
				return {"rect": rect, "parts": parts}
	return {}


# Off the edge or too near it to be marked where it is, or under a box.
func _is_off(map: BigMap, at: Vector2) -> bool:
	if not map.room().grow(-KEEPS_IN - 10.0).has_point(at):
		return true
	for box in _covers:
		if box.grow(UNDER).has_point(at):
			return true
	return false


# The nearest there is to a spot that's off, along the edge and round the boxes, clear of anyone else's dot and of names. In units.
func _hold(map: BigMap, at: Vector2, dots: Array[Vector2]) -> Vector2:
	var room := map.room().grow(-KEEPS_IN - 14.0)
	var held := at.clamp(room.position, room.end)
	var keeps_off: Array[Rect2] = []
	var around: Array[Rect2] = [room]
	for box in _covers:
		# A little less, so that right on its edge isn't in it.
		keeps_off.append(box.grow(BESIDE - 0.5))
		around.append(box.grow(BESIDE))
	for place: Dictionary in _places:
		keeps_off.append(place.rect.grow(14.0))
	var spots: Array[Vector2] = [held]
	for rect in around:
		# Straight across to each side of it first, then all along them.
		spots.append_array([Vector2(rect.position.x, held.y), Vector2(rect.end.x, held.y), Vector2(held.x, rect.position.y), Vector2(held.x, rect.end.y)])
		for axis in 2:
			for i in range(0, floori(rect.size[axis] / 10.0) + 1):
				var spot := rect.position
				spot[axis] += i * 10.0
				spots.append(spot)
				spot[1 - axis] = rect.end[1 - axis]
				spots.append(spot)
	var limits := room.grow(0.5)
	for is_crowded in [false, true]:
		var least := INF
		var best := held
		for spot in spots:
			var far := spot.distance_squared_to(held)
			if far >= least or not limits.has_point(spot) or _has_any_box(keeps_off, spot):
				continue
			if not is_crowded and dots.any(func(other: Vector2) -> bool: return other.distance_to(spot) < APART):
				continue
			least = far
			best = spot
		if least < INF:
			return best
	return held


static func _has_any_box(boxes: Array[Rect2], spot: Vector2) -> bool:
	for box in boxes:
		if box.has_point(spot):
			return true
	return false


static func _arrow(from: Vector2, to: Vector2, color: Color) -> Array:
	return GuideMarks.arrow_pixels(posmod(roundi((to - from).angle() / (PI / 4.0)), 8), ARROW, color, color.lightened(0.45))


static func _draw_arrow(map: BigMap, dot: Vector2, pixels: Array) -> void:
	for pixel in pixels:
		map.draw_rect(Rect2(dot + Vector2(pixel[0]) - Vector2.ONE * floorf(ARROW / 2.0), Vector2.ONE), pixel[1])


static func _parts(words: String, icon := "") -> Array:
	return ([{"icon": icon}] if icon != "" else []) + [{"words": words, "size": WORDS}]


static func _label_size(map: BigMap, parts: Array) -> Vector2:
	return (Brush.new(map).line_size(parts) + PAD * 2.0).ceil()


# On the map, in units, but for dots and lines, which are in the world's own dots.
func draw(map: BigMap) -> void:
	var brush := Brush.new(map)
	map.in_dots()
	for place: Dictionary in _places:
		if place.has("line"):
			_draw_line(map, map.dot_at(place.line[0]), map.dot_at(place.line[1]), LABEL_EDGE)
	# Mine's drawn last, over everyone's.
	var order := _people.duplicate()
	order.reverse()
	for one: Dictionary in order:
		_draw_line(map, map.dot_at(one.dot), map.dot_at(_near_side(one.dot, _tag(one))), one.color)
	map.draw_set_transform(Vector2.ZERO)
	for place: Dictionary in _places:
		brush.box(place.rect, Brush.DARK, LABEL_EDGE)
		brush.line(place.parts, place.rect.position + PAD)
	map.in_dots()
	for one: Dictionary in _places + order:
		if one.has("arrow"):
			_draw_arrow(map, map.dot_at(one.dot), one.arrow)
		elif one.has("dot"):
			_draw_shape(map, MY_SHAPE if one.is_me else DOT_SHAPE, map.dot_at(one.dot), one.color)
	map.draw_set_transform(Vector2.ZERO)
	for one: Dictionary in order:
		var rect := _tag(one)
		brush.box(rect, Brush.DARK, Brush.LIGHT if one.is_me else one.color.lightened(0.15))
		var face: Vector2 = one.face.get_size() * BigMap.DOT / map.units()
		map.draw_texture_rect(one.face, Rect2(Brush.snapped_on(map, rect.position + Vector2(PAD.x, (rect.size.y - face.y) / 2.0)), face), false)
		var words := Brush.words_size(one.name, -1.0, WORDS)
		brush.words(one.name, Vector2(rect.end.x - PAD.x - words.x / 2.0, rect.get_center().y), WORDS, Brush.LIGHT if one.is_me else one.color.lightened(0.35))


static func _tag(one: Dictionary) -> Rect2:
	return Rect2(one.dot + one.off - one.size / 2.0, one.size)


# Where the line from a dot meets its tag.
static func _near_side(at: Vector2, rect: Rect2) -> Vector2:
	return at.clamp(rect.position + Vector2(8.0, 0.0), rect.end - Vector2(8.0, 0.0))


static func _draw_shape(map: BigMap, shape: Array[String], dot: Vector2, color: Color) -> void:
	var paints := {"#": BigMap.INK, "c": color, "l": color.lightened(0.45), "d": color.darkened(0.25), "w": Brush.LIGHT if fmod(Time.get_ticks_msec() / 1000.0, BLINKS) < BLINKS * 0.6 else PlainLook.HIGHLIGHT}
	var half := floorf(shape.size() / 2.0)
	for y in shape.size():
		for x in shape[y].length():
			var paint: Variant = paints.get(shape[y][x])
			if paint != null:
				map.draw_rect(Rect2(dot + Vector2(x - half, y - half), Vector2.ONE), paint)


# A dot at a time, with a dark one under each.
static func _draw_line(map: BigMap, from: Vector2, to: Vector2, color: Color) -> void:
	var way := to - from
	var many := int(maxf(absf(way.x), absf(way.y)))
	for pass_of in [Vector2.ONE, Vector2.ZERO]:
		for i in many + 1:
			map.draw_rect(Rect2((from + way * i / maxf(many, 1.0)).round() + pass_of, Vector2.ONE), BigMap.INK if pass_of == Vector2.ONE else color.lightened(0.2))
