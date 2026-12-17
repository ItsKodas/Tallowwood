extends RefCounted

# Bodies, heights, faces and clothes: what each choice does to how someone's drawn.

const FRAME := 1.0 / 60.0


func _look(changes := {}) -> Dictionary:
	return Looks.clean({"gender": "male", "top": "tee", "pants": "jeans"}).merged(changes, true)


func _tree() -> SceneTree:
	return Engine.get_main_loop()


# Standing still where they are, posed a few frames.
func _standing(look: Dictionary) -> Person:
	var one := Person.new()
	_tree().root.add_child(one)
	one.wear(look)
	for i in 3:
		one.stand_at(Vector2(4.0, 4.0), 0.0, FRAME)
	return one


func _width(node: Node3D) -> Vector3:
	var basis := node.global_basis
	return Vector3(basis.x.length(), basis.y.length(), basis.z.length())


func test_build_and_height_add_no_shapes(t):
	var names := func(look: Dictionary) -> Array: return PersonLook.parts(look).map(func(part): return part.name)
	var plain: Array = names.call(_look())
	for build: String in Looks.CHOICES.build:
		for height: String in Looks.CHOICES.height:
			t.eq(names.call(_look({"build": build, "height": height})), plain, "%s %s" % [build, height])


func test_larger_limbs_are_wider(t):
	await _tree().process_frame
	var regular := _standing(_look())
	var larger := _standing(_look({"build": "larger"}))
	var pairs := [[regular._torso, larger._torso, PersonLook.LARGER.torso]]
	for i in 2:
		for part in ["upper", "lower"]:
			pairs.append([regular._arms[i].get(part), larger._arms[i].get(part), PersonLook.LARGER.limbs])
			pairs.append([regular._legs[i].get(part), larger._legs[i].get(part), PersonLook.LARGER.limbs])
		pairs.append([regular._boots[i], larger._boots[i], PersonLook.LARGER.boots])
	for pair in pairs:
		var was := _width(pair[0])
		var now := _width(pair[1])
		var by: float = pair[2]
		t.ok(absf(now.x / was.x - by) < 0.01 and absf(now.z / was.z - by) < 0.01, "%s: %.3f %.3f, wanted %.2f" % [pair[0].name, now.x / was.x, now.z / was.z, by])
		t.ok(absf(now.y - was.y) < 0.001, "%s: the same length" % pair[0].name)
	regular.free()
	larger.free()


func test_larger_shoulders_spread_not_rise(t):
	var regular := PersonLook.body(_look())
	var larger := PersonLook.body(_look({"build": "larger"}))
	t.ok(absf(larger.shoulders.x - regular.shoulders.x * PersonLook.LARGER.limbs) < 0.0001, "")
	t.eq(larger.shoulders.y, regular.shoulders.y, "")
	t.ok(absf(larger.hips - regular.hips * PersonLook.LARGER.limbs) < 0.0001, "")


func test_height_scales_everyone(t):
	await _tree().process_frame
	var middle := _standing(_look())
	for height: String in ["short", "tall"]:
		var one := _standing(_look({"height": height}))
		var share: float = (one.above_head().y - one.position.y) / (middle.above_head().y - middle.position.y)
		t.ok(absf(share - PersonLook.TALLER[height]) < 0.01, "%s: %.3f" % [height, share])
		one.free()
	middle.free()


func test_heights_sit_on_the_seat(t):
	await _tree().process_frame
	var hips := []
	for height: String in ["short", "middle", "tall"]:
		var one := Person.new()
		_tree().root.add_child(one)
		one.wear(_look({"height": height}))
		one.sit(0.45)
		for i in 120:
			one.stand_at(Vector2(4.0, 4.0), 0.0, FRAME)
		hips.append(one._chest.global_position.y)
		one.free()
	t.ok(absf(hips[0] - hips[2]) < 0.015, "short %.3f, middle %.3f, tall %.3f" % hips)
	# Lying down, their middle stays where it was, and they're as long as they are.
	var lying := []
	for height: String in ["middle", "tall"]:
		var one := Person.new()
		_tree().root.add_child(one)
		one.wear(_look({"height": height}))
		one.lie(0.5)
		for i in 120:
			one.stand_at(Vector2(4.0, 4.0), 0.0, FRAME)
		lying.append([one._head.global_position, one._boots[0].global_position])
		one.free()
	var middle_of := func(ends: Array) -> Vector3: return (ends[0] + ends[1]) / 2.0
	t.ok((middle_of.call(lying[0]) - middle_of.call(lying[1])).length() < 0.05, "their middle stays put")


func test_creator_keeps_the_build(t):
	var figures := []
	for build: String in ["regular", "larger"]:
		var figure := Figure.new()
		_tree().root.add_child(figure)
		figure.wear(_look({"build": build}))
		figures.append(figure)
	await _tree().process_frame
	await _tree().process_frame
	var spans := []
	for figure: Figure in figures:
		var points: PackedVector3Array = figure._parts.body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		spans.append({"trunk": _span(points, 1.1, 1.3, false), "leg": _span(points, 0.3, 0.6, true), "boot": _span(points, 0.0, 0.03, true),
			"arm": figure._parts.right.scale.x, "shoulder": absf(figure._parts.right.position.x)})
	t.ok(absf(spans[1].trunk / spans[0].trunk - PersonLook.LARGER.torso) < 0.01, "trunk %.3f" % (spans[1].trunk / spans[0].trunk))
	t.ok(absf(spans[1].leg / spans[0].leg - PersonLook.LARGER.limbs) < 0.01, "leg %.3f" % (spans[1].leg / spans[0].leg))
	t.ok(absf(spans[1].boot / spans[0].boot - PersonLook.LARGER.boots) < 0.01, "boot %.3f" % (spans[1].boot / spans[0].boot))
	t.ok(absf(spans[1].arm / spans[0].arm - PersonLook.LARGER.limbs) < 0.01, "arm %.3f" % (spans[1].arm / spans[0].arm))
	t.ok(absf(spans[1].shoulder / spans[0].shoulder - PersonLook.LARGER.limbs) < 0.01, "shoulder %.3f" % (spans[1].shoulder / spans[0].shoulder))
	for figure in figures:
		figure.free()


# How wide the points between these heights are, side to side: all of them, or only one leg's.
func _span(points: PackedVector3Array, low: float, high: float, one_side: bool) -> float:
	var least := INF
	var most := -INF
	for point in points:
		if point.y >= low and point.y <= high and (not one_side or point.x > 0.0):
			least = minf(least, point.x)
			most = maxf(most, point.x)
	return most - least


func test_creator_height_keeps_the_head_on(t):
	var middle := Figure.new()
	var tall := Figure.new()
	for figure in [middle, tall]:
		_tree().root.add_child(figure)
	middle.wear(_look())
	tall.wear(_look({"height": "tall"}))
	await _tree().process_frame
	var head_over_body := func(figure: Figure) -> float: return figure._parts.head.global_position.y - figure._parts.body.global_position.y
	t.ok(absf(head_over_body.call(tall) / head_over_body.call(middle) - PersonLook.TALLER.tall) < 0.01, "%.3f" % (head_over_body.call(tall) / head_over_body.call(middle)))
	middle.free()
	tall.free()


func test_hand_written_looks_still_draw(t):
	for name: String in Chats.CAST:
		var one := Person.new()
		one.wear(Chats.CAST[name])
		t.eq([one._look.build, one._look.height], ["regular", "middle"], name)
		one.free()


# The corners of someone's chest or head, drawn the way the creator draws them.
func _points_of(look: Dictionary, part: String) -> PackedVector3Array:
	var blocks: Blocks = Figure.trunk(look) if part == "chest" else Figure.face(look, Moods.PLAIN, "", true)
	return blocks.mesh().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


func test_every_new_piece_has_its_own_shape(t):
	var new := {"hair": ["thinning", "short_curly"], "top": ["cardigan", "button", "polo", "longsleeve", "hivis_polo"], "hat": ["widebrim"]}
	for gender: String in ["male", "female"]:
		# Hair is seen without a hat on, and a hat over short hair.
		var base := _look({"gender": gender, "hat": "none", "hair": "short"})
		for field: String in new:
			var part := "chest" if field == "top" else "head"
			for value: String in new[field]:
				var mine := _points_of(base.merged({field: value}, true), part)
				for other: String in Looks.CHOICES[field]:
					if other != value:
						t.ok(_points_of(base.merged({field: other}, true), part) != mine, "%s %s looks like %s" % [gender, value, other])


func test_hivis_tape_shines(t):
	for gender: String in ["male", "female"]:
		for top: String in Looks.CHOICES.top:
			var colors := Array(Figure.trunk(_look({"gender": gender, "top": top})).mesh().surface_get_arrays(0)[Mesh.ARRAY_COLOR])
			if top in Looks.HIVIS:
				t.ok(colors.any(func(color): return color.a > 0.5 and color.a < 0.7), "%s %s: the tape shines" % [gender, top])
			else:
				t.ok(colors.all(func(color): return color.a > 0.999), "%s %s: nothing shines" % [gender, top])
		var arm := Array(Figure.arm(_look({"gender": gender, "top": "hivis"})).mesh().surface_get_arrays(0)[Mesh.ARRAY_COLOR])
		t.ok(arm.any(func(color): return color.a > 0.5 and color.a < 0.7), "%s: the sleeves' tape shines" % gender)


func test_white_hair_is_its_own_colour(t):
	for skin: String in Looks.CHOICES.skin:
		var white := PlainLook.hair(_look({"skin": skin, "hair_color": "white"}))
		var grey := PlainLook.hair(_look({"skin": skin, "hair_color": "grey"}))
		t.ok(not white.is_equal_approx(grey), "%s: %s and %s" % [skin, white, grey])


func test_every_look_has_a_small_face(t):
	for field: String in Looks.CHOICES:
		for value: String in Looks.CHOICES[field]:
			for hat: String in ["none", "cap"]:
				t.ok(Faces.of(_look({field: value}).merged({"hat": hat} if field != "hat" else {}, true)) != null, "%s %s" % [field, value])


const FACE_FIELDS := ["eyes", "nose", "mouth", "glasses"]


# Each square of a far face at this size: where it's anchored, its corner and its ink.
func _squares(mesh: Mesh, size: int) -> Array:
	var arrays := mesh.surface_get_arrays(0)
	var out := []
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		if int(arrays[Mesh.ARRAY_TEX_UV2][i].x) == size:
			out.append([arrays[Mesh.ARRAY_VERTEX][i], arrays[Mesh.ARRAY_TEX_UV][i], arrays[Mesh.ARRAY_COLOR][i]])
	return out


func _far(look: Dictionary, face := "plain") -> Mesh:
	return FarFace.of(look, PersonLook.HEAD, face)


func test_head_shapes_ignore_the_face(t):
	var plain: String = PersonLook.parts(_look())[1].name
	for field: String in FACE_FIELDS:
		for value: String in Looks.CHOICES[field]:
			t.eq(PersonLook.parts(_look({field: value}))[1].name, plain, "%s %s" % [field, value])


func test_each_face_choice_shows_close_up(t):
	for field: String in FACE_FIELDS:
		var choices: Array = Looks.CHOICES[field]
		for i in choices.size():
			for j in range(i + 1, choices.size()):
				var one := _look({field: choices[i]})
				var other := _look({field: choices[j]})
				t.ok(_squares(_far(one), 3) != _squares(_far(other), 3), "far off, %s and %s" % [choices[i], choices[j]])
				var near_one := Figure.face(one).mesh().surface_get_arrays(0)
				var near_other := Figure.face(other).mesh().surface_get_arrays(0)
				t.ok(near_one[Mesh.ARRAY_VERTEX] != near_other[Mesh.ARRAY_VERTEX] or near_one[Mesh.ARRAY_COLOR] != near_other[Mesh.ARRAY_COLOR], "close up, %s and %s" % [choices[i], choices[j]])


func test_eye_choices_only_change_open_eyes(t):
	for face: String in FarFace.FACES:
		if not FarFace.FACES[face].eyes in ["shut", "glad", "squint"]:
			continue
		var plain := _far(_look(), face).surface_get_arrays(0)
		for eyes: String in ["round", "hooded"]:
			var now := _far(_look({"eyes": eyes}), face).surface_get_arrays(0)
			for kind in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				t.eq(now[kind], plain[kind], "%s with %s eyes" % [face, eyes])
		# A blink too.
		t.eq(FarFace.of(_look({"eyes": "round"}), PersonLook.HEAD, "plain", true).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV], FarFace.of(_look(), PersonLook.HEAD, "plain", true).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV], "a blink")


# The squares drawn from where the eyes are: brows, eyes and glasses.
func _by_the_eyes(mesh: Mesh, size: int) -> Array:
	return _squares(mesh, size).filter(func(square): return is_equal_approx(square[0].y, FarFace.EYE.y * PersonLook.HEAD.y))


func test_sunnies_hide_the_eyes(t):
	for face: String in FarFace.FACES:
		for skin: String in ["sand", "deep"]:
			var mesh := _far(_look({"glasses": "sunnies", "skin": skin}), face)
			for size in [1, 2, 3]:
				var seen := _by_the_eyes(mesh, size).filter(func(square): return square[2] == Figure.INK or square[2] == Figure.TEETH)
				t.eq(seen.size(), 0, "%s at size %d on %s skin" % [face, size, skin])


func test_plain_glasses_keep_the_eyes(t):
	var mesh := _far(_look({"glasses": "plain"}))
	for size in [2, 3]:
		t.ok(_by_the_eyes(mesh, size).any(func(square): return square[2] == Figure.INK), "pupils at size %d" % size)
	for size in [1, 2]:
		var squares := _by_the_eyes(mesh, size)
		var frame := squares.filter(func(square): return square[2] == FarFace.FRAME)
		var eyes := squares.filter(func(square): return square[2] in [Figure.INK, Figure.TEETH])
		t.ok(not frame.is_empty(), "a frame at size %d" % size)
		var top_of := func(list: Array) -> float: return list.reduce(func(most, square): return maxf(most, square[1].y), -INF)
		t.ok(top_of.call(frame) <= top_of.call(eyes), "nothing across the top at size %d" % size)


func test_faces_need_a_key_once(t):
	var one := Person.new()
	var before := FarFace.keys_made
	one.wear(_look())
	t.eq(FarFace.keys_made - before, 1, "")
	one.wear(_look({"glasses": "plain"}))
	t.eq(FarFace.keys_made - before, 2, "")
	one.free()


func test_faces_of_people_here_stay(t):
	var one := Person.new()
	_tree().root.add_child(one)
	var look := _look({"eyes": "hooded", "glasses": "plain", "skin": "honey"})
	one.wear(look)
	var faces := []
	for how in [["plain", true], ["left", false], ["right", false], ["smile", false], ["plain", false]]:
		faces.append(FarFace.of(one._look, PersonLook.HEAD, how[0], how[1], one._face_key))
	FarFace.let_go()
	for i in faces.size():
		var how: Array = [["plain", true], ["left", false], ["right", false], ["smile", false], ["plain", false]][i]
		t.ok(FarFace.of(one._look, PersonLook.HEAD, how[0], how[1], one._face_key) == faces[i], "%s is kept" % [how])
	one.free()
	FarFace.let_go()
	var key := FarFace.key_of(look)
	t.ok(not Blocks.kept.keys().any(func(name): return name.begins_with("far face ") and name.ends_with(key)), "let go once they've gone")


# Glasses are one piece: each arm meets the frame by a hinge, and doesn't float beside the face.
func test_glasses_hang_together(t):
	for kind in ["plain", "sunnies"]:
		var blocks := Blocks.new()
		Figure._glasses(blocks, _look({"glasses": kind}))
		var color: Color = FarFace.FRAME if kind == "plain" else FarFace.LENS.darkened(0.3)
		# Every box is 36 corners; group them by box, frame and lenses only.
		var boxes := []
		for i in range(0, blocks._points.size(), 36):
			if blocks._colors[i].is_equal_approx(color) or blocks._colors[i].is_equal_approx(FarFace.LENS):
				var box := AABB(blocks._points[i], Vector3.ZERO)
				for j in 36:
					box = box.expand(blocks._points[i + j])
				boxes.append(box.grow(0.001))
		var joined := [boxes[0]]
		var changed := true
		while changed:
			changed = false
			for box in boxes:
				if not box in joined and joined.any(func(other): return other.intersects(box)):
					joined.append(box)
					changed = true
		t.eq(joined.size(), boxes.size(), "%s glasses: every frame piece meets the rest" % kind)
