class_name Wordmark
extends RefCounted

# The game's name in big chunky letters that fade from lamplight at the top to sunset red at the bottom, with a lit top
# edge, a dark outline and a shadow under them. One picture in small pixels, any size.

const LETTERS := {
	"T": ["##########", "##########", "....##....", "....##....", "....##....", "....##....", "....##....", "....##....", "....##....", "....##...."],
	"A": ["..####..", ".######.", "###..###", "##....##", "##....##", "########", "########", "##....##", "##....##", "##....##"],
	"L": ["##......", "##......", "##......", "##......", "##......", "##......", "##......", "##......", "########", "########"],
	"O": ["..####..", ".######.", "###..###", "##....##", "##....##", "##....##", "##....##", "###..###", ".######.", "..####.."],
	# The middle stroke runs nearly to the top, so two Ws side by side never read as four Us.
	"W": ["##......##", "##..##..##", "##..##..##", "##..##..##", "##..##..##", "##..##..##", "##..##..##", "###.##.###", ".########.", "..##..##.."],
	"D": ["######..", "#######.", "##...###", "##....##", "##....##", "##....##", "##....##", "##...###", "#######.", "######.."],
}
const ROWS := 10
# Cells between letters, and a little more between two Ws so the pair reads as two.
const GAP := 2
const DOUBLE_GAP := 3
const FILL := [Color("fff3c4"), Color("fdd97a"), Color("fbb54a"), Color("f58f34"), Color("e8662c"), Color("c4432b")]
const LIGHT := Color("fff3c4")
const EDGE := Color("17131f")
const SHADOW := Color("2f2848")
# Ordered dither, so the fade is made of dots like the rest of the picture.
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]


# Every cell of a letter is this many small pixels square. The outline and shadow grow with it.
static func picture(words: String, cell: int) -> Image:
	var ink := _ink(words, cell)
	var outline := maxi(1, cell / 2)
	var drop := cell
	var pad := outline
	var inked := Vector2i(ink[0].size(), ink.size())
	var out := Image.create_empty(inked.x + pad * 2, inked.y + pad * 2 + drop, false, Image.FORMAT_RGBA8)
	var ring := _grown(ink, outline)
	# The shadow first, then the outline over it, then the letters.
	for y in ring.size():
		for x in ring[y].size():
			if ring[y][x]:
				out.set_pixel(x, y + drop, SHADOW)
	for y in ring.size():
		for x in ring[y].size():
			if ring[y][x]:
				out.set_pixel(x, y, EDGE)
	for y in inked.y:
		for x in inked.x:
			if not ink[y][x]:
				continue
			var is_top: bool = y == 0 or not ink[y - 1][x]
			out.set_pixel(x + pad, y + pad, LIGHT if is_top else shade(FILL, float(y) / (inked.y - 1), x, y))
	return out


static func size(words: String, cell: int) -> Vector2i:
	var outline := maxi(1, cell / 2)
	return Vector2i(_cells_across(words) * cell, ROWS * cell) + Vector2i(outline * 2, outline * 2 + cell)


# A dithered mix along a list of colors, share from 0 to 1.
static func shade(colors: Array, share: float, x: int, y: int) -> Color:
	var along := clampf(share, 0.0, 0.9999) * (colors.size() - 1)
	var i := floori(along)
	var threshold: float = BAYER[(y % 4) * 4 + x % 4] / 16.0 + 1.0 / 32.0
	return colors[i + 1] if along - i > threshold else colors[i]


static func _cells_across(words: String) -> int:
	var across := 0
	for i in words.length():
		across += LETTERS[words[i]][0].length()
		if i < words.length() - 1:
			across += DOUBLE_GAP if words[i] == "W" and words[i + 1] == "W" else GAP
	return across


# Rows of true and false, one per small pixel.
static func _ink(words: String, cell: int) -> Array:
	var across := _cells_across(words) * cell
	var rows := []
	for y in ROWS * cell:
		var row := []
		row.resize(across)
		row.fill(false)
		rows.append(row)
	var at := 0
	for i in words.length():
		var letter: Array = LETTERS[words[i]]
		for r in ROWS:
			for c in letter[r].length():
				if letter[r][c] == "#":
					for dy in cell:
						for dx in cell:
							rows[r * cell + dy][(at + c) * cell + dx] = true
		at += letter[0].length()
		if i < words.length() - 1:
			at += DOUBLE_GAP if words[i] == "W" and words[i + 1] == "W" else GAP
	return rows


# The ink grown outwards by this many pixels every way, corners too, on a canvas that has room for it.
static func _grown(ink: Array, by: int) -> Array:
	var high := ink.size() + by * 2
	var wide: int = ink[0].size() + by * 2
	var out := []
	for y in high:
		var row := []
		row.resize(wide)
		row.fill(false)
		out.append(row)
	for y in ink.size():
		for x in ink[y].size():
			if ink[y][x]:
				for dy in by * 2 + 1:
					for dx in by * 2 + 1:
						out[y + dy][x + dx] = true
	return out
