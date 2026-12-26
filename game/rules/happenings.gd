class_name Happenings
extends RefCounted

# What's on, and when: what the Calendar app puts on its days, every year. To add one, give it its season, its day of it, an icon
# and a line of words. How long till it and which day it is are said for it, so the words don't need to. fire is for what goes when the
# host's switched the fire danger off.

const ALL := [
	{"season": Seasons.AUTUMN, "day": 1, "icon": "autumn", "words": "The first day of Autumn. Warm and settled, with a decent drop of rain."},
	{"season": Seasons.WINTER, "day": 1, "icon": "winter", "words": "The first day of Winter. It's the dry, so keep an eye on the tank."},
	{"season": Seasons.SPRING, "day": 1, "icon": "spring", "words": "The first day of Spring. Dry and warming up, with a few storms about."},
	{"season": Seasons.SPRING, "day": 1, "icon": "fire_danger", "words": FireDanger.STARTS, "fire": true},
	{"season": Seasons.SUMMER, "day": 1, "icon": "summer", "words": "The first day of Summer. Hot and dry till the rain breaks."},
	{"season": Seasons.SUMMER, "day": Seasons.WET_FROM, "icon": "rain", "words": "The wet usually breaks about now."},
	{"season": Seasons.SUMMER, "day": Christmas.FROM, "icon": "wreath", "words": "Christmas things go up in town, and Bert has trees in. Wrap presents at your tree."},
	{"season": Seasons.SUMMER, "day": Christmas.DAY, "icon": "present", "words": "Christmas Day. Open your presents at the tree or the mailbox."},
	{"season": Seasons.SUMMER, "day": Christmas.EVE, "icon": "fireworks", "words": "New Year's Eve. Fireworks over the town at midnight."},
]


# Everything on that day of this land's, counted as state.day is.
static func on(state: Dictionary, day: int) -> Array:
	return ALL.filter(func(one: Dictionary) -> bool:
		return one.season == Seasons.of(day) and one.day == Seasons.day_in(day) and (not one.get("fire", false) or FireDanger.is_on(state)))
