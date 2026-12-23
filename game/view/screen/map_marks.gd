class_name MapMarks
extends RefCounted

# Everyone on the big map: a dot where they are, and a tag with their face and name standing off to the side, joined to it by a line, where it
# covers nobody else's and as little as can be of what's been built. Mine's ringed and edged in cream. Whoever's off the edge has an
# arrow there instead. Names of places go down first, and tags keep off those too.

# From its dot to the middle of a tag's near side, in units, nearest first, and the ways round it's tried: over it first.
const FAR: Array[float] = [9.0, 20.0, 34.0, 50.0, 70.0, 95.0, 125.0, 160.0]
const WAYS := 12
# How much further off, in units, a tag would rather be than be somewhere worse: for each eighth of a turn off straight up, for covering
# nothing but what's built, and for moving from where it was.
const OFF_UP := 3.0
const COVERS_BUILT := 110.0
const MOVES := 16.0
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

# [{name, at, is_me, color, face, size, off, dir}], where off is from the dot to the tag's middle, in units.
var _people := []
# [{at, words, icon, over, in}], names of places, standing over the spot or hanging under it. in is the ground it's the name of, if it has any.
var _places := []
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
	_built_for = []


# people is [{name, at, look, is_me}], on the ground.
func look(map: BigMap, people: Array, state: Dictionary) -> void:
	var mine := people.filter(func(one: Dictionary) -> bool: return one.is_me)
	_places = _places_on(map, mine[0].at if not mine.is_empty() else map.eye)
	if map.place == Town.STOP:
		_count_built(state)
	else:
		_built = PackedInt32Array()
	# Mine's placed first, so it's nearest.
	people.sort_custom(func(a, b): return a.is_me if a.is_me != b.is_me else a.name < b.name)
	var room := map.room().grow(-KEEPS_IN)
	var each := BigMap.DOT / map.units()
	var keeps_off: Array[Rect2] = [map.key_room().grow(4.0)]
	for one in _places:
		keeps_off.append(_label_rect(map, one).grow(3.0))
	var dots: Array[Vector2] = []
	for one: Dictionary in people:
		var color: Color = PlainLook.PEOPLE.get(one.look.get("color", ""), PlainLook.CREAM)
		var at := map.to_units(one.at)
		var is_off := _is_off(map, at)
		one.merge({"color": color, "face": Faces.of(one.look), "is_off": is_off, "size": _tag_size(one.name, each)})
		if is_off:
			var held := _clear_of(map, _hold(map, at), dots)
			one.moved = held - _hold(map, at)
			one.arrow = _arrow(_hold(map, at), at, color)
			at = held
		dots.append(at)
	var taken: Array[Rect2] = []
	var were := {}
	for i in people.size():
		var one: Dictionary = people[i]
		one.off = _find_room(map, dots[i], one.size, dots, keeps_off, taken, room, _were.get(one.name, Vector2.INF))
		were[one.name] = one.off
		taken.append(Rect2(dots[i] + one.off - one.size / 2.0, one.size))
	_were = were
	_people = people


static func _tag_size(name: String, each: float) -> Vector2:
	var words := Brush.words_size(name, -1.0, WORDS)
	return (Vector2(11.0 * each + 5.0 + words.x, maxf(11.0 * each, words.y)) + PAD * 2.0).ceil()


# Where the middle of a tag this big goes, from its dot. Cheap ways are tried first, and it stops once nothing left could be better.
func _find_room(map: BigMap, dot: Vector2, size: Vector2, dots: Array[Vector2], keeps_off: Array[Rect2], taken: Array[Rect2], room: Rect2, was: Vector2) -> Vector2:
	var best := Vector2(0.0, -size.y / 2.0 - FAR[0])
	var least := INF
	for far in FAR:
		if far >= least:
			break
		for i in WAYS:
			var turned := (i + 1) / 2 * (1 if i % 2 == 0 else -1)
			var way := Vector2.UP.rotated(turned * TAU / WAYS)
			var cost := far + absf(turned) * OFF_UP
			# Out to where its edge is that way, and as far again as asked.
			var half := size / 2.0
			var out := minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
			var off := (way * (out + far)).round()
			if was.is_finite() and off.distance_to(was) > 2.0:
				cost += MOVES
			if cost >= least:
				continue
			var rect := Rect2(dot + off - half, size)
			if not room.encloses(rect):
				continue
			var grown := rect.grow(3.0)
			if keeps_off.any(func(other): return other.intersects(grown)) or taken.any(func(other): return other.intersects(grown)):
				continue
			grown = rect.grow(8.0)
			if dots.any(func(other): return grown.has_point(other)):
				continue
			cost += _covers(map, rect) * COVERS_BUILT
			if cost < least:
				least = cost
				best = off
	return best


# How much of a box is over something built, from 0 to 1.
func _covers(map: BigMap, rect: Rect2) -> float:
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


# In town, each shop's name over it, and where Wal's cab waits. In the mine, the way out (past the track from far out, so it's not over the yard), how far that is for me, and the cab there.
static func _places_on(map: BigMap, me: Vector2) -> Array:
	var out := []
	if map.place == Mine.IN_MINE:
		var steps := Mine.steps_out(Vector2i(me.floor()))
		out.append({"at": Vector2(Mine.MOUTH_LAMP.x, Mine.MOUTH_Y + 0.6 if map.tile >= MineMap.SHAPES_FROM else Mine.TRACK.end.y + 0.5), "words": "Way in" if steps == 0 or steps >= Mine.FAR else Overlay.WAY_OUT % steps, "icon": "", "over": false, "holds": true})
		if map.tile >= MineMap.SHAPES_FROM:
			out.append(_taxi(Mine.RANK))
	if map.place != Town.IN_TOWN:
		return out
	for shop: Dictionary in Town.SHOPS.values():
		var rect := Rect2(shop.rect)
		var wide: float = rect.size.x * map.units_a_tile()
		var words: String = shop.name
		if Brush.words_size(words, -1.0, WORDS).x + PAD.x * 2.0 > wide + map.units_a_tile() * 1.4:
			words = shop.short
		out.append({"at": Vector2(rect.get_center().x, rect.position.y), "words": words, "icon": "", "over": true, "in": rect})
	out.append(_taxi(Town.RANK))
	return out


static func _taxi(at: Vector2) -> Dictionary:
	return {"at": at + Vector2(0.0, 1.2), "words": "Taxi", "icon": "taxi", "over": false}


# Off the edge, or too near it to be marked where it is.
static func _is_off(map: BigMap, at: Vector2) -> bool:
	return not map.room().grow(-KEEPS_IN - 10.0).has_point(at)


# On the edge, towards somewhere that's off it. at is in units.
static func _hold(map: BigMap, at: Vector2) -> Vector2:
	var room := map.room().grow(-KEEPS_IN - 14.0)
	return at.clamp(room.position, room.end)


static func _arrow(from: Vector2, to: Vector2, color: Color) -> Array:
	return GuideMarks.arrow_pixels(posmod(roundi((to - from).angle() / (PI / 4.0)), 8), ARROW, color, color.lightened(0.45))


static func _draw_arrow(map: BigMap, dot: Vector2, pixels: Array) -> void:
	for pixel in pixels:
		map.draw_rect(Rect2(dot + Vector2(pixel[0]) - Vector2.ONE * floorf(ARROW / 2.0), Vector2.ONE), pixel[1])


static func _parts(place: Dictionary) -> Array:
	return ([{"icon": place.icon}] if place.icon != "" else []) + [{"words": place.words, "size": WORDS}]


static func _label_rect(map: BigMap, place: Dictionary) -> Rect2:
	var size := (Brush.new(map).line_size(_parts(place)) + PAD * 2.0).ceil()
	var at := map.to_units(place.at)
	var out := Rect2(at - Vector2(size.x / 2.0, size.y if place.over else 0.0), size)
	if place.has("holds") and _is_off(map, at):
		# Inwards from its arrow, which is on the edge.
		var held := _hold(map, at)
		var inwards := (map.room().get_center() - held).normalized()
		var half := size / 2.0
		out.position = (held + inwards * (minf(half.x / maxf(absf(inwards.x), 0.001), half.y / maxf(absf(inwards.y), 0.001)) + 18.0) - half).round()
	if not place.has("in"):
		return out
	# With only some of it to be seen, its name goes over what there is, clear of the key.
	var room := map.room().grow(-KEEPS_IN)
	var part := Rect2(map.to_units(place.in.position), place.in.size * map.units_a_tile())
	var key := map.key_room().grow(KEEPS_IN)
	out.position.y = maxf(out.position.y, room.position.y)
	if part.size.x > size.x:
		out.position.x = clampf(clampf(out.position.x, room.position.x, maxf(room.end.x - size.x, room.position.x)), part.position.x, part.end.x - size.x)
	if out.intersects(key):
		out.position.y = key.end.y
	return out


# On the map, in units, but for dots and lines, which are in the world's own dots.
func draw(map: BigMap) -> void:
	var brush := Brush.new(map)
	for place in _places:
		var rect := _label_rect(map, place)
		if place.icon != "" and not map.room().encloses(rect):
			continue
		brush.box(rect, Brush.DARK, LABEL_EDGE)
		brush.line(_parts(place), rect.position + PAD)
		var spot := map.to_units(place.at)
		if place.has("holds") and _is_off(map, spot):
			map.in_dots()
			_draw_arrow(map, map.dot_at(_hold(map, spot)), _arrow(_hold(map, spot), spot, PlainLook.HIGHLIGHT))
			map.draw_set_transform(Vector2.ZERO)
	# Mine's drawn last, over everyone's.
	var order := _people.duplicate()
	order.reverse()
	map.in_dots()
	for one: Dictionary in order:
		var at := _held(map, one)
		_draw_line(map, map.dot_at(at), map.dot_at(_near_side(at, one)), one.color)
	for one: Dictionary in order:
		var dot := map.dot_at(_held(map, one))
		if one.is_off:
			_draw_arrow(map, dot, one.arrow)
		else:
			_draw_shape(map, MY_SHAPE if one.is_me else DOT_SHAPE, dot, one.color)
	map.draw_set_transform(Vector2.ZERO)
	for one: Dictionary in order:
		var rect := Rect2(_held(map, one) + one.off - one.size / 2.0, one.size)
		brush.box(rect, Brush.DARK, Brush.LIGHT if one.is_me else one.color.lightened(0.15))
		var face: Vector2 = one.face.get_size() * BigMap.DOT / map.units()
		map.draw_texture_rect(one.face, Rect2(Brush.snapped_on(map, rect.position + Vector2(PAD.x, (rect.size.y - face.y) / 2.0)), face), false)
		var words := Brush.words_size(one.name, -1.0, WORDS)
		brush.words(one.name, Vector2(rect.end.x - PAD.x - words.x / 2.0, rect.get_center().y), WORDS, Brush.LIGHT if one.is_me else one.color.lightened(0.35))


# Where someone's dot goes now, in units: where they are, or on the edge towards them.
func _held(map: BigMap, one: Dictionary) -> Vector2:
	var at := map.to_units(one.at)
	return _hold(map, at) + one.moved if one.is_off else at


# The nearest there is to a spot on the edge, along it, that's off every place's name and clear of anyone else's dot.
func _clear_of(map: BigMap, held: Vector2, dots: Array[Vector2]) -> Vector2:
	var room := map.room().grow(-KEEPS_IN - 14.0)
	var keeps_off: Array[Rect2] = []
	for place in _places:
		keeps_off.append(_label_rect(map, place).grow(14.0))
		if place.has("holds"):
			keeps_off.append(Rect2(_hold(map, map.to_units(place.at)), Vector2.ZERO).grow(APART / 2.0))
	var is_on_side := is_equal_approx(held.x, room.position.x) or is_equal_approx(held.x, room.end.x)
	var is_on_end := is_equal_approx(held.y, room.position.y) or is_equal_approx(held.y, room.end.y)
	for by in range(0, 40):
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			if not (is_on_side if way.x == 0.0 else is_on_end):
				continue
			var at := (held + way * by * 10.0).clamp(room.position, room.end)
			if not keeps_off.any(func(rect: Rect2) -> bool: return rect.has_point(at)) and not dots.any(func(other: Vector2) -> bool: return other.distance_to(at) < APART):
				return at
	return held


static func _near_side(at: Vector2, one: Dictionary) -> Vector2:
	var rect := Rect2(at + one.off - one.size / 2.0, one.size)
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
