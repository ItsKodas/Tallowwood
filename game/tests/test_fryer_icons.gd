extends RefCounted

# Every item and dish has a picture, and the fryer's new things are in storage.

const NEW := ["potatoes", "seed_potatoes", "cut_chips", "wings", "burnt_food", "fryer", "hotbox"]


func test_every_new_thing_has_a_picture(t):
	var names: Array = Things.ITEMS.keys()
	names.append_array(Dishes.ALL)
	for item in NEW:
		t.ok(item in Things.STORABLE, "%s can be stored" % item)
		if item not in names:
			names.append(item)
	for item in names:
		# Pastries and thunder eggs share a picture for each shape, painted in their own colours (see Icons.texture).
		var egg := ThunderEggs.about(item)
		var name: String = "pastry_" + Pastries.parts_of(item).shape if Pastries.is_pastry(item) else item if egg.is_empty() else "egg_pair" if egg.is_pair else "egg_half"
		t.eq(Icons.texture(item).get_image().get_width(), IconPictures.SIZE + 2, "%s has the edge round it" % item)
		t.ok(IconPictures.PICTURES.has(name), "%s is drawn" % name)
		if not IconPictures.PICTURES.has(name):
			continue
		var rows: PackedStringArray = IconPictures.PICTURES[name].strip_edges().split("\n")
		t.eq(rows.size(), IconPictures.SIZE, "%s is eleven rows" % name)
		for row in rows:
			t.eq(row.length(), IconPictures.SIZE, "%s rows are eleven wide" % name)
			for letter in row:
				# The digits, and an egg's w, are what's painted.
				t.ok(letter == "." or IconPictures.COLORS.has(letter) or name != item and letter in ["1", "2", "3"], "%s: %s is a color" % [name, letter])
