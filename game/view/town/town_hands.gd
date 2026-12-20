class_name TownHands
extends RefCounted

# What my hands can do in town. Nothing at the stop is to hand from here (Hands stands down). In town, F is the cab at the
# rank, to hop in and go home, or the shop display I'm facing, to look closer at what's on it and buy it. The hint and F both
# go by target(), so they always agree.

const HOP_IN := "Hop in"
const LOOK_CLOSER := "Look closer"
# How far in front of me I look for a display, as Hands does at the stop.
const AHEAD := 0.6
# Once a display's card is open, it stays open this much past reach, as a panel at the stop does.
const CARD_SLACK := 0.4

var _folks: Folks


func _init(folks: Folks) -> void:
	_folks = folks


# What F does in town now: {"cab": true}, {"display": id}, or {} for nothing.
func target() -> Dictionary:
	if not Session.is_in() or _folks.place != Town.IN_TOWN:
		return {}
	return pick(Session.state, Session.me, _folks.spot, _folks.facing)


# Whether F hops me into the cab at the rank.
func can_hop_in() -> bool:
	return target().has("cab")


# The display F opens the card for, or 0.
func display() -> int:
	return target().get("display", 0)


# The line above the hotbar, or [].
func hint() -> Array:
	var aim := target()
	if aim.has("cab"):
		return [Keys.part("use_facing"), {"words": HOP_IN}]
	if aim.has("display"):
		return [Keys.part("use_facing"), {"words": LOOK_CLOSER}]
	return []


# What F means for me standing at spot facing facing, in the town's own cells. The cab at the rank goes by where I stand, as
# it always has. A display goes by what's in front of me, as storage does at the stop. With both in reach, whichever's nearer
# what I'm facing wins.
static func pick(in_state: Dictionary, me: String, spot: Vector2, facing: float) -> Dictionary:
	if Homestead.where_of(in_state, me) != Town.IN_TOWN:
		return {}
	var ahead := spot + Vector2.from_angle(facing) * AHEAD
	var shown := display_ahead(in_state, spot, ahead)
	var is_by_cab := by_the_rank(in_state, me, spot)
	if shown == 0:
		return {"cab": true} if is_by_cab else {}
	if not is_by_cab:
		return {"display": shown}
	var to_cab := Taxi.rank_box().far_from(Town.to_sim(ahead))
	var to_display := Plot.far_from(ahead, Town.area_of(Town.layout().builds[shown]))
	return {"cab": true} if to_cab <= to_display else {"display": shown}


# The display with something on it, in the shop I'm standing in, nearest the spot in front of me and within reach of it, or 0.
# Only my own shop's, so nothing's picked through a wall.
static func display_ahead(in_state: Dictionary, spot: Vector2, ahead: Vector2) -> int:
	var shop := Town.shop_at(spot)
	if shop == "":
		return 0
	var best := 0
	var least := Homestead.REACH
	for id in Town.displays(shop):
		if TownFolk.ware_of(in_state, id) == "":
			continue
		var far := Plot.far_from(ahead, Town.area_of(Town.layout().builds[id]))
		if far < least:
			best = id
			least = far
	return best


# Whether a display's card can stay open: I'm still in town, not in a cab, and the display's still in reach.
static func can_keep_looking(in_state: Dictionary, me: String, spot: Vector2, display_id: int) -> bool:
	var build: Variant = Town.layout().builds.get(display_id)
	if Homestead.where_of(in_state, me) != Town.IN_TOWN or not build is Dictionary:
		return false
	return Plot.far_from(spot, Town.area_of(build)) <= Homestead.REACH + CARD_SLACK


# Whether I'm in town, within reach of the cab at the rank, and there's one there: one waits at the rank unless the cab home
# is on the road. spot is in the town's own cells, as it's drawn.
static func by_the_rank(in_state: Dictionary, me: String, spot: Vector2) -> bool:
	if Homestead.where_of(in_state, me) != Town.IN_TOWN:
		return false
	for key in ["home", "last"]:
		var cab := Taxi.cab_of(in_state, key)
		if cab.get("doing", "") == "going" and not Taxi.is_dropping_off(cab):
			return false
	return Taxi.rank_box().far_from(Town.to_sim(spot)) <= Homestead.REACH
