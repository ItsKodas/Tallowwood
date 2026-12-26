class_name Fryers
extends RefCounted

# The fryers, on the host. A fryer changes only on a click and at the end of the day: while food cooks nothing is sent, and
# every PC works out its stage, cue, smoke and alarm from the stamps (see Frying).
#
# A click names the step the clicker saw and the fryer's action count they saw. It's judged on the cook clock when it was
# made, as far back as LATE_SLACK, so a click on time isn't spoiled by the trip here. If the fryer has moved on since and the
# step no longer fits, nothing happens, and the clicker hears who got there first.

const LATE_SLACK := 1.5
const STEPS := ["put_in", "lower", "shake", "lift", "take"]

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# {item: count} of what can be fried, over someone's hand, hotbar and bag.
static func carries(person: Dictionary) -> Dictionary:
	var out := {}
	for food in Frying.FOODS:
		out[food] = Carry.count(person, food)
	return out


# One click (or F) at a fryer. slot is the hand's slot of the hotbar, all is Shift, seen the fryer's acts the clicker saw, and
# now the cook clock when they clicked.
func fry(name: String, id: int, does: String, all: bool, slot: int, seen: int, now: float) -> String:
	var home := _home()
	var state := home.state
	var fryer: Variant = state.builds.get(id)
	if not fryer is Dictionary or fryer.what != "fryer" or fryer.get("left", 0) > 0 or not does in STEPS:
		return Homestead.NONSENSE
	var bar: Array = state.people[name].bar
	if slot < 0 or slot >= bar.size():
		return Homestead.NONSENSE
	var off := home.why_not_reach(name, fryer)
	if off != "":
		return off
	var clock: float = state.get("cook_clock", 0.0)
	var at := clock if is_nan(now) else clampf(now, clock - LATE_SLACK, clock)
	var held: String = bar[slot].item if bar[slot] != null else ""
	var basket: Dictionary = fryer.get("basket", {})
	var next := Frying.next(fryer, held, carries(state.people[name]), at)
	# F lowers a basket that isn't full yet, though more is carried (plan call 14).
	var lowers_part: bool = (does == "lower" and not Frying.is_down(basket) and basket.get("count", 0) > 0
		and fryer.get("hanging", {}).get("count", 0) <= 0)
	if next != does and not lowers_part:
		var by: String = fryer.get("last_by", "")
		if fryer.get("acts", 0) > seen and by != "" and by != name:
			return Dishes.BEATEN % by
		# A click from a PC whose cook clock ran ahead of ours: it's still cooking here, so they're told so.
		return Frying.waiting_words(fryer, at) if next == "wait" else ""
	var done: Variant
	match does:
		"put_in":
			done = _put_in(name, fryer, held, slot, all)
		"lower":
			done = {"basket": basket.merged({"down_at": at, "down_by": name}, true), "many": basket.count}
		"shake":
			done = {"basket": basket.merged({"shaken_by": name}, true), "many": basket.count}
		"lift":
			done = _lift(name, id, fryer, at)
		"take":
			done = _take(name, id, fryer)
	if done is String:
		return done
	var many: int = done.many
	var news: Dictionary = done.get("news", {})
	done.erase("many")
	done.erase("news")
	home.set_build(id, done.merged({"acts": fryer.get("acts", 0) + 1, "last_by": name}, true))
	home.change({"do": "fryer", "id": id, "did": does, "by": name, "at": Plot.middle_of(fryer), "many": many})
	if not news.is_empty():
		home.change(news)
	return ""


# One of what goes in, or with all as many as fit: the oldest carried first, or what doesn't age from the hand first.
func _put_in(name: String, fryer: Dictionary, held: String, slot: int, all: bool) -> Dictionary:
	var home := _home()
	var basket: Dictionary = fryer.get("basket", {}).duplicate(true)
	var food := Frying.food_to_put(held, carries(home.state.people[name]), basket)
	var room: int = Frying.BASKET - basket.get("count", 0)
	var wanted := room if all else mini(1, room)
	var carry := home.carried(name)
	var got := 0
	if not Ages.is_food(food) and carry.bar[slot] != null and carry.bar[slot].item == food:
		got += Bag.take_from(carry.bar, slot, wanted)
	var took := []
	got += Carry.take(carry, food, wanted - got, took)
	home.set_carried(name, carry)
	var in_by: Array = basket.get("in_by", [])
	if not name in in_by:
		in_by.append(name)
	basket.merge({"food": food, "count": basket.get("count", 0) + got, "in_by": in_by}, true)
	# Whose potatoes they are, once each.
	var grew: Array = _grew(basket)
	for record: Dictionary in took:
		var one := Trades.part_of(record, "grew")
		if not one.is_empty() and not one in grew:
			grew.append(one)
	if not grew.is_empty():
		basket.grew = grew
	return {"basket": basket, "many": got}


# Whose potatoes are in the basket, as marks (Trades.part_of).
static func _grew(basket: Dictionary) -> Array:
	return basket.grew.filter(func(one): return not Trades.part_of({"grew": one}, "grew").is_empty()) if basket.get("grew") is Array else []


# Out of the oil, judged at at. Burnt, it hangs as burnt food. Cooked, it tips into the hotboxes beside the fryer, nearest
# first, as far as they have room, and the rest hangs going cold as it would in your hands. Either way the batch is recorded.
func _lift(name: String, id: int, fryer: Dictionary, at: float) -> Dictionary:
	var home := _home()
	var state := home.state
	var basket: Dictionary = fryer.get("basket", {})
	var count: int = basket.get("count", 0)
	var food: String = basket.get("food", "")
	var out := {"basket": {}, "hanging": {}, "many": count}
	# An empty basket only comes up.
	if count <= 0 or not Frying.FOODS.has(food):
		return out
	var dish: String = Frying.FOODS[food].makes
	var record := {"dish": dish, "many": count, "in_by": basket.get("in_by", []).duplicate(), "down_by": basket.get("down_by", ""),
		"shaken_by": basket.get("shaken_by", ""), "lifted_by": name, "well": Frying.how_well(basket, at, name != basket.get("down_by", ""))}
	if Frying.stage(basket, at) == Frying.BURNT:
		record.well = 0.0
		out.hanging = {"item": Ages.BURNT, "count": count, "cold_at": 0.0}
		home.today.burnt += count
		home.costs.wasted({food: count}, true)
		home.today.fried.append(record)
		return out
	home.staff.worth.turned({food: count}, dish, count)
	home.costs.turned({food: count}, dish, count, true)
	# It's whoever lowered it's, whoever lifts it.
	var whose := Trades.mark(state, record.down_by, Trades.COOK, record.well, name != record.down_by)
	# They were counted as named when they were cut.
	var grew := home.ingredients.pick(_grew(basket), whose.get("by", ""))
	if not grew.is_empty():
		whose.grew = grew
	var left := count
	for box in Frying.hotboxes_for(state, fryer):
		var slots: Array = state.builds[box].get("slots", []).duplicate(true)
		var was := left
		left = Bag.put(slots, dish, left, {"day": Ages.today, "hot": Hot.in_hotbox()}.merged(whose))
		if left < was:
			home.set_build(box, {"slots": slots})
		if left == 0:
			break
	if left > 0:
		out.hanging = {"item": dish, "count": left, "cold_at": at + Hot.HANDS_SECONDS}.merged(whose)
	home.today.fried.append(record)
	# A copy, so the news never shares in_by with the day's record.
	out.news = record.duplicate(true).merged({"do": "fried", "to_hotbox": count - left, "id": id, "at": Plot.middle_of(fryer)})
	if whose.has("grade"):
		out.news.grade = whose.grade
	return out


# What hangs, into my hands: a dish as plates, as many as fit, going cold when the batch does; burnt or rotten food into what
# I carry, as far as it fits. Gives why not, or the fryer's fields after.
func _take(name: String, id: int, fryer: Dictionary) -> Variant:
	var home := _home()
	var person: Dictionary = home.state.people[name]
	var hanging: Dictionary = fryer.get("hanging", {}).duplicate()
	var item: String = hanging.item
	var many := 0
	if Ages.is_waste(item):
		var carry := home.carried(name)
		many = hanging.count - Carry.put(carry, item, hanging.count)
		if many <= 0:
			return home.no_room()
		home.set_carried(name, carry)
	else:
		var plates: Array = person.get("plates", []).duplicate()
		if plates.size() >= Dishes.PLATES:
			return Dishes.HANDS_FULL
		# Plates go in the Off hand, so a flashlight there goes in the bag, if there's room for it.
		if not home.kitchen.light_fits(name):
			return Dishes.NO_ROOM_FOR_LIGHT
		home.kitchen.free_off_hand(name)
		many = mini(hanging.count, Dishes.PLATES - plates.size())
		for i in many:
			plates.append(Plates.from_food(item, hanging).merged({"cold_at": float(hanging.get("cold_at", 0.0))}))
		home.set_person(name, {"plates": plates})
		for i in many:
			home.service.took_plate(name, id, item)
	hanging.count -= many
	return {"hanging": hanging if hanging.count > 0 else {}, "many": many}


# At the end of the day, before the night's food is aged: food down in the oil has cooked all night and is burnt food, and a
# dish hanging or raw food in a raised basket has gone rotten. It's left hanging for the bin. Burnt or rotten food already
# hanging was counted when it got there. Gives {burnt, rotted}, how many were newly counted.
func end_of_day() -> Dictionary:
	var home := _home()
	var out := {"burnt": 0, "rotted": 0}
	# {item: many}, for the books.
	var off := {}
	for id in home.state.builds.keys():
		var fryer: Dictionary = home.state.builds[id]
		if fryer.what != "fryer":
			continue
		var basket: Dictionary = fryer.get("basket", {})
		var hanging: Dictionary = fryer.get("hanging", {})
		var fields := {}
		if hanging.get("count", 0) > 0 and not Ages.is_waste(hanging.item):
			out.rotted += hanging.count
			off[hanging.item] = off.get(hanging.item, 0) + hanging.count
			hanging = {"item": Ages.ROTTEN, "count": hanging.count, "cold_at": 0.0}
			fields.hanging = hanging
		var count: int = basket.get("count", 0)
		# Nothing hangs while there's food in the basket: it's only lifted when nothing does. If something did, the basket
		# would stay as it is rather than lose either.
		if count > 0 and hanging.get("count", 0) <= 0:
			var is_burnt := Frying.is_down(basket)
			out["burnt" if is_burnt else "rotted"] += count
			off[basket.food] = off.get(basket.food, 0) + count
			fields.basket = {}
			fields.hanging = {"item": Ages.BURNT if is_burnt else Ages.ROTTEN, "count": count, "cold_at": 0.0}
		if not fields.is_empty():
			home.set_build(id, fields)
	home.costs.wasted(off)
	return out
