class_name Planting
extends RefCounted

# What's worth planting: how much of each crop the place gets through a day, how much there is, and what's short.
# state.used_up is how much of each crop went out on each of the last DAYS days, oldest first, sold as it was or put into food:
# [{crop: many}]. Only the host counts today's, in today.used_up.

const DAYS := 3


# {crop: how many a day are wanted}, for each that's wanted at all.
static func needed(_state: Dictionary) -> Dictionary:
	return {}


# {seed item: how many}, in every finished storage and on pallets and piles, wherever staff can take them from.
static func seeds_in(_state: Dictionary) -> Dictionary:
	return {}
