# Whether a saved state can be carried on from. The states come from bots playing, and every part of them is taken out
# or swapped for something else in turn, so a part added to the game later is checked without anyone listing it here.

# Things that come and go, by name or id.
const COLLECTIONS := ["players", "crates", "plates"]
const OPTIONAL := ["crates/*/position"]
const CAN_BE_NOTHING := ["players/*/holding", "pots/sauce/crate", "pots/meat/crate", "plates/*/splash"]
# If bots stop getting these into a state, this isn't testing much.
const MUST_SEE := [
	"pots/meat/fire/seconds_left", "pots/sauce/fire/by/*", "players/*/holding/what", "plates/*/parts/*/kg", "plates/*/splash/kg", "rack/*/label",
	"builds/*/cell", "yard/bell/held/*", "yard/orders/*", "yard/vehicles/*/square", "yard/coming/*/arrives", "yard/diners/*/patience",
	"crates/*/position", "tonight/plates/*/parts_by/*", "tonight/patches/*/by", "last_night/drove_on/*/diners", "last_night/left_hungry/*/order",
	"forecast/guess/light", "today/planks_bought",
]

static var _parts := {}


# Every part of a state: {its path, with * for anything by id or in a list: the keys that lead to one}.
func note_parts(value: Variant, path: String, keys: Array, found: Dictionary) -> void:
	if value is Dictionary:
		for key in value:
			note_part(value[key], "*" if path in COLLECTIONS else str(key), path, keys + [key], found)
	elif value is Array and not value.is_empty():
		note_part(value[0], "*", path, keys + [0], found)

func note_part(value: Variant, name: String, parent: String, keys: Array, found: Dictionary) -> void:
	var path := name if parent == "" else parent + "/" + name
	if not found.has(path):
		found[path] = keys
	note_parts(value, path, keys, found)

# {path: {state, keys}} for every part that turned up anywhere in two slow evenings.
func parts() -> Dictionary:
	if not _parts.is_empty():
		return _parts
	for evening in [1, 2]:
		var looks := [0]
		BotEvening.play(evening, 3, func(bot): bot.slowness = 2.0, func(world):
			looks[0] += 1
			if looks[0] % 40 == 0:
				var busier := World.new()
				busier.state = world.snapshot()
				make_busier(busier)
				var found := {}
				note_parts(busier.state, "", [], found)
				for path in found:
					if not _parts.has(path):
						_parts[path] = {"state": busier.state, "keys": found[path]})
	return _parts

# What bots never do: hold orders with the bell, drop out, and add a splash when it isn't needed.
func make_busier(w: World) -> void:
	w.request("Sam", "bell")
	for diner in w.state.yard.diners:
		w.request("Sam", "take_order", {"diner": diner.id})
	for player in w.state.players:
		if w.state.players[player].holding != null and w.state.players[player].holding.what == "crate":
			w.put_down(player, Vector2(3.5, 7.0))
			break
	for plate in w.state.plates.values():
		plate.splash = Food.make("pickle").merged({"where": "shelf"})

func changed(part: Dictionary, change: Callable) -> Dictionary:
	var state: Dictionary = part.state.duplicate(true)
	var holder: Variant = state
	for key in part.keys.slice(0, -1):
		holder = holder[key]
	change.call(holder, part.keys.back())
	return state

func test_a_state_with_any_part_missing_is_refused(t):
	var all := parts()
	for path in MUST_SEE:
		t.ok(all.has(path), "bots got as far as " + path)
	for path in all:
		if path.ends_with("*") or path in OPTIONAL:
			continue
		t.eq(World.can_load(changed(all[path], func(holder, key): holder.erase(key))), false, "without " + path)
	t.eq(World.can_load({}), false, "nothing at all")

func test_a_state_with_the_wrong_type_anywhere_is_refused(t):
	var all := parts()
	for path in all:
		var now: Variant = all[path].state
		var holder_now: Variant = null
		for key in all[path].keys:
			holder_now = now
			now = now[key]
		if holder_now is Array and holder_now.is_typed():
			continue  # It can't hold anything else.
		for junk in [null, "x", 5, 1.5, [], {}, {"x": 1}, ["x"]]:
			var is_fine: bool = typeof(junk) == typeof(now) or (junk == null and path in CAN_BE_NOTHING) or (junk is int and path.ends_with("/crate"))
			if not is_fine:
				t.eq(World.can_load(changed(all[path], func(holder, key): holder[key] = junk)), false, "%s as %s" % [path, junk])
	for junk in [null, "x", 5, []]:
		t.eq(World.can_load(junk), false, "a state that's %s" % [junk])

# Each names something by its id.
func test_a_state_pointing_at_something_missing_is_refused(t):
	var w := World.start(1, {"Sam": "cook", "Alex": "fire"})
	for player in ["Sam", "Alex"]:
		w.request(player, "ready", {"phase": "pause"})
	w.request("Sam", "pick", {"bed": "hill"}); w.request("Sam", "load_pot", {"pot": "sauce"})
	w.request("Alex", "pick", {"bed": "hill"})
	w.tick(Tuning.PREP_SECONDS + 1.0)
	w.request("Sam", "park", {"vehicle": w.state.yard.vehicles[0].id, "square": 1})
	w.request("Sam", "take_order", {"diner": w.state.yard.diners[0].id})
	t.ok(World.can_load(w.snapshot()), "whole")
	var changes := {
		"the crate in the pot": func(s): s.crates.erase(s.pots.sauce.crate),
		"the crate in Alex's hands": func(s): s.crates.erase(s.players.Alex.holding.id),
		"a plate that isn't there": func(s): s.players.Sam.holding = {"what": "plate", "id": 999},
		"the diner who ordered": func(s): s.yard.diners = [],
		"the vehicle they came in": func(s): s.yard.vehicles = [],
		"a held order for nobody": func(s): s.yard.bell.held = [999],
		"the forecast": func(s): s.forecast.guess = {},
	}
	for what in changes:
		var state := w.snapshot()
		changes[what].call(state)
		t.eq(World.can_load(state), false, "without " + what)
