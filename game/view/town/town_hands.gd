class_name TownHands
extends RefCounted

# What my hands can do in town. Nothing at the stop is to hand from here (Hands stands down); for now it's F at the cab at
# the rank, to hop in and go home.

const HOP_IN := "Hop in"

var _folks: Folks


func _init(folks: Folks) -> void:
	_folks = folks


# Whether F hops me into the cab at the rank.
func can_hop_in() -> bool:
	return Session.is_in() and _folks.place == Town.IN_TOWN and by_the_rank(Session.state, Session.me, _folks.spot)


# The line above the hotbar, or [].
func hint() -> Array:
	return [Keys.part("use_facing"), {"words": HOP_IN}] if can_hop_in() else []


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
