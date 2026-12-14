class_name Bot
extends BotBody

# One simple player, for tests and empty seats. It knows what each job does and when it's worth doing.

const PLATING_SECONDS := 6.0
const BUILDING_SECONDS := 8.0
const PATCHING_SECONDS := 10.0
const CHOPPING_SECONDS := 10.0
const BOARD_TO_POT_SECONDS := 20.0
const LEND_A_HAND_SECONDS := 5.0
const PLATE_SHOWS_SECONDS := 15.0
const LEFT_ON_THE_ROAD_SECONDS := 40.0
# Someone else is doing it, but they're cutting it fine.
const HELP_BELOW_SECONDS := 20.0
const HEATED_SECONDS := 50.0
const REHEAT_BELOW_SECONDS := 15.0
const WARM_UP_FROM := Tuning.PREP_SECONDS - 35.0
const FEED_BELOW_SECONDS := 8.0
const STIR_AGAIN_BELOW_SECONDS := 4.0
const START_BEEF_WITHOUT_NEWS := 80.0
const MOST_BENCHES := 3
const BARELY_RIPE := 2
const NEARLY_BOILED_DOWN_KG := 2.5
const BEEF_LABEL := "BEEF"
const SAUCE_LABEL := "SAUCE"
const DUSK_LABELS := ["DUSK 1", "DUSK 2"]
const LOG_FOR := {"coals": "dry_gum", "flame": "dry_pine", "smoke": "green_gum"}
const ANY_HEAT := ["coals", "flame", "smoke"]
const FOOD_IN := {"sauce": "tomato", "meat": "beef"}
const MINDER := {"sauce": "cook", "meat": "fire"}
const FIRES_FOR := {"sauce": [SAUCE_LABEL, "DUSK 1", "DUSK 2"], "meat": [BEEF_LABEL, "DUSK 1", "DUSK 2"]}

var stretches_yard := true
var ignores_radio := false
# A job whose choices are locked to the plain default for the whole crew, to see what they were worth.
var plain := ""
# "fine", "chunky" or "whole" for all the sauce, to see what choosing is worth.
var always_cuts := ""
# The diners whose orders others say they're doing. Over the network they arrive with where everyone is.
var taken := []

var _order_number := {}
var _done_this_pause := {}
var _news := {}
var _beef_note := {"id": 0, "heat": ""}
var _plater := {}
var _plated_for := 0


# The radio's answer. Call this if it arrives later, as it does over the network.
func hear(news: String) -> void:
	_news = BotMenu.changes_in(news)


# The diner whose order I'm doing, or 0.
func ticket() -> int:
	var diner: int = _doing.get("diner", _doing.get("args", {}).get("diner", 0) if _doing.get("action", "") == "serve" else 0)
	if diner == 0 and _view.get("players", {}).has(_me) and StationWords.is_carrying_a_plate(_view, _me):
		diner = _plated_for
	return diner if _view.get("yard", {}).get("orders", []).has(diner) else 0


# Planning.

func _plan_tonight(ask: Callable) -> void:
	if _done_this_pause.get("day") != _view.day:
		_done_this_pause = {"day": _view.day}
		_forget_today()
	var plan := _plan()
	if _leads("cook") and _view.board != plan.board and _once("board"):
		ask.call("set_board", {"dishes": plan.board})
	elif _leads("yard_boss") and plain != "yard_boss" and _once("sign"):
		ask.call("set_sign", {"line": plan.sign})
	elif not _view.players[_me].ready:
		ask.call("ready", {"phase": "pause"})


func _once(choice: String) -> bool:
	if _done_this_pause.has(choice):
		return false
	_done_this_pause[choice] = true
	return true


func _forget_today() -> void:
	super()
	_order_number = {}
	_plater = {}
	_news = {}
	_beef_note = {"id": 0, "heat": ""}


func _plan() -> Dictionary:
	return BotMenu.plan(_view.forecast.guess, _news, plain != "fire", BotMenu.PLAIN_BOARD if plain == "cook" else [])


func _has_news() -> bool:
	return _view.forecast.heard_by != "" or ignores_radio or plain == "yard_boss"


# Nobody should have to wait for the clock, but the radio and the pots can't be left half done.
func _all_set() -> bool:
	return _has_news() and MINDER.keys().all(func(pot): return not _leads(MINDER[pot]) or _is_all_cooked(pot))


func _is_all_cooked(pot: String) -> bool:
	var kind: String = FOOD_IN[pot]
	if not _pot_kinds().has(kind):
		return true
	var crates := _for_the_menu(kind)
	var cooked: Array = crates.filter(func(c): return not BotMenu.is_raw(c))
	if _portions(cooked) >= _plates_needing(kind):
		return true
	var is_more_coming: bool = crates.any(func(c): return BotMenu.is_raw(c) and (c.where == "pot" or cooked.is_empty() or _has_time_to_cook(c)))
	return not cooked.is_empty() and not is_more_coming and (kind == "beef" or _bed_to_pick() == "")


func _remember(idea: Dictionary, answer: Variant) -> void:
	if idea.has("diner"):
		_plated_for = idea.diner
	if idea.action == "answer_radio" and answer is Dictionary and answer.ok:
		hear(answer.why)


# What to think of first, by phase and job.
func _thoughts() -> Array[Callable]:
	if _view.players[_me].holding != null:
		return [_empty_my_hands]
	if _cant_leave("sauce"):
		return [_mind_sauce]
	if _cant_leave("meat"):
		return [_mind_meat, _tend_meat_fire]
	var out: Array[Callable] = []
	if _is_serving():
		_add(out, "yard_boss", [_park])
		_add(out, "cook", [_mind_sauce])
		_add(out, "fire", [_mind_meat, _tend_meat_fire, _tend_sauce_fire])
		_add(out, "yard_boss", [_take_order])
		_add(out, "builder", [_patch, _plate_up])
		out.append(_take_from_pass)
		_add(out, "grower", [_open_crock])
		out.append_array([_plate_up, _take_order, _carry])
		_add(out, "grower", [_chop_next])
		_add(out, "builder", [_build])
		_add(out, "fire", [_lay_fire])
	else:
		_add(out, "cook", [_mind_sauce])
		_add(out, "fire", [_mind_meat, _tend_meat_fire, _tend_sauce_fire])
		_add(out, "yard_boss", [_answer_radio, _pass_on_board, _pass_on_beef])
		_add(out, "grower", [_pick, _open_crock, _chop_next])
		_add(out, "fire", [_lay_fire])
		_add(out, "builder", [_carry, _build])
		out.append(_carry)
		_add(out, "yard_boss", [_chop_next])
	return out


func _look_around() -> void:
	for diner in _view.yard.diners:
		if not _is_done(diner) and not _has_ordered(diner):
			_noticed.get_or_add(diner.id, _view.now)
	for diner in _ordered():
		_order_number.get_or_add(diner.id, _order_number.size())
	for bundle in _view.rack:
		if bundle.label == BEEF_LABEL and bundle.id > _beef_note.id:
			_beef_note = {"id": bundle.id, "heat": bundle.heat}
	if _is_serving():
		_share_out_plates()


# Hands.

# On a slow connection, what I put down may only leave my hands once I'm on my way with it.
func _empty_my_hands() -> Dictionary:
	var holding: Variant = _view.players[_me].holding
	if holding == null:
		return {}
	if holding.what == "plate":
		return _deliver(_view.plates[holding.id])
	var crate: Dictionary = _view.crates[holding.id]
	if _chops() and _cut_for(crate) != "":
		return _idea("chop", {"style": _cut_for(crate)}, "chopping_board", CHOPPING_SECONDS)
	for pot in MINDER:
		if _leads(MINDER[pot]) and _view.pots[pot].crate == null and _next_for(pot) == crate.id:
			return _idea("load_pot", {"pot": pot}, "pots")
	return _idea("put", {"spot": "shelf"}, "shelves")


func _deliver(plate: Dictionary) -> Dictionary:
	var fans := _waiting_for(plate.dish)
	if fans.is_empty() or _should_hand_over():
		return _idea("leave_plate", {}, "pass")
	var mine: Array = fans.filter(func(d): return d.id == _plated_for)
	var diner: Dictionary = _my_share(fans) if mine.is_empty() else mine[0]
	return _idea("serve", {"diner": diner.id}, "yard")


# With more to plate up, the builder stays in the kitchen and the Grower takes plates out.
func _should_hand_over() -> bool:
	if _jobs.has("grower") or not _jobs.has("builder") or _at == "yard":
		return false
	var growers := _with_job("grower")
	if growers.is_empty() or _view.players[growers[0]].holding != null:
		return false
	return _without_a_plate().any(func(d): return not _plate_for(d).is_empty())


func _waiting_for(dish: String) -> Array:
	return _ordered().filter(func(d): return BotMenu.would_do(_view, dish, _want_of(d)) and not _is_taken(d))


func _is_taken(diner: Dictionary) -> bool:
	return taken.has(diner.id) and diner.patience > HELP_BELOW_SECONDS


func _carry() -> Dictionary:
	var loose: Array = _view.crates.values().filter(func(c): return c.where in ["road", "ground"] and _is_needed(c))
	if loose.is_empty() or (_stays_by_the_pots() and _view.clock < LEFT_ON_THE_ROAD_SECONDS):
		return {}
	var carriers := _with_job("yard_boss") + _with_job("builder")
	if carriers.has(_me):
		loose.reverse()
		return _idea("take", {"crate": loose[carriers.find(_me) % loose.size()].id}, "drop")
	return _idea("take", {"crate": _my_share(loose).id}, "drop")


# Morning crates are the builder's and the Yard Boss's to bring in. The Cook and the fire person help if they're slow.
func _stays_by_the_pots() -> bool:
	return _view.phase == "prep" and (_jobs.has("cook") or _jobs.has("fire")) and not _jobs.has("builder")


# Worth carrying in if tonight's board uses it.
func _is_needed(crate: Dictionary) -> bool:
	return _view.board.any(func(dish): return Food.DISH_PARTS[dish].any(func(parts): return parts.has(crate.kind)))


static func _portions(crates: Array) -> int:
	return crates.reduce(func(sum, c): return sum + c.portions, 0)


# Grower.

func _pick() -> Dictionary:
	var bed := _bed_to_pick()
	return {} if bed == "" else _idea("pick", {"bed": bed}, bed)


func _bed_to_pick() -> String:
	if plain == "grower":
		for bed in ["hill", "creek"]:
			if not _was_picked_today(bed) and _view.beds[bed].crates > 0:
				return bed
		return ""
	if _view.board.has("salad") and not _view.crates.values().any(BotMenu.is_salad_tomato):
		return "creek" if _view.beds.creek.crates > 0 else ""
	return _bed_for_sauce() if _portions(_for_the_menu("tomato")) < _sauce_plates() else ""


# The hill only has two crates, so no more than one a day. The other keeps ripening.
func _bed_for_sauce() -> String:
	for bed in ["hill", "creek"]:
		if bed == "hill" and _was_picked_today(bed):
			continue
		if _view.beds[bed].crates > 0 and _view.beds[bed].ripeness >= BARELY_RIPE:
			return bed
	return ""


func _was_picked_today(bed: String) -> bool:
	return _view.crates.values().any(func(c): return c.bed == bed and c.good_until_day == _view.day + Tuning.FOOD_KEEPS_EXTRA_DAYS)


func _plates_needing(kind: String) -> int:
	return _sauce_plates() if kind == "tomato" else _plates_for(["smoky", "hearty"])


func _sauce_plates() -> int:
	var wants := ["mild"] if _view.board.has("parmy") else []
	if _view.board.has("roll") and _beef_heat() == "smoke":
		wants.append("smoky")
	elif _view.board.has("roll") and not _view.board.has("parmy"):
		wants.append("hearty")
	return _plates_for(wants)


# Tonight's diners with these wants, counting whoever the Sign brings.
func _plates_for(wants: Array) -> int:
	var plates := 0
	for want in wants:
		plates += _plan().crowd[want]
		if Yard.SIGN_LINES.get(_view.yard.sign.line) == want:
			plates += Tuning.SIGN_DINERS
	return plates


func _open_crock() -> Dictionary:
	if _view.day < Tuning.PICKLE_CROCK_DAY or _view.crock.crates == 0:
		return {}
	return _idea("open_crock", {}, "shelves")


# The chopping board. Mostly the Grower's, and the Yard Boss helps in the prep.

func _chops() -> bool:
	return _jobs.has("grower") or (_jobs.has("yard_boss") and not _jobs.has("cook") and not _is_serving())


# While the pot's busy, the next lot gets chopped. If the pot's free, the Cook shouldn't have to wait for it.
func _chop_next() -> Dictionary:
	if not _chops() or _view.pots.sauce.crate == null:
		return {}
	var whole: Array = _view.crates.values().filter(func(c): return c.where == "shelf" and _cut_for(c) != "")
	return {} if whole.is_empty() else _idea("take", {"crate": whole[0].id}, "shelves")


# "" if it should stay whole, for salads or because tonight doesn't need it.
func _cut_for(crate: Dictionary) -> String:
	if plain == "grower" or always_cuts == "whole" or crate.kind != "tomato" or crate.cut != "" or crate.cooked:
		return ""
	var lots := _lots_to_boil()
	if lots == 0 or not _for_the_menu("tomato").any(func(c): return c.id == crate.id):
		return ""
	return always_cuts if always_cuts != "" else BotMenu.cut_for(lots, _is_in_time(crate), _view.board.has("parmy"))


# Crates of sauce tonight still needs, not counting what's cooked or in the pot.
func _lots_to_boil() -> int:
	var under_way: Array = _for_the_menu("tomato").filter(func(c): return c.where == "pot" or not BotMenu.is_raw(c))
	return maxi(ceili((_sauce_plates() - _portions(under_way)) / float(Tuning.CRATE_PORTIONS)), 0)


# Could it boil down whole or chunky before dusk, after whatever's in the pot?
func _is_in_time(crate: Dictionary) -> bool:
	if _is_serving():
		return false
	var wait := BOARD_TO_POT_SECONDS * slowness
	if _view.pots.sauce.crate != null:
		var inside: Dictionary = _view.crates[_view.pots.sauce.crate]
		wait += BotMenu.seconds_to_boil(inside, _heats_for(inside)[0], inside.cut)
	return _view.clock + wait + BotMenu.seconds_to_boil(crate, _heats_for(crate)[0], "") < Tuning.PREP_SECONDS


# Pots. The Cook minds the sauce and the fire person minds the meat.

func _mind_sauce() -> Dictionary:
	return _mind_pot("sauce")


func _mind_meat() -> Dictionary:
	return _mind_pot("meat")


func _mind_pot(pot: String) -> Dictionary:
	if not _leads(MINDER[pot]):
		return {}
	if _view.pots[pot].crate == null:
		var next := _next_for(pot)
		return {} if next == 0 else _idea("take", {"crate": next}, "shelves")
	return _mind_raw(pot) if _is_still_cooking(pot) else _mind_cooked(pot)


# Sauce burns on a flame the moment nobody stirs it, and smoked meat turns harsh soon after it's ready.
func _cant_leave(pot: String) -> bool:
	var inside: Dictionary = _view.pots[pot]
	if not _leads(MINDER[pot]) or inside.crate == null or inside.lid or not _is_still_cooking(pot):
		return false
	if pot == "sauce":
		return inside.fire.heat in ["flame", ""]
	return inside.fire.heat == "smoke" and _view.crates[inside.crate].kg < NEARLY_BOILED_DOWN_KG


# Smoked meat is ready when the pot says so, which can be a little after it's boiled down.
func _is_still_cooking(pot: String) -> bool:
	var inside: Dictionary = _view.pots[pot]
	var crate: Dictionary = _view.crates[inside.crate]
	if BotMenu.is_raw(crate):
		return true
	return pot == "meat" and inside.fire.heat == "smoke" and inside.says == "" and _beef_heat() == "smoke" and Food.words(crate).contains("bitter")


func _mind_raw(pot: String) -> Dictionary:
	var inside: Dictionary = _view.pots[pot]
	if inside.fire.heat == "":
		return {}
	var suits: bool = inside.fire.heat in _heats_for(_view.crates[inside.crate])
	if inside.lid == suits:
		return _idea("lid", {"pot": pot, "on": not suits}, "pots")
	if suits and pot == "sauce" and inside.fire.heat == "flame" and inside.stirred_until - _view.now < STIR_AGAIN_BELOW_SECONDS * slowness:
		return _idea("stir", {"pot": pot}, "pots")
	return {}


func _mind_cooked(pot: String) -> Dictionary:
	var inside: Dictionary = _view.pots[pot]
	var done := _raw_for(pot) != 0
	if _is_serving():
		var hot_left: float = _view.crates[inside.crate].hot_until - _view.now
		done = hot_left >= (HEATED_SECONDS if inside.fire.heat != "" else REHEAT_BELOW_SECONDS)
	if done:
		return _idea("pull_pot", {"pot": pot}, "pots")
	if inside.fire.heat in ["flame", "smoke"] and not inside.lid:
		return _idea("lid", {"pot": pot, "on": true}, "pots")
	return {}


func _is_serving() -> bool:
	return _view.phase in Yard.SERVING


# The id of a crate on the shelf or in my hands, or 0.
func _next_for(pot: String) -> int:
	var raw := _raw_for(pot)
	if raw != 0 or (not _is_serving() and _view.clock < WARM_UP_FROM):
		return raw
	return _coolest(FOOD_IN[pot])


# Enough for tonight gets cooked in the prep, if there's time to finish it. At dusk, more goes on only once it's run out.
func _raw_for(pot: String) -> int:
	var kind: String = FOOD_IN[pot]
	if not _pot_kinds().has(kind) or not _can_start(kind):
		return 0
	var crates := _for_the_menu(kind)
	var cooked: Array = crates.filter(func(c): return not BotMenu.is_raw(c))
	if _portions(cooked) >= (1 if _is_serving() else _plates_needing(kind)):
		return 0
	var ready: Array = crates.filter(func(c): return BotMenu.is_raw(c) and _in_reach(c) and (_is_serving() or cooked.is_empty() or _has_time_to_cook(c)))
	return 0 if ready.is_empty() else ready[0].id


func _has_time_to_cook(crate: Dictionary) -> bool:
	var heat: String = _heats_for(crate)[0]
	return _view.clock + BotMenu.seconds_to_boil(crate, heat, crate.cut) < Tuning.PREP_SECONDS


# The coldest crate, once even the hottest is nearly cold.
func _coolest(kind: String) -> int:
	if not _pot_kinds().has(kind) or (kind == "tomato" and not _view.board.has("parmy")):
		return 0
	var cooked: Array = _for_the_menu(kind).filter(func(c): return not BotMenu.is_raw(c) and _in_reach(c))
	cooked.sort_custom(func(a, b): return a.hot_until < b.hot_until)
	if cooked.is_empty() or cooked.back().hot_until - _view.now >= REHEAT_BELOW_SECONDS:
		return 0
	return cooked.front().id


func _in_reach(crate: Dictionary) -> bool:
	return crate.where in ["shelf", "held:" + _me]


func _can_start(kind: String) -> bool:
	return kind == "tomato" or _is_serving() or _has_news() or _view.clock >= START_BEEF_WITHOUT_NEWS


func _pot_kinds() -> Array:
	return (["tomato"] if _sauce_plates() > 0 else []) + (["beef"] if _view.board.has("roll") else [])


# Crates of this kind that tonight's board uses cooked. One creek crate stays raw for the salads.
func _for_the_menu(kind: String) -> Array:
	var crates: Array = _view.crates.values().filter(func(c): return c.kind == kind)
	if kind == "tomato" and _view.board.has("salad"):
		var fresh: Array = crates.filter(BotMenu.is_salad_tomato)
		if not fresh.is_empty():
			crates.erase(fresh[0])
	return crates


func _is_watching_pot() -> bool:
	return MINDER.keys().any(func(pot): return _leads(MINDER[pot]) and _is_cooking_away(_view.pots[pot]))


func _is_cooking_away(inside: Dictionary) -> bool:
	return inside.crate != null and inside.fire.heat != "" and not inside.lid and BotMenu.is_raw(_view.crates[inside.crate])


# Fires.

func _beef_heat() -> String:
	return _beef_note.heat if _beef_note.heat != "" else _plan().beef_heat


func _heats_for(crate: Dictionary) -> Array:
	if plain == "fire":
		return ["coals"]
	if not BotMenu.is_raw(crate) and not (crate.kind == "beef" and _is_still_cooking("meat")):
		return ANY_HEAT
	if crate.kind == "beef" and _beef_heat() == "smoke":
		return ["smoke"]
	return ["flame", "coals"]


# The crate in this pot, or the one on its way there.
func _crate_to_heat(pot: String) -> Variant:
	if _view.pots[pot].crate != null:
		return _view.crates[_view.pots[pot].crate]
	for crate in _view.crates.values():
		if crate.kind == FOOD_IN[pot] and _pot_kinds().has(crate.kind) and crate.where.begins_with("held:"):
			if _with_job(MINDER[pot]).has(crate.where.trim_prefix("held:")):
				return crate
	return null


func _tend_sauce_fire() -> Dictionary:
	return _tend_fire("sauce")


func _tend_meat_fire() -> Dictionary:
	return _tend_fire("meat")


func _tend_fire(pot: String) -> Dictionary:
	if not _leads("fire") or not _pot_kinds().has(FOOD_IN[pot]):
		return {}
	var crate: Variant = _crate_to_heat(pot)
	if crate == null and not _is_serving():
		return {}
	var fire: Dictionary = _view.pots[pot].fire
	var heats: Array = _any_heat() if crate == null else _heats_for(crate)
	if fire.heat in heats and fire.seconds_left >= FEED_BELOW_SECONDS:
		return {}
	for heat in heats:
		for bundle in _view.rack:
			if bundle.heat == heat and bundle.label in FIRES_FOR[pot]:
				return _idea("light", {"pot": pot, "fire": bundle.id}, "rack")
	for heat in ([fire.heat] if fire.heat in heats else []) + heats:
		if _view.wood[LOG_FOR[heat]] > 0:
			return _idea("feed", {"pot": pot, "log": LOG_FOR[heat]}, "pots")
	return {}


func _any_heat() -> Array:
	return ["coals"] if plain == "fire" else ANY_HEAT


# Lays the fires tonight will need, so each is ready on the rack.
func _lay_fire() -> Dictionary:
	if not _leads("fire"):
		return {}
	for job in _fires_to_lay():
		if not _view.rack.any(func(b): return b.label == job.label) and _has_wood(job.heat):
			return _laying(job.heat, job.label)
	return {}


func _fires_to_lay() -> Array:
	if _is_serving():
		var burn_time: float = _view.rack.reduce(func(sum, b): return sum + Tuning.LAID_FIRE_SECONDS[b.heat], 0.0)
		for pot in _view.pots.values():
			burn_time += pot.fire.seconds_left
		if burn_time >= _pot_kinds().size() * (Tuning.DUSK_SECONDS - _view.clock):
			return []
		return [{"heat": "coals", "label": DUSK_LABELS[0]}]
	var out := []
	var kinds := _pot_kinds()
	if kinds.has("tomato") and _still_raw("tomato"):
		out.append({"heat": "coals" if plain == "fire" else "flame", "label": SAUCE_LABEL})
	if kinds.has("beef") and _still_raw("beef") and _has_news() and _beef_note.heat == "":
		out.append({"heat": _beef_heat(), "label": BEEF_LABEL})
	for label in DUSK_LABELS:
		out.append({"heat": "coals", "label": label})
	return out


# True while there's a crate still to cook, even if it hasn't been picked or carried in yet.
func _still_raw(kind: String) -> bool:
	var crates := _for_the_menu(kind)
	return crates.is_empty() or crates.any(func(c): return BotMenu.is_raw(c) and c.where != "pot")


func _has_wood(heat: String) -> bool:
	var logs: Dictionary = Tuning.LAID_FIRE_WOOD[heat]
	return logs.keys().all(func(log): return _view.wood[log] >= logs[log])


static func _laying(heat: String, label: String) -> Dictionary:
	var logs := []
	for log in Tuning.LAID_FIRE_WOOD[heat]:
		for i in Tuning.LAID_FIRE_WOOD[heat][log]:
			logs.append(log)
	return _idea("lay_fire", {"logs": logs, "label": label}, "wood")


# Yard Boss.

func _answer_radio() -> Dictionary:
	return {} if _has_news() else _idea("answer_radio", {}, "radio")


func _pass_on_board() -> Dictionary:
	if _news.is_empty() or _view.board == _plan().board:
		return {}
	return _idea("set_board", {"dishes": _plan().board}, "")


# A laid fire with a label is how bots tell each other what the beef needs.
func _pass_on_beef() -> Dictionary:
	var smoky: bool = _plan().beef_heat == "smoke"
	if _news.is_empty() or smoky == (_beef_heat() == "smoke") or not _view.board.has("roll"):
		return {}
	for heat in (["smoke"] if smoky else ["flame", "coals"]):
		if _has_wood(heat):
			return _laying(heat, BEEF_LABEL)
	return {}


func _park() -> Dictionary:
	var on_the_road: Array = _view.yard.vehicles.filter(func(v): return v.square == 0)
	on_the_road.sort_custom(func(a, b): return a.seconds_left < b.seconds_left)
	for vehicle in on_the_road:
		var square := _first_gap(vehicle.squares)
		if square > 0:
			return _idea("park", {"vehicle": vehicle.id, "square": square}, "yard")
	return {}


func _first_gap(squares: int) -> int:
	var parked: Array = _view.yard.vehicles.filter(func(v): return v.square > 0)
	for square in range(1, _view.yard.squares - squares + 2):
		if not parked.any(func(v): return square < v.square + v.squares and v.square < square + squares):
			return square
	return 0


func _take_order() -> Dictionary:
	var boss: String = _with_job("yard_boss").front() if not _with_job("yard_boss").is_empty() else _crew()[0]
	var waiting: Array = _view.yard.diners.filter(func(d): return not _is_done(d) and not _has_ordered(d) and _my_turn(d.id, boss, LEND_A_HAND_SECONDS))
	waiting.sort_custom(func(a, b): return a.patience < b.patience)
	return {} if waiting.is_empty() else _idea("take_order", {"diner": waiting[0].id}, "yard")


# What they came for, from what they said. If orders are only "A feed, thanks.", it's a guess from the forecast.
func _want_of(diner: Dictionary) -> String:
	if plain != "yard_boss":
		return BotMenu.want_behind(diner.says)
	var likely := BotMenu.dealt(_view.forecast.guess)
	return likely[_order_number.get(diner.id, 0) % likely.size()]


static func _is_done(diner: Dictionary) -> bool:
	return diner.served or diner.patience <= 0.0


func _has_ordered(diner: Dictionary) -> bool:
	return _view.yard.orders.has(diner.id) or _view.yard.bell.held.has(diner.id)


func _ordered() -> Array:
	var out := []
	for id in _view.yard.orders:
		out.append_array(_view.yard.diners.filter(func(d): return d.id == id))
	return out


# Plates.

func _take_from_pass() -> Dictionary:
	var ready: Array = _view.plates.values().filter(func(p): return p.where == "pass" and not _is_cold(p))
	var growers := _with_job("grower")
	var server: String = _me if growers.is_empty() else growers[0]
	var wanted: Array = ready.filter(func(p): return _waiting_for(p.dish).size() > _plates_out(p.dish) and _my_turn([p.id, "pass"], server, LEND_A_HAND_SECONDS))
	var plate: Variant = _my_share(wanted)
	return {} if plate == null else _idea("take_plate", {"plate": plate.id}, "pass")


func _plates_out(dish: String) -> int:
	return _view.plates.values().filter(func(p): return p.dish == dish and p.where != "pass").size()


func _is_cold(plate: Dictionary) -> bool:
	return plate.parts.any(func(part): return part.kind == Food.COLD_KIND.get(plate.dish) and part.hot_until <= _view.now)


func _plate_up() -> Dictionary:
	for diner in _without_a_plate():
		if _plater.has(diner.id) and _my_turn([diner.id, "plate"], _plater[diner.id], PLATE_SHOWS_SECONDS * slowness):
			return _idea("plate", _plate_for(diner), "shelves", PLATING_SECONDS).merged({"diner": diner.id})
	return {}


# Once an order can be plated up, it's one person's until they've had a fair go. Everyone works this out the same way.
func _share_out_plates() -> void:
	var still_open := {}
	for diner in _without_a_plate():
		var plate := _plate_for(diner)
		if plate.is_empty():
			_noticed.erase([diner.id, "plate"])
			continue
		_noticed.get_or_add([diner.id, "plate"], _view.now)
		still_open[diner.id] = _plater.get(diner.id, "")
		if still_open[diner.id] == "":
			still_open[diner.id] = _who_plates(plate, _plater.values() + still_open.values())
	_plater = still_open


func _plate_for(diner: Dictionary) -> Dictionary:
	return BotMenu.plate_for(_view, _want_of(diner), plain != "grower")


func _without_a_plate() -> Array:
	var made := {}
	for plate in _view.plates.values():
		if not _is_cold(plate):
			made[plate.dish] = made.get(plate.dish, 0) + 1
	var out := []
	for diner in _ordered():
		var want := _want_of(diner)
		var covered: Array = made.keys().filter(func(dish): return made[dish] > 0 and BotMenu.would_do(_view, dish, want))
		if covered.is_empty():
			if not _is_taken(diner):
				out.append(diner)
		else:
			made[covered[0]] -= 1
	return out


# Each order goes to the next person with free hands. The builder has first call,
# except that salads and anything with a splash go to the Grower. The Yard Boss is furthest from the shelves.
func _who_plates(plate: Dictionary, taken: Array) -> String:
	var is_growers: bool = plate.dish == "salad" or plate.splash != null
	var order := []
	for job in (["grower", "builder"] if is_growers else ["builder", "grower"]) + ["fire", "cook", "yard_boss"]:
		order.append_array(_with_job(job).filter(func(name): return not order.has(name)))
	var free: Array = order.filter(func(name): return not taken.has(name) and _view.players[name].holding == null)
	return order[0] if free.is_empty() else free[0]


# Builder.

func _patch() -> Dictionary:
	if plain == "builder":
		return {}
	var loose: Array = _view.yard.vehicles.filter(func(v): return v.loose and v.square > 0)
	for vehicle in loose:
		if _my_turn([vehicle.id, "patch"], _with_job("builder").back(), WALK_SECONDS + PATCHING_SECONDS + 1.0):
			return _idea("patch", {"vehicle": vehicle.id}, "yard", PATCHING_SECONDS)
	return {}


func _build() -> Dictionary:
	if not _leads("builder"):
		return {}
	var what := _what_to_build()
	if what == "":
		return {}
	var short: int = {"parking": Tuning.PARKING_PLANKS, "bench": Tuning.BENCH_PLANKS}[what] - _view.wood.planks
	if short <= 0:
		return _idea("build", {"what": what, "cell": _free_bench_cell()}, "yard" if what == "parking" else "benches", BUILDING_SECONDS)
	if short <= Tuning.EXTRA_PLANKS and not _view.today.planks_bought and _view.money >= Tuning.EXTRA_PLANKS_COST:
		return _idea("buy", {"item": "planks"}, "drop")
	return {}


# Stretch the yard once, and again only if vehicles had to drive on. Otherwise, seats.
func _what_to_build() -> String:
	if plain == "builder":
		return "bench" if Building.benches(_view) < 1 else ""
	var never_stretched: bool = _view.yard.squares == Tuning.YARD_SQUARES
	var was_full: bool = not _view.last_night.get("drove_on", []).is_empty()
	if stretches_yard and (never_stretched or was_full) and not _view.today.parking_built:
		return "parking"
	return "bench" if Building.benches(_view) < MOST_BENCHES else ""


func _free_bench_cell() -> Vector2i:
	var taken: Array = _view.builds.map(func(b): return b.cell)
	for x in range(Layout.BENCH_AREA.position.x, Layout.BENCH_AREA.end.x, 2):
		var cell := Vector2i(x, Layout.BENCH_AREA.position.y)
		if not taken.has(cell):
			return cell
	return Layout.BENCH_AREA.position
