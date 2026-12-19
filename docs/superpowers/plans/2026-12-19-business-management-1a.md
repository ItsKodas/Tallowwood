# Business Management Step 1a (Tills and Y) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Drivers pay at tills (counters, service bells and a new honesty box), each with its own list of what it sells;
the one road sign brings everyone in and opens or closes the plot; a centred Y screen runs it all; old saves keep selling.

**Architecture:** A new static `Tills` rules file owns what a till sells (`build.till`, never `build.sells`). Zones grow
from tills; the sign only gates stopping. Goods buyers join the existing meal queue (`sim/traffic.gd`) with a goods
ticket, or pay at an honesty box; goods leave shop storage at payment. Y is a new `BusinessPanel` with four tabs that
replaces the phone's Business app, the sign's panel and the menu board's panel. A once-only `OldShops.convert` brings
old saves over.

**Tech Stack:** Godot 4.8, GDScript. Tests: the project's own runner, `tests/run.gd`, `func test_x(t):` with `t.eq` and
`t.ok`.

**Spec:** `docs/superpowers/specs/2026-12-19-business-management-design.md`: "Step 1a: Tills and Y", "For the builder",
and the 1a rows of "What the reviewers found". Read them first. Steps 1b, 2 and 3 are out of scope.

## Global Constraints

- Every in-game word is pixel text through `Chunky`/`Brush`. No he, she or they in game text (names, "you", or nothing).
- Player-facing words, verbatim from the spec: "There's already a road sign." · "Sells nothing yet" · "Everything here"
  · "Every dish" · "+ Add" · "Keep back" · "Busy, eh. Next time" · "Oh, you're out" · "Nothing sells here: add a counter,
  bell or honesty box" · "%s is only in a stockpile. Stockpiles don't sell: put some in a crate" (item name, e.g. Wood) ·
  "No free seat at a good spot" · "Drivers need a road sign now. Put one up by the road" · "Stockpiles don't sell now.
  Put %s in the new crate by the stall to sell it." (item name lower case) · card names "Counter 1", "Bell 1", "Honesty
  box 1" · tabs "Counters", "Staff", "Sign", "Today" · the news line "%s changed the %s's %s" ("Sam changed the Cafe's
  counter") · the hint "[Y] Cafe" (plus CLOSED).
- Figures, verbatim: honesty box costs `{"wood": 4}`, one tile, in the B menu's "Selling" tab · box payers 80% full,
  15% half, 5% nothing · "Anything else?" 1 in 4, one unit · someone could serve = an awake player within 6 tiles of
  the till's middle, or Counter staff at that till on shift and free to come · a queue holds 5 (`Dishes.QUEUE`) ·
  patience 90 s at the front (`Dishes.PATIENCE`), more further back (`Dishes.PATIENCE_BACK`) · `Staff.MOST` stays 2.
- Till lists live in `build.till`, never in `build.sells`. Where code means the road sign, test `what == "sign"`.
- Serving-spot checks use `Dishes.is_serving_spot`, never `!= "sign"`. An honesty box is a till and a shop but never a
  serving spot.
- Saved and sent: `build.till` on counters, bells and honesty boxes; `coins` and `notes` on honesty boxes;
  `state.has_tills`; `news` in `today` and `report`. Everything runs on the host; clients only ask.
- Keys come from `Keys` (new action id `"business"`); never `KEY_*` in game code outside `view/keys.gd`.
- Tests run from `game/`. One file: `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/<file>.gd`.
  The full suite takes more than 15 minutes on this machine and `run.gd` stops at 900 s, so it runs in the background
  in three batches, each under its own `timeout 1200`, one file per run:
  `timeout 1200 bash -c 'for f in tests/test_[a-h]*.gd; do godot_console --headless --path . -s tests/run.gd -- "$f" 300 || echo "FAILED $f"; done'`,
  then the same for `test_[i-r]*.gd` and `test_[s-z]*.gd`. Known baseline failures, timing checks that fail under load
  (rerun them on their own before blaming the change): `test_car_parks` (two "quick" checks), `test_shapes` (listing
  quick), `test_stocking` (planning quick). Every run uses the worktree's git-excluded `game/override.cfg` (own user
  folder, no file log, no focus). Never commit `override.cfg`. Never use `git stash`. Close any Godot you start by its
  process id.
- New test lands set `land.traffic.lively = false` (every walker at one speed), and tests wait for in-between states
  (parked, queueing, at the box) with `drive_until`, never a fixed `drive(10.0)`. Task 4 adds both to
  `tests/helper.gd`: `func drive(seconds: float) -> void` (traffic only; the eleven test files and `kitchen_land` that
  define `drive` already use this exact signature, so they override it) and `func drive_until(done: Callable, most :=
  120.0) -> bool`, which calls `drive(0.05)` until `done` is true and, if `most` seconds pass first, `push_error`s
  (the runner fails the test on any error) and gives false.
- Game windows: `--position 4640,90`, no keyboard focus; test saves set their own `Session.folder`. Never turn the camera.

## Review Focus

1. **A friend takes the last of something while a buyer walks to a till or queues.** Nothing is sold twice, nothing
   goes negative, the buyer buys what's left or says "Oh, you're out" without counting as giving up. Tests:
   `test_two_buyers_never_buy_the_last_stack_twice`, `test_a_friend_taking_the_last_means_oh_youre_out` (Task 5).
2. **The host saves, or quits, with goods buyers in a queue.** No goods leave storage, none are lost or duplicated,
   nobody is counted as giving up on load. Test: `test_a_save_mid_queue_loses_no_goods` (Task 6).
3. **A till's list, Open switch or place changes while people are on their way or queueing, or it's taken down.** Those
   already coming are served as if nothing changed; a till that's gone sends its queue home with nothing taken. Tests:
   `test_changing_a_list_doesnt_turn_away_whoever_is_on_the_way`, `test_a_till_taken_down_sends_its_queue_home`
   (Task 6).
4. **Everyone wanders off with a queue at the counter** (the solo player goes gardening, the counter staff's shift
   ends). With a box in the zone, the back of the queue walks to it; without one they keep waiting and the bell rings.
   Tests: `test_the_back_of_the_queue_walks_to_the_box_when_nobody_could_serve`, `test_with_no_box_they_queue_anyway`
   (Task 6).
5. **An old save opened twice, opened mid-day, or a new game.** The conversion runs once, never on a new game, and a
   mid-day load still puts its lines on the next morning card. Tests: `test_the_conversion_runs_once`,
   `test_a_new_game_is_never_converted`, `test_a_mid_day_load_tells_the_next_morning` (Task 11).

---

### Task 1: Tills and the honesty box

**Files:**
- Create: `game/rules/tills.gd`
- Modify: `game/rules/things.gd` (new `honesty_box` build; `FACES` gets it), `game/view/build_look.gd` (its look, beside
  `donation_box` at line 345), `game/view/screen/icon_pictures.gd` (an `honesty_box` picture, 12 rows like `sign`),
  `game/sim/homestead.gd` (`_place`, `_request`, `_empty_box`, new `_till_sells`, `_till_open`)
- Test: `game/tests/test_tills.gd` (new, `extends "res://tests/kitchen_land.gd"`)

**Interfaces:**
- Produces (`Tills`, all static):
  - `const BOX := "honesty_box"`, `const EVERY_DISH := "every_dish"`, `const EVERYTHING := "everything"`,
    `const SELLS_NOTHING := "Sells nothing yet"`, `const NOT_SOLD_THERE := "That can't be sold there."`
  - `is_till(state: Dictionary, build: Dictionary) -> bool` — a serving spot, or `what == BOX`
  - `is_box(build: Dictionary) -> bool`
  - `fresh(what: String) -> Dictionary` — box `{"items": [], "every_dish": false, "everything": true, "is_open": true}`;
    counter or bell `{"items": [], "every_dish": true, "everything": true, "is_open": true}`
  - `list_of(state: Dictionary, id: int) -> Dictionary` — `build.till`, or `fresh(build.what)` when it has none
  - `can_list(what: String, thing: String) -> bool` — box: a good or `EVERYTHING`; counter/bell: a good, a dish,
    `EVERYTHING` or `EVERY_DISH`
  - `set_on(list: Dictionary, thing: String, is_on: bool) -> Dictionary` — pure, returns a new list (chip rules below)
- Produces (`Homestead` requests): `till_sells {id: int, what: String, is_on: bool}`, `till_open {id: int, is_open: bool}`.
  Both work from anywhere, for anyone here. `empty_box {id}` now also takes an honesty box.
- Produces (`Things.BUILDS.honesty_box`): `{"name": "Honesty box", "in": "Selling", "cost": {"wood": 4}, "hits": 2,
  "size": Vector2i(1, 1), "foot": Vector2(0.36, 0.36), "about": "Drivers pay here when nobody's serving. Click it to empty it."}`

- [ ] **Step 1: Write the failing tests** in `tests/test_tills.gd`:

```gdscript
func test_an_honesty_box_costs_four_wood_in_the_selling_tab(t):
	var box: Dictionary = Things.BUILDS.honesty_box
	t.eq([box.cost, box.in, box.size], [{"wood": 4}, "Selling", Vector2i(1, 1)], "")

func test_a_new_honesty_box_is_empty(t):
	start()
	clear_land()
	var id := build(SAM, "honesty_box", Vector2i(24, 6))
	t.eq([land.state.builds[id].coins, land.state.builds[id].notes], [0, []], "")
	t.ok(Tills.is_till(land.state, land.state.builds[id]), "a till")
	t.ok(not Dishes.is_serving_spot(land.state, land.state.builds[id]), "never a serving spot")

func test_fresh_lists(t):
	t.eq(Tills.fresh("honesty_box"), {"items": [], "every_dish": false, "everything": true, "is_open": true}, "")
	t.eq(Tills.fresh("counter"), {"items": [], "every_dish": true, "everything": true, "is_open": true}, "")
	start()
	clear_land()
	var bare := put("counter", Vector2i(24, 6))
	t.eq(Tills.list_of(land.state, bare), Tills.fresh("counter"), "a counter with no till key starts fresh")

func test_picking_one_thing_turns_its_chip_off(t):
	var list := Tills.set_on(Tills.fresh("counter"), "tomatoes", true)
	t.eq([list.items, list.everything, list.every_dish], [["tomatoes"], false, true], "a good turns off Everything here")
	list = Tills.set_on(list, "garden_salad", true)
	t.eq([list.items, list.every_dish], [["tomatoes", "garden_salad"], false], "a dish turns off Every dish")
	list = Tills.set_on(list, Tills.EVERYTHING, true)
	t.eq([list.items, list.everything], [["garden_salad"], true], "Everything here back on clears the single goods")
	list = Tills.set_on(list, Tills.EVERY_DISH, true)
	t.eq([list.items, list.every_dish], [[], true], "Every dish back on clears the single dishes")

func test_two_clicks_of_the_same_chip_agree(t):
	var once := Tills.set_on(Tills.fresh("honesty_box"), "wood", true)
	t.eq(Tills.set_on(once, "wood", true), once, "setting, not toggling")
	var off := Tills.set_on(once, "wood", false)
	t.eq(Tills.set_on(off, "wood", false), off, "")

func test_till_requests_work_from_anywhere(t):
	start([SAM, JO])
	clear_land()
	var bare := put("counter", Vector2i(24, 6))
	land._spots[JO] = Vector2(70.0, 50.0)
	t.eq(land.request(JO, "till_sells", {"id": bare, "what": "tomatoes", "is_on": true}), "", "")
	t.eq([Tills.list_of(land.state, bare).items, Tills.list_of(land.state, bare).everything], [["tomatoes"], false], "")
	t.eq(land.request(JO, "till_open", {"id": bare, "is_open": false}), "", "")
	t.eq(Tills.list_of(land.state, bare).is_open, false, "")

func test_a_box_never_lists_a_dish_and_a_crate_is_no_till(t):
	kitchen()
	var box := put("honesty_box", Vector2i(26, 9))
	t.eq(land.request(SAM, "till_sells", {"id": box, "what": "garden_salad", "is_on": true}), Tills.NOT_SOLD_THERE, "")
	t.eq(land.request(SAM, "till_sells", {"id": box, "what": Tills.EVERY_DISH, "is_on": true}), Tills.NOT_SOLD_THERE, "")
	t.eq(land.request(SAM, "till_open", {"id": box, "is_open": false}), Homestead.NONSENSE, "a box has no Open switch")
	var crate := put("crate", Vector2i(28, 9))
	t.eq(land.request(SAM, "till_sells", {"id": crate, "what": "wood", "is_on": true}), Homestead.GONE, "")

func test_emptying_an_honesty_box(t):
	kitchen()
	var box := put("honesty_box", Vector2i(22, 7))
	land.set_build(box, {"coins": 12, "notes": []})
	t.eq(land.request(SAM, "empty_box", {"id": box}), "", "")
	t.eq([land.state.money, land.state.builds[box].coins], [12, 0], "")
```

- [ ] **Step 2: Run to see them fail.** Run: `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_tills.gd`.
  Expected: FAIL, `Tills` not found.
- [ ] **Step 3: Write `rules/tills.gd`** with the interface above. `set_on` chip rules: a good on adds it and sets
  `everything` false; a dish on adds it and sets `every_dish` false; off removes it; `EVERYTHING` on removes every good
  from `items`; `EVERY_DISH` on removes every dish; either chip off just clears its flag. Items keep the order they were
  added in and never repeat.
- [ ] **Step 4: Add the build and its look.** `Things.BUILDS.honesty_box` as above; add `"honesty_box"` to `FACES`. In
  `build_look.gd` a small post-mounted wooden box with a slot, distinct from the donation box (a painted "$" plate is
  enough). An `honesty_box` icon picture in `icon_pictures.gd`. `_place` gives it `coins 0` and `notes []` as it does
  the donation box. Mark the honesty box usable in `Hands.can_use` (`view/hands.gd:764`).
- [ ] **Step 5: Add the requests** in `Homestead._request`: `till_sells` (`_are(args, {"id": TYPE_INT, "what":
  TYPE_STRING, "is_on": TYPE_BOOL})`) → `_till_sells(name, id, what, is_on)`: GONE unless a finished till;
  `NOT_SOLD_THERE` unless `Tills.can_list`; else `set_build(id, {"till": Tills.set_on(Tills.list_of(...), what, is_on)})`.
  `till_open` → `_till_open(name, id, is_open)`: GONE unless a till, NONSENSE for a box, else set `till.is_open`.
  `_empty_box` accepts `what in ["donation_box", Tills.BOX]` and adds `"what": build.what` to its `emptied` change. In
  `view/main.gd`'s `"emptied"` case, the line names `Things.BUILDS[change.what].name.to_lower()` in place of "donation box".
- [ ] **Step 6: Run the tests.** Same command. Expected: PASS. Then `tests/test_looks.gd` and `tests/test_build_tray.gd`.
  Expected: PASS (every build has a look and a tray card).
- [ ] **Step 7: Commit.**

```bash
git add game/rules/tills.gd game/rules/things.gd game/view/build_look.gd game/view/screen/icon_pictures.gd game/sim/homestead.gd game/view/hands.gd game/view/main.gd game/tests/test_tills.gd
git commit -m "Tills: the honesty box, till lists and their requests"
```

---

### Task 2: Zones grow from tills, and menu boards stop deciding

The sign still sells in this task (its list goes in Task 3), so the sign stays in `Zones.is_shop` for now.

**Files:**
- Modify: `game/rules/tills.gd` (live lists), `game/rules/zones.gd` (`_kind_of`, `is_shop`, `index`, `serving_in`,
  `serves`; `from_old` keeps its own rule), `game/rules/dishes.gd` (`why_counter_closed`), `game/sim/kitchen.gd`
  (`fridges`), `game/rules/stocking.gd` (`_places`, `menus`, `_cooks_with` and lines 76, 108, 176, 1060),
  `game/sim/staff.gd:509` and `game/sim/traffic.gd:283,397` (`Dishes.menu_at` → `Tills.menu`)
- Modify tests: `tests/kitchen_land.gd` (`kitchen()` sets the counter's list), `tests/stocking_land.gd`, and the
  menu-board tests listed in Step 6
- Test: `game/tests/test_tills.gd`

**Interfaces:**
- Consumes: Task 1's `Tills`.
- Produces (`Tills`, static):
  - `in_zone(state: Dictionary, zone: int) -> Array` — finished tills in the zone, lowest id first
  - `is_shop_storage(build: Dictionary) -> bool` — `Zones.is_storage`, has slots, not a stockpile, not a fridge, not loose
  - `shop_storage(state: Dictionary, zone: int, from := Vector2.INF) -> Array` — the zone's shop storage, nearest `from`
    first (ties to the lower id), lowest id first when `from` is `Vector2.INF`; `[]` for zone 0
  - `sells(state: Dictionary, id: int) -> Array` — live: explicit items it may list, plus with `everything` (box always;
    counter/bell only while the zone has no prep table) every good in `Things.GOODS` held in the zone's shop storage,
    plus with `every_dish` (counter/bell only, only while the zone has a fridge or prep table) every dish in `Dishes.ALL`.
    `[]` for a till in zone 0. Explicit items never repeat what a chip adds.
  - `menu(state: Dictionary, id: int) -> Array` — the dishes in `sells`, or `[]` when `is_open` is false
  - `is_open(state: Dictionary, id: int) -> bool` — box: finished; counter/bell: `Dishes.why_counter_closed == ""`
- Produces: `Dishes.SWITCHED_OFF := "Closed. Open it in Business"`; `why_counter_closed` checks `till.is_open` in place
  of the menu board. `Dishes.menu_at` is deleted (its callers use `Tills.menu`). `Zones.is_shop` = finished and (sign,
  serving spot, or honesty box). `Zones.serves` and `serving_in` use `Dishes.is_serving_spot`.

- [ ] **Step 1: Write the failing tests** in `tests/test_tills.gd`:

```gdscript
func test_an_honesty_box_grows_a_zone_round_a_crate(t):
	start()
	clear_land()
	var box := put("honesty_box", Vector2i(24, 6))
	var crate := put("crate", Vector2i(27, 6))
	t.ok(Zones.zone_of(land.state, box) != 0, "a zone grew from the box")
	t.eq(Zones.zone_of(land.state, crate), Zones.zone_of(land.state, box), "and took in the crate")

func test_a_box_only_zone_has_no_kitchen(t):
	start()
	clear_land()
	var box := put("honesty_box", Vector2i(24, 6))
	var fridge := put("fridge", Vector2i(26, 6))
	t.eq(Zones.serves(land.state, Zones.zone_of(land.state, box)), false, "")
	t.eq(Zones.kitchen_zone(land.state, land.state.builds[fridge]), 0, "")

func test_everything_here_is_the_zones_crates_not_stockpiles_or_fridges(t):
	start()
	clear_land()
	var box := put("honesty_box", Vector2i(24, 6))
	var crate := put("crate", Vector2i(27, 6))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 10}, {"item": "tomatoes", "count": 3}, null, null]})
	var pile := put("stone_stockpile", Vector2i(24, 9))
	land.set_build(pile, {"slots": [{"item": "stone", "count": 20}]})
	var got := Tills.sells(land.state, box)
	got.sort()
	t.eq(got, ["tomatoes", "wood"], "")
	t.eq(Tills.shop_storage(land.state, Zones.zone_of(land.state, box)), [crate], "")

func test_a_counters_chips_follow_the_zone(t):
	start()
	clear_land()
	var counter_here := put("counter", Vector2i(24, 6))
	var crate := put("crate", Vector2i(27, 6))
	land.set_build(crate, {"slots": [{"item": "tomatoes", "count": 3}, null, null, null]})
	t.eq(Tills.sells(land.state, counter_here), ["tomatoes"], "no kitchen: goods only")
	put("fridge", Vector2i(24, 9))
	t.eq(Tills.sells(land.state, counter_here).size(), 1 + Dishes.ALL.size(), "a fridge: every dish too")
	put("prep_table", Vector2i(26, 10))
	t.ok(not "tomatoes" in Tills.sells(land.state, counter_here), "a prep table: never its own ingredients")

func test_a_menu_board_no_longer_decides(t):
	kitchen()
	land.set_build(board, {"is_open": false, "menu": []})
	t.eq(Dishes.why_counter_closed(land.state, counter), "", "")
	t.eq(Tills.menu(land.state, counter), ["garden_salad"], "the counter's own list")

func test_switching_a_counter_off_closes_it(t):
	kitchen()
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	t.eq(Dishes.why_counter_closed(land.state, counter), Dishes.SWITCHED_OFF, "")
	t.eq(Tills.menu(land.state, counter), [], "")
```

- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_tills.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** the interfaces above. `Zones._kind_of` adds `"honesty_box"`; `index` treats it as a shop.
  `Zones.from_old` stops calling `is_shop` and uses a private `_was_shop(state, build)` (finished and a sign or serving
  spot), so old saves group exactly as before. `Kitchen.fridges`, `Stocking._places` and every other `!= "sign"`
  serving check use `Dishes.is_serving_spot`. `Stocking.menus` returns `{serving spot: Tills.menu}`; `_cooks_with` reads
  each serving spot's dishes from `Tills.sells` whether or not it's open; `_places` no longer collects boards.
- [ ] **Step 4: Fix `kitchen_land.kitchen()`**: the counter is put with
  `{"till": {"items": ["garden_salad"], "every_dish": false, "everything": false, "is_open": true}}`. The board stays
  (decoration). In `stocking_land.full_land()` give each counter `{"till": {"items": ["pumpkin_wrap", "fruit_cup"],
  "every_dish": false, "everything": false, "is_open": true}}`.
- [ ] **Step 5: Run the new tests.** Expected: PASS.
- [ ] **Step 6: Migrate menu-board tests.** Run each of `test_bell`, `test_bell_view`, `test_car_park_cars`,
  `test_kitchen`, `test_short_note`, `test_short_note_screens`, `test_staff_helping`, `test_stocker_lost`,
  `test_stocker_trips`, `test_stocking`, `test_zones_kitchen`, `test_zones_panels`, `test_zones_selling`, `test_trailer`.
  Where a test opens or closes a board to open or close a counter, use `till_open`; where it sets a board's `menu`, set
  the counter's `till.items`; a test that a closed board closes its counter becomes
  `test_switching_a_counter_off_closes_it` (delete the old one). The sign still sells here, so `test_stocking.gd`
  lines 139–143 and 491 and `test_staff_helping.gd:369` keep kind `"sign"` until Task 3. Expected: each PASS.
- [ ] **Step 7: Commit.** `git commit -m "Tills: zones grow from tills, and counters sell their own lists"` with the
  files above.

---

### Task 3: Goods sell from tills, never from the sign or a stockpile

**Files:**
- Modify: `game/sim/homestead.gd` (`_place`, `on_offer`, `can_spare`, `sell`; delete `shelves_near`, `stock_near`,
  `is_sold_out`, `_paint`, `_rest_board`'s `has("sells")` test, the `paint` request; `open_up` and `keep` from
  anywhere), `game/rules/zones.gd` (sign leaves `is_shop` and `_kind_of`; `sells`), `game/sim/traffic.gd`
  (`_sign_ahead`, `_rest_sign_ahead`, `_has_rest_board`), `game/rules/parking.gd` (`_roadside`, `_sign_x`),
  `game/view/builds.gd` (`show_signs`, `_paint_sign`: the new face), `game/view/main.gd` (`open_build` for the sign,
  the sign hint at line 1495), `game/view/highway.gd:533`, `game/view/first_look.gd:134`,
  `game/tools/trailer/place.gd:80`, `game/tools/trailer/stage.gd:235`, `game/view/hands.gd:764` (`what == "sign"` for
  `has("sells")`), `game/rules/stocking.gd` (`_signs_in` → `_tills_in`; `needs` and `uses` read till lists; the
  `"sign"` need kind becomes `"till"`), `game/view/screen/guide.gd` (a stopgap: lines 28, 46, 49 read `sells` and
  `stock_near`), `game/view/panels/sign_panel.gd` (deleted; its `ink_for` and `not_in_a_shop` move to `Stocking.ink_for`
  and `Zones.not_in_a_shop`)
- Modify tests: `tests/helper.gd` (two helpers) and every test using `"paint"` or `sells` (Step 7); `test_stocking.gd`
  lines 139–143 and 491 and `test_staff_helping.gd:369` (kind `"sign"` → `"till"`)
- Test: `game/tests/test_till_selling.gd` (new, `extends "res://tests/helper.gd"`), `game/tests/test_sign_face.gd` (new)

**Interfaces:**
- Consumes: `Tills.in_zone`, `Tills.sells`, `Tills.is_open`, `Tills.shop_storage`.
- Produces:
  - `Homestead.on_offer(in_state: Dictionary, carried := {}) -> Dictionary` — `{item: [shop storage ids]}` over every
    zone: items an open till there sells (goods only), with spare after keeps and `carried`, storage nearest the zone's
    lowest-id till first. `{}` while closed. `carried` is `{zone: {item: many}}`.
  - `Homestead.can_spare(in_state: Dictionary, item: String, id: int, carried := {}) -> int` —
    `clampi(mini(here, zone_total - keep - carried[zone][item]), 0, here)`, with `zone_total` over the zone's shop
    storage only; 0 for storage that isn't shop storage or is in zone 0.
  - `Zones.sells(state: Dictionary, zone: int, item := "") -> bool` — an open till in the zone sells it (any item when "").
  - Requests: `open_up {is_closed: bool}` and `keep {item: String, many: int}`, from anywhere. Old `id` args are ignored.
    `paint` is gone (NONSENSE).
  - `Builds.sign_says(state: Dictionary) -> Array` — the lines the sign shows, top first (rules in Step 4).
  - `Stocking` need kind `"till"`, from goods **explicitly** on an open till's `till.items` in the zone, with the old
    `"sign"` kind's amounts and tiers (keep plus a stack, tier 1 when sold out, else 2), `have` counted over
    `Tills.shop_storage`. Everything here adds no needs: `_fills` already stocks set-up crates and shelves.
    `Stocking.uses` reads the same explicit items. `Stocking._tills_in(state, zone) -> Array`.
  - `tests/helper.gd`: `till_selling(items: Array, cell: Vector2i, what := "honesty_box") -> int` (a finished till with
    `till = {"items": items, "every_dish": false, "everything": items.is_empty(), "is_open": true}`, gives its id) and
    `paid() -> int` (`state.money` plus every honesty box's coins).

- [ ] **Step 1: Write the failing tests** in `tests/test_till_selling.gd`:

```gdscript
# A road sign, a crate of wood and stone, and a box that sells only wood.
func a_stall() -> int:
	start()
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic.lively = false
	build(SAM, "sign", Vector2i(20, 1))
	var crate := build(SAM, "crate", Vector2i(24, 3))
	give(SAM, {"wood": 10, "stone": 5})
	land.request(SAM, "store_all", {"id": crate})
	till_selling(["wood"], Vector2i(22, 3))
	return crate

func test_drivers_buy_whats_on_a_tills_list(t):
	var crate := a_stall()
	t.eq(Homestead.on_offer(land.state).keys(), ["wood"], "stone isn't on the list")
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive(60.0)
	t.eq(land.today.sold, {"wood": {"many": 4, "paid": 16}}, "")
	t.eq(Bag.count(land.state.builds[crate].slots, "wood"), 6, "")

func test_the_sign_has_no_list(t):
	a_stall()
	var sign: Dictionary = land.state.builds.values().filter(func(b): return b.what == "sign")[0]
	t.ok(not sign.has("sells"), "")
	t.eq(land.request(SAM, "paint", {"id": 1, "sells": ["wood"]}), Homestead.NONSENSE, "")

func test_stockpiles_never_sell(t):
	start()
	clear_land()
	till_selling([], Vector2i(22, 3))
	var pile := put_pile("wood_stockpile", Vector2i(24, 3), {"wood": 40})
	t.eq(Homestead.on_offer(land.state), {}, "Everything here never reaches into a stockpile")
	t.eq(Homestead.can_spare(land.state, "wood", pile), 0, "")
	t.eq(land.sell("wood", 1, pile, Vector2(24, 3)), 0, "")

func test_the_back_store_never_sells(t):
	start()
	clear_land()
	var crate := build(SAM, "crate", Vector2i(60, 40))
	give(SAM, {"wood": 10})
	land.request(SAM, "store_all", {"id": crate})
	t.eq(Homestead.on_offer(land.state), {}, "")

func test_open_and_keep_from_anywhere(t):
	a_stall()
	land._spots[SAM] = Vector2(70.0, 50.0)
	t.eq(land.request(SAM, "open_up", {"is_closed": true}), "", "")
	t.eq([land.state.is_closed, Homestead.on_offer(land.state)], [true, {}], "")
	land.request(SAM, "open_up", {"is_closed": false})
	t.eq(land.request(SAM, "keep", {"item": "wood", "many": 4}), "", "")
	t.eq(land.state.keeps.wood, 4, "")

func test_carried_goods_count_as_gone(t):
	var crate := a_stall()
	var zone := Zones.zone_of(land.state, crate)
	t.eq(Homestead.on_offer(land.state, {zone: {"wood": 10}}), {}, "")
	t.eq(Homestead.can_spare(land.state, "wood", crate, {zone: {"wood": 3}}), 7, "")
	land.request(SAM, "keep", {"item": "wood", "many": 4})
	t.eq(Homestead.can_spare(land.state, "wood", crate, {zone: {"wood": 3}}), 3, "keep and carried both")
```

  In `tests/test_stocking.gd` (`stocking_land`'s `shop()`):

```gdscript
func test_a_tills_items_are_stocked(t):
	shop()
	fill(back, {"tomatoes": 10})
	land.request(SAM, "till_sells", {"id": counter, "what": "tomatoes", "is_on": true})
	var tomatoes: Array = Stocking.needs(land.state).filter(func(n): return n.kind == "till" and n.item == "tomatoes")
	t.eq([tomatoes.size(), tomatoes[0].tier], [1, 1], "sold out, so first")

func test_everything_here_adds_no_till_needs(t):
	shop()
	till_selling([], Vector2i(24, 11))
	t.eq(Stocking.needs(land.state).filter(func(n): return n.kind == "till"), [], "")
```

  (Local helpers: `put_pile(what, cell, goods)`, a finished stockpile holding `goods`, put with `land.change` as
  `kitchen_land.put` does; `put(what, cell)` likewise; `drive(seconds)`, a copy of `test_traffic.gd`'s.) In `tests/test_sign_face.gd`:

```gdscript
func test_what_the_sign_shows(t):
	start()
	land.state.place_name = ""
	t.eq(Builds.sign_says(land.state), ["OPEN"], "")
	land.state.is_closed = true
	t.eq(Builds.sign_says(land.state), ["CLOSED"], "")
	land.state.rest_open = true
	t.eq(Builds.sign_says(land.state), ["CLOSED", "REST AREA"], "resting drivers still stop while closed")
	land.state.is_closed = false
	land.state.place_name = "Glasshouse Stop"
	t.eq(Builds.sign_says(land.state), ["Glasshouse Stop", "REST AREA"], "")
	land.state.is_closed = true
	t.eq(Builds.sign_says(land.state), ["Glasshouse Stop", "CLOSED", "REST AREA"], "")
	land.state.rest_open = false
	t.eq(Builds.sign_says(land.state), ["Glasshouse Stop", "CLOSED"], "")
```

- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_till_selling.gd`,
  then the same for `tests/test_sign_face.gd`. Expected: FAIL.
- [ ] **Step 3: Implement selling.** `_place` stops adding `sells` to a sign. `on_offer`/`can_spare` as above, from
  `Tills.shop_storage`; `Homestead.sell` keeps its signature and checks `Tills.is_shop_storage` and `Zones.sells`.
  `Zones.is_shop` drops the sign; `_kind_of` drops `"sign"`. `Traffic._sign_ahead`, `_rest_sign_ahead`,
  `_has_rest_board`, `Parking._roadside` and `Parking._sign_x` test `what == "sign"` and need no list. `highway.gd:533`
  rates a sign or till as `Glances.OURS`. `first_look.gd` and the trailer put a till beside their crate instead of
  painting the sign. `SignPanel` is deleted; `ink_for` moves to `Stocking.ink_for(words) -> Color` (used by
  `storage_app.gd:224`), `not_in_a_shop` to `Zones.not_in_a_shop(state, build) -> String` with its two constants (used
  by `menu_panel.gd` and `test_zones_grow.gd:316`). `main.gd` drops every `SignPanel` reference (`_open`'s sound,
  `open_build`). `Stocking.needs`/`uses` move from signs to tills as above. The guide, as a stopgap until Task 12:
  `signs` are builds with `what == "sign"`; the "Choose what to sell at the sign" step goes; with nothing on offer it
  says "Put goods for sale in a crate near your till" (and, when some is kept back, "Store more than you're keeping, or
  keep less"); closed says "We're closed, so nobody will stop. Open up at the sign".
- [ ] **Step 4: The sign's face.** `Builds.sign_says`: the place name, or with none `"OPEN"`/`"CLOSED"`; under a
  name, `"CLOSED"` while closed; then `"REST AREA"` while `state.rest_open`, open or closed. Drawn in pixel letters on
  the sign as `_paint_sign` draws today, with room left below for three more lines (step 3 fills them). Until Y exists
  (Task 9), F on the sign asks `open_up` with the other value, and its hint reads "Close up" or "Open up" with
  `Keys.part("use_facing")`.
- [ ] **Step 5: Add the helpers** `till_selling` and `paid` to `tests/helper.gd`. Run the new tests. Expected: PASS.
- [ ] **Step 6: Delete** `_paint`, `shelves_near`, `stock_near`, `is_sold_out` and every caller (`homestead.gd`,
  `rules/stocking.gd:240`, `view/builds.gd:288`, `view/screen/guide.gd:49`). Then, from `game/`:
  `grep -rn 'has("sells")\|get("sells"\|build\.sells\|sign\.sells\|"paint"' . --include=*.gd | grep -v '^./tests/'`
  lists only `rules/zones.gd`'s `from_old`. (`Pages.BUSINESSES[...].sells`, `sim/orders.gd:59` and
  `delivery_app.gd:72–73` are delivery shops' price lists, not signs: leave them.)
- [ ] **Step 7: Migrate the tests.** In each file below, replace `land.request(SAM, "paint", {"id": sign, "sells": X})`
  or a sign put with `sells` by `till_selling(X, <a free cell two tiles from the sign, beside its crate>)`, and assert
  `paid()` wherever a test asserted `land.state.money` after drivers bought (from Task 5 the cash goes in the box).
  `test_open.gd` swaps `is_sold_out`/`stock_near` for `on_offer`. `stocking_land.full_land()` puts an honesty box at
  each old sign cell with `till.items` `["pumpkins", "wood", "stone"]`. Files: `stocking_land`, `test_bell`,
  `test_bench`, `test_car_park_cars`, `test_car_parks`, `test_crowd`, `test_farming`, `test_hay_stockpile`,
  `test_highway`, `test_homestead`, `test_keep`, `test_moving`, `test_moving_people`, `test_music`, `test_open`,
  `test_orders`, `test_parking`, `test_phone`, `test_pile_sales`, `test_piles`, `test_radio`, `test_session`,
  `test_short_note`, `test_short_note_screens`, `test_staff_helping`, `test_stick_stockpile`, `test_stocker_lost`,
  `test_stocker_trips`, `test_stocking`, `test_storage_map`, `test_tidying`, `test_traffic`, `test_walls`, `test_zones`,
  `test_zones_grow`, `test_zones_kitchen`, `test_zones_old`, `test_zones_panels`, `test_zones_private`,
  `test_zones_selling`. Tests that sold from a stockpile (`test_pile_sales`, `test_hay_stockpile`,
  `test_stick_stockpile`, `test_piles`) now assert it never sells; delete the ones that only proved it did. In
  `test_stocking.gd` (139–143, 491) and `test_staff_helping.gd:369`, `sign_selling(item)` becomes a box listing the
  item and kind `"sign"` becomes `"till"`, same numbers. Run each. Expected: each PASS.
- [ ] **Step 8: Run the full suite in the background**, in the three batches from Global Constraints. Expected: all
  pass apart from the known timing checks.
- [ ] **Step 9: Commit.** `git commit -m "Tills: goods sell from tills' lists; the sign stops selling; stockpiles never sell"`.

---

### Task 4: The one road sign

**Files:**
- Modify: `game/sim/homestead.gd` (`why_not_there`; `start()` unchanged here), `game/sim/traffic.gd` (`step`'s
  `rest_open`, `_send_hungry`, `_open_counters`, `_think_about_eating`, `_join_queue`, `_queues`' front); delete the
  `rest_board` request and the `rests` key
- Modify tests: `tests/kitchen_land.gd` (`kitchen()` puts a sign), `test_bbq`, `test_car_park_cars`,
  `test_moving_people`, `test_phone`, `test_rename`, `test_rest` (`rest_board`/`rests` go)
- Test: `game/tests/test_road_sign.gd` (new, `extends "res://tests/kitchen_land.gd"`)

**Interfaces:**
- Consumes: `Tills.menu`, `Tills.is_open`.
- Produces: `Homestead.ONE_SIGN := "There's already a road sign."`; `why_not_there` refuses a sign while another sign is
  built, half-built or planned (`state.wanted`), other than the one being moved (`moving`, an id). `state.rest_open` = a finished sign
  exists and `_free_good_seats()` isn't empty. `vehicle.ordered: String`, chosen when a hungry driver decides; the
  shopper carries it from `_join_queue`. `kitchen_land.sign: int` (the sign at `Vector2i(20, 1)`).

- [ ] **Step 1: Write the failing tests** in `tests/test_road_sign.gd`:

```gdscript
func test_one_road_sign_per_plot(t):
	start()
	clear_land()
	var first := build(SAM, "sign", Vector2i(20, 1))
	give(SAM, Things.BUILDS.sign.cost)
	t.eq(land.request(SAM, "place", {"what": "sign", "cell": Vector2i(40, 1), "turn": 0}), Homestead.ONE_SIGN, "")
	var moved: Dictionary = land.state.builds[first].merged({"cell": Vector2i(40, 1)})
	t.eq(Homestead.why_not_there(land.state, moved, [], first), "", "moving the one you have is fine")

func test_a_planned_sign_counts(t):
	start()
	clear_land()
	land.state.wanted[land.state.next_id] = {"what": "sign", "cell": Vector2i(20, 1), "turn": 0, "by": SAM}
	t.eq(Homestead.why_not_there(land.state, {"what": "sign", "cell": Vector2i(40, 1), "turn": 0}, []), Homestead.ONE_SIGN, "")

func test_a_planned_sign_can_be_built(t):
	start()
	clear_land()
	var plan: int = land.state.next_id
	t.eq(land.request(SAM, "want", {"what": "sign", "cell": Vector2i(20, 1), "turn": 0}), "", "")
	t.eq(land.request(SAM, "want", {"what": "sign", "cell": Vector2i(40, 1), "turn": 0}), Homestead.ONE_SIGN, "one plan is enough")
	give(SAM, Things.BUILDS.sign.cost)
	land._spots[SAM] = Vector2(21.0, 2.5)
	land._time += 1.0
	t.eq(land.request(SAM, "start", {"id": plan}), "", "its own plan is no second sign")
	t.eq(land.state.builds.values().filter(func(b): return b.what == "sign").size(), 1, "")

func test_no_hungry_driver_stops_without_a_sign(t):
	kitchen()
	land.change({"do": "build", "id": sign, "build": null})
	land.traffic.add_hungry(["garden_salad"])
	drive(60.0)
	t.eq(land.today.stopped, 0, "")

func test_hungry_drivers_decide_at_the_sign(t):
	kitchen()
	var car := land.traffic.add_hungry(["garden_salad"])
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq(car.get("ordered", ""), "garden_salad", "chosen when they decided")
	t.eq(land.state.builds[counter].ticket.dish, "garden_salad", "")

func test_nobody_new_stops_while_closed(t):
	kitchen()
	land.request(SAM, "open_up", {"is_closed": true})
	land.traffic.add_hungry(["garden_salad"])  # add_hungry skips _send_hungry: _think_about_eating must say no too
	drive(60.0)
	t.eq([land.today.stopped, land.traffic.shoppers.size()], [0, 0], "hungry drivers obey the switch now")

func test_resting_drivers_still_stop_while_closed(t):
	kitchen()
	land.traffic.lively = false
	land.state.hour = 21.0
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "bench", "cell": Vector2i(22, 3), "turn": 0, "left": 0, "by": SAM}})
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "campfire", "cell": Vector2i(22, 5), "turn": 0, "left": 0, "by": SAM}})
	land.request(SAM, "open_up", {"is_closed": true})
	var car := land.traffic.add(true, "car")
	car.rests = true
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "sitting"))
	t.eq(land.today.stopped, 1, "")

func test_rest_area_shows_whenever_theres_a_free_good_seat(t):
	kitchen()
	land.state.hour = 21.0
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "bench", "cell": Vector2i(22, 3), "turn": 0, "left": 0, "by": SAM}})
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "campfire", "cell": Vector2i(22, 5), "turn": 0, "left": 0, "by": SAM}})
	drive(1.5)
	t.eq(land.state.rest_open, true, "no board, no switch")
	land.change({"do": "build", "id": sign, "build": null})
	drive(1.5)
	t.eq(land.state.rest_open, false, "no sign, no rest area")

func test_someone_queueing_is_served_after_closing(t):
	kitchen()
	land.traffic.add_hungry(["garden_salad"])
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "queued"))
	land.request(SAM, "open_up", {"is_closed": true})
	drive(20.0)
	t.ok(land.state.builds[counter].get("ticket") != null, "still taken")
	t.eq(land.today.gave_up, 0, "")

func test_a_list_change_after_deciding_still_gets_their_dish(t):
	kitchen()
	var car := land.traffic.add_hungry(["garden_salad"])
	drive_until(func(): return car.get("ordered", "") != "")
	land.request(SAM, "till_sells", {"id": counter, "what": "garden_salad", "is_on": false})
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq(land.state.builds[counter].ticket.dish, "garden_salad", "")
```

  (`kitchen()` sets `lively = false` from this task on. Add `drive` and `drive_until` to `tests/helper.gd` here (Global
  Constraints). The bench and fire make a good spot as in `test_rest.gd`'s `rest_stop`; adjust their cells if
  `Rest.score` wants them elsewhere, but keep them in front of the sign. `ONE_SIGN` must not be in `Carpentry.CAN_WAIT`.)
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_road_sign.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement.** `why_not_there`'s sign rule as above, skipping a planned sign in `state.wanted` that is
  `Homestead.same_place` as the build being placed (so `Carpentry.start`, which asks `place` while its plan is still in
  `wanted`, can build it). `_send_hungry` adds nobody while closed, without a finished sign, or with no open counter
  whose `Tills.menu` isn't empty. `_think_about_eating` returns at once (dropping `hungry`) while closed, then decides at
  `_sign_ahead(vehicle)` (as `_think_about_stopping` does), picks the open counter whose menu has one of their wants
  with the shortest queue (ties to the lowest id), keeps the `MOST_PARKED` and full-queue `drove_on` checks, and sets
  `vehicle.ordered` to one of `wants ∩ menu` with `_luck`. At the front of the queue the ticket uses `front.ordered`
  with no menu re-check, gated by a new `ticketed` flag in place of `has("ordered")`. `step()` sets `rest_open` by the
  rule above; `_has_rest_board`, the `rest_board` request and the `rests` key go.
- [ ] **Step 4: `kitchen()` puts `sign = put("sign", Vector2i(20, 1))` and sets `land.traffic.lively = false`.** Run `test_road_sign` and every file that
  uses `kitchen_land.gd` or `stocking_land.gd`: `test_bell`, `test_fair_queue`, `test_kitchen`, `test_known`,
  `test_phone`, `test_prep_by_hand`, `test_prep_strip`, `test_radio_tops`, `test_staff`, `test_stocking`,
  `test_storing_kitchen`, `test_zones_kitchen`, `test_zones_panels`, plus `test_bbq`, `test_car_park_cars`,
  `test_moving_people`, `test_rename`, `test_rest`. Hungry drivers now decide further up the road, so a test that drove a
  fixed time until a ticket may need longer. Fix tests, not the timings. Expected: each PASS.
- [ ] **Step 5: Commit.** `git commit -m "Tills: one road sign, required for everyone, opening and closing the plot"`.

---

### Task 5: Goods buyers pay at the honesty box

Until Task 6, a buyer whose zone has no box pays at the shelf as before (`Homestead.sell`).

**Files:**
- Modify: `game/sim/traffic.gd` (constants, odds, `carried_goods`, the shopping branch, new `to_box`/`at_box` doings),
  `game/sim/homestead.gd` (`_take_goods`, `sell_goods`, `box_sale`, `_sweep_boxes`, `end_day`), `game/view/main.gd`
  (`"sale"` floats a coin only when `paid > 0`)
- Modify: `tests/helper.gd` (`till_selling` sets `land.traffic.box_roll = 0.0`)
- Test: `game/tests/test_honesty_box.gd` (new, `extends "res://tests/helper.gd"`)

**Interfaces:**
- Consumes: Task 3's `on_offer`/`can_spare` with `carried`; `Tills.shop_storage`, `Tills.sells`, `Tills.in_zone`.
- Produces (`Traffic`):
  - `const BOX_FULL := 0.80`, `const BOX_HALF := 0.95`, `const OUT := "Oh, you're out"`, `const BOX_NOTES := [...]`
    (5–8 short roadside lines, no he/she/they)
  - `static func box_share(roll: float) -> float` — `< BOX_FULL` → 1.0, `< BOX_HALF` → 0.5, else 0.0
  - `var box_roll := -1.0` — at 0 or more, used in place of `_luck.randf()` (as `grill_odds` is)
  - `func carried_goods(except := -1) -> Dictionary` — `{zone: {item: many}}` over goods shoppers whose `unpaid` is
    true, but not shopper `except`. Used only at the sign (`on_offer`) and at pickup (`can_spare`); never at payment.
  - shopper fields: `item`, `many` (as today), `zone: int`, `others: Array` (their other wants), `till: int`,
    `unpaid: bool` (true from pickup; false once they've paid, or dropped the look-alike: gave up, out, till gone)
- Produces (`Homestead`):
  - `func sell_goods(item: String, many: int, till: int, by: String) -> int` — takes up to `many` from the till's
    zone's shop storage nearest the till, within `can_spare` with no carried goods subtracted; money, a `sale` change
    `{item, many, paid, at, by}`, `today.sold`; gives how many
  - `func box_sale(item: String, many: int, box: int, share: float) -> int` — the same taking;
    `paid = floori(got * price * share)` goes into the box's `coins`; a `sale` change with `"in_box": true`; `today.sold`
    gets `got` and `paid`; **no money change**
  - `func _sweep_boxes() -> int` — every honesty box's coins into the wallet, called in `end_day` before `staff.pay()`

- [ ] **Step 1: Write the failing tests:**

```gdscript
func test_box_share_is_80_15_5(t):
	t.eq([Traffic.box_share(0.0), Traffic.box_share(0.79)], [1.0, 1.0], "80% pay in full")
	t.eq([Traffic.box_share(0.80), Traffic.box_share(0.94)], [0.5, 0.5], "15% pay half")
	t.eq([Traffic.box_share(0.95), Traffic.box_share(0.999)], [0.0, 0.0], "5% pay nothing")

func test_a_buyer_pays_at_the_box(t):
	var crate := a_box_stall({"wood": 10})
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive(60.0)
	t.eq([box_coins(), land.state.money], [16, 0], "in the box, not the wallet")
	t.eq(land.today.sold, {"wood": {"many": 4, "paid": 16}}, "counted when the cash goes in")
	t.eq(Bag.count(land.state.builds[crate].slots, "wood"), 6, "")

func test_half_pay_rounds_down(t):
	a_box_stall({"wood": 10})
	land.traffic.box_roll = 0.9
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 3
	drive(60.0)
	t.eq(box_coins(), 6, "3 wood at $4, half")

func test_nobody_paying_still_counts_the_sale(t):
	a_box_stall({"wood": 10})
	land.traffic.box_roll = 0.99
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive(60.0)
	t.eq([box_coins(), land.today.sold.wood.many], [0, 4], "")

func test_a_box_sale_changes_no_money(t):
	a_box_stall({"wood": 10})
	land.take_changes()
	land.traffic.add(true, "car", ["wood"])
	drive(60.0)
	t.eq(land.take_changes().filter(func(c): return c.do == "money"), [], "")

func test_goods_leave_at_payment_not_pickup(t):
	var crate := a_box_stall({"wood": 10})
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "to_box"))
	t.eq(Bag.count(land.state.builds[crate].slots, "wood"), 10, "a look-alike in their hands")

func test_two_buyers_never_buy_the_last_stack_twice(t):
	a_box_stall({"wood": 4})
	for i in 2:
		var car := land.traffic.add(true, "car", ["wood"])
		car.many = 4
	drive(120.0)
	t.eq(land.today.sold.wood.many, 4, "")

func test_a_friend_taking_the_last_means_oh_youre_out(t):
	var crate := a_box_stall({"wood": 4})
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "to_box"))
	land.set_build(crate, {"slots": Bag.empty(4)})
	land.take_changes()
	drive(30.0)
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == Traffic.OUT), "")
	t.eq([land.today.gave_up, land.today.sold.get("wood")], [0, null], "not giving up, nothing sold")

func test_a_box_taken_down_sends_them_home_with_nothing(t):
	var crate := a_box_stall({"wood": 10})
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "to_box"))
	land.change({"do": "build", "id": box, "build": null})
	drive_until(func(): return land.traffic.shoppers.all(func(s): return s.doing == "back" and s.carries == ""))
	t.eq([land.today.gave_up, Bag.count(land.state.builds[crate].slots, "wood"), land.today.sold], [0, 10, {}], "")
	t.eq(land.traffic.carried_goods(), {}, "nothing counted as carried any more")

func test_only_unpaid_look_alikes_count_as_carried(t):
	var crate := a_box_stall({"wood": 10})
	var zone := Zones.zone_of(land.state, crate)
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "to_box"))
	t.eq(land.traffic.carried_goods(), {zone: {"wood": 4}}, "")
	drive_until(func(): return box_coins() > 0)
	t.eq(land.traffic.carried_goods(), {}, "paid for: in the crate count no longer")

func test_the_box_is_swept_into_the_wallet_before_wages(t):
	a_box_stall({})
	land.set_build(box, {"coins": 50})
	land.state.staff = {"Mick": {"start": 9.0, "end": 17.0, "job": "stocker", "post": {}, "worked": 8.0}}
	land.end_day()
	t.eq([land.state.money, land.state.staff.has("Mick")], [2, true], "$50 in, $48 wages out, nobody left")

func test_box_notes_have_no_pronouns(t):
	for line: String in Traffic.BOX_NOTES:
		for word in [" he ", " she ", " they ", " his ", " her ", " their "]:
			t.ok(not word in " %s " % line.to_lower(), line)
```

  Local helpers: `a_box_stall(goods) -> int` (`lively = false`, `_until_next = [1e9, 1e9]`, sign at (20,1), crate at
  (24,3) holding `goods`, `box` = `till_selling([], Vector2i(22, 3))`, gives the crate), `box_coins()`,
  `drive(seconds)`, and `drive_until` from `helper.gd`. Use the staff dictionary's real field names from `Staff` if they differ.
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_honesty_box.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement the buyer's walk.** In `_find_goods` the shopper also gets `zone` (the storage's zone) and
  `others` (`wants` minus `item`). In the `"shopping"` branch, in place of `sell`: `many = mini(maxi(many / bulk, 1),
  zone spare)` with `carried_goods(shopper.id)`; at 0 say `OUT := "Oh, you're out"` and head back; else `carries =
  item`, `unpaid = true` and `_route_to_pay(shopper)`. In this task `_route_to_pay` picks the nearest box in the zone whose
  `Tills.sells` has the item (`doing = "to_box"`, walking to the box as `_find_goods` walks to storage); with no box it
  falls back to `Homestead.sell` as before. At the box: `"at_box"` for `SHOP_SECONDS`, then `box_sale(item, many, box,
  box_share(roll))`; 0 got → `OUT`; with `NOTE_CHANCE` a line from `BOX_NOTES` (at most 5 in the box, as `_donate`
  does); then seat by `SITS_AFTER` or head back. Paying, or dropping the look-alike for any reason, sets `unpaid`
  false. A box that's gone, or no longer an honesty box, while they walk to it or stand at it: they drop the look-alike
  and head back, not counted as giving up.
- [ ] **Step 4: Implement the money.** `_take_goods(item, many, zone, near) -> int` shared by `sell_goods` and
  `box_sale`. `_sweep_boxes` in `end_day` before `staff.pay()`, as a `set_build` of `coins 0` per box and one money
  change; notes stay in the box. Staff never empty boxes (no code path does).
- [ ] **Step 5: Run the tests.** Expected: PASS. Then rerun Task 3's migrated `test_traffic`, `test_highway`,
  `test_keep`, `test_open`, `test_crowd`. Expected: PASS (they use `paid()` and `box_roll = 0.0`).
- [ ] **Step 6: Run the full suite in the background**, in the three batches. Expected: all pass apart from the known
  timing checks.
- [ ] **Step 7: Commit.** `git commit -m "Tills: goods buyers pay at the honesty box"`.

---

### Task 6: Goods buyers queue and are served at counters

**Files:**
- Modify: `game/sim/traffic.gd` (`could_serve`, `has_till_for`, `till_for`, `_route_to_pay`, `_queue_at`, `_queues`,
  `_has_nearby`, `served`, `basket_for`, the once-a-second re-check, `_think_about_stopping`), `game/sim/kitchen.gd`
  (`serve`, new `hand_over_goods`), `game/sim/staff.gd` (`_counter`), `game/view/main.gd` (counter hint, lines
  1398–1504), `game/view/screen/overlay.gd` (`_draw_counters` ticket icon)
- Test: `game/tests/test_served_goods.gd` (new, `extends "res://tests/stocking_land.gd"`, for `worker` and
  `drive_staff`)

**Interfaces:**
- Consumes: Task 5's shopper fields, `sell_goods`, `carried_goods`, `box_sale`.
- Produces (`Traffic`):
  - `const SERVES_WITHIN := 6.0`, `const ANYTHING_ELSE := 0.25`, `const QUEUE_FULL := "Busy, eh. Next time"` (not
    `BUSY`: `Traffic.BUSY` is already the rest area's Vector2)
  - `static func adds_one(roll: float) -> bool` — `roll < ANYTHING_ELSE`; `var else_roll := -1.0` (test-forced, as `box_roll`)
  - `func could_serve(till: int) -> bool` — an awake player here within `SERVES_WITHIN` of the till's middle, or a staff
    walker on shift (`Staff.is_on(one, state.hour)`) whose job is `"counter"` and whose post's `Dishes.spot_for` is this
    till, not carrying a dish and not `"fetching"`
  - `func has_till_for(zone: int, item: String) -> bool` — a box there that sells it, or an open counter/bell there that
    sells it with fewer than `Dishes.QUEUE` in its queue
  - `func till_for(zone: int, item: String, from: Vector2) -> int` — the algorithm below; 0 for none; equal distances
    go to the lower id
  - `func basket_for(id: int) -> Dictionary` — `{item: many}` for a goods shopper at the front, plus one unit of the first
    of `others` the till sells and the zone can spare when `adds_one` rolls true (rolled once, kept on the shopper)
  - shopper field `patience_of: float` (the patience they started with, grown with each `PATIENCE_BACK`); `ticketed`
    is Task 4's
  - goods ticket on the counter: `{"id": int, "item": String, "many": int}`; dish tickets stay `{"id", "dish"}`
- Produces (`Kitchen`): `func hand_over_goods(name: String, id: int) -> String` — sells the basket with `sell_goods`;
  0 of the main item → the shopper says `Traffic.OUT` and heads back (not giving up); either way `unpaid` goes false;
  else ticket cleared,
  `served_by`, `traffic.served(shopper id)`. `serve` calls it for a goods ticket and needs no plate.

`till_for` (the routing the signatures don't settle):

```gdscript
func till_for(zone: int, item: String, from: Vector2) -> int:
	var state := _home().state
	var counters := []
	var boxes := []
	for id in Tills.in_zone(state, zone):
		if not item in Tills.sells(state, id) or not Tills.is_open(state, id):
			continue
		(boxes if Tills.is_box(state.builds[id]) else counters).append(id)
	var by_near := func(ids: Array) -> Array:
		ids.sort_custom(func(a, b):
			var near := Plot.middle_of(state.builds[a]).distance_to(from)
			var far := Plot.middle_of(state.builds[b]).distance_to(from)
			return near < far if near != far else a < b)
		return ids
	var has_room := func(id): return _in_queue(id).size() < Dishes.QUEUE
	for id in by_near.call(counters.filter(func(id): return could_serve(id) and has_room.call(id))):
		return id
	for id in by_near.call(boxes):
		return id
	for id in by_near.call(counters.filter(has_room)):
		return id
	return 0
```

- [ ] **Step 1: Write the failing tests** (with a local `box_coins()` as in Task 5, and `func drive(seconds: float) ->
  void: drive_staff(seconds)` so `drive_until` steps staff too):

```gdscript
# The kitchen, a crate of wood and stone in its zone, the counter also selling both, SAM behind it.
func a_counter_stall() -> int:
	kitchen()
	var crate := put("crate", Vector2i(26, 10))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, {"item": "stone", "count": 10}, null, null]})
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land.request(SAM, "till_sells", {"id": counter, "what": "stone", "is_on": true})
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	land.traffic.else_roll = 0.9
	return crate

func buyer(wants := ["wood"], many := 4) -> Dictionary:
	var car := land.traffic.add(true, "car", wants)
	car.many = many
	return car

func queued() -> Array:
	return land.traffic.shoppers.filter(func(s): return s.doing in ["to_queue", "queued"])

func away() -> void:
	land._spots[SAM] = Vector2(70.0, 50.0)

func test_could_serve_counts_a_player_within_six_tiles(t):
	a_counter_stall()
	var middle := Plot.middle_of(land.state.builds[counter])
	land._spots[SAM] = middle + Vector2(5.9, 0.0)
	t.ok(land.traffic.could_serve(counter), "")
	land._spots[SAM] = middle + Vector2(6.1, 0.0)
	t.ok(not land.traffic.could_serve(counter), "")

func test_a_goods_buyer_queues_when_someone_could_serve(t):
	a_counter_stall()
	var car := buyer()
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq(land.state.builds[counter].ticket, {"id": car.id, "item": "wood", "many": 4}, "")
	t.eq(land.traffic.shoppers[0].patience_of, float(Dishes.PATIENCE), "90 s at the front")

func test_f_serves_goods_with_no_plate(t):
	var crate := a_counter_stall()
	buyer()
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq(land.kitchen.serve(SAM, counter), "", "empty hands")
	t.eq([land.state.money, Bag.count(land.state.builds[crate].slots, "wood")], [16, 16], "")

func test_anything_else_adds_one_unit(t):
	t.eq([Traffic.adds_one(0.24), Traffic.adds_one(0.25)], [true, false], "1 in 4")
	a_counter_stall()
	land.traffic.else_roll = 0.0
	buyer(["wood", "stone"])
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	land.kitchen.serve(SAM, counter)
	t.eq(land.today.sold.get("stone", {}).get("many", 0), 1, "one unit of their other want")

func test_counter_staff_on_shift_count_as_someone(t):
	a_counter_stall()
	away()
	land.state.hour = 12.0
	var walker := worker("counter", counter)
	t.ok(land.traffic.could_serve(counter), "on shift and free")
	buyer()
	drive_until(func(): return land.state.money > 0, 120.0)
	t.eq(land.state.money, 16, "the worker handed it over")
	walker.carries = "garden_salad"
	t.ok(not land.traffic.could_serve(counter), "carrying a plate")
	walker.carries = ""
	land.state.hour = 17.0
	t.ok(not land.traffic.could_serve(counter), "off shift")

func test_nobody_near_sends_them_to_the_box(t):
	a_counter_stall()
	till_selling([], Vector2i(26, 8))
	away()
	buyer()
	drive_until(func(): return box_coins() > 0)
	t.eq([box_coins(), land.state.builds[counter].get("ticket")], [16, null], "")

func test_with_no_box_they_queue_anyway(t):
	a_counter_stall()
	away()
	land.take_changes()
	buyer()
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	drive(2.0)
	t.ok(land.take_changes().any(func(c): return c.do == "bell"), "the ding calls whoever is near")

func test_a_full_queue_means_queue_full_next_time(t):
	a_counter_stall()
	land.state.hour = 12.0
	for i in Dishes.QUEUE:
		buyer(["wood"], 1)
	drive_until(func(): return queued().size() == Dishes.QUEUE, 240.0)
	land.take_changes()
	buyer(["wood"], 1)
	drive_until(func(): return land.today.no_space > 0)
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == Traffic.QUEUE_FULL), "")
	t.eq([land.today.no_space, land.today.gave_up], [1, 0], "counted with the cars that found no room")

func test_the_back_of_the_queue_walks_to_the_box_when_nobody_could_serve(t):
	a_counter_stall()
	till_selling([], Vector2i(26, 8))
	for i in 3:
		buyer(["wood"], 1)
	drive_until(func(): return queued().size() == 3 and land.state.builds[counter].get("ticket") != null)
	var front: int = land.state.builds[counter].ticket.id
	away()
	drive(2.0)
	var walking: Array = land.traffic.shoppers.filter(func(s): return s.doing == "to_box")
	t.eq(walking.size(), 2, "the two behind")
	t.ok(not walking.any(func(s): return s.id == front), "the front one keeps their place")
	drive_until(func(): return box_coins() == 8)
	t.eq(land.state.builds[counter].ticket.id, front, "still waiting at the counter")

func test_a_giving_up_buyer_takes_nothing(t):
	var crate := a_counter_stall()
	away()
	buyer()
	drive_until(func(): return land.today.gave_up > 0, Dishes.PATIENCE + 60.0)
	t.eq([land.today.gave_up, Bag.count(land.state.builds[crate].slots, "wood"), land.today.sold], [1, 20, {}], "")

func test_changing_a_list_doesnt_turn_away_whoever_is_on_the_way(t):
	var crate := a_counter_stall()
	buyer()
	drive_until(func(): return not queued().is_empty())
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": false})
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq(land.kitchen.serve(SAM, counter), "", "served as if nothing changed")
	t.eq(Bag.count(land.state.builds[crate].slots, "wood"), 16, "")

func test_a_till_taken_down_sends_its_queue_home(t):
	var crate := a_counter_stall()
	buyer()
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	land.change({"do": "build", "id": counter, "build": null})
	drive_until(func(): return land.traffic.shoppers.all(func(s): return s.doing == "back" and s.carries == ""))
	t.eq([Bag.count(land.state.builds[crate].slots, "wood"), land.today.sold, land.traffic.carried_goods()], [20, {}, {}], "")

func test_a_save_mid_queue_loses_no_goods(t):
	var crate := a_counter_stall()
	buyer()
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	t.eq(land.traffic.shoppers, [], "")
	t.eq(land.state.builds[counter].get("ticket"), null, "")
	t.eq([Bag.count(land.state.builds[crate].slots, "wood"), land.today.gave_up], [20, 0], "")

# The spec's anti-goal: a fresh till of each kind, built for real and never touched in Y, sells.
func test_every_fresh_till_sells_with_nobody_touching_y(t):
	for what in ["counter", "bell", "honesty_box"]:
		start()
		clear_land()
		land.traffic._until_next = [1e9, 1e9]
		land.traffic.lively = false
		land.traffic.box_roll = 0.0
		build(SAM, "sign", Vector2i(20, 1))
		var crate := build(SAM, "crate", Vector2i(26, 4))
		give(SAM, {"wood": 10})
		land.request(SAM, "store_all", {"id": crate})
		var till := put_bell(Vector2i(24, 4)) if what == "bell" else build(SAM, what, Vector2i(24, 4))
		t.ok(not land.state.builds[till].has("till"), "%s: no till key" % what)
		land._spots[SAM] = Plot.middle_of(land.state.builds[till]) + Vector2(0.0, -1.5)
		buyer(["wood"], 2)
		drive_until(func(): return land.state.builds[till].get("ticket") != null or paid() > 0)
		if what != "honesty_box":
			t.eq(land.kitchen.serve(SAM, till), "", what)
		t.eq(paid(), 8, "%s sold" % what)
```

  `put_bell(cell)` sets a bell down on the ground as `test_bell.gd`'s `on_the_ground()` does and gives its id. If the
  player's spot beside a till isn't behind it, use `Dishes.behind`.
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_served_goods.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement routing and the queue.** `_think_about_stopping` keeps only wants that are on offer (with
  `carried_goods()`) and whose zone `has_till_for` them. `_route_to_pay` uses `till_for`; a counter → `_queue_at`; a box
  → as Task 5; 0 → say `QUEUE_FULL`, `today.no_space += 1`, head back, `unpaid` false. On reaching a queue that's full by then, route once
  more. `_queue_at(shopper, till)` is shared with hungry drivers: `counter`, `joined`, `doing "to_queue"`, `patience`
  and `patience_of` = `Dishes.PATIENCE` plus the seat bonus as today; reaching the line adds `PATIENCE_BACK` × those
  ahead to both. At the front, a shopper with `ordered` gets a dish ticket, one with `item` a goods ticket; both set
  `ticketed`. `_has_nearby` is true for a goods ticket. Once a second, for each counter with goods buyers queued that
  `could_serve` says nobody could serve, and a box in the zone selling their item, every goods buyer there without a
  ticket goes `"to_box"`. `served()` for goods: keeps `carries`, sits by `SITS_AFTER` or heads back. A giving-up goods
  buyer drops the look-alike. A goods buyer whose till is gone (or no longer a serving spot) heads back with nothing,
  not counted as giving up; hungry drivers keep today's rule.
- [ ] **Step 4: Kitchen and staff.** `Kitchen.serve` branches on `ticket.has("item")`: player behind it, no plate
  needed, `hand_over_goods`. `Staff._counter`: a goods ticket is seen, waits `SERVES_AFTER`, then `hand_over_goods`;
  it never fetches. The counter hint reads `[Keys.part("use_facing"), {"words": "Serve %s" % Things.some(item, many)}]`;
  `_draw_counters` draws `ticket.get("dish", ticket.get("item"))`.
- [ ] **Step 5: Run the tests.** Expected: PASS. Then `test_kitchen`, `test_bell`, `test_fair_queue`, `test_staff`,
  `test_staff_helping`, `test_traffic`. Expected: PASS.
- [ ] **Step 6: Run the full suite in the background**, in the three batches. Expected: all pass apart from the known
  timing checks.
- [ ] **Step 7: Commit.** `git commit -m "Tills: goods buyers queue at counters and are served"`.

---

### Task 7: Staff stock from stockpiles; the short note

(Till needs replaced sign needs in Task 3.)

**Files:**
- Modify: `game/rules/stocking.gd` (`survey` sources, `LANDMARKS`, `note`), `game/view/panels/phone/storage_app.gd`
  (only if the note's colour call moved)
- Test: `game/tests/test_stocking.gd`, `game/tests/test_short_note.gd` (both `extends "res://tests/stocking_land.gd"`)

**Interfaces:**
- Consumes: Task 3's `"till"` needs; `Tills.in_zone`, `Tills.list_of`, `Tills.is_shop_storage`.
- Produces: stockpiles in a zone are sources for needs and fills, never destinations and never tidied.
  `Stocking.NO_TILL := "Nothing sells here: add a counter, bell or honesty box"`, `Stocking.ONLY_IN_PILE := "%s is only
  in a stockpile. Stockpiles don't sell: put some in a crate"`. `LANDMARKS` gains `"honesty_box"`.

- [ ] **Step 1: Write the failing tests:**

```gdscript
# test_stocking.gd
func test_a_stocker_carries_from_a_stockpile_in_the_zone(t):
	shop()
	var pile := put("wood_stockpile", Vector2i(25, 12))
	fill(pile, {"wood": 40})
	t.eq(Zones.zone_of(land.state, pile), zone, "")
	land.set_build(crate_in, {"takes": {"tags": [], "items": ["wood"]}})
	stocker()
	trip_done()
	var moved := Bag.count(land.state.builds[crate_in].slots, "wood")
	t.ok(moved > 0, "carried into the crate")
	t.eq(Bag.count(land.state.builds[pile].slots, "wood"), 40 - moved, "out of the stockpile")
	trip_done()
	t.ok(Bag.count(land.state.builds[pile].slots, "wood") <= 40 - moved, "nothing tidied back into it")

# test_short_note.gd
# A zone painted by hand round a crate, with whatever till is asked for. Gives the zone.
func painted(till := "") -> int:
	start()
	clear_land()
	var cells := {}
	for cell in Plot.cells(Rect2i(20, 4, 10, 8)):
		cells[cell] = true
	land.state.zones[1] = {"name": "Stall", "cells": cells, "by": SAM, "is_auto": false, "is_painted": true}
	land.state.next_zone = 2
	Zones.changed()
	put("crate", Vector2i(24, 6))
	if till != "":
		till_selling(["wood"], Vector2i(22, 6), till)
	return 1

func test_a_zone_with_no_till_says_so(t):
	var zone_here := painted()
	t.eq(Stocking.note(land.state, zone_here), Stocking.NO_TILL, "")

func test_goods_only_in_a_stockpile_say_so(t):
	var zone_here := painted("honesty_box")
	var pile := put("wood_stockpile", Vector2i(26, 8))
	fill(pile, {"wood": 40})
	t.eq(Stocking.note(land.state, zone_here), "Wood is only in a stockpile. Stockpiles don't sell: put some in a crate", "")
```

- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_stocking.gd`,
  then `tests/test_short_note.gd`. Expected: FAIL.
- [ ] **Step 3: Implement.** `note` order: zone 0 → ""; no till → `NO_TILL`; an item explicitly on an open till's list
  (or, for an Everything here till, any good) that's in a stockpile in the zone and in none of its shop storage →
  `ONLY_IN_PILE % Things.ITEMS[item].name` (lowest item in `Things.GOODS` order first); then the notes as today.
- [ ] **Step 4: Run the tests and the stocker files** (`test_stocking`, `test_stocker`, `test_stocker_trips`,
  `test_stocker_lost`, `test_staff_helping`, `test_tidying`, `test_short_note`, `test_short_note_screens`). Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Tills: staff stock from stockpiles too; the note says what's wrong"`.

---

### Task 8: Rings over everyone in a queue

**Files:**
- Modify: `game/sim/traffic.gd` (`RING_FIELDS`, `packed()`), `game/net/messages.gd` (traffic `fields` gets
  `"rings": TYPE_PACKED_FLOAT32_ARRAY`), `game/net/session.gd` (`fitted_traffic` keeps rings), `game/view/highway.gd`
  (`_hear_rings`), `game/view/screen/overlay.gd` (`ring_marks`, `_draw_rings`, `ring_color`)
- Test: `game/tests/test_rings.gd` (new, `extends "res://tests/kitchen_land.gd"`)

**Interfaces:**
- Consumes: shopper `patience`, `patience_of`, `ordered`, `item`, doing `to_queue`/`queued`.
- Produces: `Traffic.RING_FIELDS := 4`; `packed().rings` is `[id, carry_code(ordered or item), patience, patience_of]`
  per shopper in `to_queue` or `queued`, nobody else. `Highway.rings: Dictionary` `{id: [item, left, of]}`.
  `Overlay.ring_marks() -> Array` of `{"id", "icon", "share"}`, empty in build mode or with a panel open.
  `static func Overlay.ring_color(share: float) -> Color` — the warning yellow from 1.0 down to 0.25, red below.

- [ ] **Step 1: Write the failing tests:**

```gdscript
func test_rings_are_sent_only_for_people_queueing(t):
	kitchen()
	land.traffic.add_hungry(["garden_salad"])
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "queued"))
	var rings: PackedFloat32Array = land.traffic.packed().rings
	t.eq(rings.size(), Traffic.RING_FIELDS, "one person waiting")
	t.eq(Traffic.carried(int(rings[1])), "garden_salad", "")
	t.ok(rings[2] <= rings[3], "left of how long")

func test_nobody_shopping_or_eating_has_a_ring(t):
	kitchen()
	var crate := put("crate", Vector2i(26, 10))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land.traffic.add(true, "car", ["wood"])
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "shopping"))
	t.eq(land.traffic.packed().rings.size(), 0, "shopping")
	land.traffic.add_hungry(["garden_salad"])
	drive_until(func(): return land.state.builds[counter].get("ticket", {}).get("dish", "") == "garden_salad", 240.0)
	land.state.people[SAM].plates = ["garden_salad"]
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	land.request(SAM, "serve", {"id": counter})  # as test_kitchen.gd serves
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "eating"))
	var waiting := land.traffic.shoppers.filter(func(s): return s.doing in ["to_queue", "queued"]).size()
	t.eq(land.traffic.packed().rings.size(), waiting * Traffic.RING_FIELDS, "the eater has none")

func test_the_traffic_message_carries_rings(t):
	t.eq(Messages.KINDS.traffic.fields.rings, TYPE_PACKED_FLOAT32_ARRAY, "")
	var big := {"vehicles": PackedFloat32Array(), "grills": PackedFloat32Array(),
			"people": PackedFloat32Array(range(Traffic.SHOPPER_FIELDS * 2000)),
			"rings": PackedFloat32Array([1.0, 2.0, 30.0, 90.0])}
	t.eq(Session.fitted_traffic(big).rings, big.rings, "people are trimmed, rings never")

func test_ring_colour(t):
	t.eq(Overlay.ring_color(0.25), Overlay.ring_color(1.0), "yellow until the last quarter")
	t.ok(Overlay.ring_color(0.24) != Overlay.ring_color(1.0), "then red")
```

  In `test_bell_view.gd` (it already runs `Main`): `ring_marks()` is empty with build mode on and with a panel open.
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_rings.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** as specified. `_draw_rings` draws the icon with a small ring beside it over each person
  (`_main.above_speaker(id)`), the arc being `share` of a circle, drawn with `Brush` so it's pixel-crisp.
- [ ] **Step 4: Run the tests**, then `test_bell_view`, `test_bbq`, `test_session`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Tills: a ring over everyone in a queue"`.

---

### Task 9: The Y screen, with its Counters tab

**Files:**
- Create: `game/view/panels/business/business_panel.gd`, `game/view/panels/business/till_card.gd`
- Modify: `game/view/keys.gd` (the `"business"` action), `game/view/main.gd` (`open_business`, Y key, `_place_panel`,
  refresh on changes, pause, hint, news line), `game/view/hands.gd` (`show_outlines`; the till build preview),
  `game/rules/tills.gd` (`name_of`, `kind_word`, `would_sell_from`), `game/sim/homestead.gd` (`till_news` request)
- Test: `game/tests/test_business_panel.gd` (new, `extends "res://tests/build_main.gd"`, set up like
  `test_zones_panels.gd`'s `in_session`)

**Interfaces:**
- Consumes: Tasks 1–3's requests; `KeepBox`; `StorageApp.Chip` (`storage_app.gd:549`) and `StorageApp`'s icon grid
  (`_icon`) style.
- Produces:
  - Keys: `{"id": "business", "group": "Panels", "name": "Business", "tip": "Run the business: what's sold, staff, the
    sign and today's takings", "keys": [{"key": KEY_Y}], "heard": [ON_FOOT]}`; the phone's tip becomes "Your phone:
    order deliveries, ring people"
  - `class_name BusinessPanel extends ChunkyPanel`: `signal closed`; `const COUNTERS := "Counters"`, `STAFF := "Staff"`,
    `SIGN := "Sign"`, `TODAY := "Today"`; `var tab: String`, `var zone: int`, `var changed: Dictionary` (till ids
    changed while open); `func _init(open_tab: String, open_zone: int)`; `func show_tab(name: String)`;
    `func step_zone(way: int)` (the arrows, through `state.zones` keys in order); `func refresh_for(change: Dictionary)`
    (redraws only for its zone's tills, staff, `shop`, `keep`, zone changes; waiting counts update in place);
    `static func zone_for(state: Dictionary, spot: Vector2) -> int` (the zone you stand in, else the nearest zone by
    `Plot.far_from` to its cells, else 0)
    `func cards() -> Array` (its `TillCard`s, by till id), `func card_of(till: int) -> TillCard`, `var note: Label` (the
    zone's `NO_TILL`/`ONLY_IN_PILE` line, "" otherwise); `_exit_tree` asks `till_news` once if `changed` isn't empty
  - `class_name TillCard`: `func _init(till: int)`; `signal hovered(till: int, is_in: bool)`; parts for tests:
    `title: Label`, `waiting: Label`, `empty_words: Label`, `open_button: ChunkyButton` (null on a box),
    `chips: Dictionary` (`{thing: StorageApp.Chip}`: clicking one selects it and shows Keep back for a good),
    `offs: Dictionary` (`{thing: ChunkyButton}`, the small x on each chip that takes it off), `add_button: ChunkyButton`,
    `func grid_button(thing: String) -> ChunkyButton`, `func grid_items() -> Array`, `keep_box: KeepBox`
  - `Hands.outlined: Array` (ids outlined now)
  - `Tills.name_of(state, id) -> String` — `"%s %d" % [kind word capitalised, n]`, n counting that kind within the zone
    by id; `Tills.kind_word(what) -> String` — "counter", "bell", "honesty box"; `Tills.would_sell_from(state, build:
    Dictionary) -> Array` — the shop storage of the zone at its cell, or for a till in no zone, storage in no zone
    and not kept out within `Homestead.SELLS_WITHIN` of it that `Tills.is_shop_storage` allows
  - Request `till_news {ids: Array}`: one change per finished till in it, `{"do": "till_changed", "by", "id", "zone",
    "name": zone name, "what": build.what}`; NONSENSE for anything else
  - `static func Main.till_line(change: Dictionary, me: String) -> String` — `"%s changed the %s's %s" % [by, name,
    Tills.kind_word(what)]`, "" for my own
  - `Main.open_business(open_tab := "", open_zone := -1) -> void`; Y toggles it; `Hands.show_outlines(ids: Array) -> void`

- [ ] **Step 1: Write the failing tests.** `in_session`, `leave_session`, `_heard`/`asked`, `put`, `shown`, `zone_of`,
  `rename`, `small_window` and `restore_window` are copied from `test_zones_panels.gd`; `open_main`, `close_main`,
  `press`, `frames` and `put_build` come from `build_main.gd`.

```gdscript
var counter_id := 0
var bell_id := 0
var box_id := 0

# A counter, a bell and an honesty box round a crate, in a zone called Cafe. Gives the zone.
func a_cafe() -> int:
	counter_id = put("counter", Vector2i(24, 6))
	bell_id = put("bell", Vector2i(24, 10))
	box_id = put("honesty_box", Vector2i(28, 10))
	put("crate", Vector2i(27, 6))
	var zone := zone_of(counter_id)
	rename(zone, "Cafe")
	return zone

func test_y_is_business_in_the_panels_group(t):
	var action: Dictionary = Keys.ACTIONS.filter(func(a): return a.id == "business")[0]
	t.eq([action.group, action.name, action.keys, action.heard], ["Panels", "Business", [{"key": KEY_Y}], [Keys.ON_FOOT]], "")
	t.ok(not "business" in Keys.tip("phone"), "")

func test_it_opens_on_the_zone_youre_in_or_the_nearest(t):
	in_session()
	t.eq(BusinessPanel.zone_for(land.state, Vector2(36.0, 6.5)), 0, "no zones")
	var none: BusinessPanel = await shown(BusinessPanel.new("", 0))
	t.eq(none.tab, BusinessPanel.SIGN, "no zones: the Sign tab")
	none.free()
	var first := zone_of(put("honesty_box", Vector2i(20, 6)))
	var second := zone_of(put("honesty_box", Vector2i(60, 30)))
	t.eq(BusinessPanel.zone_for(land.state, Vector2(60.5, 30.5)), second, "the one I'm in")
	t.eq(BusinessPanel.zone_for(land.state, Vector2(36.0, 6.5)), first, "else the nearest")
	leave_session()

func test_cards_are_named_by_kind(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	t.eq(panel.cards().map(func(card): return card.title.text), ["Counter 1", "Bell 1", "Honesty box 1"], "")
	panel.free()
	leave_session()

func test_an_empty_list_says_so(t):
	in_session()
	var zone := a_cafe()
	land.request(SAM, "till_sells", {"id": box_id, "what": Tills.EVERYTHING, "is_on": false})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	t.eq(panel.card_of(box_id).empty_words.text, Tills.SELLS_NOTHING, "")
	panel.free()
	leave_session()

func test_chips_set_rather_than_toggle(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	var card: TillCard = panel.card_of(counter_id)
	card.add_button.pressed.emit()
	card.grid_button("tomatoes").pressed.emit()
	card.grid_button("tomatoes").pressed.emit()
	t.eq(Tills.list_of(land.state, counter_id).items, ["tomatoes"], "twice is still on")
	panel.refresh_for({"do": "build", "id": counter_id})
	panel.card_of(counter_id).offs.tomatoes.pressed.emit()
	t.eq(Tills.list_of(land.state, counter_id).items, [], "the chip's x takes it off")
	var box_card: TillCard = panel.card_of(box_id)
	t.ok(box_card.grid_items().all(func(item): return not Dishes.is_dish(item)), "a box sells no dishes")
	t.ok(not box_card.chips.has(Tills.EVERY_DISH), "")
	panel.free()
	leave_session()

func test_keep_back_is_beside_the_item(t):
	in_session()
	var zone := a_cafe()
	land.request(SAM, "till_sells", {"id": counter_id, "what": "wood", "is_on": true})
	land.request(SAM, "till_sells", {"id": counter_id, "what": "fruit_cup", "is_on": true})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	var card: TillCard = panel.card_of(counter_id)
	card.chips.fruit_cup.pressed.emit()
	t.ok(not card.keep_box.is_visible_in_tree(), "no keep back for a dish")
	card.chips.wood.pressed.emit()
	t.ok(card.keep_box.is_visible_in_tree(), "")
	card.keep_box.changed.emit(10)
	t.eq(land.state.keeps.get("wood"), 10, "")
	panel.free()
	leave_session()

func test_a_card_says_when_goods_are_only_in_a_stockpile(t):
	in_session()
	var zone := a_cafe()
	land.request(SAM, "till_sells", {"id": box_id, "what": "wood", "is_on": true})
	var pile := put("wood_stockpile", Vector2i(30, 7))
	land.set_build(pile, {"slots": [{"item": "wood", "count": 40}]})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	t.eq(panel.note.text, "Wood is only in a stockpile. Stockpiles don't sell: put some in a crate", "")
	panel.free()
	leave_session()

func test_the_open_switch_sets_a_value(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	panel.card_of(counter_id).open_button.pressed.emit()
	t.eq(Tills.list_of(land.state, counter_id).is_open, false, "")
	t.eq(panel.card_of(box_id).open_button, null, "a box has no Open switch")
	panel.free()
	leave_session()

func test_one_line_per_person_per_till_on_closing(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	panel.card_of(counter_id).add_button.pressed.emit()
	panel.card_of(counter_id).grid_button("tomatoes").pressed.emit()
	panel.card_of(counter_id).grid_button("wood").pressed.emit()
	panel.card_of(box_id).add_button.pressed.emit()
	panel.card_of(box_id).grid_button("wood").pressed.emit()
	land.take_changes()
	asked = []
	panel.free()  # _exit_tree sends it, however Y closes
	t.eq(asked, [["till_news", ""]], "one ask")
	var lines: Array = land.take_changes().filter(func(c): return c.do == "till_changed")
	t.eq(lines.size(), 2, "one per till")
	var line: Dictionary = lines.filter(func(c): return c.id == counter_id)[0]
	t.eq([Main.till_line(line, JO), Main.till_line(line, SAM)], ["Sam changed the Cafe's counter", ""], "")
	leave_session()

func test_it_fits_the_smallest_window(t):
	in_session()
	var zone := a_cafe()
	for id in [counter_id, bell_id]:
		for item in ["wood", "stone", "tomatoes", "lettuces", "radishes", "pumpkins"]:
			land.request(SAM, "till_sells", {"id": id, "what": item, "is_on": true})
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, zone))
	t.ok(Rect2(Vector2.ZERO, Vector2(UiSize.LEAST_ROOM)).encloses(panel.get_global_rect()), "its card list scrolls")
	panel.free()
	leave_session()

func test_y_opens_pauses_and_outlines(t):
	await open_main()
	var box := put_build("honesty_box", Vector2i(main.folks.spot) + Vector2i(2, 0))
	land.request(SAM, "zone", {"do": "rename", "id": Zones.zone_of(land.state, box), "name": "Cafe"})
	await frames()
	t.eq(main._what_now(), [Keys.part("business"), {"words": "Cafe"}], "the hint")
	land.request(SAM, "open_up", {"is_closed": true})
	t.eq(main._what_now().back(), {"words": "CLOSED"}, "")
	press(KEY_Y)
	await frames()
	t.ok(main.panel is BusinessPanel and Session.wants_pause, "open, and solo play waits")
	main.panel.card_of(box).mouse_entered.emit()
	t.eq(main.hands.outlined, [box], "hovering a card outlines its till")
	press(KEY_Y)
	await frames()
	t.ok(main.panel == null and not Session.wants_pause and main.hands.outlined.is_empty(), "")
	await close_main()
```

  In `tests/test_tills.gd` (rules only):

```gdscript
func test_would_sell_from(t):
	start()
	clear_land()
	var crate := put("crate", Vector2i(30, 20))
	put("wood_stockpile", Vector2i(30, 23))
	put("honesty_box", Vector2i(60, 30))
	put("crate", Vector2i(62, 30))
	t.eq(Tills.would_sell_from(land.state, {"what": "honesty_box", "cell": Vector2i(28, 20), "turn": 0}), [crate], "")
```

- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_business_panel.gd`.
  Expected: FAIL.
- [ ] **Step 3: Build the panel** to the spec's mock-up: a header row (`<`, the zone name, `zone n of m`, OPEN/CLOSED,
  the money), the four tab buttons, then the tab's body. Only Counters has a body in this task; the other three show
  an empty body until Task 10. Each card: title, "%d waiting", Open switch, "Sells:" with chips (Every dish and
  Everything here are chips too; each chip has a small x that takes it off), "+ Add" opening an icon grid of what `Tills.can_list` allows, and the Keep back
  `KeepBox` under a clicked good (none for a dish). Under the cards, the zone's `Stocking.note` when it's `NO_TILL`
  or starts as `ONLY_IN_PILE` does (in warning ink, `Stocking.ink_for`). Every click asks a set value and adds the till to `changed`; closing asks `till_news`
  once with `changed`'s ids if any. Hovering a card calls `Main.hands.show_outlines([till])`; leaving clears it.
- [ ] **Step 4: Hook it into Main.** Y (`event.is_action_pressed("business")`) toggles `open_business()`; Esc closes it;
  `_place_panel` centres it and never closes it for distance; `Session.wants_pause` also holds while it's open; the
  change refresh at `main.gd:891` calls `refresh_for`; `"till_changed"` changes put `till_line` in the news. The hint
  is the `_what_now()` fallback when nothing else applies and I'm in a zone.
- [ ] **Step 5: The build preview.** While placing a counter, bell or honesty box, `show_outlines(Tills.would_sell_from(
  state, ghost))` with the dotted box marks `hands.gd` already uses for picked builds (`_box_mark`), one per storage.
- [ ] **Step 6: Run the tests**, then `test_keys`, `test_key_actions`, `test_key_caps`, `test_build_mode` (the build
  preview) and `test_tills`. Expected: PASS.
- [ ] **Step 7: Commit.** `git commit -m "Tills: the Y screen and its Counters tab"`.

---

### Task 10: Staff, Sign and Today tabs; the old panels go

**Files:**
- Create: `game/view/panels/business/staff_tab.gd` (moved from `business_app.gd`'s staff section unchanged, as
  `class_name StaffTab` with its `signal pick(name: String)`, `NOBODY`, `WAGES`, `JOB_NAMES`, `StaffFace`),
  `game/view/panels/business/sign_tab.gd`, `game/view/panels/business/today_tab.gd`
- Delete: `game/view/panels/phone/business_app.gd`, `game/view/panels/menu_panel.gd`
- Modify: `game/view/panels/phone/phone_panel.gd` (no `BUSINESS` app: lines 12, 19, 128–130, 165),
  `game/view/panels/pocket_panel.gd` (no `pick` re-emit), `game/view/main.gd` (`open_build` lines 961–997, `_pick_post`
  wiring), `game/sim/homestead.gd` (drop `menu`/`set_menu`, `rest_board`), `game/sim/kitchen.gd` (`set_menu`),
  `game/rules/dishes.gd` (drop `counter_for`, `spots_near`, `why_closed`, `MENU_WITHIN`), `game/sim/staff.gd`
  (`day_cost`), `game/rules/things.gd` (menu board's `about`: "Decoration for now. What's sold is chosen in Business.")
- Modify tests: `test_business_jobs`, `test_phone`, `test_phone_screens`, `test_pocket`, `test_stocker`, `test_bell`,
  `test_farming`, `test_orders`, `test_radio`, `test_short_note_screens`, `test_zones_grow`, `test_zones_panels`,
  `test_zones_selling`
- Test: `game/tests/test_business_panel.gd`

**Interfaces:**
- Consumes: Task 9's `BusinessPanel`, `Main.open_business`.
- Produces: `static func Staff.day_cost(state: Dictionary) -> int` — `Staff.WAGE` × `hours_of` summed over today's
  staff. `SignTab.NO_SEAT := "No free seat at a good spot"`. F on the sign → `open_business(SIGN)`; on a Help Wanted
  sign → `open_business(STAFF)`; on a menu board → `open_business(COUNTERS, its zone)`. Requests `menu` and
  `rest_board` answer NONSENSE. `BusinessPanel.sign_tab: SignTab` (`name_words: Label`, `rest_words: Label`,
  `open_button: ChunkyButton`, `func refresh()`) and `BusinessPanel.today_tab: TodayTab` (`func rows() -> Array` of
  `[label, value]`: "Money", "Taken today", "Yesterday's profit", "Staff today"; the shop's open/closed row moves to the
  Sign tab).

- [ ] **Step 1: Write the failing tests** (add to `test_business_panel.gd`):

```gdscript
func test_day_cost(t):
	t.eq(Staff.day_cost({"staff": {"A": {"start": 9.0, "end": 17.0}, "B": {"start": 9.0, "end": 13.0}}}), 72, "12 hours at $6")

func test_the_sign_tab(t):
	in_session()
	land.state.place_name = "Glasshouse Stop"
	land.state.rest_open = false
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.SIGN, 0))
	var tab: SignTab = panel.sign_tab
	t.eq([tab.name_words.text, tab.rest_words.text], ["Glasshouse Stop", SignTab.NO_SEAT], "")
	land.state.rest_open = true
	tab.refresh()
	t.eq(tab.rest_words.text, "REST AREA", "")
	tab.open_button.pressed.emit()
	t.eq([asked, land.state.is_closed], [[["open_up", ""]], true], "")
	panel.free()
	leave_session()

func test_the_today_tab(t):
	in_session()
	land.state.money = 120
	land.state.report = {"profit": 30}
	land.state.staff = {"Mick": {"look": 901, "job": "stocker", "post": 0, "start": 9, "end": 17, "worked": 0.0}}
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.TODAY, 0))
	t.eq(panel.today_tab.rows(), [["Money", "$120"], ["Taken today", "$0"], ["Yesterday's profit", "$30"], ["Staff today", "$48"]], "")
	panel.free()
	leave_session()

func test_f_opens_y_on_the_right_tab(t):
	await open_main()
	var sign := put_build("sign", Vector2i(20, 1))
	var help := put_build("help_wanted", Vector2i(30, 10))
	var counter_here := put_build("counter", Vector2i(40, 10))
	var board := put_build("menu_board", Vector2i(42, 9))
	for pair in [[sign, BusinessPanel.SIGN], [help, BusinessPanel.STAFF], [board, BusinessPanel.COUNTERS]]:
		main.open_build(pair[0])
		await frames()
		t.eq([main.panel is BusinessPanel, main.panel.tab], [true, pair[1]], "")
		main.close_panel()
	main.open_build(board)
	t.eq(main.panel.zone, Zones.zone_of(land.state, counter_here), "the board's zone")
	await close_main()

func test_the_phone_has_no_business_app(t):
	t.ok(not (PhonePanel as Script).get_script_constant_map().has("BUSINESS"), "")

func test_the_old_requests_are_gone(t):
	start()
	t.eq([land.request(SAM, "menu", {"id": 1, "menu": [], "is_open": true}), land.request(SAM, "rest_board", {"id": 1, "is_up": true})],
			[Homestead.NONSENSE, Homestead.NONSENSE], "")
```

  Move `test_business_jobs.gd`'s tests onto `StaffTab` (same assertions), and `test_phone.gd:319`'s `NOBODY`/`WAGES`
  checks, `test_pocket.gd:314–316` and `test_stocker.gd:69–76` likewise. `WAGES` keeps "two at most" (1b changes it).
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_business_panel.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** the three tabs and the removals. "Show me where" in the Staff tab closes Y and starts
  `_pick_post` as the phone did.
- [ ] **Step 4: Run the tests and every migrated file** listed above. Then `grep -rn "BusinessApp\|MenuPanel\|SignPanel\|PhonePanel.BUSINESS"
  game --include=*.gd` finds nothing. Expected: PASS, no matches.
- [ ] **Step 5: Commit.** `git commit -m "Tills: Y's Staff, Sign and Today tabs; the Business app and sign and menu panels go"`.

---

### Task 11: Old saves

**Files:**
- Create: `game/rules/old_shops.gd`
- Modify: `game/sim/homestead.gd` (`start()` sets `has_tills: true`; `_init` runs the conversion after `Zones.from_old`
  and `_give_tank`; `free_spot_near` factored from `_give_tank`), `game/view/panels/morning_card.gd` (`notes` shows
  `report.news` first)
- Test: `game/tests/test_old_shops.gd` (new, `extends "res://tests/helper.gd"`)

**Interfaces:**
- Consumes: `Tills.fresh`, `Tills.BOX`, `Orders.place_in`, `Orders.room_in`, `Homestead.apply`.
- Produces:
  - `class_name OldShops`, `static func convert(state: Dictionary) -> Array` — the morning lines; constants
    `NEED_A_SIGN := "Drivers need a road sign now. Put one up by the road"`, `ONE_SIGN_NOW := "There's one road sign now.
    The others came down, and what they were made of is on a pallet by the sign."`, `PILES_DONT_SELL := "Stockpiles
    don't sell now. Put %s in the new crate by the stall to sell it."`, `BOXES_NOW := "Each shop that sold from the road
    sign has an honesty box now."`
  - `static func Homestead.free_spot_near(in_state: Dictionary, build: Dictionary, near: Vector2i, inside := {}) ->
    Dictionary` — `_give_tank`'s ring search, for any build, keeping to `inside`'s cells when given; `{}` for none
  - `state.has_tills: bool`; lines go to `state.report.news` (appended), and also to `today.news` when the save wasn't
    waiting for the morning (`awaits_start` false)

`convert`, in order: (1) signs: the lowest id stays; others removed, their `Things.BUILDS.sign.cost` summed onto one
pallet placed by `Orders.place_in` at the kept sign's x (or `free_spot_near` the sign); `ONE_SIGN_NOW`. No sign: a
pallet with `{"wood": 5, "sticks": 2}` near the road's middle; `NEED_A_SIGN`. (2) each zone holding a sign with a
non-empty `sells` gets an honesty box from `free_spot_near(..., inside = zone cells)`, `till = {"items": sells goods,
"every_dish": false, "everything": false, "is_open": true}`; with no room, its 4 wood goes on the pallet; `BOXES_NOW`
once. (3) each counter/bell: `till.items` = the dishes of the open or closed boards that `Dishes.counter_for` gave it,
`is_open` = any of them open, `every_dish`/`everything` false; none → `is_open` false, items `[]`. (4) for each zone
whose old sign listed an item that was in one of the zone's stockpiles and that no crate or shelf in the zone
`Storing.is_set_for`: a crate from `free_spot_near` in the zone with `takes = {"tags": [], "items": [item]}`;
`PILES_DONT_SELL % item name lower case`. (5) erase `sells` and `rests` from the kept sign, and drop every planned
sign in `state.wanted` (with no built sign, keep the lowest-id plan). `Zoning` must not clear a zone that's left with
no till: it keeps its tiles and says `NO_TILL`. Staff are untouched. Step
(3) needs the old board rule, so `OldShops` keeps a private copy of `counter_for`'s distance test (`MENU_WITHIN` 4.0).

- [ ] **Step 1: Write the failing tests:**

```gdscript
# Put straight into the state as an old save had it. Gives its id.
func old(build: Dictionary) -> int:
	var id: int = land.state.next_id
	if Things.BUILDS[build.what].has("slots") and not build.has("slots"):
		build.slots = Bag.empty(Things.BUILDS[build.what].slots)
	land.change({"do": "build", "id": id, "build": build.merged({"turn": 0, "left": 0, "by": SAM})})
	return id

func holding(what: String, goods: Dictionary) -> Array:
	var slots := Bag.empty(Things.BUILDS[what].slots)
	for item in goods:
		Bag.put(slots, item, goods[item])
	return slots

# A zone painted over these tiles, as one grown from a sign was. Gives it.
func zone_over(area: Rect2i) -> int:
	var cells := {}
	for cell in Plot.cells(area):
		cells[cell] = true
	land.state.zones[1] = {"name": "Stall", "cells": cells, "by": SAM, "is_auto": true, "is_painted": false}
	land.state.next_zone = 2
	Zones.changed()
	return 1

# Saved, then opened as a save from before tills. Gives the morning lines.
func reopen_old(waits := true, drop := ["has_tills"]) -> Array:
	var save := land.saved()
	for key in drop:
		save.state.erase(key)
	save.state.awaits_start = waits
	land = Homestead.new(save.state, save.today)
	return land.state.report.get("news", [])

func all_of_kind(what: String) -> Array:
	return land.state.builds.keys().filter(func(id): return land.state.builds[id].what == what)

# A stall that sold wood and stone from its sign, with wood in a crate.
func old_stall(sells := ["wood", "stone"]) -> int:
	start()
	clear_land()
	var zone := zone_over(Rect2i(18, 0, 14, 10))
	old({"what": "sign", "cell": Vector2i(20, 1), "sells": sells})
	old({"what": "crate", "cell": Vector2i(26, 4), "slots": holding("crate", {"wood": 10})})
	return zone

func test_several_signs_become_one(t):
	start()
	clear_land()
	var first := old({"what": "sign", "cell": Vector2i(20, 1), "sells": []})
	var second := old({"what": "sign", "cell": Vector2i(50, 1), "sells": []})
	land.state.wanted[land.state.next_id] = {"what": "sign", "cell": Vector2i(70, 1), "turn": 0, "by": SAM}
	var lines := reopen_old()
	t.eq([land.state.builds.has(first), land.state.builds.has(second)], [true, false], "the oldest stays")
	t.eq(land.state.wanted.values().filter(func(w): return w.what == "sign"), [], "planned signs go too")
	var pallet: Dictionary = land.state.builds[all_of_kind("pallet")[0]]
	t.eq([Bag.count(pallet.slots, "wood"), Bag.count(pallet.slots, "sticks")], [5, 2], "")
	t.ok(OldShops.ONE_SIGN_NOW in lines, "")
	t.ok(not land.state.builds[first].has("sells"), "")

func test_no_sign_means_its_materials_on_a_pallet(t):
	start()
	clear_land()
	var lines := reopen_old()
	var pallet: Dictionary = land.state.builds[all_of_kind("pallet")[0]]
	t.eq([Bag.count(pallet.slots, "wood"), Bag.count(pallet.slots, "sticks")], [5, 2], "")
	t.ok(OldShops.NEED_A_SIGN in lines, "")

func test_a_selling_sign_gives_its_zone_an_honesty_box(t):
	var zone := old_stall()
	var lines := reopen_old()
	var boxes := all_of_kind("honesty_box")
	t.eq(boxes.size(), 1, "")
	t.eq(Zones.zone_of(land.state, boxes[0]), zone, "")
	t.eq(land.state.builds[boxes[0]].till, {"items": ["wood", "stone"], "every_dish": false, "everything": false, "is_open": true}, "")
	t.ok(OldShops.BOXES_NOW in lines, "")
	t.eq(Homestead.on_offer(land.state).keys(), ["wood"], "selling again")

func test_menu_boards_become_the_counters_lists(t):
	start()
	clear_land()
	var counter := old({"what": "counter", "cell": Vector2i(23, 8)})
	old({"what": "menu_board", "cell": Vector2i(25, 7), "menu": ["garden_salad"], "is_open": true})
	# Both boards are within MENU_WITHIN (4 tiles) of this counter and nowhere near the other.
	old({"what": "menu_board", "cell": Vector2i(22, 7), "menu": ["fruit_cup"], "is_open": false})
	var lonely := old({"what": "counter", "cell": Vector2i(60, 30)})
	reopen_old()
	t.eq(land.state.builds[counter].till, {"items": ["garden_salad", "fruit_cup"], "every_dish": false, "everything": false, "is_open": true}, "")
	t.eq(land.state.builds[lonely].till, {"items": [], "every_dish": false, "everything": false, "is_open": false}, "")

func test_a_zone_that_sold_from_a_stockpile_gets_a_crate(t):
	start()
	clear_land()
	var zone := zone_over(Rect2i(18, 0, 14, 10))
	old({"what": "sign", "cell": Vector2i(20, 1), "sells": ["wood"]})
	old({"what": "wood_stockpile", "cell": Vector2i(26, 4), "slots": holding("wood_stockpile", {"wood": 40})})
	var lines := reopen_old()
	var crates := all_of_kind("crate").filter(func(id): return Zones.zone_of(land.state, id) == zone)
	t.eq(crates.size(), 1, "")
	t.eq(land.state.builds[crates[0]].takes, {"tags": [], "items": ["wood"]}, "")
	t.ok("Stockpiles don't sell now. Put wood in the new crate by the stall to sell it." in lines, "")

func test_the_conversion_runs_once(t):
	old_stall()
	reopen_old()
	reopen_old(true, [])
	t.eq(all_of_kind("honesty_box").size(), 1, "")
	t.eq(land.state.report.news.count(OldShops.BOXES_NOW), 1, "")

func test_a_new_game_is_never_converted(t):
	start()
	t.eq(land.state.has_tills, true, "")
	t.eq(land.state.report.get("news", []), [], "")

func test_a_mid_day_load_tells_the_next_morning(t):
	start()
	clear_land()
	var lines := reopen_old(false)
	t.eq(land.today.news, lines, "")
	land.end_day()
	t.eq(MorningCard.notes(land.state.report)[0], OldShops.NEED_A_SIGN, "")

func test_an_old_zone_from_a_sign_keeps_its_tiles(t):
	start()
	clear_land()
	old({"what": "sign", "cell": Vector2i(20, 1), "sells": ["wood"]})
	var crate := old({"what": "crate", "cell": Vector2i(24, 4), "slots": holding("crate", {"wood": 10})})
	reopen_old(true, ["zones", "kept_out", "next_zone", "has_tills"])
	var zone := Zones.zone_of(land.state, crate)
	t.ok(zone != 0, "from_old made it first")
	t.eq(Homestead.on_offer(land.state).keys(), ["wood"], "and its box sells")
	start()
	clear_land()
	old({"what": "sign", "cell": Vector2i(20, 1), "sells": []})
	crate = old({"what": "crate", "cell": Vector2i(24, 4)})
	reopen_old(true, ["zones", "kept_out", "next_zone", "has_tills"])
	zone = Zones.zone_of(land.state, crate)
	t.ok(zone != 0 and not land.state.zones[zone].cells.is_empty(), "keeps its tiles")
	t.eq(Stocking.note(land.state, zone), Stocking.NO_TILL, "")
```

- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_old_shops.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** as specified. `_init`: `if state.get("has_tills") != true: lines = OldShops.convert(state);
  state.has_tills = true`, after `_give_tank`, before `Zones.builds_changed()`; the lines are filed once `today` is set.
- [ ] **Step 4: Run the tests**, then `test_zones_old`, `test_session`, `test_homestead`, `test_morning_card`.
  Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Tills: old saves keep selling"`.

---

### Task 12: The guide, the morning card's words, and the changelog

**Files:**
- Modify: `game/view/screen/guide.gd` (`next`, replacing Task 3's stopgap), `game/view/panels/morning_card.gd` (two
  lines), `game/CHANGELOG.md`
- Modify tests: `test_backpack`, `test_building`, `test_open`, `test_piles` (Guide), `test_morning_card`,
  `test_start_day_screen`
- Test: `game/tests/test_open.gd` (the guide's steps)

**Interfaces:**
- Consumes: `Tills.in_zone`, `Homestead.on_offer`, `Keys.part("business")`.
- Produces: the guide's steps, in order (exact words):
  1. closed (with a sign): `[{"icon": "sign"}, {"words": "We're closed, so nobody will stop. Open up in Business"}, Keys.part("business")]`
  2. `state.money > 0` or any honesty box with coins → `_next_building` (unchanged)
  3. the storage steps (unchanged)
  4. no sign: `[{"icon": "sign"}] + _build("a road sign beside the highway")`
  5. no till: `[{"icon": "honesty_box"}] + _build("an honesty box near your crate")`
  6. nothing on offer, with goods kept back: `[{"icon": "crate"}, {"words": "Store more than you're keeping, or keep less in Business"}, Keys.part("business")]`
  7. nothing on offer: `[{"icon": "crate"}, {"words": "Put goods for sale in a crate near your till"}]`
  8. `[{"icon": "ute"}, {"words": "Keep gathering. Drivers will stop."}]` (unchanged)
- Morning card: "The store's closed, so nobody will stop. Open up in Business." and "Nobody stopped. Drivers need a road
  sign, a till, and goods in a crate near it."

- [ ] **Step 1: Write the failing tests** in `test_open.gd`: one per guide step 1, 2 (a box with coins and no money
  counts as paid), 4, 5, 6 and 7, each asserting `Guide.next(land.state)` equals the list above; and in
  `test_morning_card.gd` the two new lines.
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_open.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement.** Then add to `CHANGELOG.md` under "Next version", in its voice:

```markdown
- Drivers pay at tills now: counters, service bells, and the new honesty box (4 wood, in Selling). Each till has its own
  list of what it sells; a new one sells what's in its zone's crates and shelves, and a counter by a kitchen sells
  every dish too. Zones grow from tills, not the road sign.
- Goods buyers queue at a counter when someone's around to serve: press F, no plate needed, and sometimes they ask for
  one more thing. With nobody around they pay at the honesty box, though not everyone pays in full. Empty it with F;
  what's left goes into the wallet at the end of the day.
- There's one road sign, and nobody stops without it. It shows the place's name and REST AREA when there's a free seat
  at a good spot. Hungry drivers decide at the sign too, and stay away while the place is closed.
- Stockpiles never sell: staff carry from them into crates and shelves in the zone.
- Y opens Business: what each till sells and keeps back, its Open switch, staff, the sign, and today's takings. The
  phone's Business app, the sign's panel and the menu board's panel are gone; menu boards are decoration for now.
- A ring over everyone queueing shows how long they'll wait.
- Opening a land from before this, it keeps selling: one road sign stays (the rest come down onto a pallet), each shop
  that sold from the sign gets an honesty box, counters keep their menus, and goods that sold from a stockpile get a
  crate. The morning card says what changed.
```

- [ ] **Step 4: Run the tests** and the files listed above. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Tills: the guide, the morning card and the changelog"`.

---

### Task 13: Seen in the game, and the whole suite

**Files:**
- A scratch driver script and its log in the scratchpad (not committed); screenshots (not committed).

- [ ] **Step 1: Set up**: the git-excluded `game/override.cfg` already in the worktree (no focus, own user folder, no
  file log); `Session.folder = "user://tills_tests/"`. Never turn the camera or take keyboard focus.
- [ ] **Step 2: Run the game** on the side monitor (`--position 4640,90`), at 1090x617 and at 1600x900, with a driver
  script that builds a road sign with a place name, a counter, a bell, an honesty box, a crate of wood and tomatoes, a
  kitchen with a fridge, a wood stockpile in the zone, and a counter worker, then lets drivers come. Screenshot:
  - the sign with the name and REST AREA, and OPEN/CLOSED with no name;
  - a goods buyer carrying wood to the counter, the queue with icons and rings (one going red), and the same queue
    walking to the box when the player walks off;
  - Y on each tab, a card's + Add grid, a Keep back box, "Sells nothing yet", and the hint "[Y] Cafe" with CLOSED;
  - the box's build preview outlining the crate, and a hovered card outlining its till;
  - the morning card after loading an old save, with its conversion lines. There are no old-save files under
    `tests/`: the driver script builds one in code as `test_old_shops.gd` does (signs with `sells`, a menu board, a
    stockpile in a painted zone, `has_tills` erased), saves it into the test folder, and loads it.
  Look at every shot: words are the spec's, pixel letters throughout, nothing overflows or is cut off.
- [ ] **Step 3: Close the game by its process id** and check no Godot is left running.
- [ ] **Step 4: Run the full suite in the background**, in the three batches from Global Constraints. Expected: all
  pass apart from the known timing checks (rerun those on their own).
- [ ] **Step 5: Note what was seen**, shot by shot, for the report to the owner. Nothing to commit unless a fix was needed
  (then its own commit, and the fix gets the reviewer's check).

---

## Changes from the spec (for the owner)

Gaps this plan fills, or small departures. Reviewers advise; the owner decides.

1. **Hungry drivers choose their dish when they decide at the sign**, not when they reach the queue. The dish is kept
   from then on, so a list changed while they park doesn't strand them ("served as if nothing changed") and the ring
   can show it from the start.
2. **A full queue on arrival** ("Busy, eh. Next time") is counted in `no_space`, whose morning line still says
   "nowhere left to park".
3. **"Someone could serve" in 1a counts only Counter staff** posted at that till. Whatever's needed is step 1b.
4. **Old saves:** with no room in a zone for the free honesty box, its 4 wood goes on the pallet (there's no honesty box
   item to carry). New morning lines that the spec doesn't word: `ONE_SIGN_NOW`, `BOXES_NOW`.
5. **The sign's face when closed:** with a name, the name, CLOSED, then REST AREA if there's a free good seat (resting
   drivers still stop while closed). With no name, OPEN or CLOSED, and REST AREA under it the same way: "OPEN or CLOSED
   only" is read as "in place of the name".
6. **New words the spec leaves to the builder:** "Closed. Open it in Business" (a counter switched off), "That can't be
   sold there.", the honesty box's `about`, the menu board's new `about`, the Business key's tip, the box's notes, the
   guide's steps, the two morning card lines, "Serve 4 wood" on the counter hint.
7. **Until Task 9**, F on the sign opens and closes the plot directly, and keep back has no screen (Tasks 3–8).
8. **Keep back's -/+ use the game's own click rule** (`Clicks`: Ctrl for 10, Shift for 100, both for 1,000), as the
   existing `KeepBox` does everywhere, not the spec's "Shift for 10, Ctrl + Shift for 100".
9. **A chip has a small x that takes it off**; clicking the chip itself picks it, to show Keep back. The spec has
   clicking a chip both take it off and show Keep back, which can't both happen on one click.
10. **A goods buyer whose till or honesty box is taken down** while they walk to it or wait goes home with nothing,
    not counted as giving up (the friend's doing, not the buyer's patience). Hungry drivers keep today's rule.
```
