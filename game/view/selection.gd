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
		# Only what's wholly in it, so grazing the corner of a car park doesn't take it all.
		"builds": state.builds.keys().filter(func(id): return box.encloses(Plot.area(state.builds[id]))),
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


# Del: {"unplan": whether I've plans in it, "mine": how many, "marks": {"ids", "ats"} to mark, "unmarks": the same to
# clear, "friends": how many of friends' plans to clear, "jobs": [...]}. In Plan my own plans go and everything else is
# marked, or if it's all marked already, my marks in it are cleared. In Build my own plans go, friends' are cleared by
# walking over, and my own built things and anything marked come down.
static func to_clear(state: Dictionary, me: String, box: Rect2i, in_build: bool) -> Dictionary:
	var held := in_box(state, box)
	var marks: Dictionary = state.get("marks", {})
	var out := {"unplan": false, "mine": 0, "marks": {"ids": [], "ats": []}, "unmarks": {"ids": [], "ats": []}, "friends": 0, "jobs": []}
	var friends := {}
	for at in held.plans:
		if state.plans[at].by == me:
			out.unplan = true
			out.mine += 1
		elif in_build:
			friends[state.plans[at].by] = true
			out.friends += 1
		else:
			out.marks.ats.append(at)
	for id in held.wants:
		if state.wanted[id].by == me:
			out.unplan = true
			out.mine += 1
		elif in_build:
			friends[state.wanted[id].by] = true
			out.friends += 1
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
	# Marking what's all marked already clears my marks instead, so a box marked by mistake comes off with one more Del.
	var keys: Array = out.marks.ids + out.marks.ats
	if not keys.is_empty() and keys.all(func(key): return marks.has(key)):
		var my_own := keys.filter(func(key): return marks[key].by == me)
		out.unmarks = {"ids": my_own.filter(func(key): return key is int), "ats": my_own.filter(func(key): return key is Vector2i)}
		out.marks = {"ids": [], "ats": []}
	else:
		out.marks = {"ids": out.marks.ids.filter(func(key): return not marks.has(key)), "ats": out.marks.ats.filter(func(key): return not marks.has(key))}
	return out


# What Del would do, for the note by the pointer.
static func describe(out: Dictionary) -> String:
	var parts := []
	if out.mine > 0:
		parts.append("%d of yours %s" % [out.mine, "goes" if out.mine == 1 else "go"])
	var marking: int = out.marks.ids.size() + out.marks.ats.size()
	if marking > 0:
		parts.append("%d marked to come down" % marking)
	var unmarking: int = out.unmarks.ids.size() + out.unmarks.ats.size()
	if unmarking > 0:
		parts.append("%d %s cleared" % [unmarking, "mark" if unmarking == 1 else "marks"])
	if out.friends > 0:
		parts.append("%d of friends' to clear" % out.friends)
	var taking: int = out.jobs.filter(func(job): return job.kind in [Jobs.TAKE_DOWN, Jobs.TAKE_PIECE]).size()
	if taking > 0:
		parts.append("%d to take down" % taking)
	var key := Keys.cap("delete_picked")
	return "%s: %s" % [key, ", ".join(parts)] if not parts.is_empty() else "Nothing here for %s" % key


# As many marks as there's room for.
static func trimmed(marks: Dictionary, room: int) -> Dictionary:
	var keys: Array = (marks.ids + marks.ats).slice(0, maxi(room, 0))
	return {"ids": keys.filter(func(key): return key is int), "ats": keys.filter(func(key): return key is Vector2i)}


# Marks to ask for, a request at a time.
static func chunks(marks: Dictionary) -> Array:
	var keys: Array = marks.ids + marks.ats
	var out := []
	for i in range(0, keys.size(), Carpentry.MOST_IN_A_MARK):
		var some := keys.slice(i, i + Carpentry.MOST_IN_A_MARK)
		out.append({"ids": some.filter(func(key): return key is int), "ats": some.filter(func(key): return key is Vector2i)})
	return out
