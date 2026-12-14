# Characters that show as nothing: blank braille, joiners, old separators, music and shorthand controls,
# variation selectors and tags.
const UNSEEN_CODES := [
	0x034F, 0x061C, 0x17B4, 0x17B5, 0x180B, 0x180E, 0x180F, 0x2800, 0xFE00, 0xFE0F, 0xFFF0, 0xFFF9, 0xFFFB,
	0x1BCA0, 0x1BCA3, 0x1D173, 0x1D17A, 0xE0000, 0xE0020, 0xE007F, 0xE0080, 0xE0100, 0xE01EF, 0xE0FFF,
]
var UNSEEN := "".join(UNSEEN_CODES.map(func(code): return char(code)))


func name_of(typed: Variant) -> String:
	return Looks.clean({"name": typed}).name

func test_names_are_tidied(t):
	t.eq(name_of("  Sam  "), "Sam", "spaces around")
	t.eq(name_of("Sa\n\tm" + char(7) + char(0x202E)), "Sam", "control characters")
	t.eq(name_of("Abcdefghijklmnopqrst"), "Abcdefghijklmnop", "16 letters")
	t.eq(name_of("Abcdefghijklmno pq"), "Abcdefghijklmno", "no space left at the end")
	t.eq(name_of("Zoë 🌱"), "Zoë 🌱", "other alphabets and pictures stay")

func test_unseen_characters_cannot_tell_two_sams_apart(t):
	t.eq(name_of("S" + UNSEEN + "am" + UNSEEN), "Sam", "stripped inside a name")
	for code in UNSEEN_CODES:
		t.eq(name_of(char(code)), Looks.NO_NAME, "only U+%X" % code)
		t.eq(Looks.unused_name(name_of("Sam" + char(code)), ["Sam"]), "Sam 2", "Sam and U+%X" % code)

func test_nobody_is_nameless(t):
	for typed in ["", "   ", "\n", char(0x200B), char(0xA0) + char(0x3000), UNSEEN, null, 7, ["Sam"], {}]:
		t.eq(name_of(typed), Looks.NO_NAME, "typed %s" % [typed])

func test_only_known_choices(t):
	for field in Looks.CHOICES:
		for choice in Looks.CHOICES[field]:
			t.eq(Looks.clean({field: choice})[field], choice, field)
		for nonsense in ["tartan", "", null, 4, [], {}]:
			t.eq(Looks.clean({field: nonsense})[field], Looks.CHOICES[field][0], "%s %s" % [field, nonsense])

func test_a_clean_look_has_every_field_and_nothing_else(t):
	for look in [{}, null, 5, {"name": "Sam", "token": "secret", "size": 90}, {1: 2}]:
		t.eq(Looks.clean(look).keys(), ["name"] + Looks.CHOICES.keys(), "%s" % [look])

func test_second_sam_gets_a_number(t):
	t.eq(Looks.unused_name("Sam", []), "Sam", "first")
	t.eq(Looks.unused_name("Sam", ["Sam"]), "Sam 2", "second")
	t.eq(Looks.unused_name("Sam", ["Sam", "Sam 2"]), "Sam 3", "third")
	t.eq(Looks.unused_name("sam", ["Sam"]), "sam 2", "capitals don't tell people apart")
	t.eq(Looks.unused_name("Sam 2", ["Sam", "Sam 2"]), "Sam 2 2", "typed a number")
	t.eq(Looks.unused_name("Abcdefghijklmnop", ["Abcdefghijklmnop"]), "Abcdefghijklmn 2", "still 16 letters")

# The first few are the easiest to tell apart from across the yard.
func test_a_taken_color_becomes_a_free_one(t):
	t.eq(Looks.free_color("red", []), "red", "nobody has it")
	t.eq(Looks.free_color("red", ["blue", "green"]), "red", "still nobody")
	var taken := []
	for i in Looks.CHOICES.color.size():
		taken.append(Looks.free_color("red", taken))
	var all := taken.duplicate()
	all.sort()
	var known: Array = Looks.CHOICES.color.duplicate()
	known.sort()
	t.eq(all, known, "each color once")
	t.ok(not "pink" in taken.slice(0, 6) and not "orange" in taken.slice(0, 6), "six reds don't end up in pink or orange")

func test_shirts_look_different(t):
	for one in PlainLook.PEOPLE:
		for other in PlainLook.PEOPLE:
			if one < other:
				var a: Color = PlainLook.PEOPLE[one]
				var b: Color = PlainLook.PEOPLE[other]
				var apart := Vector3(a.r, a.g, a.b).distance_to(Vector3(b.r, b.g, b.b))
				t.ok(apart > 0.25, "%s and %s: %.2f" % [one, other, apart])
	t.ok(PlainLook.PEOPLE.pink.get_luminance() > PlainLook.PEOPLE.red.get_luminance() + 0.35, "pink is much paler than red")
	for color in ["pink", "red"]:
		t.ok(PlainLook.PEOPLE[color].to_html(false) in Palette.COLORS, "%s is in the picture's colors" % color)

func test_every_choice_has_a_color_to_be(t):
	for kind in [["skin", PlainLook.SKINS], ["hair_color", PlainLook.HAIR], ["color", PlainLook.PEOPLE], ["pants_color", PlainLook.PANTS]]:
		for choice in Looks.CHOICES[kind[0]]:
			t.ok(kind[1].has(choice), "%s %s" % [kind[0], choice])

func test_a_surprise_is_always_a_whole_look(t):
	for i in 40:
		for gender in Looks.CHOICES.gender:
			var look := Looks.surprise(gender)
			t.eq([look.gender, Looks.clean(look.merged({"name": "Sam"}))], [gender, {"name": "Sam"}.merged(look)], "known choices")

# Everyone in the yard, up close and from afar, in everything there is.
func test_everything_can_be_worn(t):
	var person := Person.new()
	var figure := Figure.new()
	for field in Looks.CHOICES:
		for choice in Looks.CHOICES[field]:
			for gender in Looks.CHOICES.gender:
				var look := Looks.clean({"gender": gender, field: choice})
				person.wear(look)
				figure.wear(look)
				t.ok(Faces.of(look).get_size() == Vector2.ONE * (IconPictures.SIZE + 2), "%s %s" % [field, choice])
				t.ok(person._torso.mesh.get_surface_count() > 0 and figure._parts.head.mesh.get_surface_count() > 0, "%s %s is there" % [field, choice])
	person.free()
	figure.free()
	Blocks.kept.clear()
	Icons.kept.clear()

func test_hair_stands_out_from_dark_faces(t):
	for skin in PlainLook.SKINS.keys().filter(func(skin): return PlainLook.SKINS[skin].get_luminance() < PlainLook.DARK_FACE):
		for hair_color in PlainLook.HAIR:
			var apart := absf(PlainLook.hair({"skin": skin, "hair_color": hair_color}).get_luminance() - PlainLook.SKINS[skin].get_luminance())
			t.ok(apart > PlainLook.HAIR_STANDS_OUT - 0.01, "%s hair, %s skin: %.2f" % [hair_color, skin, apart])

func test_little_faces_keep_hair_and_skin_apart(t):
	for skin in PlainLook.SKINS.keys().filter(func(skin): return PlainLook.SKINS[skin].get_luminance() < PlainLook.DARK_FACE):
		for hair_color in PlainLook.HAIR:
			var colors := Faces.colors({"skin": skin, "hair_color": hair_color})
			var face: float = colors.t.get_luminance()
			var hair: float = colors.b.get_luminance()
			t.ok(absf(face - hair) > 0.07, "%s hair, %s skin: %.2f" % [hair_color, skin, face - hair])
