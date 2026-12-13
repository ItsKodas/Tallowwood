# Characters that show as nothing: blank braille, old separators, variation selectors and tags.
var UNSEEN := "".join([0x2800, 0x180E, 0x061C, 0xFE00, 0xFE0F, 0xE0000, 0xE0020, 0xE007F].map(func(code): return char(code)))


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
		t.eq(Looks.clean(look).keys(), ["name", "color", "hat", "pronoun"], "%s" % [look])

func test_second_sam_gets_a_number(t):
	t.eq(Looks.unused_name("Sam", []), "Sam", "first")
	t.eq(Looks.unused_name("Sam", ["Sam"]), "Sam 2", "second")
	t.eq(Looks.unused_name("Sam", ["Sam", "Sam 2"]), "Sam 3", "third")
	t.eq(Looks.unused_name("sam", ["Sam"]), "sam 2", "capitals don't tell people apart")
	t.eq(Looks.unused_name("Sam 2", ["Sam", "Sam 2"]), "Sam 2 2", "typed a number")
	t.eq(Looks.unused_name("Abcdefghijklmnop", ["Abcdefghijklmnop"]), "Abcdefghijklmn 2", "still 16 letters")
