extends RefCounted

# A body's parts are shapes shared by everyone built alike, and each person brings only their colours: skin, shirt, pants and
# hair. They must draw exactly as when the colours were part of the shape.

const TOLERANCE := 1.05 / 255.0


# 60 looks between them wearing every colour, every top, hat, hair and beard.
func _looks() -> Array:
	var out := []
	var shirts: Array = PlainLook.PEOPLE.keys()
	for i in 60:
		var look := {}
		for field: String in Looks.CHOICES:
			var choices: Array = shirts if field == "color" else Looks.CHOICES[field]
			look[field] = choices[(i * 7 + field.length() * 3 + i / choices.size()) % choices.size()]
		out.append(look)
	return out


func _covers(looks: Array, t) -> void:
	for field: String in Looks.CHOICES:
		var choices: Array = PlainLook.PEOPLE.keys() if field == "color" else Looks.CHOICES[field]
		for choice in choices:
			t.ok(looks.any(func(look): return look[field] == choice), "the looks wear %s %s" % [field, choice])


# What a part's colour comes out as, from its shared shape and someone's colours.
func _painted(arrays: Array, i: int, palette: Dictionary) -> Color:
	var base: Color = arrays[Mesh.ARRAY_COLOR][i]
	var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][i]
	var uv2: Vector2 = arrays[Mesh.ARRAY_TEX_UV2][i]
	var out := Color(base.r, base.g, base.b, base.a)
	for pair in [[uv.x, palette.skin], [uv.y, palette.shirt], [uv2.x, palette.pants], [uv2.y, palette.hair]]:
		out.r += pair[0] * pair[1].r
		out.g += pair[0] * pair[1].g
		out.b += pair[0] * pair[1].b
	return out


func test_shared_shapes_draw_the_same_colours(t):
	var looks := _looks()
	_covers(looks, t)
	for look: Dictionary in looks:
		var palette := PersonLook.palette(look)
		for part: Dictionary in PersonLook.parts(look):
			var old: Array = part.make.call().mesh(Blocks.people(), part.by).surface_get_arrays(0)
			var now: Array = PersonLook.shape(part).surface_get_arrays(0)
			if old[Mesh.ARRAY_VERTEX] != now[Mesh.ARRAY_VERTEX]:
				t.ok(false, "%s of %s: the shape moved" % [part.name, look])
				return
			for i in old[Mesh.ARRAY_COLOR].size():
				var was: Color = old[Mesh.ARRAY_COLOR][i]
				var is_now := _painted(now, i, palette)
				var apart := maxf(maxf(absf(was.r - is_now.r), absf(was.g - is_now.g)), absf(was.b - is_now.b))
				if apart > TOLERANCE or absf(was.a - is_now.a) > 0.001:
					t.ok(false, "%s of %s, corner %d: %s against %s" % [part.name, look, i, was, is_now])
					return
	t.ok(true, "all the same")


# Every shape anyone could need, each once: 220 chests, 720 heads, 44 halves of arms, 80 of legs and 72 boots, one for each
# side, build of foot, shoe and shoe colour.
func test_every_shape_once(t):
	var every := PersonLook.every_shape()
	t.eq(every.size(), 1136, "")
	var names := {}
	for part: Dictionary in every:
		names[part.name] = true
	t.eq(names.size(), every.size(), "no name twice")
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for i in 300:
		for part: Dictionary in PersonLook.parts(Looks.surprise(["male", "female"][i % 2], luck)):
			if not names.has(part.name):
				t.ok(false, "%s is missing" % part.name)
				return
	t.ok(true, "every look's parts are there")


# Warming goes through the list in order, so the few shapes every body needs come first, and the first heads after.
func test_shapes_everyone_needs_are_warmed_first(t):
	var every := PersonLook.every_shape()
	var kind_of := func(part: Dictionary) -> String: return part.name.trim_prefix(PersonLook.SHAPES).get_slice(" ", 0)
	var last_limb := -1
	var first_body := every.size()
	for i in every.size():
		if kind_of.call(every[i]) in ["arm", "leg", "boot"]:
			last_limb = i
		else:
			first_body = mini(first_body, i)
	t.ok(last_limb < first_body, "every arm, leg and boot before any chest or head: last limb %d, first chest or head %d" % [last_limb, first_body])
	# The plain Male and Female bodies' parts are the first of each kind.
	var names := every.map(func(part): return part.name)
	var first_of := {}
	for i in every.size():
		first_of.get_or_add(kind_of.call(every[i]), i)
	t.eq(first_of.keys().size(), PersonLook.SHAPED_BY.size(), "every kind is warmed")
	var plain := PersonLook.parts(Looks.filled({})) + PersonLook.parts(Looks.filled({"gender": "female"}))
	var how_many := {}
	for part in plain:
		how_many[kind_of.call(part)] = how_many.get(kind_of.call(part), 0) + 1
	for part in plain:
		var at: int = names.find(part.name)
		t.ok(at >= 0 and at < first_of[kind_of.call(part)] + how_many[kind_of.call(part)], "%s is warmed at %d" % [part.name, at])


func test_listing_every_shape_is_quick(t):
	var kept := PersonLook._every
	PersonLook._every = []
	var began := Time.get_ticks_usec()
	var every := PersonLook.every_shape()
	var took := (Time.get_ticks_usec() - began) / 1000.0
	t.ok(took < 50.0, "%.1f ms" % took)
	# Warming counts through the list, so it goes back as it was, in the same order.
	t.eq(every.map(func(part): return part.name), kept.map(func(part): return part.name) if not kept.is_empty() else every.map(func(part): return part.name), "")
	PersonLook._every = kept if not kept.is_empty() else every


func test_shapes_ignore_colours(t):
	var one := {"gender": "female", "skin": "sand", "hair": "long", "hair_color": "red", "beard": "none", "hat": "straw", "top": "flannel", "color": "green", "pants": "overalls", "pants_color": "navy"}
	var other := one.merged({"skin": "deep", "hair_color": "grey", "color": "sage", "pants_color": "khaki"}, true)
	var a := PersonLook.body(one)
	var b := PersonLook.body(other)
	t.ok(a.chest == b.chest and a.head == b.head, "the same chest and head")
	t.ok(a.arms[0] == b.arms[0] and a.arms[1] == b.arms[1], "the same arms")
	for i in 2:
		for j in 3:
			t.ok(a.legs[i][j] == b.legs[i][j], "the same legs")
	t.ok(PersonLook.palette(one) != PersonLook.palette(other), "different colours")


func _shapes_kept() -> int:
	return Blocks.kept.keys().filter(func(name): return name.begins_with(PersonLook.SHAPES)).size()


func test_warm_finishes(t):
	var calls := 0
	while not PersonLook.warm(4000):
		calls += 1
		if calls > PersonLook.every_shape().size():
			break
	t.ok(calls <= PersonLook.every_shape().size(), "%d calls" % calls)
	t.eq(_shapes_kept(), PersonLook.every_shape().size(), "every shape made")


func test_shapes_stop_growing(t):
	var full := PersonLook.every_shape().size()
	var kinds: Array = Kinds.ALL.keys()
	for id in range(1, 301):
		var look := Kinds.look_of(id, kinds[id % kinds.size()])
		PersonLook.body(look)
		if _shapes_kept() > full:
			t.ok(false, "%d shapes" % _shapes_kept())
			return
	while not PersonLook.warm(4000):
		pass
	var made := _shapes_kept()
	for id in range(301, 601):
		PersonLook.body(Kinds.look_of(id, kinds[id % kinds.size()]))
	t.eq(_shapes_kept(), made, "no more once warm")
	t.eq(made, full, "")


func test_make_one_makes_one(t):
	var look := {"gender": "male", "skin": "sand", "hair": "bun", "hair_color": "pink", "beard": "full", "hat": "beanie", "top": "hivis", "color": "rose", "pants": "track", "pants_color": "olive"}
	for part: Dictionary in PersonLook.parts(look):
		Blocks.kept.erase(part.name)
	t.ok(not PersonLook.is_ready(look), "")
	var made := 0
	while not PersonLook.is_ready(look) and made < 20:
		var before := _shapes_kept()
		PersonLook.make_one(look)
		t.eq(_shapes_kept(), before + 1, "one at a time")
		made += 1
	t.eq(made, PersonLook.parts(look).size(), "")


# A friend joining in a look nobody's worn yet shows up once their shapes are made, one a frame, and nobody else waits.
func test_a_new_friend_appears_once_dressed(t):
	var look := {"gender": "female", "skin": "bronze", "hair": "curly", "hair_color": "blonde", "beard": "mustache", "hat": "cap", "top": "singlet", "color": "pink", "pants": "cargo", "pants_color": "charcoal"}
	for part: Dictionary in PersonLook.parts(look):
		Blocks.kept.erase(part.name)
	var was_state := Session.state
	var was_me := Session.me
	Session.state = {"people": {"Kit": {"here": true, "look": look, "at": Vector2(20.5, 5.5), "facing": 0.0, "asleep": false}}, "builds": {}, "hour": 12.0}
	Session.me = "Me"
	var folks := Folks.new()
	folks.change("Kit")
	t.ok(folks.person_of("Kit") == null, "not seen yet")
	var frames := 0
	while folks.person_of("Kit") == null and frames < 30:
		var before := PersonLook.made
		folks.step(1.0 / 60.0)
		t.ok(PersonLook.made - before <= 1, "one shape a frame")
		frames += 1
	t.ok(folks.person_of("Kit") != null, "there after %d frames" % frames)
	t.ok(frames <= PersonLook.parts(look).size() + 1, "%d frames" % frames)
	folks.free()
	Session.state = was_state
	Session.me = was_me


# Out of the loading screen, warming waits a frame after anyone else had to make a shape, so two never land in one frame.
func test_warming_steps_aside(t):
	Blocks.kept.erase(PersonLook.WARMING)
	var look := {"gender": "male", "skin": "ivory", "hair": "none", "hair_color": "grey", "beard": "stubble", "hat": "bucket", "top": "work", "color": "red", "pants": "shorts", "pants_color": "brown"}
	var parts := PersonLook.parts(look)
	for part: Dictionary in parts:
		Blocks.kept.erase(part.name)
	PersonLook.keep_warm(false)
	var before := PersonLook.made
	PersonLook.make_one(look)
	PersonLook.keep_warm(false)
	t.eq(PersonLook.made, before + 1, "nothing warmed the frame after someone made one")
	PersonLook.keep_warm(false)
	t.ok(PersonLook.made > before + 1, "and then it carries on")
	before = PersonLook.made
	PersonLook.make_one(look)
	PersonLook.keep_warm(true)
	t.ok(PersonLook.made > before + 1, "behind the loading screen it doesn't wait")


# Leaving a game forgets every shape, and warming starts again for the next.
func test_warming_starts_again_after_a_game(t):
	while not PersonLook.warm(100000):
		pass
	Blocks.kept.clear()
	t.ok(not PersonLook.warm(1), "not warm any more")
	while not PersonLook.warm(100000):
		pass
	t.eq(Blocks.kept.keys().filter(func(name): return name.begins_with(PersonLook.SHAPES)).size(), PersonLook.every_shape().size(), "")
