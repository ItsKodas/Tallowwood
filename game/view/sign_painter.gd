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
const TALL_ONES := ["tall", "roadhouse", NARROW_TALL]
# As an old roadhouse has it.
const RED := Color("c4432b")
const INK := Color("3b2f3f")
# From lamplight orange to dusk red, dithered as the game's name on the title is.
const SUNSET := [Color("e8662c"), Color("c4432b"), Color("7a2b3a")]
# The game's own thin capitals, for a name that won't go on in the style picked.
const SMALL := "small"
const SMALL_TALL := "small tall"
# The thick letters a dot narrower, for a name that's only just too long.
const NARROW := "narrow"
const NARROW_TALL := "narrow tall"
# What each style is in when it doesn't fit as it is, the best first.
const THINNER := {"tall": [NARROW_TALL, SMALL_TALL], "roadhouse": [NARROW_TALL, SMALL_TALL], "neat": []}
# Letters written as two, or as a plain one.
const SPELT := {"ß": "ss", "æ": "ae", "Æ": "AE", "ø": "o", "Ø": "O", "œ": "oe", "Œ": "OE"}

static var _thick := {}


# Words as rows, on one line, and as tall as the letters need.
static func rows_of(words: String, style: String) -> Array:
	for letter: String in SPELT:
		words = words.replace(letter, SPELT[letter])
	if style in ["neat", SMALL, SMALL_TALL]:
		var thin := PixelFont.rows_of(words if style == "neat" else words.to_upper())
		return thin if style != SMALL_TALL else _taller(thin)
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
	if style in [NARROW, NARROW_TALL]:
		letter = _narrower(letter)
	if style in TALL_ONES:
		letter = _taller(letter)
	var out := []
	for y in OVER:
		out.append(PixelFont._in_the_middle(over[y] if y < over.size() else "", letter[0].length()))
	return out + letter


# A dot narrower, for the wide ones: without the column that thins the fewest strokes, the nearest the middle.
static func _narrower(rows: Array) -> Array:
	var wide: int = rows[0].length()
	if wide < 6:
		return rows
	var best := 0
	var least := INF
	for x in range(1, wide - 1):
		var cost := absf(x - (wide - 1) / 2.0) / wide
		for row: String in rows:
			# Two dots of a stroke, one of them in this column.
			if row[x] == "#" and (row[x - 1] == "#") != (row[x + 1] == "#"):
				var other := x - 2 if row[x - 1] == "#" else x + 2
				if other < 0 or other >= wide or row[other] != "#":
					cost += 1.0
		if cost < least:
			best = x
			least = cost
	return rows.map(func(row: String) -> String: return row.left(best) + row.substr(best + 1))


static func _taller(rows: Array) -> Array:
	var out := []
	for y in rows.size():
		out.append(rows[y])
		if y in TWICE:
			out.append(rows[y])
	return out


# Whether any of it can be drawn at all.
static func can_write(words: String) -> bool:
	return rows_of(words, "bold").any(func(row: String) -> bool: return row.contains("#"))


# The words as big as they'll go in this many of the screen's dots, over as many lines as that takes: {lines, style, by}, by how
# many dots each of theirs is across. They're whole, so no strokes go missing. A style too wide to go in at all, from far out
# or in a long word, is in narrower or thin letters instead (THINNER), and only when even those are too big is by less than 1.
static func fit(words: String, style: String, room: Vector2) -> Dictionary:
	var out := {}
	for each: String in [style] + THINNER.get(style, [NARROW, SMALL]):
		out = lines_for(words, each, room)
		if out.by >= 1.0:
			break
	return out


static func lines_for(words: String, style: String, room: Vector2) -> Dictionary:
	var each := words.split(" ", false)
	if each.is_empty():
		each = PackedStringArray([" "])
	# Each word's only drawn once, as there can be a lot of ways to split them.
	var sizes := []
	for word in each:
		var rows := rows_of(word, style)
		sizes.append(Vector2i(rows[0].length() if not rows.is_empty() else 1, maxi(rows.size(), 1)))
	var between: int = rows_of("I I", style)[0].length() - rows_of("I", style)[0].length() * 2
	var best := {"lines": PackedStringArray([" ".join(each)]), "style": style, "by": 0.0}
	for many in range(1, mini(each.size(), MOST_LINES) + 1):
		for ends: Array in _splits(each.size(), many):
			var took := Vector2(1.0, LINE_GAP * (many - 1))
			var from := 0
			for to: int in ends:
				var line := Vector2i(between * (to - from - 1), 0)
				for i in range(from, to):
					line = Vector2i(line.x + sizes[i].x, maxi(line.y, sizes[i].y))
				took = Vector2(maxf(took.x, line.x), took.y + line.y)
				from = to
			var by := minf(room.x / took.x, room.y / took.y)
			if by >= 1.0:
				by = floorf(by)
			if by > best.by:
				var lines := PackedStringArray()
				from = 0
				for to: int in ends:
					lines.append(" ".join(each.slice(from, to)))
					from = to
				best = {"lines": lines, "style": style, "by": by}
	return best


# Every way to put this many words on this many lines: [[where each line ends], ...].
static func _splits(words: int, many: int, from := 0) -> Array:
	if many == 1:
		return [[words]]
	var out := []
	for end in range(from + 1, words - many + 2):
		for rest: Array in _splits(words, many - 1, end):
			out.append([end] + rest)
	return out


static func _size_of(lines: PackedStringArray, style: String) -> Vector2i:
	var out := Vector2i(1, LINE_GAP * (lines.size() - 1))
	for line in lines:
		var rows := rows_of(line, style)
		out = Vector2i(maxi(out.x, rows[0].length() if not rows.is_empty() else 1), out.y + maxi(rows.size(), 1))
	return out


# The words painted, each line in the middle, in these letters. style is whose colors it has, and ink is for all of it instead.
static func picture(lines: PackedStringArray, letters: String, style := letters, ink: Variant = null) -> Image:
	var all := _size_of(lines, letters)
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
