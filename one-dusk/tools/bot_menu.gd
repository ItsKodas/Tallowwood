class_name BotMenu
extends RefCounted

# What the bots know by heart: the recipes, and what diners and the radio mean.
# Tastes are read from the same words players see, never from the numbers.

const DISHES_FOR := {
	"smoky": ["roll", "parmy", "salad"],
	"hearty": ["roll", "parmy", "salad"],
	"mild": ["parmy", "salad", "roll"],
	"light": ["salad"],
}
const SIGN_FOR := {"smoky": "SMOKED BEEF", "hearty": "HEARTY FEEDS", "mild": "GOOD FOR KIDS", "light": "FRESH SALAD"}
const PLAIN_BOARD := ["parmy", "roll"]
const HOW_MUCH := ["a bit", "quite", "very"]
const A_BIT := 1
const QUITE := 2
const STILL_HOT_SECONDS := 12.0


static func want_behind(says: String) -> String:
	for want in Lines.ORDERS:
		if Lines.ORDERS[want].has(says):
			return want
	return ""


# The news says which way each crowd moved, not by how many.
static func changes_in(news: String) -> Dictionary:
	var out := {}
	for plan in Evenings.DAYS.values():
		if plan.radio == news:
			for i in Evenings.WANTS.size():
				out[Evenings.WANTS[i]] = signi(plan.crowd[i] - plan.guess[i])
	return out


# A locked board stays on whatever the crowd wants, and the Sign goes with it.
static func plan(guess: Dictionary, changes := {}, can_smoke := true, locked_board := []) -> Dictionary:
	var crowd := {}
	for want in guess:
		crowd[want] = maxi(guess[want] + changes.get(want, 0), 0)
	var fans := {"parmy": crowd.mild, "roll": maxi(crowd.smoky if can_smoke else 0, crowd.hearty), "salad": crowd.light}
	var least: String = fans.keys().reduce(func(a, b): return a if fans[a] < fans[b] else b)
	var board: Array = fans.keys().filter(func(dish): return dish != least) if locked_board.is_empty() else locked_board
	var beef_heat := "coals"
	if can_smoke:
		beef_heat = "smoke" if crowd.smoky > crowd.hearty else "flame"
	var best_dish: String = board.reduce(func(a, b): return a if fans[a] >= fans[b] else b)
	var best_want: String = {"parmy": "mild", "salad": "light", "roll": "smoky" if beef_heat == "smoke" else "hearty"}[best_dish]
	return {"crowd": crowd, "board": board, "beef_heat": beef_heat, "sign": SIGN_FOR[best_want]}


# A guess at who's who: the crowd, spread out in order, each want turning up as often as it should.
static func dealt(crowd: Dictionary) -> Array:
	var out := []
	var dealt_so_far := {}
	for i in crowd.values().reduce(func(a, b): return a + b, 0):
		var next: String = crowd.keys().reduce(func(a, b): return a if _owed(crowd, dealt_so_far, a) >= _owed(crowd, dealt_so_far, b) else b)
		dealt_so_far[next] = dealt_so_far.get(next, 0) + 1
		out.append(next)
	return out


static func _owed(crowd: Dictionary, dealt_so_far: Dictionary, want: String) -> float:
	return crowd[want] / (dealt_so_far.get(want, 0) + 1.0)


# Fine when we're waiting on the pot. Chunky for the last lot, if it has to stay hot through the orders.
static func cut_for(lots_to_boil: int, is_in_time: bool, must_stay_hot: bool) -> String:
	return "chunky" if lots_to_boil <= 1 and is_in_time and must_stay_hot else "fine"


static func seconds_to_boil(crate: Dictionary, heat: String, cut: String) -> float:
	var speed := Tuning.FINE_COOKS_TIMES if cut == "fine" else 1.0
	return maxf(crate.kg - Tuning.MIN_KG, 0.0) * Tuning.FIRE_SECONDS_PER_KG[heat] / speed


static func is_raw(crate: Dictionary) -> bool:
	return crate.kind in Kitchen.POT_FOR and crate.kg > Tuning.MIN_KG + Tuning.TOLERANCE


static func is_hot(crate: Dictionary, now: float) -> bool:
	return crate.hot_until - now >= STILL_HOT_SECONDS


# 0 for not at all, up to 3 for very.
static func how(crate: Dictionary, taste: String) -> int:
	for words in Food.words(crate).split(", "):
		if words.ends_with(" " + taste):
			return HOW_MUCH.find(words.trim_suffix(" " + taste)) + 1
	return 0


static func dish_for(view: Dictionary, want: String) -> String:
	for dish in DISHES_FOR.get(want, []):
		if view.board.has(dish) and _have_parts(view, dish):
			return dish
	return ""


# Their favorite is always welcome, and so is anything at least as good as what we'd make now.
static func would_do(view: Dictionary, dish: String, want: String) -> bool:
	var choices: Array = DISHES_FOR.get(want, [])
	return choices.has(dish) and choices.find(dish) <= maxi(choices.find(dish_for(view, want)), 0)


# The plate to make for this want from what's on the shelf, or {} if it isn't ready.
static func plate_for(view: Dictionary, want: String, may_splash := true) -> Dictionary:
	var plate := _best_plate(view, want)
	return plate if may_splash or plate.is_empty() else plate.merged({"splash": null}, true)


static func _best_plate(view: Dictionary, want: String) -> Dictionary:
	match dish_for(view, want):
		"parmy":
			return _parmy(view, want)
		"roll":
			return _roll(view, want)
		"salad":
			return _made("salad", [_raw_creek(view), _pick(view, "pickle"), _pick(view, "bread")])
	return {}


static func _have_parts(view: Dictionary, dish: String) -> bool:
	var kinds: Array = view.crates.values().map(func(c): return c.kind)
	match dish:
		"parmy":
			return kinds.has("chicken") and kinds.has("cheese") and kinds.has("tomato")
		"roll":
			return kinds.has("beef") and kinds.has("bread") and (kinds.has("pickle") or kinds.has("tomato"))
	return kinds.has("bread") and kinds.has("pickle") and view.crates.values().any(is_salad_tomato)


# Pickle is short, so it's saved for diners who came for a parmy. The others pay the same either way.
static func _parmy(view: Dictionary, want: String) -> Dictionary:
	var sauce: Variant = _sauce(view, true)
	var splash: Variant = null
	if want == "mild" and sauce != null and how(sauce, "sharp") < QUITE:
		splash = _pick(view, "pickle")
	return _made("parmy", [_pick(view, "chicken"), _pick(view, "cheese"), sauce], splash)


static func _roll(view: Dictionary, want: String) -> Dictionary:
	var hot: Array = _on_shelf(view, "beef").filter(func(c): return c.cooked and is_hot(c, view.now))
	var smoked: Array = hot.filter(func(c): return how(c, "bitter") >= A_BIT)
	var plain: Array = hot.filter(func(c): return how(c, "bitter") < A_BIT)
	if want == "mild" and plain.is_empty():
		return {}
	var first_choice := smoked if want == "smoky" else plain
	var beef: Variant = _nearly_empty(first_choice if not first_choice.is_empty() else hot)
	var sauce: Variant = _sauce(view, false)
	if want == "smoky" and not smoked.is_empty() and (0 if sauce == null else how(sauce, "sweet")) < _sweetest_anywhere(view):
		return {}
	var splash: Variant = null
	var filling: Variant = _pick(view, "pickle")
	var wants_sauce: bool = (want == "smoky" and not smoked.is_empty()) or not view.board.has("parmy")
	if sauce != null and (filling == null or wants_sauce):
		if how(sauce, "sharp") < QUITE:
			splash = filling
		filling = sauce
	return _made("roll", [beef, _pick(view, "bread"), filling], splash)


static func _made(dish: String, parts: Array, splash: Variant = null) -> Dictionary:
	if parts.has(null):
		return {}
	return {"dish": dish, "crates": parts.map(func(c): return c.id), "splash": null if splash == null else splash.id}


static func _sauce(view: Dictionary, must_be_hot: bool) -> Variant:
	var sauces: Array = _on_shelf(view, "tomato").filter(func(c): return c.cooked and not is_raw(c))
	if must_be_hot:
		sauces = sauces.filter(func(c): return is_hot(c, view.now))
	var sweetest: int = sauces.reduce(func(most, c): return maxi(most, how(c, "sweet")), 0)
	return _nearly_empty(sauces.filter(func(c): return how(c, "sweet") == sweetest))


# Smoke needs the sweetest sauce we've got, so it's worth waiting for.
static func _sweetest_anywhere(view: Dictionary) -> int:
	var sauces: Array = view.crates.values().filter(func(c): return c.kind == "tomato" and c.cooked and not is_raw(c))
	return sauces.reduce(func(most, c): return maxi(most, how(c, "sweet")), 0)


static func _raw_creek(view: Dictionary) -> Variant:
	return _nearly_empty(_on_shelf(view, "tomato").filter(is_salad_tomato))


static func is_salad_tomato(crate: Dictionary) -> bool:
	return crate.kind == "tomato" and crate.bed == "creek" and crate.cut == "" and not crate.cooked


static func _pick(view: Dictionary, kind: String) -> Variant:
	return _nearly_empty(_on_shelf(view, kind))


static func _on_shelf(view: Dictionary, kind: String) -> Array:
	return view.crates.values().filter(func(c): return c.kind == kind and c.where == "shelf")


# Finishing open crates first.
static func _nearly_empty(crates: Array) -> Variant:
	return null if crates.is_empty() else crates.reduce(func(a, b): return a if a.portions <= b.portions else b)
