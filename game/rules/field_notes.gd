class_name FieldNotes
extends RefCounted

# What the Farming app says of a field: about what it gives a day, the one thing most in its way, and what the menu's missing.
# Every PC works it out for itself from the state, and nothing here changes it.

const NOBODY := "Nobody to work it. It needs a Farmhand."
const OUT_OF := "Out of %s."
const NO_TANK := "No tank, tap or pond to get water from."
const CLEAR_ONE := "1 tile needs clearing first."
const CLEAR := "%d tiles need clearing first."
const NO_ROOM := "No room for %s. Add a crate, or set one to Produce."
const A_DAY := "About %s a day."
const A_WEEK := "About %s a week."
const ON_MENU := "%s are on the menu."
const FOR_SALE := "We sell %s."
const USED := "We're getting through %s."
const NOT_GROWING := "%s Nobody's growing %s."
const WAITS := "Waiting for %s."
const FILLS_IN := "Growing %s until %s."
# Less than this many days' worth in storage is running low.
const LOW_DAYS := 2


# {crop: about how many a day}, once it's going, for a field with crops of its own, of what it grows now. Strawberries go by their whole life.
static func gives_a_day(field: Dictionary, state := {}) -> Dictionary:
	var out := {}
	if field.how != Paddocks.CROPS:
		return out
	var tiles := {}
	for crop: String in Paddocks.strips(field.cells.keys(), Paddocks.growing(state, field)).values():
		tiles[crop] = tiles.get(crop, 0) + 1
	for crop: String in tiles:
		var kind: Dictionary = Things.CROPS[crop]
		var times: int = kind.get("times", 1)
		out[crop] = tiles[crop] * float(kind.gives * times) / (kind.days + kind.get("again", 0) * (times - 1))
	return out


# In words, or "". By the week when there'd be less than one of something a day.
static func gives_words(field: Dictionary, state := {}) -> String:
	var gives := gives_a_day(field, state)
	if gives.is_empty():
		return ""
	var is_slow := gives.values().any(func(many: float) -> bool: return many < 1.0)
	var parts := gives.keys().map(func(crop: String) -> String:
		var many := maxi(roundi(gives[crop] * (7.0 if is_slow else 1.0)), 1)
		return "%d %s" % [many, one_of(crop) if many == 1 else name_of(crop)])
	return (A_WEEK if is_slow else A_DAY) % listed(parts)


# What a field with nothing of its own in season is doing about it, or "".
static func season_words(state: Dictionary, field: Dictionary) -> String:
	if not Paddocks.is_out_of_season(state, field):
		return ""
	var until: String = Seasons.NAMES[Seasons.next_for(field.crops, state.day)]
	var now := Paddocks.growing(state, field)
	return WAITS % until if now.is_empty() else FILLS_IN % [name_of(now[0]), until]


# "a", "a and b", "a, b and c".
static func listed(parts: Array) -> String:
	if parts.size() < 2:
		return "".join(parts)
	return ", ".join(parts.slice(0, -1)) + " and " + parts[-1]


static func name_of(item: String) -> String:
	return Things.ITEMS[item].name.to_lower()


static func one_of(item: String) -> String:
	return Things.ITEMS[item].get("one", name_of(item).trim_suffix("s"))


# The crops whose seeds can be got yet, in the order they're listed.
static func open_crops(state: Dictionary) -> Array:
	return Things.CROPS.keys().filter(func(crop): return Unlocks.is_item_open(state, Things.CROPS[crop].seed))


# The one thing most in this field's way, or "". seeds is Planting.seeds_in.
static func trouble(state: Dictionary, id: int, seeds: Dictionary) -> String:
	var field: Dictionary = state.fields[id]
	if field.cells.is_empty():
		return ""
	if not has_hands(state):
		return NOBODY
	if field.how != Paddocks.LEAVE:
		var out_of := _out_of(state, id, seeds)
		if not out_of.is_empty():
			return OUT_OF % listed(out_of)
	var dry := _why_dry(state)
	if dry != "":
		return dry
	if field.how != Paddocks.LEAVE:
		var to_clear := tiles_to_clear(state, field)
		if to_clear > 0:
			return CLEAR_ONE if to_clear == 1 else CLEAR % to_clear
	for crop: String in _grown_in(state, field):
		if not _has_room(state, crop):
			return NO_ROOM % name_of(crop)
	return ""


# Whether anyone on staff works the fields: every Farmhand does, and Whatever's needed if they work Anywhere.
static func has_hands(state: Dictionary) -> bool:
	return state.get("staff", {}).values().any(func(one: Dictionary) -> bool:
		return one.get("job", "") == "farmhand" or one.get("job", "") == "needed" and Staff.works_in(state, one) == Staff.ANYWHERE)


# The seeds there are none of, for tiles with nothing in them. A field on Anything only wants what's running low.
static func _out_of(state: Dictionary, id: int, seeds: Dictionary) -> Array:
	var field: Dictionary = state.fields[id]
	var bare := {}
	for cell: Vector2i in field.cells:
		var soil: Dictionary = state.soil.get(cell, {})
		if not Garden.is_planted(soil) or Garden.is_dead(soil):
			bare[Paddocks.crop_for(state, cell)] = true
	var crops: Array = Paddocks.growing(state, field).filter(func(crop): return bare.has(crop))
	if field.how == Paddocks.ANYTHING:
		crops = running_low(state) if not bare.is_empty() else []
	return crops.map(func(crop): return Things.CROPS[crop].seed).filter(func(seed): return seeds.get(seed, 0) <= 0).map(name_of)


# The crops wanted here, with seeds that can be got, that there's under LOW_DAYS days' worth of in storage.
static func running_low(state: Dictionary) -> Array:
	var needed := Planting.needed(state)
	if needed.is_empty():
		return []
	var stored := {}
	for build: Dictionary in state.builds.values():
		if build.get("left", 0) > 0:
			continue
		for slot in build.get("slots", []):
			if slot != null and needed.has(slot.item):
				stored[slot.item] = stored.get(slot.item, 0) + slot.count
	return open_crops(state).filter(func(crop): return needed.has(crop) and stored.get(crop, 0) < needed[crop] * LOW_DAYS)


static func _why_dry(state: Dictionary) -> String:
	return "" if state.builds.keys().any(func(id: int) -> bool: return Water.fills_cans(state, id)) else NO_TANK


# How many of its tiles staff can't dig until something's cleared. They cut long grass themselves: see Planting.can_dig.
static func tiles_to_clear(state: Dictionary, field: Dictionary) -> int:
	var planned := Planting.planned_cells(state)
	return field.cells.keys().filter(func(cell): return not state.soil.has(cell) and not Planting.can_dig(state, cell, planned)).size()


# What's growing there, and what's going to be.
static func _grown_in(state: Dictionary, field: Dictionary) -> Array:
	var out: Array = Paddocks.growing(state, field)
	for cell: Vector2i in field.cells:
		var soil: Dictionary = state.soil.get(cell, {})
		if Garden.is_planted(soil) and not Garden.is_dead(soil) and not soil.what in out:
			out.append(soil.what)
	return out


# Whether a Farmhand would find anywhere to take the harvest (Harvest).
static func _has_room(state: Dictionary, crop: String) -> bool:
	var places := Harvest.places(state, crop, 1, Zones.index(state).keys())
	return not (places.shares + places.rest).is_empty()


# What we're selling or using that's running low with none of it growing anywhere, in words, most at once at most. Nothing staff
# are about to plant: what a field's set to, or what there are seeds for with a field on Anything.
static func missing(state: Dictionary, most := 2) -> Array:
	var growing := {}
	for soil: Dictionary in state.soil.values():
		if Garden.is_planted(soil) and not Garden.is_dead(soil):
			growing[soil.what] = true
	var out := []
	if has_hands(state):
		var seeds := Planting.seeds_in(state)
		for field: Dictionary in state.fields.values():
			if field.cells.is_empty() or field.how == Paddocks.LEAVE:
				continue
			for crop: String in Things.CROPS if field.how == Paddocks.ANYTHING else Paddocks.growing(state, field):
				if field.how == Paddocks.CROPS or seeds.get(Things.CROPS[crop].seed, 0) > 0:
					growing[crop] = true
	var menus := Stocking.menus(state)
	for crop: String in running_low(state):
		if not growing.has(crop) and out.size() < most:
			out.append(NOT_GROWING % [_why_wanted(state, menus, crop), name_of(crop)])
	return out


static func _why_wanted(state: Dictionary, menus: Dictionary, crop: String) -> String:
	for dishes: Array in menus.values():
		for dish: String in dishes:
			if Dishes.takes(dish).has(crop):
				return ON_MENU % Things.ITEMS[dish].name
	for zone: int in Zones.index(state):
		if Tills.in_zone(state, zone).any(func(id): return Tills.is_open(state, id) and crop in Tills.list_of(state, id).items):
			return FOR_SALE % name_of(crop)
	return USED % name_of(crop)
