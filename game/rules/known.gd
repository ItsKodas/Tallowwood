class_name Known
extends RefCounted

# Everyone we've met, so they keep their name, their kind and their look for good: whoever has their number, whoever works
# here, and regulars. state.known is {id: {kind, look, name}}. A stranger nobody's met is worked out from their number and what they drive,
# the same on every PC. Once met, they stay as they were then, even if what they drive or how kinds dress ever changes.


# Longer than any we give, so only a damaged save has one.
const MOST_LETTERS := 40


static func entry(id: int, vehicle_kind: String) -> Dictionary:
	var kind := Kinds.of(id, vehicle_kind)
	return {"kind": kind, "look": Kinds.look_of(id, kind), "name": Names.made(id, RestTalk.look_of(id).gender)}


static func kind_of(state: Dictionary, id: int, vehicle_kind: String) -> String:
	var one: Variant = state.get("known", {}).get(id)
	return one.kind if one is Dictionary else Kinds.of(id, vehicle_kind)


# A copy, so nobody changes what's remembered by changing what they were given.
static func look_of(state: Dictionary, id: int, vehicle_kind: String) -> Dictionary:
	var one: Variant = state.get("known", {}).get(id)
	if one is Dictionary:
		return one.look.duplicate()
	return Kinds.look_of(id, Kinds.of(id, vehicle_kind))


# On the host, as we meet them. Anyone already met stays as they were.
static func remember(home: Homestead, id: int, vehicle_kind: String) -> void:
	if home.state.get("known", {}).has(id):
		return
	home.change({"do": "know", "id": id, "known": entry(id, vehicle_kind)})


# Someone we've met goes by this from now on: staff, whose name can't be anyone else's.
static func call_them(home: Homestead, id: int, name: String) -> void:
	var one: Dictionary = home.state.get("known", {}).get(id, {})
	if not one.is_empty() and one.get("name", "") != name:
		home.change({"do": "know", "id": id, "known": one.merged({"name": name}, true), "is_again": true})


# Before anything reads it. Anything that isn't a proper entry goes, and anything this build can't draw, from a damaged save
# or a newer build, takes what they'd have worn before there were kinds. Looks.clean won't do: it'd turn a stranger's soft
# shade back into one of ours.
static func drop_bad(state: Dictionary) -> void:
	var known: Variant = state.get("known", {})
	var good := {}
	if known is Dictionary:
		for id in known:
			var one: Variant = known[id]
			if not id is int or not one is Dictionary or not one.get("kind") is String or not one.get("look") is Dictionary:
				continue
			var kind: String = one.kind if Kinds.ALL.has(one.kind) else Kinds.of(id, "car")
			var today := RestTalk.look_of(id)
			var look := {}
			for field: String in Looks.CHOICES:
				var value: Variant = one.look.get(field)
				var drawable: bool = PlainLook.PEOPLE.has(value) if field == "color" else value in Looks.CHOICES[field]
				look[field] = value if value is String and drawable else today[field]
			# From before names were kept: what they were called then.
			var name: Variant = one.get("name")
			good[id] = {"kind": kind, "look": look, "name": name if name is String and name != "" and name.length() <= MOST_LETTERS else RestTalk.old_name_of(id)}
	state.known = good


# A save from before kinds: everyone already met keeps the look they had, and their kind comes from what they drove.
static func fill_old(state: Dictionary) -> void:
	var known: Dictionary = state.get_or_add("known", {})
	var met := {}
	var regulars: Variant = state.get("regulars", {})
	if regulars is Dictionary:
		for id in regulars:
			if id is int and regulars[id] is Dictionary:
				var kind: Variant = regulars[id].get("kind", "car")
				met[id] = kind if kind is String else "car"
	for book: Dictionary in state.get("contacts", {}).values():
		for id: int in book:
			met.get_or_add(id, book[id].kind)
	var staff: Variant = state.get("staff", {})
	if staff is Dictionary:
		for one: Variant in staff.values():
			if one is Dictionary and one.get("look") is int:
				met.get_or_add(one.look, Phone._kind_of(state, one.look))
	for id: int in met:
		if not known.has(id):
			known[id] = {"kind": Kinds.of(id, met[id]), "look": RestTalk.look_of(id), "name": RestTalk.old_name_of(id)}


# From when a second Luke was hired as "Luke 2": they get a last name instead. Everyone on staff is known by the name they
# work under.
static func name_staff(state: Dictionary) -> void:
	var staff: Variant = state.get("staff", {})
	if not staff is Dictionary:
		return
	var known: Dictionary = state.get("known", {})
	var taken := {}
	for name in staff.keys() + state.get("people", {}).keys():
		taken[name] = true
	var out := {}
	for name in staff:
		var one: Variant = staff[name]
		var id: Variant = one.get("look") if one is Dictionary else null
		var now: Variant = name
		if name is String and id is int and known.has(id):
			if name.contains(" ") and name.get_slice(" ", name.get_slice_count(" ") - 1).is_valid_int():
				now = Names.unused(Names.first_of(name), id, taken.merged({Names.first_of(name): true}))
				taken[now] = true
				if state.get("prepping", {}).has(name):
					state.prepping[now] = state.prepping[name]
					state.prepping.erase(name)
			known[id].name = now
		out[now] = one
	state.staff = out


# Anyone no book mentions any more has been forgotten.
static func forget_strangers(state: Dictionary) -> void:
	var kept := {}
	for book: Dictionary in state.get("contacts", {}).values():
		kept.merge(book)
	var regulars: Variant = state.get("regulars", {})
	if regulars is Dictionary:
		kept.merge(regulars)
	var staff: Variant = state.get("staff", {})
	if staff is Dictionary:
		for one: Variant in staff.values():
			if one is Dictionary and one.get("look") is int:
				kept[one.look] = true
	var phone: Dictionary = state.get("phone", {})
	for field in ["answers", "coming", "callers"]:
		kept.merge(phone.get(field, {}))
	kept.merge(state.get("faces", {}))
	var known: Dictionary = state.get("known", {})
	for id in known.keys():
		if not kept.has(id):
			known.erase(id)
