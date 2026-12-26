class_name Wanting
extends RefCounted

# Who wants what. A hungry driver is happy with about half of all the dishes, drawn when they arrive. At a meal, some dishes
# are likelier to be among them, and in the heat of summer cold ones are, or hot ones in winter. They stop if any of their dishes is on an open menu. With pastries for sale, more of them would be happy
# with one of those the more kinds there are, and whoever's happy with either has one or the other.

const FAVOURED := {
	"breakfast": ["toastie", "meat_pie", "hot_chips", "melon_cup"],
	"lunch": ["garden_salad", "salad_sandwich", "pumpkin_wrap", "fruit_cup", "ham_sandwich", "toastie", "beetroot_salad", "corn_salad", "beetroot_sandwich", "melon_cup"],
	"tea": ["steak_and_chips", "lasagne", "chicken_wings", "hot_chips", "sweet_chips"],
}
# How many times likelier a favoured dish is to be drawn.
const FAVOURED_BY := 3.0
# And one that suits the season.
const SUITS_BY := 1.5
const LIKES_PASTRY := [0.5, 0.65, 0.8]
const EITHER := 0.25
# How many kinds they'd have, so one that sells out as they walk over doesn't lose them.
const PASTRIES := 3


# Which meal the hour falls in, by the hours traffic has: "breakfast", "lunch", "tea", or "" between meals.
static func meal_at(hour: float) -> String:
	var h := fposmod(hour, 24.0)
	var names := ["breakfast", "lunch", "tea"]
	for i in Traffic.MEALS.size():
		var meal: Vector2 = Traffic.MEALS[i]
		if h >= meal.x and h < meal.y:
			return names[i]
	return ""


# Dishes in a driver's draw: half of them, rounded up.
static func how_many(dishes: int) -> int:
	return maxi((dishes + 1) / 2, 1)


static func weight(dish: String, hour: float, season := "") -> float:
	var meal := meal_at(hour)
	var out := FAVOURED_BY if meal != "" and dish in FAVOURED[meal] else 1.0
	return out * SUITS_BY if season == Seasons.SUMMER and dish in Dishes.COLD or season == Seasons.WINTER and dish in Dishes.HOT else out


# Which of the pastries for sale somebody hungry would be happy with, the one they'd like best in front, or [] for none.
static func pastries(sold: Array, luck: RandomNumberGenerator) -> Array:
	if sold.is_empty() or luck.randf() >= LIKES_PASTRY[mini(sold.size(), LIKES_PASTRY.size()) - 1]:
		return []
	var left := sold.duplicate()
	var out := []
	while not left.is_empty() and out.size() < PASTRIES:
		out.append(left.pop_at(luck.randi() % left.size()))
	return out


# Picks how_many of the dishes, one at a time, each by its weight among those left. No dish twice.
static func draw(dishes: Array, hour: float, luck: RandomNumberGenerator, season := "") -> Array:
	var left := dishes.duplicate()
	var picked := []
	for _i in mini(how_many(dishes.size()), dishes.size()):
		var total := 0.0
		for dish in left:
			total += weight(dish, hour, season)
		var roll := luck.randf() * total
		var at := left.size() - 1
		for i in left.size():
			roll -= weight(left[i], hour, season)
			if roll < 0.0:
				at = i
				break
		picked.append(left[at])
		left.remove_at(at)
	return picked


# The exact chance that a draw holds a dish on the menu. For tests and tuning, not for play.
static func catches(menu: Array, dishes: Array, hour: float, season := "") -> float:
	return 1.0 - _misses(menu, dishes, hour, mini(how_many(dishes.size()), dishes.size()), season, {})


# The chance that the next `picks` draws from `left` are all dishes off the menu. known is what's been worked out already, as the order the
# others went in makes no difference to it.
static func _misses(menu: Array, left: Array, hour: float, picks: int, season: String, known: Dictionary) -> float:
	if picks == 0:
		return 1.0
	if known.has(left):
		return known[left]
	var total := 0.0
	for dish in left:
		total += weight(dish, hour, season)
	var chance := 0.0
	for i in left.size():
		if left[i] in menu:
			continue
		var rest := left.duplicate()
		rest.remove_at(i)
		chance += weight(left[i], hour, season) / total * _misses(menu, rest, hour, picks - 1, season, known)
	known[left] = chance
	return chance
