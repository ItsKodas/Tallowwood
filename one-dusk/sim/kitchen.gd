class_name Kitchen
extends RefCounted

const LOG_HEAT := {"dry_gum": "coals", "dry_pine": "flame", "green_gum": "smoke"}
const SPOTS := ["shelf", "ground"]
const NO_FIRE := {"heat": "", "seconds_left": 0.0, "by": []}
const DISH_TAKES := {
	"parmy": "A parmy takes chicken, cheese and cooked tomato.",
	"roll": "A roll takes cooked beef, bread, and cooked tomato or pickle.",
	"salad": "A salad takes whole raw creek tomato, pickle and bread.",
}
const EMPTY_POT := {"crate": null, "lid": false, "lit_seconds": 0.0, "stirred_until": 0.0, "says": ""}
const POT_FOR := {"tomato": "sauce", "beef": "meat"}
const WRONG_POT := {"tomato": "Tomatoes go in the sauce pot.", "beef": "Beef goes in the meat pot."}
const NO_SUCH_POT := "There's no pot there."


static func actions() -> Dictionary:
	return {
		"pick": {"run": _pick, "needs": {"bed": TYPE_STRING}, "phases": World.WORKING},
		"take": {"run": _take, "needs": {"crate": TYPE_INT}, "phases": World.WORKING},
		"put": {"run": _put, "needs": {"spot": TYPE_STRING}, "phases": World.WORKING},
		"chop": {"run": _chop, "needs": {"style": TYPE_STRING}, "phases": World.WORKING},
		"load_pot": {"run": _load_pot, "needs": {"pot": TYPE_STRING}, "phases": World.WORKING},
		"pull_pot": {"run": _pull_pot, "needs": {"pot": TYPE_STRING}, "phases": World.WORKING},
		"lid": {"run": _lid, "needs": {"pot": TYPE_STRING, "on": TYPE_BOOL}, "phases": World.WORKING},
		"stir": {"run": _stir, "needs": {"pot": TYPE_STRING}, "phases": World.WORKING},
		"lay_fire": {"run": _lay_fire, "needs": {"logs": TYPE_ARRAY, "label": TYPE_STRING}, "phases": World.WORKING},
		"light": {"run": _light, "needs": {"pot": TYPE_STRING, "fire": TYPE_INT}, "phases": World.WORKING},
		"feed": {"run": _feed, "needs": {"pot": TYPE_STRING, "log": TYPE_STRING}, "phases": World.WORKING},
		"set_board": {"run": _set_board, "needs": {"dishes": TYPE_ARRAY}, "phases": World.PLANNING},
		"open_crock": {"run": _open_crock, "needs": {}, "phases": World.WORKING},
		"buy": {"run": _buy, "needs": {"item": TYPE_STRING}, "phases": World.WORKING},
		"plate": {"run": _plate, "needs": {"dish": TYPE_STRING, "crates": TYPE_ARRAY}, "phases": World.WORKING},
		"taste": {"run": _taste, "needs": {"plate": TYPE_INT}, "phases": World.WORKING},
		"leave_plate": {"run": _leave_plate, "needs": {}, "phases": World.WORKING},
		"take_plate": {"run": _take_plate, "needs": {"plate": TYPE_INT}, "phases": World.WORKING},
		"scrap_plate": {"run": _scrap_plate, "needs": {"plate": TYPE_INT}, "phases": World.WORKING},
	}


static func setup(world: World) -> void:
	world.state.merge({
		"crates": {},
		"plates": {},
		"beds": {
			"hill": {"crates": Tuning.HILL_BED_CRATES, "ripeness": 0},
			"creek": {"crates": Tuning.CREEK_BED_CRATES, "ripeness": 0},
		},
		"wood": {"dry_gum": 0, "dry_pine": 0, "green_gum": 0, "planks": 0},
		"rack": [],
		"pots": {"sauce": _cold_pot(), "meat": _cold_pot()},
		"board": ["parmy", "roll"],
		"crock": {"crates": Tuning.PICKLE_CROCK_CRATES},
	})
	_ripen_beds(world.state)
	for i in Tuning.START_PICKLE:
		add_crate(world, Food.make("pickle"), "shelf")


static func _cold_pot() -> Dictionary:
	return EMPTY_POT.merged({"fire": NO_FIRE.duplicate(true)})


static func morning(world: World) -> void:
	_throw_out_old_food(world.state)
	var goods := {
		"beef": Tuning.MORNING_BEEF, "chicken": Tuning.MORNING_CHICKEN,
		"cheese": Tuning.MORNING_CHEESE, "bread": Tuning.MORNING_BREAD,
	}
	for kind in goods:
		for i in goods[kind]:
			add_crate(world, Food.make(kind), "road")
	var wood: Dictionary = world.state.wood
	wood.dry_gum += Tuning.MORNING_DRY_GUM
	wood.dry_pine += Tuning.MORNING_DRY_PINE
	wood.green_gum += Tuning.MORNING_GREEN_GUM
	wood.planks += Tuning.MORNING_PLANKS


# A normal morning's goods, and some of everything already on the shelf. The cooked ones stay hot the whole time,
# so nobody has to wait for the pots to serve a plate.
static func practice(world: World) -> void:
	morning(world)
	world.state.board = ["parmy", "roll"]
	for kind in ["chicken", "cheese", "bread"]:
		add_crate(world, Food.make(kind), "shelf")
	for raw in [Food.make("tomato", "hill", world.state.beds.hill.ripeness), Food.make("beef")]:
		var cooked := Food.cook(raw, "coals", (raw.kg - Tuning.MIN_KG) * Tuning.FIRE_SECONDS_PER_KG.coals)
		cooked.hot_until = Tuning.PRACTICE_SECONDS
		add_crate(world, cooked, "shelf")


static func night(world: World) -> void:
	var state := world.state
	_ripen_beds(state)
	for pot in state.pots:
		if state.pots[pot].fire.heat != "":
			_put_fire_out(world, pot)
		state.pots[pot].stirred_until = 0.0
		_update_message(state, state.pots[pot], state.now)
	for crate in state.crates.values():
		crate.hot_until = 0.0
	for id in state.plates.keys():
		remove_plate(state, id)


static func step(world: World, seconds: float) -> void:
	for name in world.state.pots:
		var pot: Dictionary = world.state.pots[name]
		if pot.fire.heat == "":
			continue
		var burning := minf(seconds, pot.fire.seconds_left)
		if pot.crate != null:
			_cook_pot(world.state, pot, burning)
		pot.fire.seconds_left -= burning
		if pot.fire.seconds_left <= Tuning.TOLERANCE:
			_put_fire_out(world, name)
		_update_message(world.state, pot, world.state.now + seconds)


# Crates, for any action file.

static func add_crate(world: World, crate: Dictionary, where: String) -> int:
	crate.id = world.new_id()
	crate["where"] = where
	crate.good_until_day = world.state.day + Tuning.FOOD_KEEPS_EXTRA_DAYS
	if crate.kind == "pickle":
		crate.good_until_day = Tuning.PICKLE_GOOD_UNTIL_DAY
	world.state.crates[crate.id] = crate
	return crate.id


static func remove_crate(state: Dictionary, id: int) -> void:
	for player in state.players.values():
		if _is_crate(player.holding) and player.holding.id == id:
			player.holding = null
	for pot in state.pots.values():
		if pot.crate == id:
			pot.merge(EMPTY_POT, true)
	state.crates.erase(id)


static func credit(thing: Dictionary, player: String) -> void:
	if not thing.by.has(player):
		thing.by.append(player)


static func _is_crate(holding: Variant) -> bool:
	return holding != null and holding.what == "crate"


static func _held_crate(state: Dictionary, player: String) -> Variant:
	var holding: Variant = state.players[player].holding
	return state.crates[holding.id] if _is_crate(holding) else null


# For someone who dropped out, so the others can still get at the only sauce.
static func put_down(state: Dictionary, player: String, position: Vector2) -> void:
	var crate: Variant = _held_crate(state, player)
	var plate: Variant = held_plate(state, player)
	if crate != null:
		_set_down(state, player, "ground")
		crate["position"] = position
	elif plate != null:
		_set_on_pass(state, player)


static func _hand_over(state: Dictionary, player: String, id: int) -> void:
	state.crates[id].erase("position")
	state.crates[id].where = "held:" + player
	state.players[player].holding = {"what": "crate", "id": id}


static func _set_down(state: Dictionary, player: String, where: String) -> void:
	_held_crate(state, player).where = where
	state.players[player].holding = null


static func _throw_out_old_food(state: Dictionary) -> void:
	for id in state.crates.keys():
		if state.crates[id].good_until_day < state.day:
			remove_crate(state, id)


# Beds and carrying.

static func _ripen_beds(state: Dictionary) -> void:
	var sunny := "creek" if state.evening == 2 else "hill"
	for bed in state.beds:
		var ahead := 1 if bed == sunny else 0
		state.beds[bed].ripeness = clampi(state.day + ahead, Tuning.RIPENESS_MIN, Tuning.RIPENESS_MAX)


static func _pick(world: World, player: String, args: Dictionary) -> String:
	var state := world.state
	if not state.beds.has(args.bed):
		return "There's no bed there."
	if state.players[player].holding != null:
		return "Your hands are full."
	var bed: Dictionary = state.beds[args.bed]
	if bed.crates <= 0:
		return "There's nothing left to pick there."
	bed.crates -= 1
	var id := add_crate(world, Food.make("tomato", args.bed, bed.ripeness), "ground")
	credit(state.crates[id], player)
	_hand_over(state, player, id)
	return ""


static func _take(world: World, player: String, args: Dictionary) -> String:
	var state := world.state
	if not state.crates.has(args.crate) or state.crates[args.crate].portions <= 0:
		return "There's none of that one left."
	var where: String = state.crates[args.crate].where
	if where == "pot":
		return "That one's in the pot."
	if where == "held:" + player:
		return "You've already got that one."
	if where.begins_with("held:"):
		return "%s's got that one." % where.trim_prefix("held:")
	if state.players[player].holding != null:
		return "Your hands are full."
	_hand_over(state, player, args.crate)
	return ""


static func _put(world: World, player: String, args: Dictionary) -> String:
	if _held_crate(world.state, player) == null:
		return "You're not carrying a crate."
	if not args.spot in SPOTS:
		return "You can't put it there."
	_set_down(world.state, player, args.spot)
	return ""


# Fine boils down faster, chunky stays hot longer, and only whole ones go in a salad (R40).
static func _chop(world: World, player: String, args: Dictionary) -> String:
	var crate: Variant = _held_crate(world.state, player)
	if crate == null:
		return "You're not carrying a crate."
	if crate.kind != "tomato":
		return "Only tomatoes need chopping."
	if crate.cooked:
		return "That one's already been in the pot."
	if crate.cut != "":
		return "That one's already chopped."
	if not args.style in Food.CUTS:
		return "Chop it fine or chunky."
	crate.cut = args.style
	credit(crate, player)
	return ""


# The pots. Each has its own fire (R32), and anyone may use either.

static func _load_pot(world: World, player: String, args: Dictionary) -> String:
	var state := world.state
	if not state.pots.has(args.pot):
		return NO_SUCH_POT
	var crate: Variant = _held_crate(state, player)
	if crate == null:
		return "You're not carrying a crate."
	if not POT_FOR.has(crate.kind):
		return "That doesn't go in a pot."
	if POT_FOR[crate.kind] != args.pot:
		return WRONG_POT[crate.kind]
	var pot: Dictionary = state.pots[args.pot]
	if pot.crate != null:
		return "There's already something in the pot."
	_set_down(state, player, "pot")
	credit(crate, player)
	pot.merge(EMPTY_POT, true)
	pot.crate = crate.id
	_update_message(state, pot, state.now)
	return ""


static func _pull_pot(world: World, player: String, args: Dictionary) -> String:
	var state := world.state
	if not state.pots.has(args.pot):
		return NO_SUCH_POT
	var pot: Dictionary = state.pots[args.pot]
	if pot.crate == null:
		return "The pot's empty."
	if state.players[player].holding != null:
		return "Your hands are full."
	var crate: Dictionary = state.crates[pot.crate]
	credit(crate, player)
	_hand_over(state, player, crate.id)
	pot.merge(EMPTY_POT, true)
	return ""


static func _lid(world: World, _player: String, args: Dictionary) -> String:
	if not world.state.pots.has(args.pot):
		return NO_SUCH_POT
	var pot: Dictionary = world.state.pots[args.pot]
	if pot.crate == null:
		return "The pot's empty."
	if pot.lid == args.on:
		return "The lid's already %s." % ("on" if args.on else "off")
	pot.lid = args.on
	_update_message(world.state, pot, world.state.now)
	return ""


static func _stir(world: World, player: String, args: Dictionary) -> String:
	var state := world.state
	if not state.pots.has(args.pot):
		return NO_SUCH_POT
	var pot: Dictionary = state.pots[args.pot]
	if pot.crate == null:
		return "The pot's empty."
	if pot.lid:
		return "Take the lid off first."
	if pot.fire.heat == "":
		return "There's no fire under the pot."
	pot.stirred_until = state.now + Tuning.STIR_SECONDS
	_update_message(state, pot, state.now)
	credit(state.crates[pot.crate], player)
	return ""


static func _cook_pot(state: Dictionary, pot: Dictionary, seconds: float) -> void:
	var stirred := clampf(pot.stirred_until - state.now, 0.0, seconds)
	var crate: Dictionary = state.crates[pot.crate]
	crate = Food.cook(crate, pot.fire.heat, stirred, pot.lid, true)
	crate = Food.cook(crate, pot.fire.heat, seconds - stirred, pot.lid, false)
	for player in pot.fire.by:
		credit(crate, player)
	pot.lit_seconds += seconds
	if pot.lit_seconds >= Tuning.HOT_MIN_LIT_SECONDS - Tuning.TOLERANCE:
		crate.hot_until = state.now + seconds + Food.stays_hot_for(crate)
	state.crates[pot.crate] = crate


# Anyone can see this without tasting (R37, R46, R47).
static func _update_message(state: Dictionary, pot: Dictionary, now: float) -> void:
	pot.says = "" if pot.crate == null else _what_the_pot_says(pot, state.crates[pot.crate], now)


static func _what_the_pot_says(pot: Dictionary, crate: Dictionary, now: float) -> String:
	if crate.kind == "beef":
		return Lines.SMOKY_ENOUGH if Food.is_smoky(crate) else ""
	if _is_catching(pot, now):
		return Lines.CATCHING
	if crate.kg <= Tuning.MIN_KG + Tuning.TOLERANCE:
		return Lines.BOILED_DOWN
	return Lines.TOO_WET if pot.fire.heat == "smoke" else ""


# A stir lasts 10 s, so this starts as soon as it wears off. Sauce nobody has stirred yet is catching from the start.
static func _is_catching(pot: Dictionary, now: float) -> bool:
	return pot.fire.heat == "flame" and not pot.lid and pot.stirred_until <= now + Tuning.TOLERANCE


# Wood and fire.

static func _lay_fire(world: World, player: String, args: Dictionary) -> String:
	var state := world.state
	var label: String = args.label.strip_escapes().strip_edges()
	if label.length() > Tuning.LABEL_LETTERS:
		return "Keep the label to %d letters." % Tuning.LABEL_LETTERS
	if args.logs.size() != Tuning.LAID_FIRE_LOGS:
		return "A laid fire takes four logs."
	var heat := _laid_heat(args.logs)
	if heat == "":
		return "Those won't burn together. Use four dry gum, four dry pine, or two dry pine and two green gum."
	var needed: Dictionary = Tuning.LAID_FIRE_WOOD[heat]
	for log in needed:
		if state.wood[log] < needed[log]:
			return _not_enough(log)
	for log in needed:
		state.wood[log] -= needed[log]
	state.rack.append({"id": world.new_id(), "heat": heat, "label": label, "by": [player]})
	return ""


static func _laid_heat(logs: Array) -> String:
	for heat in Tuning.LAID_FIRE_WOOD:
		var wood: Dictionary = Tuning.LAID_FIRE_WOOD[heat]
		if wood.keys().all(func(log): return logs.count(log) == wood[log]):
			return heat
	return ""


static func _light(world: World, _player: String, args: Dictionary) -> String:
	var state := world.state
	if not state.pots.has(args.pot):
		return NO_SUCH_POT
	for bundle in state.rack:
		if bundle.id == args.fire:
			state.rack.erase(bundle)
			_burn(state, state.pots[args.pot], bundle.heat, Tuning.LAID_FIRE_SECONDS[bundle.heat], bundle.by)
			return ""
	return "That fire isn't on the rack."


static func _feed(world: World, player: String, args: Dictionary) -> String:
	var state := world.state
	if not state.pots.has(args.pot):
		return NO_SUCH_POT
	if not LOG_HEAT.has(args.log):
		return "That won't burn."
	if state.wood[args.log] <= 0:
		return _not_enough(args.log)
	state.wood[args.log] -= 1
	_burn(state, state.pots[args.pot], LOG_HEAT[args.log], Tuning.EVERYDAY_LOG_SECONDS, [player])
	return ""


# The same heat adds its time. A different heat takes over and the old time is lost.
static func _burn(state: Dictionary, pot: Dictionary, heat: String, seconds: float, by: Array) -> void:
	if pot.fire.heat != heat:
		pot.fire = NO_FIRE.duplicate(true)
		pot.fire.heat = heat
	pot.fire.seconds_left += seconds
	for player in by:
		credit(pot.fire, player)
	_update_message(state, pot, state.now)


static func _put_fire_out(world: World, pot: String) -> void:
	world.state.pots[pot].fire = NO_FIRE.duplicate(true)
	world.state.pots[pot].lit_seconds = 0.0
	world.send_event("fire_out", {"pot": pot})


static func _not_enough(log: String) -> String:
	return "There isn't enough %s left." % log.replace("_", " ")


# Board, crock and shop.

static func _set_board(world: World, _player: String, args: Dictionary) -> String:
	var dishes: Array = args.dishes
	if dishes.size() != Tuning.BOARD_DISHES:
		return "The board needs two dishes."
	if not dishes.all(func(dish): return typeof(dish) == TYPE_STRING and Food.DISH_PARTS.has(dish)):
		return "We can only do the parmy, the roll or the salad."
	if dishes[0] == dishes[1]:
		return "Pick two different dishes."
	world.state.board = dishes.duplicate()
	return ""


static func _open_crock(world: World, player: String, _args: Dictionary) -> String:
	var state := world.state
	if state.day < Tuning.PICKLE_CROCK_DAY:
		return "The crock isn't ready until day %d." % Tuning.PICKLE_CROCK_DAY
	if state.crock.crates <= 0:
		return "The crock's empty."
	state.crock.crates -= 1
	credit(state.crates[add_crate(world, Food.make("pickle"), "shelf")], player)
	return ""


static func _buy(world: World, _player: String, args: Dictionary) -> String:
	if args.item == "planks":
		return Building.buy_planks(world)
	return "Nobody sells that out here."


# Plates. Each keeps its own copy of what went on it, so it cools by itself.

static func held_plate(state: Dictionary, player: String) -> Variant:
	var holding: Variant = state.players[player].holding
	return state.plates[holding.id] if holding != null and holding.what == "plate" else null


static func remove_plate(state: Dictionary, id: int) -> void:
	for player in state.players:
		var plate: Variant = held_plate(state, player)
		if plate != null and plate.id == id:
			state.players[player].holding = null
	state.plates.erase(id)


static func _plate(world: World, player: String, args: Dictionary) -> String:
	var state := world.state
	var splash: Variant = args.get("splash")
	# Refused here, not by phase, to say why. Salads never go cold, so making them early would leave
	# the Grower nothing to do at dusk.
	if state.phase == "prep":
		return "Too early to plate up. Wait for dusk."
	if not args.dish in state.board:
		return "That's not on tonight's board."
	if state.players[player].holding != null:
		return "Your hands are full."
	if args.crates.size() > Tuning.PLATE_PARTS:
		return DISH_TAKES[args.dish]
	var ids: Array = args.crates + ([] if splash == null else [splash])
	if not ids.all(func(id): return typeof(id) == TYPE_INT):
		return World.NONSENSE
	for id in ids:
		var why := _why_not_usable(state, id, ids.count(id))
		if why != "":
			return why
	if splash != null and state.crates[splash].kind != "pickle":
		return "Only pickle works as a splash."
	var parts: Array = args.crates.map(func(id): return state.crates[id].duplicate(true))
	var splashed: Variant = null if splash == null else state.crates[splash].duplicate(true)
	if not Food.plate_matches(args.dish, parts, splashed):
		return DISH_TAKES[args.dish]
	for id in ids:
		state.crates[id].portions -= 1
		if state.crates[id].portions <= 0:
			remove_crate(state, id)
	var plate_id := world.new_id()
	state.plates[plate_id] = {"id": plate_id, "dish": args.dish, "parts": parts, "splash": splashed, "by": [player], "where": ""}
	_hand_over_plate(state, player, plate_id)
	return ""


static func _why_not_usable(state: Dictionary, id: int, portions: int) -> String:
	if not state.crates.has(id):
		return "There's none of that one left."
	var crate: Dictionary = state.crates[id]
	if crate.where == "pot":
		return "That one's in the pot."
	if crate.where.begins_with("held:"):
		return "%s's got that one." % crate.where.trim_prefix("held:")
	if crate.where != "shelf":
		return "Get it onto the shelf first."
	return "There isn't enough of that one left." if crate.portions < portions else ""


static func _hand_over_plate(state: Dictionary, player: String, id: int) -> void:
	state.plates[id].where = "held:" + player
	state.players[player].holding = {"what": "plate", "id": id}


# A plate is in reach on the pass or in your own hands.
static func _why_not_in_reach(state: Dictionary, player: String, id: int) -> String:
	if not state.plates.has(id):
		return "That plate's gone."
	var where: String = state.plates[id].where
	if where in ["pass", "held:" + player]:
		return ""
	return "%s's got that one." % where.trim_prefix("held:")


static func _taste(world: World, player: String, args: Dictionary) -> Variant:
	var why := _why_not_in_reach(world.state, player, args.plate)
	if why != "":
		return why
	var plate: Dictionary = world.state.plates[args.plate]
	var flaw: String = Food.judge(plate.dish, plate.parts, plate.splash, "", world.state.now).flaw
	if flaw != "":
		return World.done_saying(Lines.TASTED[flaw])
	return World.done_saying("Tastes %s." % Food.strength_words(Food.plate_strength(plate.parts, plate.splash)))


static func _leave_plate(world: World, player: String, _args: Dictionary) -> String:
	if held_plate(world.state, player) == null:
		return "You're not carrying a plate."
	_set_on_pass(world.state, player)
	return ""


static func _set_on_pass(state: Dictionary, player: String) -> void:
	held_plate(state, player).where = "pass"
	state.players[player].holding = null


static func _take_plate(world: World, player: String, args: Dictionary) -> String:
	var state := world.state
	var why := _why_not_in_reach(state, player, args.plate)
	if why != "":
		return why
	if state.plates[args.plate].where != "pass":
		return "You've already got that one."
	if state.players[player].holding != null:
		return "Your hands are full."
	_hand_over_plate(state, player, args.plate)
	return ""


static func _scrap_plate(world: World, player: String, args: Dictionary) -> String:
	var why := _why_not_in_reach(world.state, player, args.plate)
	if why == "":
		remove_plate(world.state, args.plate)
	return why
