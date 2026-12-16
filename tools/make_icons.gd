extends SceneTree

# Draws the game's icon, a tallowwood gum against the sun going down, at each size Windows asks for, and packs them
# into one .ico for the .exe and the taskbar, plus a big .png for everywhere else:
# godot --headless --path . -s tools/make_icons.gd

const SIZES := [16, 24, 32, 48]
# The bigger ones are the 32 one blown up, so their pixels stay chunky.
const BLOWN_UP := [64, 128, 256]
const SKY := [Color("40375f"), Color("7a5286"), Color("cf7a78"), Color("eea07c"), Color("fbb54a")]
const SUN := [Color("fff3c4"), Color("fdd97a"), Color("fbb54a")]
const TREE := Color("17131f")
# A paddock in the last light. Light enough that the icon keeps its bottom on a dark taskbar.
const GROUND := Color("2f4a40")
# Where the sun catches the underside of the leaves.
const RIM := Color("7f3d2d")
# How far down the horizon is.
const HORIZON := 0.84
# A gum, not a flat-topped acacia: a straight trunk, and limbs reaching up to clumps of leaves at different heights,
# with sky between them. The 16 and 32 ones are placed by hand, rows from the top down to the ground.
const BY_HAND := {
	16: [
		"................",
		"........###.....",
		".......#####....",
		"..###..#####....",
		".#####..###.###.",
		"..###.#.#.#####.",
		".....#.##.#.....",
		"......###.......",
		".......#........",
		".......#........",
		".......#........",
		".......##.......",
		".......##.......",
	],
	32: [
		"................................",
		".................####...........",
		"...............########.........",
		"..............###########.......",
		"...............##########.......",
		".......####.....#######.........",
		".....#########....##.#..........",
		"....###########...#.............",
		".....##########..##.......###...",
		".......#####.#..#.......#######.",
		"...........#..#.#......########.",
		"............#.##......#..#####..",
		"....###......##......#..........",
		"..#######....##.....#...........",
		"...#######...###...#............",
		".....##...#...###.#.............",
		"...........#...####.............",
		"............#..###..............",
		".............####...............",
		"..............###...............",
		"..............##................",
		"..............##................",
		"..............##................",
		"..............##................",
		".............###................",
		".............###................",
		".............###................",
	],
}
# For the other sizes, the same sort of tree worked out from shapes, in 32nds of the icon.
# Each clump of leaves: middle across, middle down, half as wide, half as high.
const CLUMPS := [[17, 4.5, 3.6, 2.4], [11.5, 8, 4.2, 2.4], [21.5, 8.5, 3.8, 2.3], [8.5, 13, 3.2, 1.9], [24, 13.5, 3.0, 1.8],
	[15, 10.5, 2.2, 1.6]]
# Each limb: from, to.
const LIMBS := [[Vector2(16, 17), Vector2(9.5, 13.5)], [Vector2(16.2, 15), Vector2(23.5, 13.8)],
	[Vector2(16.4, 13), Vector2(12, 8.5)], [Vector2(16.6, 12), Vector2(21, 9)], [Vector2(16.6, 12), Vector2(17, 5)]]


func _init() -> void:
	var pictures := []
	for size in SIZES:
		pictures.append(picture(size))
	for size in BLOWN_UP:
		var big := picture(32)
		big.resize(size, size, Image.INTERPOLATE_NEAREST)
		pictures.append(big)
	pictures.back().save_png("res://view/icon.png")
	var file := FileAccess.open("res://view/icon.ico", FileAccess.WRITE)
	file.store_buffer(ico(pictures))
	file.close()
	quit()


static func picture(size: int) -> Image:
	var out := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var inside := _rounded(size)
	var ground := roundi(size * HORIZON)
	# The sun sits on the horizon right behind the tree, so the tree is lit from behind.
	var sun_middle := Vector2(size * 0.5, ground)
	var sun_size := size * 0.3
	var tree := _tree(size, inside, ground)
	for y in size:
		for x in size:
			if not inside[y][x]:
				continue
			var color := Wordmark.shade(SKY, y / (size * HORIZON), x, y)
			if y >= ground:
				color = GROUND
			elif (Vector2(x, y) + Vector2.ONE * 0.5).distance_to(sun_middle) <= sun_size:
				color = Wordmark.shade(SUN, (y - (sun_middle.y - sun_size)) / sun_size, x, y)
			if tree[y][x]:
				# Only under leaves at least two deep, or the thin limbs would glow too.
				var is_under: bool = y > 0 and tree[y - 1][x] and y + 1 < size and not tree[y + 1][x] and y < ground - 3
				color = RIM if is_under else TREE
			out.set_pixel(x, y, color)
	return out


# Which pixels are the tree.
static func _tree(size: int, inside: Array, ground: int) -> Array:
	var tree := []
	for y in size:
		var row := []
		row.resize(size)
		row.fill(false)
		if size in BY_HAND and y < BY_HAND[size].size():
			for x in size:
				row[x] = BY_HAND[size][y][x] == "#" and inside[y][x]
		tree.append(row)
	if size in BY_HAND:
		return tree
	var unit := size / 32.0
	# Straight up, leaning a touch, and thicker at the foot.
	var crown := int(12 * unit)
	for y in range(crown, ground):
		var low := float(y - crown) / (ground - crown)
		var wide := maxi(1, roundi(unit * (1.2 + low)))
		var left := size * 0.5 + unit * 0.6 * (1.0 - low) - wide / 2.0 + 0.5
		for across in wide:
			_put(tree, inside, int(left + across), y)
	for limb in LIMBS:
		var steps := int(14 * unit) + 2
		for step in steps + 1:
			var at: Vector2 = limb[0].lerp(limb[1], float(step) / steps) * unit
			_put(tree, inside, int(at.x), int(at.y))
	for clump in CLUMPS:
		for y in size:
			for x in size:
				var across: float = (x + 0.5 - clump[0] * unit) / (clump[2] * unit)
				var down: float = (y + 0.5 - clump[1] * unit) / (clump[3] * unit)
				# Flatter on top, droopy underneath, and ragged all round so it's leaves, not a blob.
				if down > 0.0:
					down *= 0.85
				if across * across + down * down <= 1.0 + 0.18 * sin(x * 2.3 + y * 1.7 + clump[0]):
					_put(tree, inside, x, y)
	return tree


# An .ico holding each picture as a .png, which every Windows since Vista reads.
static func ico(pictures: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(6 + 16 * pictures.size())
	out.encode_u16(0, 0)
	out.encode_u16(2, 1)
	out.encode_u16(4, pictures.size())
	var offset := out.size()
	var blobs := []
	for i in pictures.size():
		var image: Image = pictures[i]
		var blob := image.save_png_to_buffer()
		var entry := 6 + 16 * i
		# 0 means 256.
		out.encode_u8(entry, image.get_width() % 256)
		out.encode_u8(entry + 1, image.get_height() % 256)
		out.encode_u8(entry + 2, 0)
		out.encode_u8(entry + 3, 0)
		out.encode_u16(entry + 4, 1)
		out.encode_u16(entry + 6, 32)
		out.encode_u32(entry + 8, blob.size())
		out.encode_u32(entry + 12, offset)
		offset += blob.size()
		blobs.append(blob)
	for blob in blobs:
		out.append_array(blob)
	return out


static func _put(tree: Array, inside: Array, x: int, y: int) -> void:
	if x >= 0 and y >= 0 and y < tree.size() and x < tree.size() and inside[y][x]:
		tree[y][x] = true


# Which pixels are inside a square with rounded corners.
static func _rounded(size: int) -> Array:
	var corner := maxi(2, size / 6)
	var out := []
	for y in size:
		var row := []
		for x in size:
			var across := maxi(0, maxi(corner - x, x - (size - 1 - corner)))
			var down := maxi(0, maxi(corner - y, y - (size - 1 - corner)))
			row.append(across * across + down * down <= corner * corner)
		out.append(row)
	return out
