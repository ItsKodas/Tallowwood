# They know who did it Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** food and crops remember which player made or grew them, and drivers say the name of whoever made, grew, served or built what they enjoyed.

**Architecture:** food already carries a small stamp (`Bag.STAMP`) through every move, so the maker's id goes in it as `by`. Plates in hands first become one list of records, so they can carry the stamp too. A new host-only `Thanks` hears about every sale, decides whose food goes out first, and decides when a driver may say a name.

**Tech Stack:** Godot 4.8, GDScript. Tests with `game/tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-25-trades-and-regulars-design.md`, approved by the owner on 25 December 2026. This plan is its steps **0** and **1a** only. Read "Who did it", "Drivers who say your name", "Old saves" and "How it fits the code".

**Not in this plan:** faces who come back and the join card (1b), Plain, Good and Ripper, experience, levels, perks and tips (2a on). Nothing here changes what anything costs or earns.

**Built, and changed by its reviews** (25 December 2026). Where the tasks below differ, this is what's in the game:

- A player's id for what they make is their person's `whose`, not `Unlocks.player_of`. Whoever hosts shares the first host's research points, and a friend who opened the save would have been credited with the first host's food.
- Turns count each kind of food apart (`customers` is `{item: {id: customers}}`), or someone who gardens as well as baking would have their loaves go out last.
- Food made here and bought food never take turns, and neither goes ahead of the other, so nobody pays any different.
- Lines are said to whoever handed it over or about anyone else, never the wrong way round. A line isn't repeated until others have been said.
- Two lots by one maker join within 0.05 of a life, not 0.15.
- Turns are fair inside one crate or fridge, not between two.
- Left as they are: home-bread sandwiches stop taking turns while the same fridge has some on bought bread from the same day, and an exact tie in age can now and then sell a home-made one a customer sooner, which is $1.
- In a save that two people had already hosted, a friend isn't thanked by name for what they built until they've been back once.

## Global Constraints

- The host runs the world. Changes to `state` go through `Homestead.change()`. `rules/` is static, `sim/` runs on the host only.
- `by` is a player id (`Unlocks.player_of`) or `staff:<name>`. No name is a missing key, never `""`.
- Bought food, food from before this, and crops planted by staff have no name. Never guess one: a wrong name is worse than none.
- Raw pastries, wheat and flour carry no mark. A farmhand's soil keeps `by` as `""`: dry days depend on it.
- `Bag.same_stack` doesn't change, so shelves fill as they do now.
- Old saves open and nothing in them is lost. Every new field is filled or left out safely when missing.
- Drivers never name anything locked in Research and never say anything unkind about a player. A name shown is always the character's name now, never an id.
- Lines on screen: plain Australian English, no em dashes, "they" for any player.
- Works for one player and for ten, with a different line-up each night.
- **No new tests** (owner's rule): the checks below go in throwaway `game/tests/zz_*.gd` files, which are never committed. Existing tests that a change breaks are moved over and committed.
- Run only the files a task touches, one at a time, from `game/`. **Never the whole suite**: the owner has stopped those until they say otherwise.
- Every run is guarded. An uncommitted, ignored `game/override.cfg` sets its own `config/custom_user_dir_name`, `file_logging/enable_file_logging=false` and `driver/driver="Dummy"`. The command is `timeout 300 godot_console --headless --path . -s tests/run.gd -- res://tests/<file>.gd`, written `run <file>` below. After a new `class_name`, run `timeout 300 godot_console --headless --path . --import` first.
- End commit messages with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. Never push or release. Leave `scratchpad_walk.patch` in the main folder alone.
- If you come across console commands that aren't in the console's own list, leave them out of every document.

## Review Focus

1. **An old save with plates in someone's hands**, such as two of a dish with one from yesterday, or a hot dish with nothing saying how hot: same plates, same ages, nothing dropped. (Task 1)
2. **A friend whose id changes** (first joined by address, later through Steam) after their food is on the shelf: it's still theirs. (Task 3)
3. **A stack with more makers in it than a stack can keep apart:** some lose their name, but nobody gets somebody else's. (Task 4)
4. **The maker's been renamed, or was staff who've since left,** by the time it sells: the new name, or nobody's. Never an id or `{by}` in a bubble. (Task 7)
5. **One friend is on but standing about.** The others still get thanked, only less often. (Task 7)

## Files

| File | What it's for |
|---|---|
| `rules/plates.gd` (new) | `Plates`: what a plate in someone's hands is, and turning an old save's into one |
| `rules/whose.gd` (new) | `Whose`: names to ids and back, and the words drivers say |
| `sim/thanks.gd` (new) | `Thanks`: who's been served today, whose goes first, whose turn it is to be named |
| `rules/bag.gd`, `rules/ages.gd` | The mark, and keeping different makers' lots apart |
| `sim/kitchen.gd`, `fryers.gd`, `ovens.gd`, `farming.gd`, `farmhands.gd`, `ageing.gd` | Putting the mark on |
| `sim/service.gd`, `homestead.gd`, `staff.gd`, `traffic.gd`, `rules/rest.gd` | Selling it, and saying so |
| `rules/unlocks.gd`, `rules/people.gd`, `sim/progress.gd` | Who's who when ids or names change |

---

### Task 1: Plates in a player's hands are records

**Files:**
- Create: `game/rules/plates.gd`
- Modify: `game/sim/kitchen.gd:9` (comment), `:267-297`, `:323-331`, `:344-395`, `:436-462`, `:551-558`; `game/sim/service.gd:425-429`, `:457-476`, `:712`; `game/sim/fryers.gd:160-172`; `game/sim/homestead.gd:270`, `:1181`, `:3081-3109`, `:3123-3143`; `game/sim/traffic.gd:541-544`; `game/sim/tutorial.gd:444`, `:925`; `game/rules/discovered.gd:127`; `game/rules/hot.gd:126`; `game/view/main.gd:3646`, `:3659`, `:4257-4258`, `:4453`; `game/view/folks.gd:318`, `:644`; `game/view/screen/hud.gd:110-140`; `game/tools/trailer/scenes/days.gd:149-150`, `first_dusk.gd:52-54`, `rush.gd:83-84`
- Test: create `game/tests/zz_plates.gd`. Move to records wherever they set or read plates: `test_hot_plates`, `test_dish_nights`, `test_kitchen`, `test_fryer`, `test_orders_view`, `test_bell`, `test_bell_view`, `test_bring_orders`, `test_fryer_view`, `test_hungry_wants`, `test_prep_strip`, `test_running_out`, `test_off_hand`, `test_off_hand_screen`, `test_bakehouse`, `test_storing_kitchen`, `test_key_caps`, `test_meal_orders`, `test_potatoes`, `test_radio_tops`, `test_rings`, `test_road_sign`, `test_taxi`

**Interfaces:**
- Produces: `person.plates` is `Array` of `{dish: String, day: int}` with `home: true` when made here, and for a hot dish `cold_at: float` and maybe `dries: float`, as `Hot.out_of_hotbox` gives. `old_plates`, `home_plates` and `warm` are gone.
- `Plates.of(dishes: Array, extra := {}) -> Array`: a record for each, made today, with `extra` merged in.
- `Plates.dishes(person: Dictionary) -> Array`: the dish names, in order.
- `Plates.next(plates: Array, dish: String) -> int`: which one to hand over. Of a hot dish, the hot one going cold first. Otherwise the earliest day, the first on a tie. -1 when none can be served.
- `Plates.like(plate: Dictionary) -> Dictionary`: its food stamp: `day`, `home`, and for a hot dish `hot` from `Hot.into_hotbox`.
- `Plates.fill_old(person: Dictionary, day: int) -> void`.
- `Kitchen.plate_out(fridge, dish)` also gives `plate`, a record without `cold_at`/`dries`. Its old keys stay until Task 2.

- [ ] **Step 1: Write the failing tests** in `zz_plates.gd` (extends `res://tests/kitchen_land.gd`)

```gdscript
func test_an_old_save_keeps_every_plate(t):
	var person := {"plates": ["garden_salad", "garden_salad", "hot_chips", "hot_chips"], "old_plates": ["garden_salad"],
		"home_plates": ["garden_salad"], "warm": [{"dish": "hot_chips", "cold_at": 90.0, "dries": 40.0}]}
	Plates.fill_old(person, 5)
	t.eq(person.plates, [{"dish": "garden_salad", "day": 4, "home": true}, {"dish": "garden_salad", "day": 5},
		{"dish": "hot_chips", "day": 5, "cold_at": 90.0, "dries": 40.0}, {"dish": "hot_chips", "day": 5}], "one of each, as old as it was")
	t.ok(not (person.has("old_plates") or person.has("home_plates") or person.has("warm")), "the old lists are gone")
	var again := person.duplicate(true)
	Plates.fill_old(person, 6)
	t.eq(person, again, "a second time changes nothing")


func test_junk_in_an_old_save_goes(t):
	var person := {"plates": [3, "wood", "garden_salad"], "warm": "x"}
	Plates.fill_old(person, 2)
	t.eq(person.plates, [{"dish": "garden_salad", "day": 2}], "only dishes")
	var empty_handed := {"bar": []}
	Plates.fill_old(empty_handed, 2)
	t.eq(empty_handed, {"bar": []}, "nobody's given a list they didn't have")


func test_which_plate_goes_first(t):
	Ages.cook_now = 10.0
	t.eq(Plates.next([{"dish": "garden_salad", "day": 3}, {"dish": "garden_salad", "day": 2}], "garden_salad"), 1, "yesterday's")
	var hot := [{"dish": "hot_chips", "day": 3, "cold_at": 5.0}, {"dish": "hot_chips", "day": 3, "cold_at": 60.0}, {"dish": "hot_chips", "day": 3, "cold_at": 30.0}]
	t.eq(Plates.next(hot, "hot_chips"), 2, "the hot one going cold first")
	t.eq(Plates.next(hot.slice(0, 1), "hot_chips"), -1, "never a cold one")
	Ages.cook_now = 0.0
```

- [ ] **Step 2: Run `run zz_plates`.** Expected: FAIL, no `Plates`.
- [ ] **Step 3: Implement `Plates`,** and call `fill_old(person, int(state.day))` for everyone in `Homestead._init` after `Known.fill_old`. Old entries take one match each from `old_plates`, `home_plates` and `warm`, in order.
- [ ] **Step 4: Move every reader and writer in Files over.** `serve` and `bring` both use `Plates.next`: no such dish keeps today's "no plate" answer, and -1 with the dish in hand gives `COLD_PLATE`. `Kitchen.soonest_cold(plates, dish)` and `hud.soonest_plate` read the records themselves. `Person.carry` still takes dish names, so pass `Plates.dishes(person)`. `_cold_plates_gone` gives `{"plates": kept}` or `{}`. Drop `"warm"` from the list at `homestead.gd:1181`.
- [ ] **Step 5: Move the tests over,** using `Plates.of([...])` to set and `Plates.dishes(person)` to compare. Change how a test sets plates up, never what it says should happen. The one exception: a plate put back keeps its real day instead of "yesterday".
- [ ] **Step 6: Check nothing's left.** `grep -rnE "old_plates|home_plates|get\(\"warm\"|\.warm\b" game --include=*.gd` shows only `rules/plates.gd`, `zz_plates.gd`, staff's own `walker.warm` in `sim/staff.gd`, `sim/service.gd` and their tests, and the hotbar box's own `warm` in `view/screen/`.
- [ ] **Step 7: Run every test file in this task,** one at a time. Expected: PASS.
- [ ] **Step 8: Commit** "Plates in hands are one list of records".

---

### Task 2: The plate staff carry is the same record

**Files:**
- Modify: `game/sim/staff.gd:705-711`, `:763-764`, `:784-812`, `:818-832`, `:863-888`, `:915-932`; `game/sim/kitchen.gd:323-341`, `:368-390`, `:410-418`, `:466-483`; `game/sim/service.gd:444-453`
- Test: `test_hungry_wants`, `test_staff_needed`, `test_served_goods`, `test_staff_tills`, `test_staff_fryer`, `test_bakehouse`, `test_fridge_food`, `test_staff`, `test_staff_binning`, `test_staff_helping`, `test_staff_orders`, `test_dish_nights`, `test_kitchen`, `zz_plates`

**Interfaces:**
- Consumes: Task 1's record and `Plates.like`.
- Produces: `walker.plate: Dictionary`, a record, there only while `walker.carries` isn't `""`. `carries` stays the dish name. `walker.is_old`, `is_home` and `warm` are gone.
- `Kitchen.plate_out(build: Dictionary, dish: String) -> Dictionary`: `{slots, plate}` or `{}`, with `hot` too for a hot dish.
- `Kitchen.plate_in(build: Dictionary, plate: Dictionary) -> Dictionary`: `{slots}` or `{}`, hot or cold. `Kitchen.hot_in` is gone.
- `Staff.plate_in(state: Dictionary, id: int, plate: Dictionary) -> Dictionary`.
- `Kitchen.hand_over(name: String, id: int, plate: Dictionary) -> void`.

- [ ] **Step 1: Write the failing test** in `zz_plates.gd`

```gdscript
func test_a_plate_goes_back_as_it_came(t):
	kitchen()
	Ages.today = 4
	var slots := Bag.empty(Things.BUILDS.fridge.slots)
	slots[0] = {"item": "garden_salad", "count": 1, "day": 3, "home": true}
	land.set_build(fridge, {"slots": slots})
	var out := Kitchen.plate_out(land.state.builds[fridge], "garden_salad")
	t.eq(out.plate, {"dish": "garden_salad", "day": 3, "home": true}, "the plate knows its age and that it's ours")
	t.eq(Kitchen.plate_in({"what": "fridge", "slots": out.slots}, out.plate).slots[0], slots[0], "and goes back the same")
	Ages.today = 0
```

- [ ] **Step 2: Run `run zz_plates`.** Expected: FAIL on the call to `plate_in`.
- [ ] **Step 3: Implement the signatures above.** Clear `walker.plate` everywhere `carries` is cleared. With `carries` but no `plate`, it's taken as made today, and a hot one as cold. `Staff.is_servable` reads `walker.get("plate", {})`. A hot plate still goes back only while `Hot.can_go_back`.
- [ ] **Step 4: Move the tests over,** then run each file in this task. Expected: PASS.
- [ ] **Step 5: Commit** "The plate staff carry is the same record".

---

### Task 3: Who's who

**Files:**
- Create: `game/rules/whose.gd`
- Modify: `game/rules/unlocks.gd:265-300` (`drop_bad`), `:835-844` (the `player` change); `game/sim/progress.gd:86-110` (`meet`); `game/rules/people.gd:158` (`rename`)
- Test: `zz_whose`, `test_rename`

**Interfaces:**
- Produces: `state.played_as: {player id: character name}`, the character each player played last. `state.was_player: {old id: id now}`.
- `Whose.STAFF := "staff:"`
- `Whose.id_of(state: Dictionary, name: String) -> String`: a player's id, `staff:<name>` for staff, or `""`. Players come first where a name is both.
- `Whose.now(state: Dictionary, by: String) -> String`: the id it is now.
- `Whose.name_of(state: Dictionary, by: String) -> String`: the character's name now, or `""` when there's nobody to name.
- `Whose.is_staff(by: String) -> bool`

The spec asks for a last-played day on each character, so a player with two is called by the one they played last. `played_as` does the same job with one entry a player.

- [ ] **Step 1: Write the failing tests** in `zz_whose.gd` (extends `res://tests/helper.gd`)

```gdscript
func _state() -> Dictionary:
	return {"people": {"Jo": {"player": "steam:1"}, "Josie": {"player": "steam:1"}, "Sam": {"player": "local"}, "Kim": {}},
		"staff": {"Mo": {}}, "played_as": {"steam:1": "Josie"}, "was_player": {"pc:abc": "steam:1"}}


func test_names_and_ids(t):
	var state := _state()
	t.eq(["Jo", "Mo", "Kim", "Nobody", ""].map(func(name): return Whose.id_of(state, name)), ["steam:1", "staff:Mo", "", "", ""], "")
	t.eq(["steam:1", "pc:abc", "local", "staff:Mo", "staff:Gone", "steam:9", ""].map(func(by): return Whose.name_of(state, by)),
		["Josie", "Josie", "Sam", "Mo", "", "", ""], "the one played last, through an old id, and nobody who's gone")


func test_an_id_that_changes_twice(t):
	var state := {"people": {"Jo": {"player": "b"}}, "spent": {"b": 0}, "played_as": {"b": "Jo"}, "was_player": {"a": "b"}}
	Unlocks.apply(state, {"do": "player", "name": "Jo", "player": "c", "from": "b"})
	t.eq(state.was_player, {"a": "c", "b": "c"}, "both lead straight to the newest")
	t.eq(state.played_as, {"c": "Jo"}, "")
	Unlocks.apply(state, {"do": "player", "name": "Jo", "player": "a", "from": "c"})
	t.eq(state.was_player, {"b": "a", "c": "a"}, "back to an old id never goes round in circles")
```

- [ ] **Step 2: Run `run zz_whose`.** Expected: FAIL, no `Whose`.
- [ ] **Step 3: Implement.** Every `player` change sets `played_as[change.player] = change.name`. One with `from` also drops `played_as[from]` and updates `was_player`. With no `played_as` entry, or one that's no longer that player's, `name_of` takes the first character with the id. `meet` also sends its change when `played_as` doesn't already say this character. `drop_bad` keeps only text to text in both, before it returns early for land with no Research. `rename` calls `_swap_values(state.get("played_as"), from, to)`.
- [ ] **Step 4: Run `run zz_whose` and `run test_rename`.** Check a rename moves `played_as` too. Expected: PASS.
- [ ] **Step 5: Commit** "The stop knows which character each player played last".

---

### Task 4: Food in one stack keeps its makers apart

**Files:**
- Modify: `game/rules/bag.gd:8`, `:114-149`, and new functions after `take_alike` (`:259`); `game/rules/ages.gd` (`older`); `game/view/screen/slot_row.gd:435`
- Test: `test_bag_ages`, `test_moving_ages`, `test_dish_nights`, `test_ageing`, `test_hot_plates`

**Interfaces:**
- Produces: `Bag.STAMP` ends with `"by"`.
- `Ages.as_fresh(item: String, a: Dictionary, b: Dictionary) -> bool`: hot food drying less than 1.0 game hour apart; otherwise `gap(...) <= Bag.NEAR`.
- `Bag.makers(slots: Array, item: String) -> Array`: each `by` (`""` for none) among lots as fresh as the soonest to go, soonest first, each once. Hot food only from slots still hot.
- `Bag.take_by(slots: Array, item: String, by: String, many: int, took: Array) -> int`: like `take`, but only that maker's lots, and only those as fresh as the soonest.

- [ ] **Step 1: Write the failing tests** in `zz_bag_makers.gd` (extends `RefCounted`, with `_row` and `_reset` as `test_bag_ages` has them)

```gdscript
# {by: count} over everything in a slot.
func _by(slot: Dictionary) -> Dictionary:
	var out := {}
	for lot in Bag.lots_of(slot):
		var by: String = lot.get("by", "")
		out[by] = out.get(by, 0) + lot.count
	return out


func test_one_stack_two_makers(t):
	Ages.today = 1
	var row := _row()
	for one in [["jo", 2, 96.0], ["sam", 2, 96.0], ["jo", 1, 95.9]]:
		t.eq(Bag.put(row, "loaves", one[1], {"day": 1, "off": one[2], "at": "shelf", "by": one[0]}), 0, "fits")
	t.eq(_by(row[0]), {"jo": 3, "sam": 2}, "one stack, and it knows whose is whose")
	t.eq(Bag.lots_of(row[0]).size(), 2, "Jo's went together though Sam's are between")
	t.ok(row[1] == null, "no second stack")
	_reset()


func test_hot_food_keeps_its_maker(t):
	Ages.today = 1
	var row := _row()
	Bag.put(row, "hot_chips", 3, {"day": 1, "hot": 8.0, "by": "jo"})
	Bag.put(row, "hot_chips", 2, {"day": 1, "hot": 8.0, "by": "sam"})
	t.eq(_by(row[0]), {"jo": 3, "sam": 2}, "")
	_reset()


func test_too_many_makers_never_give_a_wrong_name(t):
	Ages.today = 1
	var row := _row()
	for i in 12:
		Bag.put(row, "loaves", 1, {"day": 1, "off": 96.0 - i * 4.0, "at": "shelf", "by": "p%d" % i})
	t.eq(row[0].count, 12, "nothing lost")
	t.ok(Bag.lots_of(row[0]).size() <= Bag.MOST_LOTS, "")
	var by := _by(row[0])
	t.ok(range(12).all(func(i): return by.get("p%d" % i, 0) <= 1), "nobody has more than they made: %s" % [by])
	t.ok(by.size() > 4, "and most still have their name")
	_reset()


func test_one_makers_lots_join_first(t):
	Ages.today = 1
	var row := _row()
	for i in 10:
		Bag.put(row, "loaves", 1, {"day": 1, "off": 96.0 - i * 4.0, "at": "shelf", "by": "jo" if i % 2 == 0 else "sam"})
	t.eq(_by(row[0]), {"jo": 5, "sam": 5}, "no name's dropped while there's any other way")
	_reset()


func test_taking_one_makers(t):
	Ages.today = 1
	var row := _row()
	Bag.put(row, "loaves", 2, {"day": 1, "off": 96.0, "at": "shelf", "by": "jo"})
	Bag.put(row, "loaves", 2, {"day": 1, "off": 96.0, "at": "shelf", "by": "sam"})
	Bag.put(row, "loaves", 2, {"day": 1, "off": 20.0, "at": "shelf", "by": "old"})
	t.eq(Bag.makers(row, "loaves"), ["old"], "only the oldest are up for choosing")
	t.eq(Bag.take(row, "loaves", 2), 2, "")
	var both := Bag.makers(row, "loaves")
	both.sort()
	t.eq(both, ["jo", "sam"], "")
	var took := []
	t.eq(Bag.take_by(row, "loaves", "sam", 5, took), 2, "all there is of Sam's")
	t.eq([took[0].by, _by(row[0])], ["sam", {"jo": 2}], "")
	_reset()
```

- [ ] **Step 2: Run `run zz_bag_makers`.** Expected: FAIL. The first says the second lot joined Jo's.
- [ ] **Step 3: Implement.** In `with_lots`, a lot joins any kept lot with the same `by` that's within `NEAR` (any at all for hot food, as now). Past `MOST_LOTS`, join the closest two with the same `by`, no name counting as one maker, if they're within `JOINS := 0.15` of a life. Otherwise join the closest two of all, so nobody's fresh food turns old to save a name. `_together` and `Ages.older` keep `by` only when both have the same one. In `take_by`, take from the last slot holding the maker's lots, as `take` does. In `slot_row`, "First to go: 2. The rest last longer." counts every lot `as_fresh` as the first, and only shows when some aren't.
- [ ] **Step 4: Run the task's five files.** Expected: PASS with no other change, since food with no `by` behaves as before.
- [ ] **Step 5: Commit** "Food in one stack keeps its makers apart".

---

### Task 5: Everything made or picked says whose it is

**Files:**
- Modify: `game/sim/kitchen.gd:151-153` (`_finish`), `:323-341`; `game/rules/plates.gd`; `game/sim/fryers.gd:104-139`, `:166-172`; `game/sim/ovens.gd:68-73`; `game/sim/farming.gd:111-119`; `game/sim/farmhands.gd:294-327`; `game/sim/ageing.gd:81-84`
- Test: create `game/tests/zz_whose_food.gd`; run `test_kitchen`, `test_fryer`, `test_staff_fryer`, `test_bakehouse`, `test_ageing`, `test_staff_farmhand`, `zz_plates`, `test_hot_plates`

**Interfaces:**
- Consumes: `Whose.id_of`, `Bag.STAMP` with `by`.
- Produces: a plate record and `fryer.hanging` have `by` when it's known; `Plates.like` gives it back. `Farmhands._take(walker, item, many, cell, by := "")`.

| Made | `by` comes from |
|---|---|
| Prep table lot | the `name` given to `_finish`, player or staff |
| Fried food | the basket's `down_by` |
| Bread and pastries | the tray's `in_by`, whoever takes it out |
| A crop, whoever picks it | the soil's `by`, whoever planted it |

- [ ] **Step 1: Write the failing tests** in `zz_whose_food.gd` (extends `res://tests/kitchen_land.gd`). Give ids with `land.state.people[SAM].player = "sam"` and `[JO].player = "jo"` after `kitchen([SAM, JO])`. Each helper that sets up an oven, fryer or bed can follow `test_bakehouse`, `test_fryer` and `test_staff_farmhand`.

```gdscript
func test_a_lot_belongs_to_whoever_packed_it(t):
	# after land.kitchen._finish(SAM, {"id": table, "dish": "garden_salad"})
	t.eq(land.state.builds[fridge].slots[0].by, "sam", "")
	# then Jo takes one with take_plate, and puts it back with put_plates
	t.eq(land.state.people[JO].plates[0].by, "sam", "still Sam's in Jo's hands")
	t.eq([Bag.lots_of(land.state.builds[fridge].slots[0]).size(), land.state.builds[fridge].slots[0].by], [1, "sam"], "and back in the fridge")

func test_fried_food_belongs_to_whoever_lowered_it(t):
	# Sam lowers, Jo lifts: once into a hotbox, once with no hotbox so it hangs and Jo takes it
	t.eq(land.state.builds[hotbox].slots[0].by, "sam", "")
	t.eq(land.state.people[JO].plates[0].by, "sam", "")

func test_a_bake_belongs_to_whoever_put_it_in(t):
	# Sam puts the tray in, Jo takes it out
	t.eq([loaf.by, loaf.home], ["sam", true], "")

func test_a_crop_belongs_to_whoever_planted_it(t):
	# Sam's ripe tomatoes picked by Jo, then by a farmhand, then a bed the farmhand planted
	t.eq(jos_stack.by, "sam", "")
	t.eq(farmhand_load.like.by, "sam", "")
	t.ok(not staff_planted_stack.has("by"), "nobody's, and the soil's by is still empty")

func test_a_farmhands_mixed_armful(t):
	# two of Sam's and two of Jo's tomatoes, the hour's ageing pass, then put away in a crate
	t.eq(farmhand.loads.size(), 1, "one load, as now")
	t.eq(by_maker(crate_slot), {"sam": 2 * GIVES, "jo": 2 * GIVES}, "")
	t.ok(Bag.lots_of(crate_slot).all(func(lot): return lot.has("day")), "every lot's been dated")

func test_staff_and_nobody(t):
	# a lot finished by staff "Mo", and one by a player with no id
	t.eq(mos.by, "staff:Mo", "")
	t.ok(not nobodys.has("by"), "no key at all")
```

- [ ] **Step 2: Run `run zz_whose_food`.** Expected: FAIL, no `by` anywhere.
- [ ] **Step 3: Implement the table.** Add `by` to the stamp only when it isn't `""`. A picked crop goes in with `{"by": id}` and gets its age from `Ageing`, as crops do now. A farmhand's load stays one load an item: once there's any name, its `like` becomes lots (`Bag.like_of` over `Bag.first_lots(...)` and the new one). `Ageing.run` dates each lot in a walker's load that has no `day`, not only loads with no `like`.
- [ ] **Step 4: Run the task's files.** Expected: PASS.
- [ ] **Step 5: Commit** "Everything made or picked says whose it is".

---

### Task 6: One place hears about every sale

**Files:**
- Create: `game/sim/thanks.gd`
- Modify: `game/sim/homestead.gd:157-182` (`var thanks: Thanks`), `:406` (made straight after `service`), `:3501`, `:3519`, `:3539-3550`, and `end_day` (`:3764`); `game/sim/kitchen.gd:283`, `:323`, `:466-504`; `game/sim/service.gd:432-499`; `game/sim/staff.gd:791`; `game/sim/traffic.gd:3339`, `:4028`
- Test: create `game/tests/zz_thanks.gd`; run `test_honesty_box`, `test_bakehouse`, `test_kitchen`, `test_bring_orders`, `test_staff_orders`, `test_hot_plates`

**Interfaces:**
- Consumes: `Whose`, `Bag.makers`, `Bag.take_by`.
- Produces: `Homestead.thanks: Thanks`, with
  - `sold(who: int, item: String, took: Array, servers: Array) -> void`: `took` is `Bag.take` records or one plate record (no `count` means 1). `servers` are character or staff names: whoever handed it over, and on a taken order whoever worked the till too (`took` in `Service.bring`). `[]` at a box.
  - `first_of(makers: Array) -> String`: whose goes out. The player who's had fewest customers today, then staff, then `""`; ties go to the first in the list.
  - `customers: Dictionary`, `{id now: customers today}` for what they **made or grew only**, so serving never holds back someone's own food, and `new_day() -> void`, which clears it.
- `shopper.had: Array` of `{by, how, item, many}`, with `how` one of `"made"`, `"grew"`, `"served"`. It's on the shopper, so it goes when they do.
- `sell_goods(item, many, till, by, is_extra := false, who := 0)` and `box_sale(item, many, box, share, is_extra := false, who := 0)`.
- `Kitchen.plate_out(build, dish, first := Callable())`. With `first`, and more than one in `Bag.makers`, it takes that maker's. `_take_goods` does the same, asking again when one maker's run out. Both go through `Bag.take_fairly(slots, item, many, took, first: Callable) -> int`. Several plates fetched before any sells all come from one maker, and it evens out once they sell.

- [ ] **Step 1: Write the failing tests** in `zz_thanks.gd` (extends `res://tests/restaurant_land.gd`, ids as in Task 5)

```gdscript
func test_a_customer_counts_once(t):
	# one shopper on the land, with id who
	land.thanks.sold(who, "loaves", [{"count": 2, "by": "sam"}, {"count": 1, "by": "jo"}], [KIM])
	land.thanks.sold(who, "tomatoes", [{"count": 3, "by": "sam"}], [KIM])
	t.eq(land.thanks.customers, {"sam": 1, "jo": 1}, "one each, however much and however many sales, and none for Kim who served it")
	t.eq(land.traffic.shopper(who).had.map(func(one): return one.how), ["made", "made", "served", "grew"], "served is only noted once")
	land.thanks.sold(0, "loaves", [{"count": 1, "by": "sam"}], [])
	t.eq(land.thanks.customers.sam, 1, "nobody there, nothing counted")


func test_whose_goes_first(t):
	land.thanks.customers = {"sam": 3, "jo": 1}
	t.eq(land.thanks.first_of(["", "staff:Mo", "sam", "jo"]), "jo", "")
	t.eq(land.thanks.first_of(["", "staff:Mo"]), "staff:Mo", "")
	t.eq(land.thanks.first_of(["sam", "kim"]), "kim", "nobody's had Kim's yet")


func test_the_shelf_takes_turns(t):
	# two of Sam's loaves and two of Jo's, equally fresh, in shop storage; four customers buy one each at a box
	t.eq(land.thanks.customers, {"sam": 2, "jo": 2}, "")
	# then one of Sam's that's a day older beside a fresh one of Jo's
	t.eq(sold_next.by, "sam", "the older one still goes first, whoever's had more")
```

Also check each way of selling reaches it, with one real sale each: a plate served at a counter by a player and by staff, a plate brought to a table, goods at a counter, an add-on from a menu board, and a box. Each must leave the right `by` and server in `shopper.had`.

- [ ] **Step 2: Run `run zz_thanks`.** Expected: FAIL, no `Thanks`.
- [ ] **Step 3: Implement.** Ids go through `Whose.now` before they're counted. `how` is `"grew"` when `Things.CROPS.has(item)`. Call `sold` after the `sale` change and before `Traffic.served`, `fed` or `_paid`. `Homestead.sell` is only used by tests now, so leave it as it is.
- [ ] **Step 4: Run the task's files.** Expected: PASS. Money taken is the same as before in every one.
- [ ] **Step 5: Commit** "One place hears about every sale, and friends' food takes turns".

---

### Task 7: Drivers say your name

**Files:**
- Modify: `game/sim/thanks.gd`; `game/rules/whose.gd` (the words); `game/sim/traffic.gd:828-841` (`served`), `:866-883` (`fed`), `:3336-3351` (`_pay_at_box`), `:3515-3543` (`_get_up`); `game/rules/rest.gd:326-338`, `:419-427`
- Test: `zz_thanks`, `test_rest`, `test_strings`, `test_town_stock`, `test_town_words` (its bubble check covers `PRAISE_BY`; check `Whose.LINES` fit the same way in `zz_thanks`), `test_take_orders`, `test_bring_orders`

**Interfaces:**
- `Whose.line(how: String, item: String, many: int, by: String, luck: RandomNumberGenerator) -> String`
- `Thanks.GAP := 40.0`, `AGAIN := 150.0`, `LONG := 300.0`: real seconds on `state.cook_clock`.
- `Thanks.turn(id: String) -> bool`: whether this one may be named now, and if so, that's their turn taken. Ask it last, only when the line will be said.
- `Thanks.builder_turn(name: String) -> bool`: the same for a character's name. No id, no turn.
- `Thanks.words(who: int) -> String`: what this customer says, or `""`. Once a customer, noted as `shopper.thanked`.
- `Rest.remark(in_state, at, hour, luck, turn := Callable())`: only names the builder when `turn.call(by)` says so, asked after its own dice. With none given it's as now.
- `Rest.seat_remark(in_state: Dictionary, id: int, luck: RandomNumberGenerator, turn: Callable) -> String`

**When a name may be said.** Never within `GAP` of the last one. Never the same one within `AGAIN`. And not again until every other player who's at the stop (`people_here`) and has done something nameable today has been named since, or `LONG` has passed. So somebody standing about, in town or just arrived doesn't hold up the rest. All staff share one `LONG` between them. A customer picks, from the players they could thank, the one named longest ago, and then any of what that player did. They thank staff only when there's no player to thank. That's about 7 names a day playing alone, and up to 27 between four or more.

**The words** (`{by}` is the name):

| | |
|---|---|
| made, one that isn't hot | "Is this one of {by}'s?" as well |
| made | "This is {by}'s work, isn't it? Beauty." / "Tell {by} good on 'em." / "I can pick {by}'s cooking anywhere." |
| made, and hot or baked | "Tell {by} it smells unreal." as well |
| grew | "{by} grew this lot? Looks a treat." / "Straight out of {by}'s garden, eh?" / "You can tell {by} looks after that garden." |
| served | "Cheers, {by}." / "Ta, {by}. You're a legend." / "Thanks, {by}. That'll do me." |
| bench | "{by} knocked this bench together? Comfy." |
| log_bench | "{by} made the log seat? Good spot for it." |
| stump | "A stump to sit on. Nice one, {by}." |
| picnic_table | "{by} built this table? Solid as." |

- [ ] **Step 1: Write the failing tests** in `zz_thanks.gd`. Set `land.state.cook_clock` by hand.

```gdscript
func test_turns(t):
	# Sam and Jo here, clock at 1000
	t.ok(land.thanks.turn("sam"), "")
	t.ok(not land.thanks.turn("jo"), "too soon after the last name")
	at_clock(1041.0)
	t.ok(land.thanks.turn("jo"), "")
	at_clock(1149.0)
	t.ok(not land.thanks.turn("sam"), "not 150 seconds yet")
	at_clock(1151.0)
	t.ok(land.thanks.turn("sam"), "Jo's had a turn since")
	at_clock(1310.0)
	# both have done something nameable today
	t.ok(not land.thanks.turn("sam"), "Jo hasn't had one since")
	at_clock(1452.0)
	t.ok(land.thanks.turn("sam"), "but Jo standing about doesn't stop it for ever")
	t.ok(not land.thanks.turn(""), "")


func test_alone_nobody_else_is_waited_for(t):
	# only Sam here; Jo's away
	t.ok(land.thanks.turn("sam"), "")
	at_clock(1151.0)
	t.ok(land.thanks.turn("sam"), "")


func test_names_as_they_are_now(t):
	# food marked with an old id, then "steam:1" renamed from Jo to Josie, then staff who've left
	t.ok("Josie" in words_for("pc:abc"), "")
	t.eq(words_for("staff:Gone"), "", "nobody to name, nothing said")
	for how in Whose.LINES:
		for line in Whose.LINES[how]:
			t.ok("{by}" in line, "every line names someone")


func test_players_before_staff_and_once_a_customer(t):
	# had: made by staff Mo, served by Sam
	t.ok("Sam" in first, "")
	t.eq(second, "", "the same customer doesn't say it twice")


func test_a_driver_says_it(t):
	# a real hungry driver served Sam's salad by Jo at the counter, then one brought to a table, then a box sale of Sam's tomatoes
	t.eq(says.size(), 1, "one bubble for each, naming Sam or Jo")


func test_a_builder_is_thanked_by_someone_eating(t):
	# a driver eats at a picnic table Sam built, with nothing else round it, and gets up
	t.ok("Sam" in says[0].words, "")
	# over 200 seeds of land.traffic._luck: someone whose words named a friend already this visit gets up from beside Sam's campfire
	t.ok(not named_again, "one name a customer")
```

- [ ] **Step 2: Run `run zz_thanks`.** Expected: FAIL.
- [ ] **Step 3: Implement.** After paying, in `served`, `fed` and `_pay_at_box`, a `says` change with `words(who)` when it isn't empty. Skip it when they've just said they'll add something (`has_added`), or that bubble's lost. In `_get_up`, `turn` is `builder_turn`, and refuses once `shopper.thanked`. Someone who ate there tries `seat_remark` first, before `Rest.remark` can give a hint. A builder's called by their name now (`Whose.name_of` of `Whose.id_of`). Nobody's praised for a town thing (`TownStock.is_town_build`). `today.praised` and the morning card stay as they are.
- [ ] **Step 4: Run the task's files.** Expected: PASS.
- [ ] **Step 5: Commit** "Drivers say who made, grew, served or built it".

---

### Task 8: See it, review it, write it up

**Files:** `docs/README.md`, `docs/code-map.md` (`Plates`, `Whose`, `Thanks`, `state.played_as`, `state.was_player`, the food stamp), `docs/game-plan.md` Parts 2 and 3 only (Part 1 is the owner's), the spec's status line

- [ ] **Step 1: See it in the game.** Copy a 0.16.0 save into the test user folder, with plates in someone's hands, and open it. Then two players on two PCs' worth of windows (`--screen 1`, `no_focus`): Sam cooks and grows, Jo serves and builds. Watch one in-game day. Check that plates look right in hands and in the Off hand box, both names come up, they read well, nobody's named twice in a row, and a friend joining midway sees the same bubbles. Take a picture of one bubble of each kind.
- [ ] **Step 2: Fresh review of the whole branch,** by agents that built none of it: correctness, old saves, four to ten players, and whether the names feel good or become noise. Fix what's real, and have the fixes checked.
- [ ] **Step 3: Update the documents,** then commit "They know who did it: documents".
- [ ] **Step 4: Tell the owner** what's in, what the reviewers found and what's left, with the pictures. Nothing's merged until the reviews have passed and the owner's questions are answered. Then merge into local main as the project's rules say. Never push.
