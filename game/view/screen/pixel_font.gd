class_name PixelFont
extends RefCounted

# The game's own letters, drawn dot by dot. At font size DOTS one dot is one unit, so at DOTS times a chunky pixel every
# dot is as big as one in the icons. Letters that aren't here come from the plain font.

const DOTS := 10
# Dots over and under the line the letters stand on.
const UP := 9
const DOWN := 2
const TALL := 7
const SPACE := 3
# Each is the letters, then their rows from the top of a capital down.
const DRAWN := [["ABCDEFGHIJKLM", """
.##. ###. .### ###. #### #### .### #..# ### ..## #..# #... #...#
#..# #..# #... #..# #... #... #... #..# .#. ...# #..# #... ##.##
#..# #..# #... #..# #... #... #... #..# .#. ...# #.#. #... #.#.#
#### ###. #... #..# ###. ###. #.## #### .#. ...# ##.. #... #.#.#
#..# #..# #... #..# #... #... #..# #..# .#. ...# #.#. #... #...#
#..# #..# #... #..# #... #... #..# #..# .#. #..# #..# #... #...#
#..# ###. .### ###. #### #... .### #..# ### .##. #..# #### #...#"""], ["NOPQRSTUVWXYZ", """
#..# .##. ###. .##. ###. .### ##### #..# #...# #...# #...# #...# ####
##.# #..# #..# #..# #..# #... ..#.. #..# #...# #...# #...# #...# ...#
##.# #..# #..# #..# #..# #... ..#.. #..# #...# #...# .#.#. .#.#. ..#.
#.## #..# ###. #..# ###. .##. ..#.. #..# #...# #.#.# ..#.. ..#.. .##.
#.## #..# #... #..# #.#. ...# ..#.. #..# .#.#. #.#.# .#.#. ..#.. .#..
#..# #..# #... #.#. #..# ...# ..#.. #..# .#.#. ##.## #...# ..#.. #...
#..# .##. #... .#.# #..# ###. ..#.. .##. ..#.. #...# #...# ..#.. ####"""], ["abcdefghijklm", """
.... #... ... ...# .... .## .... #... # .# #... #. .....
.... #... ... ...# .... .#. .... #... . .. #... #. .....
.##. ###. .## .### .##. ### .### ###. # .# #..# #. ####.
...# #..# #.. #..# #..# .#. #..# #..# # .# #.#. #. #.#.#
.### #..# #.. #..# #### .#. #..# #..# # .# ##.. #. #.#.#
#..# #..# #.. #..# #... .#. #..# #..# # .# #.#. #. #.#.#
.### ###. .## .### .### .#. .### #..# # .# #..# .# #.#.#
.... .... ... .... .... ... ...# .... . .# .... .. .....
.... .... ... .... .... ... .##. .... . #. .... .. ....."""], ["nopqrstuvwxyz", """
.... .... .... .... ... ... ... .... ..... ..... .... .... ....
.... .... .... .... ... ... .#. .... ..... ..... .... .... ....
###. .##. ###. .### #.# .## ### #..# #...# #.#.# #..# #..# ####
#..# #..# #..# #..# ##. #.. .#. #..# #...# #.#.# #..# #..# ...#
#..# #..# #..# #..# #.. .#. .#. #..# .#.#. #.#.# .##. #..# .##.
#..# #..# #..# #..# #.. ..# .#. #..# .#.#. #.#.# #..# #..# #...
#..# .##. ###. .### #.. ##. .## .### ..#.. .#.#. #..# .### ####
.... .... #... ...# ... ... ... .... ..... ..... .... ...# ....
.... .... #... ...# ... ... ... .... ..... ..... .... .##. ...."""], ["0123456789", """
.##. .#. .##. ###. #..# #### .##. #### .##. .##.
#..# ##. #..# ...# #..# #... #... ...# #..# #..#
#..# .#. ...# ...# #..# #... #... ...# #..# #..#
#..# .#. ..#. .##. #### ###. ###. ..#. .##. .###
#..# .#. .#.. ...# ...# ...# #..# ..#. #..# ...#
#..# .#. #... ...# ...# ...# #..# .#.. #..# ...#
.##. ### #### ###. ...# ###. .##. .#.. .##. .##."""], [".,!?'\"-_:()+/&", """
. .. # .##. # #.# ... .... . .# #. ... ..# .##..
. .. # #..# # #.# ... .... . #. .# ... ..# #..#.
. .. # ...# . ... ... .... # #. .# .#. ..# #.#..
. .. # ..#. . ... ### .... . #. .# ### .#. .#...
. .. # .#.. . ... ... .... . #. .# .#. .#. #.#.#
. .. . .... . ... ... .... . #. .# ... #.. #..#.
# .# # .#.. . ... ... #### # .# #. ... #.. .##.#
. #. . .... . ... ... .... . .. .. ... ... ....."""], ["$%;*=#@<>", """
..#.. #...# .. ..... ... .#.#. .###. ... ...
.#### #..#. .. #.#.# ... .#.#. #...# ..# #..
#.#.. ...#. .# .###. ### ##### #.### .#. .#.
.###. ..#.. .. ##### ... .#.#. #.#.# #.. ..#
..#.# .#... .. .###. ### ##### #.### .#. .#.
####. .#..# .# #.#.# ... .#.#. #.... ..# #..
..#.. #...# .# ..... ... .#.#. .###. ... ...
..... ..... #. ..... ... ..... ..... ... ..."""], ["“”‘’…", """
.#.# #.#. .# #. .....
#.#. .#.# #. .# .....
#.#. .#.# #. .# .....
.... .... .. .. .....
.... .... .. .. .....
.... .... .. .. .....
.... .... .. .. #.#.#"""]]

# Marks over or under letters, for names. Each is the mark, the plain letters and the same ones wearing it.
const MARKS := [
	[[".#", "#."], "AEIOUYNSZCaeiouynszc", "ÁÉÍÓÚÝŃŚŹĆáéíóúýńśźć"], [["#.", ".#"], "AEIOUaeiou", "ÀÈÌÒÙàèìòù"],
	[[".#.", "#.#"], "AEIOUaeiou", "ÂÊÎÔÛâêîôû"], [["...", "#.#"], "AEIOUYaeiouy", "ÄËÏÖÜŸäëïöüÿ"],
	[[".#.#", "#.#."], "ANOano", "ÃÑÕãñõ"], [["...", "###"], "AEIOUaeiou", "ĀĒĪŌŪāēīōū"], [["#.#", ".#."], "CESZcesz", "ČĚŠŽčěšž"],
	[[".#.", "#.#", ".#."], "AUau", "ÅŮåů"], [[".#", "#."], "Cc", "Çç"],
]
const UNDER_LETTERS := "Çç"
# How many rows there are over a capital for its mark.
const OVER := 3


static func make() -> Font:
	var out := FontFile.new()
	var size := Vector2i(DOTS, 0)
	out.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	out.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	out.fixed_size = DOTS
	out.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	out.set_cache_ascent(0, DOTS, UP)
	out.set_cache_descent(0, DOTS, DOWN)
	var letters := _letters()
	var sheet := Image.create_empty(1024, 32, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(1.0, 1.0, 1.0, 0.0))
	# One empty dot all round each, so none of its neighbor shows.
	var at := Vector2i.ONE
	for letter in letters:
		var rows: Array = letters[letter]
		var over := OVER if rows.size() > UP else 0
		var box := Rect2i(at, Vector2i(rows[0].length(), rows.size()))
		if box.end.x >= sheet.get_width():
			at = Vector2i(1, 16)
			box.position = at
		for y in box.size.y:
			for x in box.size.x:
				if rows[y][x] == "#":
					sheet.set_pixel(box.position.x + x, box.position.y + y, Color.WHITE)
		var code: int = letter.unicode_at(0)
		out.set_glyph_advance(0, DOTS, code, Vector2(box.size.x + 1, 0))
		out.set_glyph_offset(0, size, code, Vector2(0, -TALL - over))
		out.set_glyph_size(0, size, code, box.size)
		out.set_glyph_uv_rect(0, size, code, box)
		out.set_glyph_texture_idx(0, size, code, 0)
		at.x += box.size.x + 2
	out.set_texture_image(0, size, 0, sheet)
	out.set_glyph_advance(0, DOTS, 32, Vector2(SPACE, 0))
	out.fallbacks = [ThemeDB.fallback_font]
	return out


# A line of words in these letters, as rows of "#" and ".", without the empty rows over and under them. A letter that
# isn't drawn here leaves a space.
static func rows_of(words: String) -> Array:
	var letters := _letters()
	# From the top of a mark over a capital to the bottom of a tail.
	var tall := OVER + UP
	var rows := []
	rows.resize(tall)
	rows.fill("")
	for i in words.length():
		var letter: Array = letters.get(words[i], [])
		if i > 0:
			rows = rows.map(func(row): return row + ".")
		if letter.is_empty():
			rows = rows.map(func(row): return row + ".".repeat(SPACE))
			continue
		var over := OVER if letter.size() > UP else 0
		for y in tall:
			var at: int = y - OVER + over
			rows[y] += letter[at] if at >= 0 and at < letter.size() else ".".repeat(letter[0].length())
	while not rows.is_empty() and not rows[0].contains("#"):
		rows.pop_front()
	while not rows.is_empty() and not rows[-1].contains("#"):
		rows.pop_back()
	return rows


# {letter: its rows}. Those with a mark have OVER more rows on top.
static func _letters() -> Dictionary:
	var out := {}
	for set_of in DRAWN:
		var rows: Array = Array(set_of[1].strip_edges().split("\n")).map(func(row): return row.split(" "))
		for i in set_of[0].length():
			out[set_of[0][i]] = rows.map(func(row): return row[i])
	for mark in MARKS:
		for i in mark[1].length():
			out[mark[2][i]] = _marked(out[mark[1][i]], mark[0], mark[1][i], UNDER_LETTERS.contains(mark[2][i]))
	return out


static func _marked(letter: Array, mark: Array, plain: String, is_under: bool) -> Array:
	var wide := maxi(letter[0].length(), mark[0].length())
	var rows := letter.duplicate()
	while rows.size() < UP:
		rows.append("")
	for i in OVER:
		rows.push_front("")
	# An i loses its dot.
	if plain == "i":
		rows[OVER] = ""
	rows = rows.map(func(row): return _in_the_middle(row, wide))
	# Small letters start two rows lower, so their marks can too.
	var top := OVER + TALL if is_under else 0 if plain == plain.to_upper() else OVER - 1
	for i in mark.size():
		rows[top + i] = _in_the_middle(mark[i], wide)
	return rows


static func _in_the_middle(row: String, wide: int) -> String:
	var left := (wide - row.length()) / 2
	return ".".repeat(left) + row + ".".repeat(wide - row.length() - left)
