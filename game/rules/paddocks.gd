class_name Paddocks
extends RefCounted

# Fields: areas of tiles that staff dig, plant and look after, made in the Farming app. We call them fields; this is Paddocks
# because Fields draws the soil. They're a layer of their own, so one can lie across a shop zone or outside them all.
# state.fields: {id: {name, cells: {cell: true}, how, crops: [crop], by}}. how is ANYTHING (whatever's needed: see Planting),
# CROPS (the same share of each of crops, in strips) or LEAVE (watered and picked, never dug or planted). next_field is the next
# id, so ids are never used twice. state.orders_seeds is whether staff may order seeds.
# A field with crops of its own only grows the ones whose season it is. With none of them in season it grows its stand_in, a crop
# someone picked to fill it till then, or waits: see growing.

const MOST := 8
# How many different crops are offered for fields that are waiting.
const STAND_INS := 2
# Between all of them, which is about what a couple of Farmhands keep up with.
const MOST_TILES := 600
const NAME_LETTERS := 12
const ANYTHING := "anything"
const CROPS := "crops"
const LEAVE := "leave"
const HOWS := [ANYTHING, CROPS, LEAVE]

const NEW_NAME := "Field %d"
const FULL := "Fields can have 600 tiles between them."
const TOO_MANY := "8 fields at most."
const GONE := "That field's gone."
const NAME_TAKEN := "Another field has that name."

# {cell: id}, and {cell: crop} for every field with crops of its own, kept until a field changes.
static var _lookup := {}
static var _strips := {}
static var _of: Variant = null
static var _is_old := true
# The season the strips were worked out in, or "" from before there were any.
static var _season := ""


static func changed() -> void:
	_is_old = true


static func _work_out(state: Dictionary) -> void:
	var fields: Dictionary = state.get("fields", {})
	var season := Seasons.of(int(state.get("day", 1))) if int(state.get("day", 1)) >= Seasons.began(state) else ""
	if not _is_old and is_same(_of, fields) and season == _season:
		return
	_season = season
	_is_old = false
	_of = fields
	_lookup = {}
	_strips = {}
	for id: int in fields:
		for cell: Vector2i in fields[id].cells:
			_lookup[cell] = id
		if fields[id].how == CROPS:
			var now := growing(state, fields[id])
			_strips.merge(strips(fields[id].cells.keys(), now if not now.is_empty() else fields[id].crops))


# {cell: id} for every tile in a field. Read only.
static func lookup(state: Dictionary) -> Dictionary:
	_work_out(state)
	return _lookup


# 0 for none.
static func at(state: Dictionary, cell: Vector2i) -> int:
	_work_out(state)
	return _lookup.get(cell, 0)


# What a field with crops of its own can have planted in it today: those in season, or its stand-in, or [] while it waits.
static func growing(state: Dictionary, field: Dictionary) -> Array:
	if field.how != CROPS:
		return []
	var now: Array = field.crops.filter(func(crop: String) -> bool: return Seasons.can_plant_now(state, crop))
	var stand_in: String = field.get("stand_in", "")
	return [stand_in] if now.is_empty() and stand_in != "" and Seasons.can_plant_now(state, stand_in) else now


# Whether it's set to crops and none of them are in season, so it waits or grows something else.
static func is_out_of_season(state: Dictionary, field: Dictionary) -> bool:
	return field.how == CROPS and not field.crops.any(func(crop: String) -> bool: return Seasons.can_plant_now(state, crop))


# What to offer as a stand-in, or "" with nothing.
static func stand_in_for(state: Dictionary) -> String:
	var best := stand_ins_for(state)
	return best[0] if not best.is_empty() else ""


# The best few, best first: whatever's shortest of what can go in now, then those a tile earns most from.
static func stand_ins_for(state: Dictionary) -> Array:
	var open := FieldNotes.open_crops(state).filter(func(crop: String) -> bool: return Seasons.can_plant_now(state, crop))
	var short := Planting.shortest(Planting.short(state, Planting.stock(state).crops))
	var earns := {}
	for crop: String in open:
		var kind: Dictionary = Things.CROPS[crop]
		earns[crop] = INF if crop == short else Things.ITEMS[crop].get("price", 0) * kind.gives * kind.get("times", 1) / float(kind.days + kind.get("again", 0) * (kind.get("times", 1) - 1))
	open.sort_custom(func(a: String, b: String) -> bool: return earns[a] > earns[b])
	return open.slice(0, STAND_INS)


# Which crop this tile's for, in a field with crops of its own, or "". It may not be in season: see Seasons.can_plant_now.
static func crop_for(state: Dictionary, cell: Vector2i) -> String:
	_work_out(state)
	return _strips.get(cell, "")


# {cell: crop}: the same share of each, a row at a time from the back, so each has a strip. Odd tiles go to the first ones.
static func strips(cells: Array, crops: Array) -> Dictionary:
	var out := {}
	if crops.is_empty():
		return out
	var rows := cells.duplicate()
	rows.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	var share := rows.size() / crops.size()
	var odd := rows.size() % crops.size()
	var next := 0
	for i in crops.size():
		for _tile in share + (1 if i < odd else 0):
			out[rows[next]] = crops[i]
			next += 1
	return out


static func tiles(state: Dictionary) -> int:
	return state.get("fields", {}).values().reduce(func(sum, field): return sum + field.cells.size(), 0)


# The lowest number not in use, whatever its capitals.
static func next_name(state: Dictionary) -> String:
	var names: Array = state.get("fields", {}).values().map(func(field): return field.name.to_lower())
	var number := 1
	while (NEW_NAME % number).to_lower() in names:
		number += 1
	return NEW_NAME % number


# On load: drops whatever isn't sound, and mends what can be. A cell in two fields stays in the lower id.
static func drop_bad(state: Dictionary) -> void:
	if not state.get("fields") is Dictionary:
		state.fields = {}
	state.orders_seeds = state.get("orders_seeds") is bool and state.orders_seeds
	var fields: Dictionary = state.fields
	for id in fields.keys():
		var field: Variant = fields[id]
		if not id is int or id < 1 or not field is Dictionary or not field.get("name") is String or not field.get("cells") is Dictionary:
			fields.erase(id)
	var ids := fields.keys()
	ids.sort()
	var taken := {}
	for id: int in ids:
		var field: Dictionary = fields[id]
		field.name = field.name.left(NAME_LETTERS)
		if not field.get("by") is String:
			field.by = ""
		field.crops = field.crops.filter(func(crop): return crop is String and Things.CROPS.has(crop)) if field.get("crops") is Array else []
		if field.has("stand_in") and not (field.stand_in is String and Things.CROPS.has(field.stand_in)):
			field.erase("stand_in")
		if not field.get("how") in HOWS or field.how == CROPS and field.crops.is_empty():
			field.how = ANYTHING
		for cell in field.cells.keys():
			if not cell is Vector2i or not Plot.is_land(cell) or taken.has(cell):
				field.cells.erase(cell)
			else:
				taken[cell] = true
	var highest: int = ids.max() if not ids.is_empty() else 0
	state.next_field = maxi(state.next_field if state.get("next_field") is int else 1, highest + 1)
	changed()


# A field's change, on every PC: see Homestead.apply.
static func apply(state: Dictionary, change: Dictionary) -> void:
	var fields: Dictionary = state.get_or_add("fields", {})
	var field: Dictionary = fields.get(change.get("id", 0), {})
	match change.do:
		# A whole one, or null when it's deleted.
		"field":
			if change.field == null:
				fields.erase(change.id)
			else:
				# Copied, as its tiles change where it is.
				fields[change.id] = change.field.duplicate(true)
			state.next_field = maxi(state.get("next_field", 1), change.id + 1)
		"field_name":
			if not field.is_empty():
				field.name = change.name
		"field_grows":
			if not field.is_empty():
				field.how = change.how
				field.crops = change.crops.duplicate()
		"field_stand_in":
			if not field.is_empty():
				if change.crop == "":
					field.erase("stand_in")
				else:
					field.stand_in = change.crop
		# Tiles joining a field, from any other, or leaving it.
		"field_cells":
			if not field.is_empty():
				for cell: Vector2i in change.cells:
					if change.is_on:
						for other: Dictionary in fields.values():
							other.cells.erase(cell)
						field.cells[cell] = true
					else:
						field.cells.erase(cell)
		"seed_orders":
			state.orders_seeds = change.is_on
	changed()
