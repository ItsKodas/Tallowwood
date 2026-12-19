extends RefCounted

# The fryer's new things each have a picture.

const NEW := ["potatoes", "seed_potatoes", "cut_chips", "wings", "burnt_food", "fryer", "hotbox"]


func test_every_new_thing_has_a_picture(t):
	var names: Array = NEW.duplicate()
	for item in Things.STORABLE:
		if item in NEW and item not in names:
			names.append(item)
	names.append_array(Dishes.ALL)
	for name in names:
		t.ok(IconPictures.PICTURES.has(name), "%s is drawn" % name)
		if not IconPictures.PICTURES.has(name):
			continue
		var rows: PackedStringArray = IconPictures.PICTURES[name].strip_edges().split("\n")
		t.eq(rows.size(), IconPictures.SIZE, "%s is eleven rows" % name)
		for row in rows:
			t.eq(row.length(), IconPictures.SIZE, "%s rows are eleven wide" % name)
			for letter in row:
				t.ok(letter == "." or IconPictures.COLORS.has(letter), "%s: %s is a color" % [name, letter])
		var image := Icons.texture(name).get_image()
		t.eq(image.get_width(), IconPictures.SIZE + 2, "%s has the edge round it" % name)


func test_the_new_storables_are_all_covered(t):
	for item in ["cut_chips", "wings", "burnt_food", "fryer", "hotbox", "potatoes", "seed_potatoes"]:
		t.ok(item in Things.STORABLE, item)
