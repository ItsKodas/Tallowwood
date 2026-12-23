extends RefCounted

# What people can look like. Anyone made before there were more choices looks just as they did.

const OLD_FIELDS := ["gender", "skin", "hair", "hair_color", "beard", "hat", "top", "color", "pants", "pants_color"]
const NEW_FIELDS := ["build", "height", "eyes", "nose", "mouth", "glasses", "shoes", "shoe_color"]
# The lists as they were before.
const TODAY := {
	"gender": ["male", "female"],
	"skin": ["sand", "ivory", "honey", "bronze", "brown", "deep"],
	"hair": ["short", "none", "buzz", "curly", "ponytail", "long", "bun"],
	"hair_color": ["brown", "black", "dark_brown", "red", "blonde", "grey", "pink"],
	"beard": ["none", "stubble", "mustache", "full"],
	"hat": ["none", "cap", "beanie", "bucket", "straw"],
	"top": ["work", "tee", "singlet", "flannel", "hivis", "hoodie"],
	"color": ["red", "orange", "yellow", "green", "blue", "purple", "pink", "white"],
	"pants": ["jeans", "shorts", "cargo", "track", "overalls"],
	"pants_color": ["navy", "blue", "khaki", "olive", "brown", "charcoal"],
}
# Strangers as they looked before, recorded from the build before this one.
const PINNED_LOOKS := {
	1: {"beard": "none", "color": "orange", "gender": "female", "hair": "long", "hair_color": "black", "hat": "straw", "pants": "shorts", "pants_color": "charcoal", "skin": "sand", "top": "tee"},
	2: {"beard": "stubble", "color": "yellow", "gender": "male", "hair": "long", "hair_color": "red", "hat": "bucket", "pants": "jeans", "pants_color": "navy", "skin": "bronze", "top": "hivis"},
	77: {"beard": "none", "color": "white", "gender": "female", "hair": "none", "hair_color": "pink", "hat": "none", "pants": "cargo", "pants_color": "navy", "skin": "sand", "top": "flannel"},
	500: {"beard": "none", "color": "orange", "gender": "male", "hair": "bun", "hair_color": "dark_brown", "hat": "none", "pants": "cargo", "pants_color": "blue", "skin": "honey", "top": "work"},
	501: {"beard": "none", "color": "green", "gender": "female", "hair": "buzz", "hair_color": "pink", "hat": "beanie", "pants": "cargo", "pants_color": "brown", "skin": "deep", "top": "hoodie"},
	123457: {"beard": "none", "color": "white", "gender": "female", "hair": "bun", "hair_color": "blonde", "hat": "bucket", "pants": "track", "pants_color": "khaki", "skin": "sand", "top": "flannel"},
	1499999: {"beard": "full", "color": "purple", "gender": "male", "hair": "buzz", "hair_color": "red", "hat": "cap", "pants": "track", "pants_color": "olive", "skin": "honey", "top": "tee"},
}
const FOLDER := "user://test_looks/"


func _old_look() -> Dictionary:
	return {"gender": "female", "skin": "brown", "hair": "bun", "hair_color": "red", "beard": "none", "hat": "straw", "top": "flannel",
		"color": "green", "pants": "cargo", "pants_color": "olive"}


func _first_of_new(look: Dictionary) -> bool:
	return NEW_FIELDS.all(func(field): return look.get(field) == Looks.CHOICES[field][0])


func test_new_fields_come_last(t):
	t.eq(Looks.CHOICES.keys().slice(-NEW_FIELDS.size()), NEW_FIELDS, "")
	t.eq(Looks.CHOICES.keys().slice(0, 10), OLD_FIELDS, "")
	for field: String in TODAY:
		t.eq(Looks.CHOICES[field].slice(0, TODAY[field].size()), TODAY[field], field)


func test_old_characters_look_the_same(t):
	var look := Looks.clean(_old_look())
	t.ok(_first_of_new(look), "the new choices are the first ones")
	for field: String in OLD_FIELDS:
		t.eq(look[field], _old_look()[field], field)


func test_filled_keeps_soft_shades(t):
	var look := _old_look()
	look.color = "sage"
	var filled := Looks.filled(look)
	t.eq(filled.color, "sage", "")
	t.ok(_first_of_new(filled), "")
	var whole := Looks.clean(_old_look())
	t.ok(is_same(Looks.filled(whole), whole), "a whole look comes back as it is")


func test_old_looks_never_change(t):
	for id: int in PINNED_LOOKS:
		var look := RestTalk.look_of(id)
		for field: String in OLD_FIELDS:
			t.eq(look[field], PINNED_LOOKS[id][field], "id %d %s" % [id, field])
		t.ok(_first_of_new(look), "id %d" % id)


func test_an_old_character_keeps_todays_look(t):
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := ConfigFile.new()
	for field: String in OLD_FIELDS:
		file.set_value(Remembered.PART, field, _old_look()[field])
	file.set_value(Remembered.PART, "name", "Koda")
	file.save(FOLDER + Remembered.FILE)
	for i in 20:
		var look: Dictionary = Remembered.read(FOLDER).look
		t.ok(_first_of_new(look), "read %d" % i)
		t.eq(look.hat, "straw", "")
		t.eq(look.gender, _old_look().gender, "")
	DirAccess.remove_absolute(FOLDER + Remembered.FILE)
	DirAccess.remove_absolute(FOLDER)


func test_body_and_clothes_split_every_choice(t):
	var both: Array = Looks.BODY + Looks.CLOTHES
	var sorted_both := both.duplicate()
	sorted_both.sort()
	var keys: Array = Looks.CHOICES.keys()
	keys.sort()
	t.eq(sorted_both, keys, "every choice is body or clothes")
	t.ok(Looks.BODY.all(func(field): return not Looks.CLOTHES.has(field)), "no field in both")


func test_remembered_keeps_the_old_look(t):
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := ConfigFile.new()
	for field: String in OLD_FIELDS:
		file.set_value(Remembered.PART, field, _old_look()[field])
	file.set_value(Remembered.PART, "name", "Koda")
	file.set_value(Remembered.PART, "hair", "bun")
	file.save(FOLDER + Remembered.FILE)
	Remembered.save(FOLDER, "203.0.113.5:30000", "pies", "30001")
	var back := Remembered.read(FOLDER)
	t.eq(back.look.name, "Koda", "name")
	t.eq(back.look.hair, "bun", "hair")
	t.eq([back.address, back.password, back.port], ["203.0.113.5:30000", "pies", "30001"], "way in")
	DirAccess.remove_absolute(FOLDER + Remembered.FILE)
	DirAccess.remove_absolute(FOLDER)


func test_new_tokens_are_tokens(t):
	var a := Saves.new_token()
	t.ok(Saves.is_token(a), "is a token")
	t.ok(a != Saves.new_token(), "two differ")


# The connection test and builds before 13 kept a colour and what to call me, but no Male or Female.
func test_an_early_character_keeps_she(t):
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := ConfigFile.new()
	file.set_value(Remembered.PART, "name", "Jo")
	file.set_value(Remembered.PART, "color", "green")
	file.set_value(Remembered.PART, "pronoun", "she")
	file.save(FOLDER + Remembered.FILE)
	for i in 10:
		var look: Dictionary = Remembered.read(FOLDER).look
		t.eq(look.gender, "female", "read %d" % i)
		t.eq(look.color, "green", "")
		t.ok(_first_of_new(look), "")
	DirAccess.remove_absolute(FOLDER + Remembered.FILE)
	DirAccess.remove_absolute(FOLDER)


# A kept Male or Female wins over what an early build called me; with neither, it's the same every time.
func test_a_kept_gender_wins_and_none_stays_put(t):
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := ConfigFile.new()
	file.set_value(Remembered.PART, "color", "green")
	file.set_value(Remembered.PART, "gender", "male")
	file.set_value(Remembered.PART, "pronoun", "she")
	file.save(FOLDER + Remembered.FILE)
	t.eq(Remembered.read(FOLDER).look.gender, "male", "kept gender")
	file = ConfigFile.new()
	file.set_value(Remembered.PART, "color", "green")
	file.save(FOLDER + Remembered.FILE)
	var genders := {}
	for i in 30:
		genders[Remembered.read(FOLDER).look.gender] = true
	t.eq(genders.keys(), [Looks.CHOICES.gender[0]], "neither: the first, every time")
	DirAccess.remove_absolute(FOLDER + Remembered.FILE)
	DirAccess.remove_absolute(FOLDER)


func test_a_first_character_is_a_surprise(t):
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var different := 0
	for i in 50:
		if not _first_of_new(Remembered.read(FOLDER).look):
			different += 1
	t.ok(different > 0, "%d of 50 had something new" % different)
	DirAccess.remove_absolute(FOLDER)


func test_surprise_follows_its_luck(t):
	for n in 200:
		var one := RandomNumberGenerator.new()
		one.seed = n
		var two := RandomNumberGenerator.new()
		two.seed = n
		seed(n * 31 + 1)
		var first := Looks.surprise("male" if n % 2 == 0 else "female", one)
		seed(n * 77 + 5)
		var second := Looks.surprise("male" if n % 2 == 0 else "female", two)
		if first != second:
			t.ok(false, "seed %d" % n)
			return
	var luck := RandomNumberGenerator.new()
	luck.seed = 4242
	var counts := {}
	var bearded_women := 0
	for i in 4000:
		var look := Looks.surprise("male" if i % 2 == 0 else "female", luck)
		for field: String in Looks.CHOICES:
			var key := "%s %s" % [field, look[field]]
			counts[key] = counts.get(key, 0) + 1
		if look.gender == "female" and look.beard != "none":
			bearded_women += 1
	var share := func(key: String) -> float: return counts.get(key, 0) / 4000.0
	t.ok(share.call("glasses none") >= 0.7 and share.call("glasses none") <= 0.8, "glasses none %.2f" % share.call("glasses none"))
	t.ok(share.call("build larger") >= 0.25 and share.call("build larger") <= 0.35, "larger %.2f" % share.call("build larger"))
	for height: String in Looks.CHOICES.height:
		var many: float = share.call("height " + height)
		t.ok(many >= 0.28 and many <= 0.39, "%s %.2f" % [height, many])
	t.ok(share.call("hat none") >= 0.45 and share.call("hat none") <= 0.55, "hat none %.2f" % share.call("hat none"))
	for field: String in Looks.CHOICES:
		for choice: String in Looks.CHOICES[field]:
			t.ok(counts.has("%s %s" % [field, choice]), "%s %s turns up" % [field, choice])
	t.eq(bearded_women, 0, "no woman is given a beard")


func test_fluoro_stands_apart(t):
	var fluoro: Color = PlainLook.PEOPLE.fluoro
	for color: String in Looks.CHOICES.color:
		var ours: Color = PlainLook.PEOPLE[color]
		var apart := Vector3(fluoro.r - ours.r, fluoro.g - ours.g, fluoro.b - ours.b).length()
		t.ok(apart >= 0.3, "%.2f from %s" % [apart, color])
