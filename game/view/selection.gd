class_name Selection

# What a box dragged in build mode with nothing picked takes in, and what Build letting go or Del does with it. A box is
# cells; pieces and plans count as the take-down drag counts them, walls along its edges included.


# {"plans": [where], "wants": [id], "builds": [id], "pieces": [where]} inside the box.
static func in_box(state: Dictionary, box: Rect2i) -> Dictionary:
	var low := box.position * 2
	var high := box.end * 2
	var pieces := []
	for at in Plot.cells(Rect2i(low, high - low + Vector2i.ONE)):
		if not Carpentry.piece_at(state, at).is_empty():
			pieces.append(at)
	return {
		"plans": state.plans.keys().filter(func(at): return at == at.clamp(low, high)),
		"wants": Carpentry.wanted_in(state, low, high),
		"builds": state.builds.keys().filter(func(id): return Plot.area(state.builds[id]).intersects(box)),
		"pieces": pieces,
	}


# How many things are in it.
static func count(held: Dictionary) -> int:
	return held.plans.size() + held.wants.size() + held.builds.size() + held.pieces.size()


# Build, letting go: every plan, planned thing and half-built thing in the box, as jobs.
static func to_build(state: Dictionary, box: Rect2i) -> Array:
	var held := in_box(state, box)
	var out := []
	for at in held.plans:
		out.append({"kind": Jobs.PIECE, "place": {"at": at}})
	for id in held.wants:
		out.append({"kind": Jobs.WANT, "place": Jobs.place_of(state.wanted[id])})
	for id in held.builds:
		if state.builds[id].get("left", 0) > 0:
			out.append({"kind": Jobs.FINISH, "place": Jobs.place_of(state.builds[id])})
	return out


# Del: {"unplan": whether I've plans in it, "marks": {"ids", "ats"} to mark, "jobs": [...]}. In Plan my own plans go and
# everything else is marked. In Build my own plans go, friends' are cleared by walking over, and my own built things and
# anything marked come down.
static func to_clear(state: Dictionary, me: String, box: Rect2i, in_build: bool) -> Dictionary:
	var held := in_box(state, box)
	var marks: Dictionary = state.get("marks", {})
	var out := {"unplan": false, "marks": {"ids": [], "ats": []}, "jobs": []}
	var friends := {}
	for at in held.plans:
		if state.plans[at].by == me:
			out.unplan = true
		elif in_build:
			friends[state.plans[at].by] = true
		else:
			out.marks.ats.append(at)
	for id in held.wants:
		if state.wanted[id].by == me:
			out.unplan = true
		elif in_build:
			friends[state.wanted[id].by] = true
		else:
			out.marks.ids.append(id)
	var low := box.position * 2
	var high := box.end * 2
	for who in friends:
		out.jobs.append({"kind": Jobs.UNPLAN, "place": {"rect": Rect2i(low, high - low + Vector2i.ONE), "who": who}})
	for id in held.builds:
		var build: Dictionary = state.builds[id]
		if not in_build:
			out.marks.ids.append(id)
		elif build.get("by", "") == me or marks.has(id):
			out.jobs.append({"kind": Jobs.TAKE_DOWN, "place": Jobs.place_of(build)})
	for at in held.pieces:
		var piece := Carpentry.piece_at(state, at)
		if not in_build:
			out.marks.ats.append(at)
		elif piece.get("built", "") == me or marks.has(at):
			out.jobs.append({"kind": Jobs.TAKE_PIECE, "place": {"at": at, "what": piece.what}})
	return out


# Marks to ask for, a request at a time.
static func chunks(marks: Dictionary) -> Array:
	var keys: Array = marks.ids + marks.ats
	var out := []
	for i in range(0, keys.size(), Carpentry.MOST_IN_A_MARK):
		var some := keys.slice(i, i + Carpentry.MOST_IN_A_MARK)
		out.append({"ids": some.filter(func(key): return key is int), "ats": some.filter(func(key): return key is Vector2i)})
	return out
