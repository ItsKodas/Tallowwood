class_name Kitchen
extends RefCounted

const LOG_HEAT := {"dry_gum": "coals", "dry_pine": "flame", "green_gum": "smoke"}
const SPOTS := ["shelf", "ground"]
const NO_FIRE := {"heat": "", "seconds_left": 0.0, "by": []}
const EMPTY_POT := {"crate": null, "lid": false, "lit_seconds": 0.0, "stirred_until": 0.0}


static func actions() -> Dictionary:
	return {
		"pick": {"run": _pick, "needs": {"bed": TYPE_STRING}, "phases": World.WORKING},
		"take": {"run": _take, "needs": {"crate": TYPE_INT}, "phases": World.WORKING},
		"put": {"run": _put, "needs": {"spot": TYPE_STRING}, "phases": World.WORKING},
		"load_pot": {"run": _load_pot, "needs": {}, "phases": World.WORKING},
		"pull_pot": {"run": _pull_pot, "needs": {}, "phases": World.WORKING},
		"lid": {"run": _lid, "needs": {"on": TYPE_BOOL}, "phases": World.WORKING},
		"stir": {"run": _stir, "needs": {}, "phases": World.WORKING},
		"lay_fire": {"run": _lay_fire, "needs": {"logs": TYPE_ARRAY, "label": TYPE_STRING}, "phases": World.WORKING},
		"light": {"run": _light, "needs": {"fire": TYPE_INT}, "phases": World.WORKING},
		"feed": {"run": _feed, "needs": {"log": TYPE_STRING}, "phases": World.WORKING},
		"set_board": {"run": _set_board, "needs": {"dishes": TYPE_ARRAY}, "phases": World.PLANNING},
		"open_crock": {"run": _open_crock, "needs": {}, "phases": World.WORKING},
		"buy": {"run": _buy, "needs": {"item": TYPE_STRING}, "phases": World.WORKING},
	}


static func setup(world: World) -> void:
	world.state.merge({
		"crates": {},
		"beds": {
			"hill": {"crates": Tuning.HILL_BED_CRATES, "ripeness": 0},
			"creek": {"crates": Tuning.CREEK_BED_CRATES, "ripeness": 0},
		},
		"wood": {"dry_gum": 0, "dry_pine": 0, "green_gum": 0, "planks": 0},
		"rack": [],
		"fire": NO_FIRE.duplicate(true),
		"pot": EMPTY_POT.duplicate(true),
		"board": ["parmy", "roll"],
		"crock": {"crates": Tuning.PICKLE_CROCK_CRATES},
	})
	_ripen_beds(world.state)
	for i in Tuning.START_PICKLE:
		add_crate(world, Food.make("pickle"), "shelf")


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


static func night(world: World) -> void:
	var state := world.state
	_ripen_beds(state)
	if state.fire.heat != "":
		_put_fire_out(world)
	state.pot.stirred_until = 0.0
	for crate in state.crates.values():
		crate.hot_until = 0.0


static func step(world: World, seconds: float) -> void:
	var state := world.state
	if state.fire.heat == "":
		return
	var burning := minf(seconds, state.fire.seconds_left)
	if state.pot.crate != null:
		_cook_pot(state, burning)
	state.fire.seconds_left -= burning
	if state.fire.seconds_left <= Tuning.TOLERANCE:
		_put_fire_out(world)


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
	if state.pot.crate == id:
		state.pot = EMPTY_POT.duplicate(true)
	state.crates.erase(id)


static func credit(thing: Dictionary, player: String) -> void:
	if not thing.by.has(player):
		thing.by.append(player)


static func _is_crate(holding: Variant) -> bool:
	return holding != null and holding.what == "crate"


static func _held_crate(state: Dictionary, player: String) -> Variant:
	var holding: Variant = state.players[player].holding
	return state.crates[holding.id] if _is_crate(holding) else null


static func _hand_over(state: Dictionary, player: String, id: int) -> void:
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


# The pot.

static func _load_pot(world: World, player: String, _args: Dictionary) -> String:
	var state := world.state
	var crate: Variant = _held_crate(state, player)
	if crate == null:
		return "You're not carrying a crate."
	if not crate.kind in Tuning.POT_KINDS:
		return "That doesn't go in the pot."
	if state.pot.crate != null:
		return "There's already something in the pot."
	_set_down(state, player, "pot")
	credit(crate, player)
	state.pot = EMPTY_POT.duplicate(true)
	state.pot.crate = crate.id
	return ""


static func _pull_pot(world: World, player: String, _args: Dictionary) -> String:
	var state := world.state
	if state.pot.crate == null:
		return "The pot's empty."
	if state.players[player].holding != null:
		return "Your hands are full."
	var crate: Dictionary = state.crates[state.pot.crate]
	credit(crate, player)
	_hand_over(state, player, crate.id)
	state.pot = EMPTY_POT.duplicate(true)
	return ""


static func _lid(world: World, _player: String, args: Dictionary) -> String:
	var pot: Dictionary = world.state.pot
	if pot.crate == null:
		return "The pot's empty."
	if pot.lid == args.on:
		return "The lid's already %s." % ("on" if args.on else "off")
	pot.lid = args.on
	return ""


static func _stir(world: World, player: String, _args: Dictionary) -> String:
	var state := world.state
	if state.pot.crate == null:
		return "The pot's empty."
	if state.pot.lid:
		return "Take the lid off first."
	if state.fire.heat == "":
		return "There's no fire under the pot."
	state.pot.stirred_until = state.now + Tuning.STIR_SECONDS
	credit(state.crates[state.pot.crate], player)
	return ""


static func _cook_pot(state: Dictionary, seconds: float) -> void:
	var pot: Dictionary = state.pot
	var stirred := clampf(pot.stirred_until - state.now, 0.0, seconds)
	var crate: Dictionary = state.crates[pot.crate]
	crate = Food.cook(crate, state.fire.heat, stirred, pot.lid, true)
	crate = Food.cook(crate, state.fire.heat, seconds - stirred, pot.lid, false)
	for player in state.fire.by:
		credit(crate, player)
	pot.lit_seconds += seconds
	if pot.lit_seconds >= Tuning.HOT_MIN_LIT_SECONDS - Tuning.TOLERANCE:
		crate.hot_until = state.now + seconds + Tuning.HOT_SECONDS
	state.crates[pot.crate] = crate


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
	for bundle in state.rack:
		if bundle.id == args.fire:
			state.rack.erase(bundle)
			_burn(state, bundle.heat, Tuning.LAID_FIRE_SECONDS[bundle.heat], bundle.by)
			return ""
	return "That fire isn't on the rack."


static func _feed(world: World, player: String, args: Dictionary) -> String:
	var state := world.state
	if not LOG_HEAT.has(args.log):
		return "That won't burn."
	if state.wood[args.log] <= 0:
		return _not_enough(args.log)
	state.wood[args.log] -= 1
	_burn(state, LOG_HEAT[args.log], Tuning.EVERYDAY_LOG_SECONDS, [player])
	return ""


# The same heat adds its time. A different heat takes over and the old time is lost.
static func _burn(state: Dictionary, heat: String, seconds: float, by: Array) -> void:
	if state.fire.heat != heat:
		state.fire = NO_FIRE.duplicate(true)
		state.fire.heat = heat
	state.fire.seconds_left += seconds
	for player in by:
		credit(state.fire, player)


static func _put_fire_out(world: World) -> void:
	world.state.fire = NO_FIRE.duplicate(true)
	world.state.pot.lit_seconds = 0.0
	world.send_event("fire_out")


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
	var state := world.state
	if args.item != "beef":
		return "Nobody sells that out here."
	if state.money < Tuning.EXTRA_BEEF_COST:
		return "Beef is $%d and we've only got $%d." % [Tuning.EXTRA_BEEF_COST, state.money]
	state.money -= Tuning.EXTRA_BEEF_COST
	add_crate(world, Food.make("beef"), "road")
	return ""
