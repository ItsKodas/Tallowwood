class_name PieceKinds
extends RefCounted

# The Building tab shows one card for each shape, and each shape comes in a few kinds (its materials). This holds which
# shapes there are, which kinds each has in the order Tab cycles them, and which kind I last picked for each. Roads share a card on
# the Parking tab the same way.

const SHAPES := [
	{"name": "Floor", "kinds": ["timber_floor", "stone_floor"]},
	{"name": "Wall", "kinds": ["timber_wall", "stone_wall"]},
	{"name": "Window", "kinds": ["timber_window", "stone_window", "timber_glass_window", "stone_glass_window"]},
	{"name": "Door", "kinds": ["door"]},
	{"name": "Serving window", "kinds": ["serving_window"]},
]

const ROAD := {"name": "Road", "kinds": [Parking.DRIVEWAY, Parking.ASPHALT]}

# The kind I picked for each shape, by its place in SHAPES, and for roads by ROAD's name. It lasts while the game runs and isn't saved.
static var _picked := {}


# Where a piece's shape is in SHAPES, or -1 when it has none.
static func shape_of(piece: String) -> int:
	for i in SHAPES.size():
		if piece in SHAPES[i].kinds:
			return i
	return -1


static func kinds_of(piece: String) -> Array:
	if piece in ROAD.kinds:
		return open_roads()
	var shape := shape_of(piece)
	return SHAPES[shape].kinds.duplicate() if shape >= 0 else [piece]


# A road that isn't open yet has a card of its own, that says what opens it.
static func open_roads() -> Array:
	return ROAD.kinds.filter(func(road): return Unlocks.is_open(Session.state, road))


static func shape_name(piece: String) -> String:
	var shape := shape_of(piece)
	return SHAPES[shape].name if shape >= 0 else Unlocks.thing_name(piece)


# What the card with this on it is called.
static func card_name(what: String) -> String:
	return ROAD.name if what in ROAD.kinds else shape_name(what)


# The next kind of the same shape, wrapping round. One with no other kinds is its own next.
static func next(piece: String) -> String:
	var kinds := kinds_of(piece)
	var at := kinds.find(piece)
	return kinds[(at + 1) % kinds.size()] if at >= 0 else piece


# The kind I last picked for a shape, the first kind until I pick one.
static func picked(shape_index: int) -> String:
	return _picked.get(shape_index, SHAPES[shape_index].kinds[0])


static func picked_road() -> String:
	var roads := open_roads()
	var road: String = _picked.get(ROAD.name, "")
	return road if road in roads else roads[0]


static func remember(piece: String) -> void:
	# With only one open there was nothing to pick.
	if piece in ROAD.kinds and open_roads().size() > 1:
		_picked[ROAD.name] = piece
	var shape := shape_of(piece)
	if shape >= 0:
		_picked[shape] = piece


# Back to the first kinds, for tests.
static func forget() -> void:
	_picked.clear()
