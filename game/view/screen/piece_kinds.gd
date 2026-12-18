class_name PieceKinds
extends RefCounted

# The Buildings tab shows one card for each shape, and each shape comes in a few kinds (its materials). This holds which
# shapes there are, which kinds each has in the order C cycles them, and which kind I last picked for each.

const SHAPES := [
	{"name": "Floor", "kinds": ["timber_floor", "stone_floor"]},
	{"name": "Wall", "kinds": ["timber_wall", "stone_wall"]},
	{"name": "Window", "kinds": ["timber_window", "stone_window", "timber_glass_window", "stone_glass_window"]},
	{"name": "Door", "kinds": ["door"]},
	{"name": "Serving window", "kinds": ["serving_window"]},
]

# The kind I picked for each shape, by its place in SHAPES. It lasts while the game runs and isn't saved.
static var _picked := {}


# Where a piece's shape is in SHAPES, or -1 when it has none.
static func shape_of(piece: String) -> int:
	for i in SHAPES.size():
		if piece in SHAPES[i].kinds:
			return i
	return -1


static func kinds_of(piece: String) -> Array:
	var shape := shape_of(piece)
	return SHAPES[shape].kinds.duplicate() if shape >= 0 else [piece]


static func shape_name(piece: String) -> String:
	var shape := shape_of(piece)
	return SHAPES[shape].name if shape >= 0 else Things.PIECES[piece].name if Things.PIECES.has(piece) else Things.BUILDS[piece].name


# The next kind of the same shape, wrapping round. One with no other kinds is its own next.
static func next(piece: String) -> String:
	var kinds := kinds_of(piece)
	var at := kinds.find(piece)
	return kinds[(at + 1) % kinds.size()] if at >= 0 else piece


# The kind I last picked for a shape, the first kind until I pick one.
static func picked(shape_index: int) -> String:
	return _picked.get(shape_index, SHAPES[shape_index].kinds[0])


static func remember(piece: String) -> void:
	var shape := shape_of(piece)
	if shape >= 0:
		_picked[shape] = piece


# Back to the first kinds, for tests.
static func forget() -> void:
	_picked.clear()
