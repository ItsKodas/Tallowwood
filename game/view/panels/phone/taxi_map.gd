class_name TaxiMap
extends Control

# Wal's map: the stop, the highway, Tallowwood and the old mine at Hollow Hill, painted in chunky pixels, with his cab on it wherever
# it's got to. Clicking a place picks it, and TaxiApp rings for a cab there. A place the stop can't go to yet is darker, with a padlock.

signal picked(place: String)

const WORDS := Brush.WORDS - 2
# How big it is, in the phone's units. Everything on it is placed by its share of that.
const HIGH := 192.0
# The fewest chunky pixels high, however small the window, so the places never run into each other's names.
const LEAST_CELLS := 66.0
# How each place is drawn, where, how big its picture is in chunky pixels, and whether its name goes over it.
const PLACES := {
	Town.STOP: {"at": Vector2(0.80, 0.755), "size": Vector2(26, 15), "over": false},
	Town.IN_TOWN: {"at": Vector2(0.20, 0.52), "size": Vector2(34, 17), "over": true},
	Mine.IN_MINE: {"at": Vector2(0.66, 0.29), "size": Vector2(34, 18), "over": true},
}
const HIGHWAY: Array[Vector2] = [Vector2(0.0, 0.60), Vector2(0.22, 0.65), Vector2(0.5, 0.60), Vector2(0.78, 0.63), Vector2(1.0, 0.57)]
const TO_MINE: Array[Vector2] = [Vector2(0.40, 0.618), Vector2(0.45, 0.51), Vector2(0.60, 0.46), Vector2(0.655, 0.36)]
const CREEK: Array[Vector2] = [Vector2(0.33, 0.0), Vector2(0.30, 0.25), Vector2(0.345, 0.5), Vector2(0.31, 0.75), Vector2(0.36, 1.0)]
# Where the cab turns off for the stop.
const GATE := 0.80
const GRASS: Array[Color] = [Color("5a7344"), Color("667f49"), Color("738b4e"), Color("85965a")]
const BUSH: Array[Color] = [Color("3f5a3a"), Color("4a6640"), Color("56724a")]
const WATER: Array[Color] = [Color("5b8a94"), Color("6f9ea3")]
const BITUMEN := Color("4d4757")
const VERGE := Color("a08a68")
const LINE := Color("e8dcc0")
const DIRT: Array[Color] = [Color("a9835f"), Color("bb9670")]
const HILL: Array[Color] = [Color("6b7a48"), Color("7d8a52"), Color("93995e")]
const ROCK := Color("8d7264")
const HOLE := Color("1d1822")
const TIMBER := Color("a87c54")
const WALLS: Array[Color] = [Color("e8d3ae"), Color("d9a074"), Color("b9c4b0")]
const ROOFS: Array[Color] = [Color("a4523c"), Color("7f8f9a"), Color("c07a3e")]
const LOCK := [".###.", "#...#", "#...#", "#####", "##.##", "#####"]
const SHUT := Color(0.42, 0.42, 0.5)

# {place: {"name", "tip", "is_shut"}}
var places := {}:
	set(value):
		if places != value:
			places = value
			queue_redraw()
var picked_place := Town.IN_TOWN:
	set(value):
		if picked_place != value:
			picked_place = value
			queue_redraw()
# Where each cab on the road is, as shares of the map.
var cabs := []:
	set(value):
		if cabs != value:
			cabs = value
			queue_redraw()
var _hover := ""
var _each := 2.0
var _land: ImageTexture
# The mine again, for when it's shut.
var _shut: ImageTexture


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(PhonePanel.SCREEN_WIDTH, HIGH)
	set_notify_transform(true)
	resized.connect(_paint)
	mouse_exited.connect(_point_at.bind(""))


func _ready() -> void:
	get_window().size_changed.connect(_paint)
	_paint()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()


func rect_of(place: String) -> Rect2:
	var one: Dictionary = PLACES[place]
	var big: Vector2 = one.size * _each
	return Rect2((one.at * size - big / 2.0).round(), big)


func place_at(point: Vector2) -> String:
	for place: String in PLACES:
		# Its name counts too.
		var rect := rect_of(place).grow(_each * 2.0)
		rect = rect.merge(Rect2(_name_at(place), Vector2(_name_wide(place), Brush.words_size("Ag", -1.0, WORDS).y)))
		if rect.has_point(point):
			return place
	return ""


# Where along a road a share of its length is.
static func along(line: Array, share: float) -> Vector2:
	var long := 0.0
	for i in line.size() - 1:
		long += line[i].distance_to(line[i + 1])
	var left := clampf(share, 0.0, 1.0) * long
	for i in line.size() - 1:
		var step: float = line[i].distance_to(line[i + 1])
		if left <= step:
			return line[i].lerp(line[i + 1], left / step)
		left -= step
	return line[-1]


# The way Wal goes from the stop to a place.
static func way_to(place: String) -> Array[Vector2]:
	var turns_off: float = PLACES[Town.IN_TOWN].at.x if place == Town.IN_TOWN else TO_MINE[0].x
	var out: Array[Vector2] = [Vector2(GATE, _road_y(GATE))]
	for i in range(HIGHWAY.size() - 1, -1, -1):
		if HIGHWAY[i].x < GATE and HIGHWAY[i].x > turns_off:
			out.append(HIGHWAY[i])
	if place == Town.IN_TOWN:
		out.append(Vector2(turns_off, _road_y(turns_off)))
	else:
		out.append_array(TO_MINE)
	return out


static func _road_y(x: float) -> float:
	for i in HIGHWAY.size() - 1:
		if x <= HIGHWAY[i + 1].x:
			return lerpf(HIGHWAY[i].y, HIGHWAY[i + 1].y, inverse_lerp(HIGHWAY[i].x, HIGHWAY[i + 1].x, x))
	return HIGHWAY[-1].y


# Where each of Wal's cabs is, at now, while one's on the road or waiting by the stop.
static func cabs_at(in_state: Dictionary, now: float) -> Array:
	var out := []
	for key in Taxi.CABS:
		var cab := Taxi.cab_of(in_state, key)
		if cab.is_empty() or Taxi.is_dropping_off(cab):
			continue
		var place: String = Taxi.goes_to(cab) if key == "out" else Taxi.leaves_from(in_state, key)[0]
		var line := way_to(place)
		match cab.doing:
			"coming":
				var from := Vector2(1.0, _road_y(1.0))
				out.append(from.lerp(line[0], clampf(1.0 - (cab.at - now) / Taxi.COMES, 0.0, 1.0)))
			"waiting":
				out.append(line[0] if key == "out" else line[-1])
			"going":
				var left: float = cab.get("left", cab.at - Taxi.RIDE)
				var part := clampf((now - left) / maxf(cab.at - left, 0.001), 0.0, 1.0)
				out.append(along(line, part if key == "out" else 1.0 - part))
	return out


func _point_at(place: String) -> void:
	if _hover != place:
		_hover = place
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if Taxi.RANKS.has(place) else Control.CURSOR_ARROW
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point_at(place_at(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var place := place_at(event.position)
		if Taxi.RANKS.has(place):
			accept_event()
			picked.emit(place)


func _get_tooltip(at_position: Vector2) -> String:
	return places.get(place_at(at_position), {}).get("tip", "")


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)


func _draw() -> void:
	if _land == null or places.is_empty():
		return
	var brush := Brush.new(self)
	brush.picture(_land, Vector2.ZERO)
	for place: String in PLACES:
		var rect := rect_of(place)
		if places[place].is_shut:
			brush.picture(_shut, rect.position)
			_draw_lock(rect.get_center())
		if place == picked_place:
			_draw_ring(rect, Brush.LIGHT)
		elif place == _hover and Taxi.RANKS.has(place):
			_draw_ring(rect, PlainLook.FAINT)
	var icon := Icons.texture("taxi")
	for at: Vector2 in cabs:
		brush.picture(icon, at * size - icon.get_size() * _each * Vector2(0.5, 0.7))
	for place: String in PLACES:
		var color := PlainLook.FAINT if places[place].is_shut else Brush.LIGHT
		Brush.write_edged(self, places[place].name, _name_at(place) + Vector2(0.0, Brush.line_up(WORDS)), color, WORDS)


func _name_wide(place: String) -> float:
	return Brush.words_size(places.get(place, {}).get("name", ""), -1.0, WORDS).x


func _name_at(place: String) -> Vector2:
	var rect := rect_of(place)
	var tall := Brush.words_size("Ag", -1.0, WORDS).y
	var wide := _name_wide(place)
	var x := clampf(rect.get_center().x - wide / 2.0, _each * 2.0, maxf(size.x - wide - _each * 2.0, 0.0))
	var y := rect.position.y - tall - _each * 2.0 if PLACES[place].over else rect.end.y + _each * 2.0
	return Vector2(x, clampf(y, 0.0, maxf(size.y - tall, 0.0)))


func _draw_ring(rect: Rect2, color: Color) -> void:
	var out := Rect2(Brush.snapped_on(self, rect.position), rect.size).grow(_each * 2.0)
	for edge in [Rect2(out.position.x + _each, out.position.y, out.size.x - _each * 2.0, _each), Rect2(out.position.x + _each, out.end.y - _each, out.size.x - _each * 2.0, _each),
		Rect2(out.position.x, out.position.y + _each, _each, out.size.y - _each * 2.0), Rect2(out.end.x - _each, out.position.y + _each, _each, out.size.y - _each * 2.0)]:
		draw_rect(edge, color)


func _draw_lock(middle: Vector2) -> void:
	var corner := Brush.snapped_on(self, middle - Vector2(LOCK[0].length(), LOCK.size()) * _each / 2.0)
	draw_rect(Rect2(corner, Vector2(LOCK[0].length(), LOCK.size()) * _each).grow(_each), Brush.DARK)
	for y in LOCK.size():
		for x in LOCK[y].length():
			if LOCK[y][x] == "#":
				draw_rect(Rect2(corner + Vector2(x, y) * _each, Vector2.ONE * _each), Brush.LIGHT)


# The picture, a dot for each chunky pixel, painted again only when their size changes.
func _paint() -> void:
	if not is_inside_tree():
		return
	_each = Brush.new(self).each
	custom_minimum_size.y = maxf(HIGH, LEAST_CELLS * _each)
	var cells := Vector2i((size / _each).floor())
	if cells.x < 8 or cells.y < 8 or _land != null and Vector2i(_land.get_size()) == cells:
		return
	var land := painted(cells)
	_land = ImageTexture.create_from_image(land)
	# Only the hill's darker, not the grass round it.
	var big := Vector2i(PLACES[Mine.IN_MINE].size)
	var shut := Image.create_empty(big.x, big.y, false, Image.FORMAT_RGBA8)
	_paint_hill(shut, Vector2i.ZERO, RandomNumberGenerator.new())
	for y in shut.get_height():
		for x in shut.get_width():
			shut.set_pixel(x, y, shut.get_pixel(x, y) * SHUT)
	_shut = ImageTexture.create_from_image(shut)
	queue_redraw()


static func painted(cells: Vector2i) -> Image:
	var out := Image.create_empty(cells.x, cells.y, false, Image.FORMAT_RGBA8)
	var lie := FastNoiseLite.new()
	lie.seed = 7
	lie.frequency = 0.045
	var luck := RandomNumberGenerator.new()
	luck.seed = 11
	for y in cells.y:
		for x in cells.x:
			var high := lie.get_noise_2d(x, y) * 1.4 + 0.5 + luck.randf_range(-0.16, 0.16)
			out.set_pixel(x, y, GRASS[clampi(int(high * GRASS.size()), 0, GRASS.size() - 1)])
	# Gums, thick where the noise is, each a clump with the light on its top left.
	for i in cells.x * cells.y / 34:
		var at := Vector2i(luck.randi_range(0, cells.x - 1), luck.randi_range(0, cells.y - 1))
		if lie.get_noise_2d(at.x + 300, at.y) > 0.02:
			for dot: Array in [[0, 0, 2], [1, 0, 1], [0, 1, 1], [1, 1, 0], [2, 1, 0], [1, 2, 0]]:
				_dot(out, at + Vector2i(dot[0], dot[1]), BUSH[dot[2]])
	_line(out, cells, CREEK, 1, func(_way): return WATER[luck.randi() % 2])
	_line(out, cells, TO_MINE, 1, func(_way): return DIRT[luck.randi() % 2])
	_line(out, cells, HIGHWAY, 3, func(_way): return VERGE if luck.randf() < 0.75 else DIRT[0])
	_line(out, cells, HIGHWAY, 2, func(_way): return BITUMEN)
	_line(out, cells, HIGHWAY, 0, func(way): return LINE if way % 6 < 3 else BITUMEN)
	_line(out, cells, [Vector2(GATE, _road_y(GATE)), PLACES[Town.STOP].at], 1, func(_way): return DIRT[luck.randi() % 2])
	_paint_hill(out, _corner(cells, Mine.IN_MINE), luck)
	_paint_town(out, _corner(cells, Town.IN_TOWN), luck)
	_paint_stop(out, _corner(cells, Town.STOP), luck)
	return out


static func _corner(cells: Vector2i, place: String) -> Vector2i:
	var big: Vector2 = PLACES[place].size
	return Vector2i((PLACES[place].at * Vector2(cells) - big / 2.0).round())


static func _dot(on: Image, at: Vector2i, color: Color) -> void:
	if Rect2i(Vector2i.ZERO, on.get_size()).has_point(at):
		on.set_pixelv(at, color)


static func _fill(on: Image, rect: Rect2i, color: Color) -> void:
	on.fill_rect(rect.intersection(Rect2i(Vector2i.ZERO, on.get_size())), color)


# A road, or the creek: half as wide again each side as wide says, with paint giving the colour that many dots along it.
static func _line(on: Image, cells: Vector2i, line: Array, wide: int, paint: Callable) -> void:
	var way := 0
	for i in line.size() - 1:
		var from: Vector2 = line[i] * Vector2(cells)
		var to: Vector2 = line[i + 1] * Vector2(cells)
		var steps := maxi(ceili(maxf(absf(to.x - from.x), absf(to.y - from.y))), 1)
		var is_flat := absf(to.x - from.x) >= absf(to.y - from.y)
		for step in steps:
			var at := Vector2i(from.lerp(to, step / float(steps)).round())
			for off in range(-(wide / 2), wide - wide / 2 + (1 if wide % 2 == 0 else 0)):
				_dot(on, at + (Vector2i(0, off) if is_flat else Vector2i(off, 0)), paint.call(way))
			way += 1


# A round hill with a timbered hole in the front of it.
static func _paint_hill(on: Image, corner: Vector2i, luck: RandomNumberGenerator) -> void:
	var big := Vector2i(PLACES[Mine.IN_MINE].size)
	for x in big.x:
		var across := (x + 0.5) / big.x * 2.0 - 1.0
		var top := int((1.0 - sqrt(maxf(1.0 - across * across, 0.0)) * (0.92 + 0.08 * sin(x * 0.9))) * (big.y - 3))
		for y in range(top, big.y - 2):
			var lit := 2 if y - top < 2 else 1 if across + luck.randf_range(-0.3, 0.3) < 0.1 else 0
			_dot(on, corner + Vector2i(x, y), HILL[lit] if luck.randf() < 0.94 else ROCK)
	var door := corner + Vector2i(big.x / 2 - 5, big.y - 10)
	_fill(on, Rect2i(door - Vector2i(3, -2), Vector2i(17, 8)), ROCK)
	_fill(on, Rect2i(door, Vector2i(11, 9)), TIMBER)
	_fill(on, Rect2i(door + Vector2i(2, 2), Vector2i(7, 8)), HOLE)
	_fill(on, Rect2i(door + Vector2i(-2, 8), Vector2i(15, 2)), DIRT[1])


# Roofs either side of the main street, and one tree.
static func _paint_town(on: Image, corner: Vector2i, luck: RandomNumberGenerator) -> void:
	var big := Vector2i(PLACES[Town.IN_TOWN].size)
	_fill(on, Rect2i(corner + Vector2i(0, 7), Vector2i(big.x, 3)), DIRT[1])
	var x := 0
	var i := 0
	while x < big.x - 5:
		var wide := luck.randi_range(5, 7)
		for y in [0, 10]:
			_house(on, Rect2i(corner + Vector2i(x, y), Vector2i(mini(wide, big.x - x), 7)), i + (1 if y else 0))
		x += wide + 1
		i += 1


static func _house(on: Image, rect: Rect2i, which: int) -> void:
	_fill(on, rect, WALLS[which % WALLS.size()])
	var roof := ROOFS[(which * 2 + which / 3) % ROOFS.size()]
	_fill(on, Rect2i(rect.position, Vector2i(rect.size.x, 3)), roof)
	_fill(on, Rect2i(rect.position, Vector2i(rect.size.x, 1)), roof.lightened(0.25))
	_fill(on, Rect2i(rect.position + Vector2i(rect.size.x / 2, 4), Vector2i(1, 3)), HOLE.lightened(0.2))


# Our land: cleared dirt with a fence round it, the shack, and a row of something growing.
static func _paint_stop(on: Image, corner: Vector2i, luck: RandomNumberGenerator) -> void:
	var big := Vector2i(PLACES[Town.STOP].size)
	_fill(on, Rect2i(corner, big), GRASS[3])
	for i in 60:
		_dot(on, corner + Vector2i(luck.randi_range(1, big.x - 2), luck.randi_range(1, big.y - 2)), DIRT[1])
	for x in big.x:
		if x % 3 != 1 and absi(x - big.x / 2) > 2:
			_dot(on, corner + Vector2i(x, 0), LINE)
		if x % 3 != 1:
			_dot(on, corner + Vector2i(x, big.y - 1), LINE)
	for y in big.y:
		if y % 3 != 1:
			_dot(on, corner + Vector2i(0, y), LINE)
			_dot(on, corner + Vector2i(big.x - 1, y), LINE)
	_house(on, Rect2i(corner + Vector2i(4, 3), Vector2i(9, 7)), 1)
	for x in range(16, 23, 2):
		for y in range(4, 11, 2):
			_dot(on, corner + Vector2i(x, y), BUSH[1])
			_dot(on, corner + Vector2i(x, y + 1), DIRT[0])
