extends "kit.gd"
func go(t):
	tree = t
	for w in ["TALLOW", "WOOD"]:
		Wordmark.picture(w, TitleSign.CELL).save_png(OUT + "steam_word_" + w + ".png")
	tree.quit()
