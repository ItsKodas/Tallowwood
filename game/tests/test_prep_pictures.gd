extends RefCounted

# The prep board's pictures.

const NAMES := [
	"pieces_lettuce", "pieces_tomato", "pieces_radish", "pieces_pumpkin", "pieces_strawberry", "pieces_pineapple",
	"board", "knife", "bowl", "bowl_full", "bowl_lid", "slice_bread", "layer_lettuce", "layer_tomato", "sandwich",
	"sandwich_paper", "wrap_flat", "wrap_rolled", "wrap_bag", "cup", "cup_full", "cup_lid", "fridge", "plate", "wrap_plain",
]


func test_every_picture_is_rectangular_and_known(t):
	for name in NAMES:
		t.ok(PrepPictures.PICTURES.has(name), "%s is drawn" % name)
		if not PrepPictures.PICTURES.has(name):
			continue
		var rows: PackedStringArray = PrepPictures.PICTURES[name].strip_edges().split("\n")
		for row in rows:
			t.eq(row.length(), rows[0].length(), "%s rows all as long" % name)
			for letter in row:
				t.ok(letter == "." or IconPictures.COLORS.has(letter), "%s: %s is a color" % [name, letter])
		t.ok(PrepPictures.texture(name) != null, name)


func test_pieces_for_everything_chopped(t):
	for dish in Dishes.ALL:
		for item in Dishes.RECIPES[dish].takes:
			t.ok(PrepPictures.pieces_of(item) == "" or PrepPictures.PICTURES.has(PrepPictures.pieces_of(item)), item)
