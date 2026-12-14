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
. #. . .... . ... ... .... . .. .. ... ... ....."""]]


static func make() -> Font:
	var out := FontFile.new()
	var size := Vector2i(DOTS, 0)
	out.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	out.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	out.fixed_size = DOTS
	out.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	out.set_cache_ascent(0, DOTS, UP)
	out.set_cache_descent(0, DOTS, DOWN)
	var sheet := Image.create_empty(512, 16, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(1.0, 1.0, 1.0, 0.0))
	# One empty dot all round each, so none of its neighbor shows.
	var x := 1
	for set_of in DRAWN:
		var rows: Array = Array(set_of[1].strip_edges().split("\n")).map(func(row): return row.split(" "))
		for i in set_of[0].length():
			var box := Rect2i(x, 1, rows[0][i].length(), rows.size())
			for y in box.size.y:
				for across in box.size.x:
					if rows[y][i][across] == "#":
						sheet.set_pixel(x + across, 1 + y, Color.WHITE)
			var letter: int = set_of[0].unicode_at(i)
			out.set_glyph_advance(0, DOTS, letter, Vector2(box.size.x + 1, 0))
			out.set_glyph_offset(0, size, letter, Vector2(0, -TALL))
			out.set_glyph_size(0, size, letter, box.size)
			out.set_glyph_uv_rect(0, size, letter, box)
			out.set_glyph_texture_idx(0, size, letter, 0)
			x += box.size.x + 2
	out.set_texture_image(0, size, 0, sheet)
	out.set_glyph_advance(0, DOTS, 32, Vector2(SPACE, 0))
	out.fallbacks = [ThemeDB.fallback_font]
	return out
