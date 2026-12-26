class_name SignPainter
extends RefCounted

# Paints words for the road sign in one of SignLettering's styles, over as many lines as makes them biggest in the room there is.
# Words are rows of "#" and "." till they're painted, as PixelFont's are.

# Thick capitals, two dots to a stroke, so they still read from the furthest zoom. Laid out as PixelFont.DRAWN is.
const THICK := [["ABCDEFGHI", """
.####. #####. .####. #####. ###### ###### .####. ##..## ##
###### ###### ###### ###### ###### ###### ###### ##..## ##
##..## ##..## ##..## ##..## ##.... ##.... ##..## ##..## ##
##..## #####. ##.... ##..## #####. #####. ##.... ###### ##
###### #####. ##.... ##..## #####. #####. ##.### ###### ##
###### ##..## ##..## ##..## ##.... ##.... ##..## ##..## ##
##..## ###### ###### ###### ###### ##.... ###### ##..## ##
##..## #####. .####. #####. ###### ##.... .##### ##..## ##"""], ["JKLMNOPQR", """
....## ##..## ##.... ##....## ##...## .####. #####. .####.. #####.
....## ##..## ##.... ###..### ###..## ###### ###### ######. ######
....## ##.##. ##.... ######## ####.## ##..## ##..## ##..##. ##..##
....## ####.. ##.... ######## ####### ##..## ##..## ##..##. ##..##
....## ####.. ##.... ##.##.## ##.#### ##..## ###### ##..##. #####.
##..## ##.##. ##.... ##....## ##..### ##..## #####. ##.###. ##.##.
###### ##..## ###### ##....## ##...## ###### ##.... ######. ##..##
.####. ##..## ###### ##....## ##...## .####. ##.... .###.## ##..##"""], ["STUVWXYZ", """
.##### ###### ##..## ##..## ##....## ##..## ##..## ######
###### ###### ##..## ##..## ##....## ##..## ##..## ######
##.... ..##.. ##..## ##..## ##....## .####. ##..## ....##
#####. ..##.. ##..## ##..## ##.##.## ..##.. .####. ...##.
.##### ..##.. ##..## ##..## ######## ..##.. ..##.. ..##..
....## ..##.. ##..## .####. ######## .####. ..##.. .##...
###### ..##.. ###### .####. ###..### ##..## ..##.. ######
#####. ..##.. .####. ..##.. ##....## ##..## ..##.. ######"""], ["0123456789", """
.####. .##. .####. #####. ##..## ###### .####. ###### .####. .####.
###### ###. ###### ###### ##..## ###### ###### ###### ###### ######
##..## ###. ##..## ....## ##..## ##.... ##.... ....## ##..## ##..##
##..## .##. ....## .####. ###### #####. #####. ...##. .####. ######
##..## .##. ..###. .####. ###### ###### ###### ...##. ###### .#####
##..## .##. .###.. ....## ....## ....## ##..## ..##.. ##..## ....##
###### #### ###### ###### ....## ###### ###### ..##.. ###### ######
.####. #### ###### #####. ....## #####. .####. ..##.. .####. .####."""], [".,!?'’-&:", """
.. .. ## .####. ## ## .... .###... ..
.. .. ## ###### ## ## .... ##.##.. ..
.. .. ## ##..## .# .# .... ##.##.. ##
.. .. ## ...##. .. .. #### .###... ##
.. .. ## ..##.. .. .. #### ####.## ..
.. .. .. ...... .. .. .... ##.###. ##
## ## ## ..##.. .. .. .... ##..##. ##
## .# ## ..##.. .. .. .... .###.## .."""]]
const TALL := 8
const SPACE := 4
# Rows over a letter for a mark on it.
const OVER := 3
# Dots between lines.
const LINE_GAP := 2
const MOST_LINES := 4
# The rows of a letter that are drawn twice to make it a tall one.
const TWICE := [2, 3, 5]
const TALL_ONES := ["tall", "roadhouse"]
# As an old roadhouse has it.
const RED := Color("c4432b")
const INK := Color("3b2f3f")
# From lamplight orange to dusk red, dithered as the game's name on the title is.
const SUNSET := [Color("e8662c"), Color("c4432b"), Color("7a2b3a")]
# The game's own thin capitals, for a name that won't go on in the style picked.
const SMALL := "small"

static var _thick := {}


# Words as rows, on one line, and as tall as the letters need.
static func rows_of(words: String, style: String) -> Array:
	if style in ["neat", SMALL]:
		return PixelFont.rows_of(words if style == "neat" else words.to_upper())
	var rows := []
	rows.resize(OVER + TALL + (TWICE.size() if style in TALL_ONES else 0))
	rows.fill("")
	words = words.to_upper()
	for i in words.length():
		var letter := _letter(words[i], style)
		for y in rows.size():
			rows[y] += ("." if i > 0 else "") + letter[y]
	while not rows.is_empty() and not rows[0].contains("#"):
		rows.pop_front()
	return rows


# One letter, with its room for a mark on top. One that isn't drawn leaves a space.
static func _letter(one: String, style: String) -> Array:
	if _thick.is_empty():
		for set_of in THICK:
			var rows: Array = Array(set_of[1].strip_edges().split("\n")).map(func(row): return row.split(" "))
			for i in set_of[0].length():
				_thick[set_of[0][i]] = rows.map(func(row): return row[i])
	var over := []
	var plain := one
	for mark in PixelFont.MARKS:
		var at: int = mark[2].find(one)
		if at >= 0:
			plain = mark[1][at]
			over = [] if PixelFont.UNDER_LETTERS.contains(one) else mark[0]
	var letter: Array = _thick.get(plain, [])
	if letter.is_empty():
		# The odd one that only the game's own letters have, standing on the same line.
		letter = PixelFont._letters().get(plain, []).slice(0, TALL)
		var blank := ".".repeat(letter[0].length() if not letter.is_empty() else SPACE)
		while letter.size() < TALL:
			letter.push_front(blank)
	if style in TALL_ONES:
		var taller := []
		for y in letter.size():
			taller.append(letter[y])
			if y in TWICE:
				taller.append(letter[y])
		letter = taller
	var out := []
	for y in OVER:
		out.append(PixelFont._in_the_middle(over[y] if y < over.size() else "", letter[0].length()))
	return out + letter


# The words as big as they'll go in this many of the screen's dots, over as many lines as that takes: {lines, style, by}, by how
# many dots each of theirs is across. They're always whole, so no strokes go missing. A style too wide to go in at all, from
# far out or in a long word, is SMALL instead, and by is 0 when even that's too big.
static func fit(words: String, style: String, room: Vector2) -> Dictionary:
	for each: String in [style, SMALL]:
		var found := lines_for(words, each, room)
		if found.by > 0:
			return found
	return lines_for(words, style, room)


static func lines_for(words: String, style: String, room: Vector2) -> Dictionary:
	var each := words.split(" ", false)
	var best := {"lines": PackedStringArray([words]), "style": style, "by": 0}
	for many in range(1, mini(each.size(), MOST_LINES) + 1):
		for lines: PackedStringArray in _splits(each, many):
			var took := _size_of(lines, style)
			var by := floori(minf(room.x / took.x, room.y / took.y))
			if by > best.by:
				best = {"lines": lines, "style": style, "by": by}
	return best


# Every way to put words on this many lines, in order.
static func _splits(each: PackedStringArray, many: int) -> Array:
	if many == 1:
		return [PackedStringArray([" ".join(each)])]
	var out := []
	for first in range(1, each.size() - many + 2):
		for rest: PackedStringArray in _splits(each.slice(first), many - 1):
			out.append(PackedStringArray([" ".join(each.slice(0, first))]) + rest)
	return out


static func _size_of(lines: PackedStringArray, style: String) -> Vector2:
	var out := Vector2(1.0, LINE_GAP * (lines.size() - 1))
	for line in lines:
		var rows := rows_of(line, style)
		out = Vector2(maxf(out.x, rows[0].length() if not rows.is_empty() else 1), out.y + maxi(rows.size(), 1))
	return out


# The words painted, each line in the middle, in these letters. style is whose colors it has, and ink is for all of it instead.
static func picture(lines: PackedStringArray, letters: String, style := letters, ink: Variant = null) -> Image:
	var all := Vector2i(_size_of(lines, letters))
	var image := Image.create_empty(all.x, all.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(Paint.CHINA, 0.0))
	var top := 0
	for line in lines:
		var rows := rows_of(line, letters)
		var left: int = (all.x - (rows[0].length() if not rows.is_empty() else 0)) / 2
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "#":
					image.set_pixel(left + x, top + y, ink if ink != null else _ink(style, x, y, rows.size()))
		top += maxi(rows.size(), 1) + LINE_GAP
	return image


static func _ink(style: String, x: int, y: int, high: int) -> Color:
	match style:
		"sunset":
			return Wordmark.shade(SUNSET, float(y) / maxi(high - 1, 1), x, y)
		"roadhouse":
			return RED
	return INK
