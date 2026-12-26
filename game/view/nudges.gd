class_name Nudges
extends RefCounted

# What my perks tell me (Perks): that a dish is running low, that my basket wants me or my tray's ready, and that food I made goes off tonight. Worked out on my own PC from what every PC has,
# and only with the perk. Main says what these give.

# A dish is told at this many plates or fewer, once, and not again till there've been more and this long's gone by.
const LOW_AT := 2
const AGAIN := 60.0
const COUNTS_EVERY := 1.0
# A basket's stage that went by in a longer gap than this, as when I've just come in, isn't told late.
const TOO_LATE := 3.0
const ONLY := "Only %s left%s."
const NONE := "Out of %s%s."
const AT := " at %s"
const SHAKE := "Your %s want a shake"
const LIFT := "Your %s are ready to lift"
const BAKED := "Your %s %s ready to come out"
# When I'm told what goes off tonight, before the busiest of the road, or as soon as I'm at the stop after it.
const GOES_OFF_AT := 16.0
const GOES_OFF := "%s you made will go off tonight if %s not used up."
# When I'm told what I planted that'll go without water tonight: there's still light enough to see to it.
const DRY_AT := 17.0
const DRY := "Not watered today: your %s."
# The most kinds it names. The rest are counted.
const MOST_KINDS := 2
const KEEPS := " A fridge would keep %s."

var _time := 0.0
var _until_count := 0.0
# {[dish, zone]: {told: when it was last told, can_tell}}, and the day they were counted on.
var _plates := {}
var _day := -1
# The day I was last told what goes off that night.
var _told_off := -1
# The same, for what's dry.
var _told_dry := -1
# The cook clock when baskets and trays were last looked at, kept steady as the fryer's look is, or -1 before the first.
var _looked_at := -1.0
# Whether there was a perk to pick, when last looked.
var _had_pick := true


# A different land, or this one loaded again: nothing from before counts.
func start_again() -> void:
	_plates = {}
	_told_off = -1
	_told_dry = -1
	_looked_at = -1.0
	_had_pick = true


# The cook clock for baskets, which never goes back a little as the host's comes in.
func clock() -> float:
	return _looked_at if _looked_at >= 0.0 else Ages.cook_now


# What to tell me now, a line each. Away from the stop nothing is, but a dish that's run low by the time I'm back still will be.
func step(delta: float, is_here: bool, fryers: Array, ovens: Array) -> Array:
	var state := Session.state
	var me := Whose.id_of(state, Session.me)
	var out := []
	_time += delta
	var now := FryerLook.steady(Ages.cook_now, _looked_at)
	if is_here and _looked_at >= 0.0 and now - _looked_at <= TOO_LATE and Perks.has(state, me, Trades.COOK, Perks.EAR):
		for one in Frying.crossed(state, fryers, Session.me, _looked_at, now):
			out.append((SHAKE if one[1] == "shake" else LIFT) % Frying.FOODS[state.builds[one[0]].basket.food].said)
	if is_here and _looked_at >= 0.0 and now - _looked_at <= TOO_LATE and Perks.has(state, me, Trades.BAKER, Perks.NOSE):
		for one in Baking.crossed(state, ovens, _looked_at, now):
			var tray: Dictionary = state.builds[one[0]].tray
			if one[1] == Baking.DONE and tray.get("in_by", "") == Session.me:
				var item := Baking.comes_out(tray, now)
				out.append(BAKED % [Things.some(item, tray.count), "is" if tray.count == 1 else "are"])
	_looked_at = now
	_until_count -= delta
	if _until_count > 0.0:
		return out
	_until_count = COUNTS_EVERY
	_had_pick = Perks.to_pick_in_all(state, me) > 0
	if is_here and state.hour >= GOES_OFF_AT and _told_off != int(state.day) and Perks.has(state, me, Trades.COOK, Perks.EAR):
		_told_off = int(state.day)
		var off := off_words(state, me, Session.me)
		if off != "":
			out.append(off)
	if is_here and state.hour >= DRY_AT and _told_dry != int(state.day) and Perks.has(state, me, Trades.GROWER, Perks.HANDS_OFF):
		_told_dry = int(state.day)
		var dry := Garden.count(state, func(cell, soil): return Whose.now(state, Whose.id_of(state, soil.get("by", ""))) == me and Water.needs_water(state, cell))
		if not dry.is_empty():
			out.append(DRY % Garden.on_tiles(dry, MOST_KINDS))
	if not Perks.has(state, me, Trades.COOK, Perks.LOW):
		_plates = {}
	elif is_here:
		var low := low_words(state, plates(state))
		if low != "":
			out.append(low)
	return out


# What a level I've just got to has given me to pick, or "".
func went_up(level: int) -> String:
	var words := Perks.pick_words(Session.state, Whose.id_of(Session.state, Session.me))
	var is_new := level in Perks.PICKS_AT or not _had_pick
	_had_pick = words != ""
	return words if is_new else ""


# What Research opening something has given me to pick, or "": a pick that was waiting for it.
func opened() -> String:
	var words := Perks.pick_words(Session.state, Whose.id_of(Session.state, Session.me))
	var is_new := words != "" and not _had_pick
	_had_pick = words != ""
	return words if is_new else ""


# The dishes that have just run low, in a line, or "". now is what plates gives. Each shop's are told by themselves, and only once
# it's had more than that few: one that never keeps a dish says nothing about it. A new day starts from what's there.
func low_words(state: Dictionary, now: Dictionary) -> String:
	if _day != int(state.day):
		_day = int(state.day)
		_plates = {}
	var only := {}
	var none := {}
	for dish: String in now:
		var low := []
		for zone: int in now[dish]:
			var was: Dictionary = _plates.get_or_add([dish, zone], {"told": -INF, "can_tell": false})
			if now[dish][zone] > LOW_AT:
				was.can_tell = was.can_tell or _time - was.told >= AGAIN
			elif was.can_tell:
				was.can_tell = false
				was.told = _time
				low.append(zone)
		# When every shop's down to the same at once, as with a fridge they share, it's told once and none is named.
		var is_everywhere: bool = low.size() == now[dish].size() and low.all(func(zone): return now[dish][zone] == now[dish][low[0]])
		for zone: int in low.slice(0, 1) if is_everywhere else low:
			var many: int = now[dish][zone]
			(only if many > 0 else none).get_or_add("" if is_everywhere else AT % state.zones[zone].name, []) \
				.append(Things.some(dish, many) if many > 0 else String(Things.ITEMS[dish].name).to_lower())
	var out := []
	for at: String in only:
		out.append(ONLY % [Things.names(only[at]), at])
	for at: String in none:
		out.append(NONE % [Things.names(none[at]), at])
	return " ".join(out)


# What this player (name, and me their id) made that's gone by morning where it is, or "": "3 garden salads and 1 fruit cup you made will
# go off tonight if they're not used up." As Kitchen.spoil has it, that's what a fridge has from before today, and anything that isn't in
# one. A fridge would keep only what was made today. It goes by what's put away and what's in their own bar and pack, not plates in hand.
static func off_words(state: Dictionary, me: String, name := "") -> String:
	var gone := {}
	var keeps := 0
	var rows: Array = state.builds.values().map(func(build): return [build.get("slots", []), build.what == "fridge"])
	for list in ["bar", "pack"]:
		rows.append([state.people.get(name, {}).get(list, []), false])
	for row: Array in rows:
		for slot: Variant in row[0]:
			if slot == null or not Ages.by_nights(slot.item) or Dishes.is_hot(slot.item):
				continue
			for lot: Dictionary in Bag.lots_of(slot):
				var is_todays: bool = Ages.day_of(lot) >= Ages.today
				if Whose.now(state, lot.get("by", "")) == me and not (row[1] and is_todays):
					gone[slot.item] = gone.get(slot.item, 0) + lot.count
					keeps += lot.count if is_todays else 0
	if gone.is_empty() or me == "":
		return ""
	var items := gone.keys()
	items.sort_custom(func(a, b): return gone[a] > gone[b] or gone[a] == gone[b] and a < b)
	var said := items.slice(0, MOST_KINDS).map(func(item): return Things.some(item, gone[item]))
	if items.size() > MOST_KINDS:
		said.append("1 other thing" if items.size() == MOST_KINDS + 1 else "%d other things" % (items.size() - MOST_KINDS))
	var many: int = gone.values().reduce(func(sum, one): return sum + one, 0)
	var out := GOES_OFF % [Things.names(said), "it's" if many == 1 else "they're"]
	return out if keeps == 0 else out + KEEPS % ("it" if many == 1 else "them" if keeps == many else str(keeps) + " of them")


# {dish: {zone: how many plates}} for every dish on an open counter or bell, by the shop it's in. Where one of a shop's can fetch more
# than another, it's the most of them.
static func plates(state: Dictionary) -> Dictionary:
	var out := {}
	if state.get("is_closed", false):
		return out
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if build.get("left", 0) > 0 or not Dishes.is_serving_spot(state, build):
			continue
		var dishes := Tills.menu(state, id)
		if dishes.is_empty():
			continue
		var zone := Zones.zone_of(state, id)
		var stores := Kitchen.stores_for_counter(state, build, Kitchen.PLATES_FROM)
		for dish: String in dishes:
			var many: int = stores.reduce(func(sum, store): return sum + MealOrders.plates_of(state, store, dish), 0)
			var shops: Dictionary = out.get_or_add(dish, {})
			shops[zone] = maxi(shops.get(zone, 0), many)
	return out
