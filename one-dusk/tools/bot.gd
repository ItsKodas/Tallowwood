class_name Bot
extends BotBody

# One simple player, for tests and empty seats. It knows what each job does and when it's worth doing.

const PLATING_SECONDS := 6.0
const BUILDING_SECONDS := 8.0
const PATCHING_SECONDS := 10.0
const LEND_A_HAND_SECONDS := 5.0
const PLATE_SHOWS_SECONDS := 11.0
const LEFT_ON_THE_ROAD_SECONDS := 40.0
const HEATED_SECONDS := 50.0
const REHEAT_BELOW_SECONDS := 15.0
const WARM_UP_FROM := Tuning.PREP_SECONDS - 35.0
const FEED_BELOW_SECONDS := 8.0
const STIR_AGAIN_BELOW_SECONDS := 1.5
const START_BEEF_WITHOUT_NEWS := 80.0
const MOST_BENCHES := 3
const NEARLY_GONE := 4
const KEEP_MONEY := 16
const BARELY_RIPE := 2
const BEEF_LABEL := "BEEF"
const SAUCE_LABEL := "SAUCE"
const DUSK_LABELS := ["DUSK 1", "DUSK 2"]
const LOG_FOR := {"coals": "dry_gum", "flame": "dry_pine", "smoke": "green_gum"}
const ANY_HEAT := ["coals", "flame", "smoke"]

var stretches_yard := true

var _turns := {}
var _done_this_pause := {}
var _news := {}
var _beef_note := {"id": 0, "heat": ""}
var _plated_for := 0
var _carried := 0
var _picked_hill := false


# The radio's answer. Call this if it arrives later, as it does over the network.
func hear(news: String) -> void:
	_news = BotMenu.changes_in(news)


# Planning.

func _plan_tonight(ask: Callable) -> void:
	if _done_this_pause.get("day") != _view.day:
		_done_this_pause = {"day": _view.day}
		_forget_today()
	var plan := _plan()
	if _leads("cook") and _view.board != plan.board and _once("board"):
		ask.call("set_board", {"dishes": plan.board})
	elif _leads("yard_boss") and _once("sign"):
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
	_turns = {}
	_news = {}
	_carried = 0
	_picked_hill = false
	_beef_note = {"id": 0, "heat": ""}


func _plan() -> Dictionary:
	return BotMenu.plan(_view.forecast.guess, _news)


# Nobody should have to wait for the clock, but the radio and the pot can't be left half done.
func _all_set() -> bool:
	if _jobs.has("yard_boss") and _view.forecast.heard_by == "":
		return false
	return not _jobs.has("cook") or _pot_kinds().all(_is_all_cooked)


func _is_all_cooked(kind: String) -> bool:
	var crates := _for_the_menu(kind)
	return not crates.is_empty() and not crates.any(BotMenu.is_raw)


func _remember(idea: Dictionary, answer: Variant) -> void:
	if idea.action == "take" and idea.at == "drop":
		_carried += 1
	if idea.args.get("bed") == "hill":
		_picked_hill = true
	if idea.has("diner"):
		_plated_for = idea.diner
	if idea.action == "answer_radio" and answer is Dictionary and answer.ok:
		hear(answer.why)


# What to think of first, by phase and job.
func _thoughts() -> Array[Callable]:
	if _view.players[_me].holding != null:
		return [_empty_my_hands]
	var out: Array[Callable] = []
	if _view.phase == "dusk":
		_add(out, "yard_boss", [_park])
		_add(out, "cook", [_mind_pot])
		_add(out, "fire", [_tend_fire])
		out.append(_take_from_pass)
		_add(out, "yard_boss", [_take_order])
		_add(out, "builder", [_patch])
		_add(out, "grower", [_open_crock])
		out.append_array([_plate_up, _take_order, _carry])
		_add(out, "builder", [_build])
		_add(out, "fire", [_lay_fire])
	else:
		_add(out, "cook", [_mind_pot])
		_add(out, "fire", [_tend_fire])
		_add(out, "yard_boss", [_answer_radio, _pass_on_board, _pass_on_beef])
		_add(out, "grower", [_pick, _open_crock])
		_add(out, "fire", [_lay_fire])
		_add(out, "yard_boss", [_carry])
		_add(out, "builder", [_carry, _build])
		out.append(_carry)
	return out


func _look_around() -> void:
	for diner in _view.yard.diners:
		if not _is_done(diner) and not _has_ordered(diner):
			_noticed.get_or_add(diner.id, _view.now)
	for diner in _ordered():
		if not _turns.has(diner.id) and BotMenu.want_behind(diner.says) != "light":
			_turns[diner.id] = _turns.size()
	for bundle in _view.rack:
		if bundle.label == BEEF_LABEL and bundle.id > _beef_note.id:
			_beef_note = {"id": bundle.id, "heat": bundle.heat}


# Hands.

# On a slow connection, what I put down may only leave my hands once I'm on my way with it.
func _empty_my_hands() -> Dictionary:
	var holding: Variant = _view.players[_me].holding
	if holding == null:
		return {}
	if holding.what == "plate":
		return _deliver(_view.plates[holding.id])
	var crate: Dictionary = _view.crates[holding.id]
	if _jobs.has("cook") and _view.pot.crate == null and _next_for_pot() == crate.id:
		return _idea("load_pot", {}, "pot")
	return _idea("put", {"spot": "shelf"}, "shelves")


func _deliver(plate: Dictionary) -> Dictionary:
	var fans := _waiting_for(plate.dish)
	if fans.is_empty():
		return _idea("leave_plate", {}, "pass")
	var mine: Array = fans.filter(func(d): return d.id == _plated_for)
	var diner: Dictionary = _my_share(fans) if mine.is_empty() else mine[0]
	return _idea("serve", {"diner": diner.id}, "yard")


func _waiting_for(dish: String) -> Array:
	return _ordered().filter(func(d): return BotMenu.would_do(_view, dish, BotMenu.want_behind(d.says)))


func _carry() -> Dictionary:
	var loose: Array = _view.crates.values().filter(func(c): return c.where in ["road", "ground"] and _is_needed(c))
	if loose.is_empty() or (_has_better_things_to_do() and _view.clock < LEFT_ON_THE_ROAD_SECONDS):
		return {}
	var carriers := _with_job("yard_boss") + _with_job("builder")
	if carriers.has(_me):
		loose.reverse()
		return _idea("take", {"crate": loose[carriers.find(_me) % loose.size()].id}, "drop")
	return _idea("take", {"crate": _my_share(loose).id}, "drop")


# Early in the prep, the Yard Boss brings in two, then heads for the radio. The cook and the fire keeper stay near the pot.
func _has_better_things_to_do() -> bool:
	if _view.phase != "prep":
		return false
	if _jobs.has("yard_boss"):
		return _carried >= Tuning.YARD_BOSS_CARRIES
	return _jobs.has("cook") or (_jobs.has("fire") and not _jobs.has("builder"))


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
	if _view.board.has("salad") and not _view.crates.values().any(BotMenu.is_salad_tomato):
		return "creek" if _view.beds.creek.crates > 0 else ""
	return _bed_for_sauce() if _portions(_for_the_menu("tomato")) < _sauce_plates() else ""


# The hill only has two crates, so no more than one a day. The other keeps ripening.
func _bed_for_sauce() -> String:
	for bed in ["hill", "creek"]:
		if bed == "hill" and _picked_hill:
			continue
		if _view.beds[bed].crates > 0 and _view.beds[bed].ripeness >= BARELY_RIPE:
			return bed
	return ""


# Plates that will need cooked tomato tonight, counting whoever the Sign brings.
func _sauce_plates() -> int:
	var wants := ["mild"] if _view.board.has("parmy") else []
	if _view.board.has("roll") and _beef_heat() == "smoke":
		wants.append("smoky")
	elif _view.board.has("roll") and not _view.board.has("parmy"):
		wants.append("hearty")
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


# Cook.

func _mind_pot() -> Dictionary:
	if not _leads("cook"):
		return {}
	if _view.pot.crate == null:
		var next := _next_for_pot()
		return {} if next == 0 else _idea("take", {"crate": next}, "shelves")
	var crate: Dictionary = _view.crates[_view.pot.crate]
	return _mind_raw(crate) if BotMenu.is_raw(crate) else _mind_cooked(crate)


func _mind_raw(crate: Dictionary) -> Dictionary:
	if _view.fire.heat == "":
		return {}
	var suits: bool = _view.fire.heat in _heats_for(crate)
	if _view.pot.lid == suits:
		return _idea("lid", {"on": not suits}, "pot")
	if suits and crate.kind == "tomato" and _view.fire.heat == "flame" and _view.pot.stirred_until - _view.now < STIR_AGAIN_BELOW_SECONDS:
		return _idea("stir", {}, "pot")
	return {}


func _mind_cooked(crate: Dictionary) -> Dictionary:
	var done := _raw_for_pot() != 0
	if _is_serving():
		done = crate.hot_until - _view.now >= (HEATED_SECONDS if _view.fire.heat != "" else REHEAT_BELOW_SECONDS)
	if done:
		return _idea("pull_pot", {}, "pot")
	if _view.fire.heat in ["flame", "smoke"] and not _view.pot.lid:
		return _idea("lid", {"on": true}, "pot")
	return {}


func _is_serving() -> bool:
	return _view.phase == "dusk"


# The id of a crate on the shelf or in my hands, or 0.
func _next_for_pot() -> int:
	var raw := _raw_for_pot()
	if raw != 0 or (not _is_serving() and _view.clock < WARM_UP_FROM):
		return raw
	return _coolest()


# Whatever has next to nothing cooked goes first. Spares are only for the prep, once everything else is done.
func _raw_for_pot() -> int:
	var enough := 1 if _is_serving() else NEARLY_GONE
	var spare := 0
	var still_waiting := _is_serving()
	for kind in _pot_kinds():
		var crates := _for_the_menu(kind)
		var raw: Array = crates.filter(func(c): return BotMenu.is_raw(c) and c.where != "pot")
		if raw.is_empty():
			continue
		var ready: Array = raw.filter(_in_reach) if _can_start(kind) else []
		var is_missing := _portions(crates) - _portions(raw) < enough
		if is_missing and not ready.is_empty():
			return ready[0].id
		still_waiting = still_waiting or is_missing
		spare = spare if ready.is_empty() else ready[0].id
	return 0 if still_waiting else spare


# For the kind that will be cold soonest, its coldest crate.
func _coolest() -> int:
	var coolest := 0
	var least_heat := REHEAT_BELOW_SECONDS
	for kind in _pot_kinds():
		if kind == "tomato" and not _view.board.has("parmy"):
			continue
		var cooked: Array = _for_the_menu(kind).filter(func(c): return not BotMenu.is_raw(c) and _in_reach(c))
		if cooked.is_empty():
			continue
		cooked.sort_custom(func(a, b): return a.hot_until < b.hot_until)
		var heat_left: float = cooked.back().hot_until - _view.now
		if heat_left < least_heat:
			least_heat = heat_left
			coolest = cooked.front().id
	return coolest


func _in_reach(crate: Dictionary) -> bool:
	return crate.where in ["shelf", "held:" + _me]


func _can_start(kind: String) -> bool:
	return kind == "tomato" or _is_serving() or _view.forecast.heard_by != "" or _view.clock >= START_BEEF_WITHOUT_NEWS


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
	if not _jobs.has("cook") or _view.pot.crate == null or _view.fire.heat == "" or _view.pot.lid:
		return false
	return BotMenu.is_raw(_view.crates[_view.pot.crate])


# Fire.

func _beef_heat() -> String:
	return _beef_note.heat if _beef_note.heat != "" else _plan().beef_heat


func _heats_for(crate: Dictionary) -> Array:
	if not BotMenu.is_raw(crate):
		return ANY_HEAT
	if crate.kind == "beef" and _beef_heat() == "smoke":
		return ["smoke"]
	if crate.kind == "tomato" and _needs_slow_fire(crate.bed):
		return ["coals", "flame"]
	return ["flame", "coals"]


# A flame burns off some of the sweetness, even stirred. Barely ripe tomatoes have none to spare.
func _needs_slow_fire(bed: String) -> bool:
	return _view.beds[bed].ripeness <= BARELY_RIPE


# The crate in the pot, or the one on its way there.
func _crate_to_heat() -> Variant:
	if _view.pot.crate != null:
		return _view.crates[_view.pot.crate]
	for crate in _view.crates.values():
		if crate.kind in _pot_kinds() and crate.where.begins_with("held:"):
			if _with_job("cook").has(crate.where.trim_prefix("held:")):
				return crate
	return null


func _tend_fire() -> Dictionary:
	var crate: Variant = _crate_to_heat()
	if not _leads("fire") or (crate == null and not _is_serving()):
		return {}
	var heats: Array = ANY_HEAT if crate == null else _heats_for(crate)
	if _view.fire.heat in heats and _view.fire.seconds_left >= FEED_BELOW_SECONDS:
		return {}
	for heat in heats:
		for bundle in _view.rack:
			if bundle.heat == heat:
				return _idea("light", {"fire": bundle.id}, "rack")
	for heat in ([_view.fire.heat] if _view.fire.heat in heats else []) + heats:
		if _view.wood[LOG_FOR[heat]] > 0:
			return _idea("feed", {"log": LOG_FOR[heat]}, "fire")
	return {}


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
		var burn_time: float = _view.rack.reduce(func(sum, b): return sum + Tuning.LAID_FIRE_SECONDS[b.heat], _view.fire.seconds_left)
		if burn_time >= Tuning.DUSK_SECONDS - _view.clock:
			return []
		return [{"heat": "coals", "label": DUSK_LABELS[0]}]
	var out := []
	var kinds := _pot_kinds()
	if kinds.has("tomato") and _still_raw("tomato"):
		out.append({"heat": _sauce_heat(), "label": SAUCE_LABEL})
	if kinds.has("beef") and _still_raw("beef") and _beef_note.heat == "":
		out.append({"heat": _beef_heat(), "label": BEEF_LABEL})
	for label in DUSK_LABELS:
		out.append({"heat": "coals", "label": label})
	return out


func _sauce_heat() -> String:
	var raw: Array = _for_the_menu("tomato").filter(BotMenu.is_raw)
	var bed: String = _bed_for_sauce() if raw.is_empty() else raw[0].bed
	return "coals" if bed != "" and _needs_slow_fire(bed) else "flame"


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
	var walk := 0.0 if _at == "radio" else WALK_SECONDS
	if _view.forecast.heard_by != "" or _view.clock + walk + HANDS_SECONDS < Tuning.RADIO_FROM_SECONDS:
		return {}
	return _idea("answer_radio", {}, "radio")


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
	var wanted: Array = ready.filter(func(p): return _waiting_for(p.dish).size() > _plates_out(p.dish))
	var plate: Variant = _my_share(wanted)
	return {} if plate == null else _idea("take_plate", {"plate": plate.id}, "pass")


func _plates_out(dish: String) -> int:
	return _view.plates.values().filter(func(p): return p.dish == dish and p.where != "pass").size()


func _is_cold(plate: Dictionary) -> bool:
	return plate.parts.any(func(part): return part.kind == Food.COLD_KIND.get(plate.dish) and part.hot_until <= _view.now)


func _plate_up() -> Dictionary:
	for diner in _without_a_plate():
		var want := BotMenu.want_behind(diner.says)
		var plate := BotMenu.plate_for(_view, want)
		if plate.is_empty():
			_noticed.erase([diner.id, "plate"])
		elif _my_turn([diner.id, "plate"], _who_plates(diner, want), PLATE_SHOWS_SECONDS):
			return _idea("plate", plate, "shelves", PLATING_SECONDS).merged({"diner": diner.id})
	return {}


func _without_a_plate() -> Array:
	var made := {}
	for plate in _view.plates.values():
		if not _is_cold(plate):
			made[plate.dish] = made.get(plate.dish, 0) + 1
	var out := []
	for diner in _ordered():
		var want := BotMenu.want_behind(diner.says)
		var covered: Array = made.keys().filter(func(dish): return made[dish] > 0 and BotMenu.would_do(_view, dish, want))
		if covered.is_empty():
			out.append(diner)
		else:
			made[covered[0]] -= 1
	return out


# Salads fall to the Grower. Whoever isn't cooking or running the yard takes turns at the rest.
func _who_plates(diner: Dictionary, want: String) -> String:
	var growers := _with_job("grower")
	if want == "light" and not growers.is_empty():
		return growers[0]
	var busy := _with_job("cook") + _with_job("yard_boss")
	var free: Array = _crew().filter(func(name): return not busy.has(name))
	if free.is_empty():
		free = _crew()
	return free[_turns.get(diner.id, 0) % free.size()]


# Builder.

func _patch() -> Dictionary:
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
	if short <= Tuning.EXTRA_PLANKS and not _view.today.planks_bought and _view.money >= Tuning.EXTRA_PLANKS_COST + KEEP_MONEY:
		return _idea("buy", {"item": "planks"}, "drop")
	return {}


# Stretch the yard once, and again only if vehicles had to drive on. Otherwise, seats.
func _what_to_build() -> String:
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
