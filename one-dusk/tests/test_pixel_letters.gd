# The game's own letters.


func test_every_letter_is_drawn_whole(t):
	for set_of in PixelFont.DRAWN:
		for row in set_of[1].strip_edges().split("\n"):
			t.eq(row.split(" ").size(), set_of[0].length(), "%s: %s" % [set_of[0], row])
	var letters := PixelFont._letters()
	for letter in letters:
		for row in letters[letter]:
			t.eq(row.length(), letters[letter][0].length(), "%s: as wide all the way down" % letter)
	for mark in PixelFont.MARKS:
		t.eq(mark[1].length(), mark[2].length(), "%s" % mark[2])

# Otherwise the line is taller and in another style.
func test_names_with_marks_are_pixel_letters(t):
	for pair in [["Zoë", "Zoe"], ["José", "Jose"], ["Chloë", "Chloe"], ["Åsa", "Asa"], ["François", "Francois"]]:
		t.eq(Brush.words_size(pair[0]), Brush.words_size(pair[1]), pair[0])
