# Business Management Step 3 (Promotion) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The road sign shows up to three promoted things in pixel letters under its name, each lit only while it's on
offer. A lit good can pull in a passing driver who wasn't stopping (1 in 12 each), and a lit dish brings a tenth more
hungry drivers. A menu board shows one meal's picture: hungry drivers at its till are twice as likely to order it, a goods
buyer served there may add it (1 in 10), and a rester or paid-up buyer walking past may order it (1 in 20), all within the
hungry-driver cap. A driver who came for a promoted thing and finds it gone says "Sign said firewood, mate", and the morning
card counts it.

**Architecture:** One pure rule file, `rules/promotion.gd` (`class_name Promotion`), holds every number, word and rule:
what can be promoted, what's **on offer** (step 1a's `Homestead.on_offer` for goods, step 2's `MealOrders.work_out` for
dishes, reused unchanged), which till a board belongs to (the four-tile rule moved out of `OldShops`), and what's **lit**.
The sign's list is a saved field, `state.promotes`. What's lit is worked out on the host once a second, in Traffic's
existing once-a-second block, and sent as `state.promo_lit` only when it changes, so every PC draws the sign and the boards
from state, and a joiner gets them in the welcome. Traffic gains the pulls (at the sign, at the till, walking by) and the
let-downs; Kitchen's goods hand-over gains one call; Y's Sign tab and till cards gain the pickers; Builds draws the lines
and the picture.

**Tech Stack:** Godot 4.8, GDScript. Tests: the project's own runner, `tests/run.gd`, `func test_x(t):` with `t.eq` and
`t.ok`.

**Spec:** `docs/superpowers/specs/2026-12-19-business-management-design.md`, "Step 3: Promotion" (the binding part), plus
"The road sign" in step 1a (drawn with room for three things), "How a goods driver buys", "How a hungry driver buys",
"For the builder", and the calls made in 1a, 1b, step 2 and the Sells tiles. Step 2's decide-later item 13 ("the menu
board's meal at a Take orders only till goes on the Orders list") is settled here (Task 5).

**Games this resembles, and what keeps it ours.** RollerCoaster Tycoon's and Two Point Hospital's marketing campaigns,
and Kairosoft's (Cafeteria Nipponica, Game Dev Story) advertising, raise visitor numbers for something you pick. Those cost
money and run on a timer whatever's in stock. Ours is a free, physical sign by the road whose lines light only while the
thing is really to hand, a promise the crew keeps or breaks, and a broken one is said out loud by the driver. The chalk
A-frame board tempting people who are already here is a real café habit, and no reviewer named a game built on it. Shared
genre ground: "promoting raises demand". Not copied: any campaign screen, budget, duration bar or popularity meter.

## Global Constraints

- All in-game words are pixel text (`Chunky`/`Brush` fonts, `PixelLabel`; the sign and board in `PixelFont`). Male/Female
  icons only. No "they", "them", "their" or "theirs" for a person in player-facing words. Every new line is a constant, and
  one test checks them all (Task 7).
- Test runs: from `game/`, `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/<file>.gd`. A
  gitignored `game/override.cfg` sets its own user folder, turns file logging off and sets no_focus. A list file (`@`)
  names whole files or `file#i/n` shards, never single tests.
- Builders run only the test files a change touches. **The full suite runs once, in Task 9, after the owner says yes**
  (the controller asks): `timeout 2400 godot_console --headless --path . -s tests/all.gd`. Known timing checks that fail
  under load (rerun them on their own before blaming the change): `test_car_parks` (two "quick"), `test_shapes` (listing
  quick), `test_stocking` (planning quick).
- Timing tests are named `..._is_quick`/`_are_quick`/`_is_cheap`/`_are_cheap` (so `--speed` finds them) or listed in the
  file's `const RUN_ALONE := [...]`. Best of five runs; the bar is twice the budget.
- **Tests never leave a promotion roll to luck.** Traffic gains test overrides beside `else_roll` and `box_roll`
  (`sign_roll`, `came_for_roll`, `dish_roll`, `meal_roll`, `walk_roll`; below 0 means luck). Balance tests that need many
  draws seed `land.traffic._luck` (`_luck.seed = 2026`) or their own `RandomNumberGenerator`.
- Commit `.uid` files and keep files LF. Never bare `git stash`. Never push.
- Changelog lines go under `## Next version` in `game/CHANGELOG.md`.
- Figures, verbatim from the spec, as `Promotion` constants: up to **three** promoted things (`MOST := 3`); a passing
  driver who wasn't stopping stops for a lit promoted good **1 in 12** for each (`SIGN_PULL := 1.0 / 12.0`); each lit
  promoted dish raises hungry drivers an hour by **a tenth** (`DISH_MORE := 0.1`); the board makes its meal **twice** as
  likely (`BOARD_PULL := 2.0`); a goods buyer served at its till adds it **1 in 10** (`ADD_ON := 0.1`); a walker within a
  few tiles orders it **1 in 20** (`WALK_BY := 0.05`). Planner's figures: "a few tiles" is **3** (`WALK_BY_WITHIN := 3.0`);
  the board's till is the one whose front is nearest, within **4** tiles (`BOARD_WITHIN := 4.0`, today's
  `OldShops.MENU_WITHIN`). The hungry-driver cap is unchanged: `roundi(Dishes.MOST_PARKED * more_hands())`, 4 solo.
- Words, verbatim from the spec: "Sign said %s, mate" (`Promotion.SIGN_SAID`). New words are listed in the tasks that add
  them and in Planner's calls.
- **The host owns everything:** `state.promotes`, `state.promo_lit`, each board's `meal`, every roll, and `today.let_down`.
  Clients send `promote {what: String, is_on: bool}` and `board_meal {id: int, dish: String}`, both in
  `Homestead.ANYWHERE` (Y works from town), each **setting** a value, never flipping one.
- **Sizes:** both requests are under 100 bytes, at the pace of clicks. `promo_lit` is at most three items plus one entry
  per board showing a meal (about 60 bytes each), sent only when it changes, at most once a second. Nothing is added to the
  traffic packet (16384 bytes). The welcome carries `promotes`, `promo_lit` and each board's `meal` in state.
- **Performance:** nothing new runs per frame for nothing.
  - What's lit is worked out once a second on the host (`Traffic.work_out_lit`), and at once after `promote` or
    `board_meal`. With nothing promoted and no board showing a meal it returns at once. Budget 2 ms warm, bar 4 ms, on
    `full_land` with three things promoted and eight boards (Tasks 1 and 4, measured first).
  - A passing car's check before the sign (`_may_read_sign`) is two dictionary reads and an empty-array test while
    nothing is lit. Each car rolls once, at the sign. Budget 0.05 ms a step for 60 cars, bar 0.1 ms (Task 2, measured
    first).
  - Board-to-till pairs are cached until `Zones.index(state)` is a new dictionary (any build placed, moved, finished or
    taken down), as step 2's caches are. The walk-by check runs in the once-a-second block over walkers × lit boards.
- **Where step 3 meets steps 1a and 2** (keep edits to the named functions):
  - `sim/traffic.gd`: `step` (the once-a-second block), `_drive` (one `elif` at the end of the DRIVING chain),
    `_think_about_stopping`, `_send_hungry`, `_think_about_eating`, `_join_queue` and `_send_in` (copy `for_sign`),
    `_queues` (one check before the hungry ticket), `_find_goods`, `_pick_up`, `sold_out`, `_pay_at_box` (the `OUT`
    words only). New functions go at the end, before the barbecue section.
  - `sim/kitchen.gd`: `hand_over_goods` only (one `adds_meal` call).
  - `rules/old_shops.gd`: `_counter_for` calls `Promotion.till_by`; `MENU_WITHIN` becomes `Promotion.BOARD_WITHIN`.
  - `rules/tills.gd`, `rules/meal_orders.gd`, `sim/service.gd`, `rules/dishes.gd`: **not changed**. They're called.
- Game windows: `--position 4640,90`, no keyboard focus; test saves set their own `Session.folder`. Never turn the
  camera. Close any Godot you start by its process id.

### What "on offer" and "lit" mean (used by every task)

- **A good is on offer** when `Homestead.on_offer(state, traffic.carried_goods())` has it: an open till in some zone sells
  it (`Tills.sells`, Everything here included), and that zone's shop storage holds more than its Keep back plus what
  drivers are already carrying to pay for. Nothing while the place is closed. (Step 1a's rule, unchanged.)
- **A dish is on offer at a till** (`Promotion.on_offer_at(state, till, dish)`) when the place isn't closed, the dish is
  in `Tills.menu(state, till)` (the till's open and sells it; a hot dish only where it's kept), and
  `MealOrders.work_out(state, state.meal_orders, {till: dish}).tickets[till]` is `READY`, or `MAKE` at a till that
  `Tills.takes_orders`. Orders already waiting are counted first, so a plate an older order has spoken for isn't to hand.
  (Step 2's rules, unchanged: Take and serve needs a plate; Take orders only can make it while they wait.)
- **A dish is on offer** when it's on offer at some till.
- **Lit:** a promoted thing is lit while it's on offer. A menu board is lit while the meal it shows is on offer at its
  till. A board **shows** a meal only when its `meal` is set and on its till's list now (`Tills.sells`); otherwise it's
  blank and does nothing.
- **Drawn dim:** a promoted thing or a board's meal that's shown but not lit is drawn in faded ink, and pulls nobody.

## Review Focus

1. **The road sign is taken down, moved or unfinished while things are promoted.** The list stays, nobody is pulled
   with no finished sign, and drivers already on their way carry on. Test: `test_no_sign_no_pull_and_the_list_stays`
   (Task 2).
2. **A promoted thing comes off every till's list, or its till is taken down.** It stays on the sign, dim, and pulls
   nobody; Y says it's dim. Test: `test_a_promoted_thing_nobody_sells_stays_dim` (Task 1).
3. **A board is moved to another counter, its counter is taken down, or a nearer counter is built.** The four-tile rule
   picks its till again; a meal not on the new till's list draws blank. Test:
   `test_a_board_moved_to_another_counter_goes_blank_unless_sold_there` (Task 4).
4. **The place closes, or the hungry cap is full, in a rush.** Everything goes dim, and nobody is pulled or tempted.
   Tests: `test_closing_dims_everything_and_tempts_nobody`, `test_the_cap_stops_every_temptation` (Task 5).
5. **A meal added at the counter is served by staff, or the buyer gives up waiting for it.** A Counter hand fetches and
   hands it over; giving up clears the ticket, keeps the goods paid for, and counts as giving up. Tests:
   `test_a_counter_hand_serves_the_added_meal`, `test_giving_up_on_an_added_meal_keeps_the_goods_paid` (Task 5).

---

### Task 1: The sign's three things, and what's lit

**Files:**
- Create: `game/rules/promotion.gd` (`class_name Promotion`)
- Modify: `game/sim/homestead.gd` (`start`: `"promotes": []`, `"board_meals": true`; `_init`: tidy and reset; `apply`:
  `"promotes"`, `"promo_lit"`; `ANYWHERE` gains `"promote"`; `_request`: `"promote"`; new `_promote` beside `_till_orders`)
- Modify: `game/sim/traffic.gd` (`step`'s once-a-second block calls `work_out_lit`; new `work_out_lit`)
- Modify: `game/rules/things.gd` (the sign's `about`)
- Test: `game/tests/test_promotion.gd` (new, `extends "res://tests/stocking_land.gd"`)

**Interfaces:**
- Produces (`Promotion`, all static):
  - The figures in Global Constraints, and `const NOTHING_LIT := {"things": [], "boards": {}}`.
  - Words: `const SIGN_SAID := "Sign said %s, mate"`, `const DIM := "Dim on the sign: none to hand"`,
    `const NOT_SOLD := "No counter, bell or box sells that."`, `const ROOM_FOR_THREE := "The sign has room for three."`
  - `static func can_promote(item: String) -> bool`: in `Things.GOODS` or `Dishes.ALL`.
  - `static func tidy(list: Variant) -> Array`: an old or broken save's list made sound: strings that `can_promote`, each
    once, in order, the first `MOST`. Anything but an Array gives `[]`.
  - `static func promotable(state: Dictionary) -> Array`: everything some finished till in any zone sells
    (`Tills.sells`, open or shut) that `can_promote`, in `Things.GOODS + Dishes.ALL` order.
  - `static func sign_words(item: String) -> String`: `on_sign` if it has one, else `name`, upper case ("FIREWOOD",
    "GARDEN SALADS"). `static func said_words(item: String) -> String`: the same, lower case ("firewood").
  - `static func on_offer_at(state: Dictionary, till: int, dish: String) -> bool`: as defined above.
  - `static func dish_on_offer(state: Dictionary, dish: String) -> bool`: `on_offer_at` some till in
    `Tills.in_zone` of any zone in `Zones.index(state)`, stopping at the first.
  - `static func lit(state: Dictionary, carried: Dictionary) -> Dictionary`: `{"things": [lit promoted things, in
    state.promotes order], "boards": {}}` (Task 4 fills `boards`). `NOTHING_LIT.duplicate(true)` at once when nothing's
    promoted and no board shows a meal. Goods are looked up in one `Homestead.on_offer(state, carried)`.
  - `static func lit_things(state: Dictionary) -> Array`: `state.get("promo_lit", NOTHING_LIT).things`.
    `static func lit_goods(state) -> Array` and `static func lit_dishes(state) -> Array` split it.
  - `static func pulls(roll: float, chance: float) -> bool`: `roll < chance`.
- Produces (state and requests):
  - `state.promotes: Array` (saved). `state.promo_lit: Dictionary` (reset to `NOTHING_LIT` on every load, like
    `rest_open`).
  - Changes: `{"do": "promotes", "list": Array}` sets `to.promotes`; `{"do": "promo_lit", "lit": Dictionary}` sets
    `to.promo_lit`.
  - Request `promote {what: String, is_on: bool}`, from anyone, anywhere:
    - `not Promotion.can_promote(what)`: `Homestead.NONSENSE`.
    - On, already on: `""`, nothing sent (set, not flip). On, not in `promotable`: `Promotion.NOT_SOLD`. On, three
      already: `Promotion.ROOM_FOR_THREE`. Otherwise the list plus it.
    - Off: the list without it (`""` whether or not it was on).
    - Then `traffic.work_out_lit()`.
- Produces (`Traffic`): `func work_out_lit() -> void`: `Promotion.lit(state, carried_goods())`, sent as `promo_lit` only
  when it differs from `state.promo_lit`; keeps `_lit_goods` (host only, for Task 2's per-car guard).
- `Things.BUILDS.sign.about`: "Goes beside the highway, so drivers stop. Promote up to three things on it in Business."

- [ ] **Step 0: Measure first.** Write `Promotion.lit` and `on_offer_at` bare, then `test_working_out_whats_lit_is_cheap`
  below. Run it and **record in the task's report** the warm and cold times and how many `MealOrders.work_out` calls a
  pass made. Budget 2 ms warm, bar 4 ms. **If a warm pass is over 4 ms, stop and report to the controller** which part
  costs (`on_offer`, `Tills.menu`, `work_out`). Never loosen the bar. The likely fix, to try only after reporting: batch
  `[till, dish]` pairs whose tills and dishes all differ into one `work_out` call.
- [ ] **Step 1: Write the failing tests** in `tests/test_promotion.gd`:

```gdscript
extends "res://tests/stocking_land.gd"

# What the road sign promotes, and what's lit.


# A box in the shop selling wood, with wood in the crate.
func stall() -> int:
	shop()
	fill(crate_in, {"wood": 20})
	return till_selling(["wood"], Vector2i(26, 9))


func test_the_sign_starts_with_nothing_promoted(t):
	start()
	t.eq([land.state.promotes, land.state.promo_lit], [[], Promotion.NOTHING_LIT], "")


func test_promoting_sets_a_value(t):
	stall()
	for i in 2:
		t.eq(land.request(SAM, "promote", {"what": "wood", "is_on": true}), "", "set, not flipped")
	t.eq(land.state.promotes, ["wood"], "")
	land.request(SAM, "promote", {"what": "wood", "is_on": false})
	t.eq(land.state.promotes, [], "")
	t.ok("promote" in Homestead.ANYWHERE, "from town too")


func test_only_what_a_till_sells_can_go_up(t):
	stall()
	t.eq(land.request(SAM, "promote", {"what": "stone", "is_on": true}), Promotion.NOT_SOLD, "")
	t.eq(land.request(SAM, "promote", {"what": "planks", "is_on": true}), Homestead.NONSENSE, "drivers never come for planks")
	t.eq(land.request(SAM, "promote", {"what": "wood", "is_on": 1}), Homestead.NONSENSE, "")
	# Everything here counts as sold.
	fill(crate_in, {"pumpkins": 3})
	till_selling([], Vector2i(27, 10))
	t.ok("pumpkins" in Promotion.promotable(land.state), "")
	t.eq(land.request(SAM, "promote", {"what": "pumpkins", "is_on": true}), "", "")


func test_three_at_most(t):
	stall()
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	for item in ["wood", "garden_salad", "fruit_cup"]:
		t.eq(land.request(SAM, "promote", {"what": item, "is_on": true}), "", item)
	fill(crate_in, {"wood": 5, "stone": 5})
	land.request(SAM, "till_sells", {"id": counter, "what": "stone", "is_on": true})
	t.eq(land.request(SAM, "promote", {"what": "stone", "is_on": true}), Promotion.ROOM_FOR_THREE, "")
	t.eq(land.state.promotes, ["wood", "garden_salad", "fruit_cup"], "in the order they went up")


func test_a_promoted_good_is_lit_while_on_offer(t):
	stall()
	land.request(SAM, "promote", {"what": "wood", "is_on": true})
	t.eq(land.state.promo_lit.things, ["wood"], "worked out at once")
	land.request(SAM, "keep", {"item": "wood", "many": 20})
	land.traffic.work_out_lit()
	t.eq(land.state.promo_lit.things, [], "all kept back")
	land.request(SAM, "keep", {"item": "wood", "many": 0})
	land.request(SAM, "open_up", {"is_closed": true})
	land.traffic.work_out_lit()
	t.eq(land.state.promo_lit.things, [], "closed")


func test_a_promoted_dish_is_lit_with_a_plate_to_hand(t):
	shop()
	land.request(SAM, "promote", {"what": "garden_salad", "is_on": true})
	t.eq(land.state.promo_lit.things, [], "Take and serve with no plate")
	fill(fridge, {"garden_salad": 1})
	land.traffic.work_out_lit()
	t.eq(land.state.promo_lit.things, ["garden_salad"], "")
	t.ok(Promotion.on_offer_at(land.state, counter, "garden_salad"), "")
	# An order already waiting for the last plate.
	land.change({"do": "meal_order", "id": 99, "order": MealOrders.entry("garden_salad", counter, "counter", Plot.middle_of(land.state.builds[counter]), zone, 1)})
	t.ok(not Promotion.on_offer_at(land.state, counter, "garden_salad"), "spoken for")
	land.change({"do": "meal_order", "id": 99, "order": {}})
	fill(fridge, {})
	fill(crate_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2})
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": true})
	t.ok(Promotion.on_offer_at(land.state, counter, "garden_salad"), "Take orders only: Make it counts")


func test_a_promoted_thing_nobody_sells_stays_dim(t):
	var box := stall()
	land.request(SAM, "promote", {"what": "wood", "is_on": true})
	land.request(SAM, "till_sells", {"id": box, "what": "wood", "is_on": false})
	land.traffic.work_out_lit()
	t.eq([land.state.promotes, land.state.promo_lit.things], [["wood"], []], "still on the sign, dim")
	land.change({"do": "build", "id": box, "build": null})
	land.traffic.work_out_lit()
	t.eq(land.state.promotes, ["wood"], "its till gone too")


func test_lit_is_sent_only_when_it_changes(t):
	stall()
	land.request(SAM, "promote", {"what": "wood", "is_on": true})
	land.take_changes()
	land.traffic.work_out_lit()
	land.traffic.work_out_lit()
	t.eq(land.take_changes().filter(func(c): return c.do == "promo_lit").size(), 0, "")


func test_the_words(t):
	t.eq([Promotion.sign_words("wood"), Promotion.sign_words("garden_salad"), Promotion.said_words("sticks")],
		["FIREWOOD", "GARDEN SALADS", "kindling"], "")
	t.eq(Promotion.SIGN_SAID % Promotion.said_words("wood"), "Sign said firewood, mate", "")


func test_old_saves_start_with_nothing_promoted_and_bad_lists_are_tidied(t):
	start()
	var save := land.saved()
	save.state.erase("promotes")
	t.eq(Homestead.new(save.state.duplicate(true), save.today).state.promotes, [], "")
	save.state.promotes = ["wood", "wood", 5, "planks", "pumpkins", "radishes", "stone"]
	save.state.promo_lit = {"things": ["wood"], "boards": {}}
	var loaded := Homestead.new(save.state, save.today)
	t.eq(loaded.state.promotes, ["wood", "pumpkins", "radishes"], "")
	t.eq(loaded.state.promo_lit, Promotion.NOTHING_LIT, "worked out again after loading")


func test_working_out_whats_lit_is_cheap(t):
	full_land()
	# In every zone: plates in the fridge, wood in the crates and an order waiting.
	...
	for item in ["fruit_cup", "pumpkin_wrap", "pumpkins"]:
		land.state.promotes.append(item)
	# Best of five, warm, then once after Zones.changed() for cold. Prints the times and work_out calls.
	t.ok(warm < 4000, "warm under 4 ms: %d us" % warm)
	t.ok(cold < 4000, "cold under 4 ms: %d us" % cold)
```

  The `...` is the builder's: fill each `full_land` zone's fridge with a few of each dish, each box's crates with
  pumpkins, and add one `meal_order` per zone, so every promoted dish is looked up at every counter.
- [ ] **Step 2: Run them and watch them fail.** `... -- tests/test_promotion.gd`. Expected: FAIL (`Promotion` not found).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_tills`, `test_till_selling`, `test_road_sign`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Promotion: the road sign's three things, and what's lit"`, with the files above
  and the new `.uid`s.

---

### Task 2: The sign pulls passing drivers in, and the let-down

**Files:**
- Modify: `game/sim/traffic.gd` (`_drive`, `_think_about_stopping`, `_send_in`, `_find_goods`, `_pick_up`, `sold_out`,
  `_pay_at_box`; new `sign_roll`, `_may_read_sign`, `_think_about_promotion`, `_sign_pull`, `_let_down`, `_out_words`)
- Modify: `game/rules/promotion.gd` (new `sign_at`, `sign_share`)
- Modify: `game/view/panels/morning_card.gd` (`LET_DOWN`, a `"let_down"` note, `DROPS`)
- Test: `game/tests/test_sign_pull.gd` (new, `extends "res://tests/stocking_land.gd"`); `game/tests/test_morning_card.gd`

**Interfaces:**
- Consumes: `Promotion.lit_goods`, `pulls`, `SIGN_PULL`, `said_words`, `SIGN_SAID`; `Traffic._lit_goods` (Task 1).
- Produces (`Promotion`):
  - `static func sign_at(state: Dictionary) -> Variant`: the x of the finished road sign's middle, or null. Cached until
    `Zones.index(state)` is a new dictionary (the index is rebuilt whenever a build comes, goes, moves or is finished).
  - `static func sign_share(lit: int) -> float`: `1.0 - pow(1.0 - SIGN_PULL, lit)`, the chance one of `lit` pulls.
- Produces (`Traffic`):
  - `var sign_roll := -1.0`: at 0 or more, what every roll at the sign is, in place of luck. For tests.
  - `func _may_read_sign(vehicle: Dictionary) -> bool`: true only for a car on the near side (`way < 0`), not yet
    `read_sign`, with no `rests`, `staff`, `applying`, `order`, `rung`, non-empty `hungry`, or a `kind` in `AT_WORK`,
    while `_lit_goods` isn't empty. It's the last `elif` of `_drive`'s DRIVING chain.
  - `func _think_about_promotion(vehicle: Dictionary) -> void`: with `Promotion.sign_at` not null and `_can_decide` at
    it: `read_sign = true`; `_sign_pull` with fresh `_pick_wants()` as the others and the lit goods that `on_offer` has
    with `has_till_for`; anything pulled becomes `vehicle.wants`, then `_think_about_stopping(vehicle)` at once.
  - `func _sign_pull(vehicle: Dictionary, others: Array, lit: Array) -> Array`: one roll per lit good, in `lit` order.
    With none pulled, `[]`. Otherwise `vehicle.for_sign` is the first pulled, and it gives the pulled ones then `others`
    not among them.
  - In `_think_about_stopping`: when `wanted` comes out empty and the car isn't `rung` or `read_sign`, it's marked
    `read_sign` and `_sign_pull(vehicle, vehicle's own wants, lit)` is tried before giving up. **A car whose wants are on
    offer is never rolled for and its wants keep their order** ("drivers already stopping are unaffected").
  - `_send_in` copies `for_sign` to the shopper.
  - `func _let_down(shopper: Dictionary, item: String) -> void`: says `SIGN_SAID % said_words(item)`, adds one to
    `today.let_down[item]` (`today.get_or_add("let_down", {})`), and `_head_back`. Not giving up.
  - `func _out_words(shopper: Dictionary) -> String`: for a shopper whose `for_sign` is what they hold, counts the
    let-down and gives the `SIGN_SAID` line; otherwise `OUT`. `_pick_up`, `sold_out` and `_pay_at_box` say it where they
    said `OUT`.
  - `_find_goods`: a shopper whose `for_sign` isn't in the offer by now is let down (`_let_down`) and looks for nothing
    else.
- Produces (`MorningCard`): `const LET_DOWN := "%d %s found the sign's %s gone."`, a `["let_down", ...]` note after
  `"no_way"`: the count is the sum of `report.let_down`, "driver"/"drivers", and the things by `Things.names` of
  `said_words`, in the order first let down. `"let_down"` goes in `DROPS` after `"no_space"`.

- [ ] **Step 0: Measure first.** Write `_may_read_sign` and `test_cars_reading_the_sign_are_quick` below, run it, and
  **record** the time a step for 60 cars before the sign. Budget 0.05 ms, bar 0.1 ms. Over the bar: stop and report.
- [ ] **Step 1: Write the failing tests** in `tests/test_sign_pull.gd`:

```gdscript
extends "res://tests/stocking_land.gd"

# A lit promoted good on the road sign can pull in a driver who wasn't stopping.

var box := 0


func stall() -> void:
	shop()
	fill(crate_in, {"wood": 20, "stone": 10})
	box = till_selling(["wood", "stone"], Vector2i(26, 9))
	land.request(SAM, "promote", {"what": "wood", "is_on": true})


# A car in a hurry (no wants), just close enough to read the sign.
func hurrying() -> Dictionary:
	var car: Dictionary = land.traffic.add(true, "car", ["x"])
	car.merge({"wants": [], "rests": false, "x": Promotion.sign_at(land.state) + 10.0}, true)
	return car


func test_a_driver_in_a_hurry_may_stop_for_what_the_sign_says(t):
	stall()
	land.traffic.sign_roll = 0.0
	var car := hurrying()
	land.traffic._drive(car, 0.05)
	t.eq([car.doing, car.for_sign, car.wants[0]], [Traffic.PULLING_IN, "wood", "wood"], "the promoted thing first")
	land.traffic.sign_roll = Promotion.SIGN_PULL
	var other := hurrying()
	land.traffic._drive(other, 0.05)
	t.eq([other.doing, other.read_sign, other.has("for_sign")], [Traffic.DRIVING, true, false], "a miss: drives on")
	land.traffic.sign_roll = 0.0
	land.traffic._drive(other, 0.05)
	t.eq(other.doing, Traffic.DRIVING, "one roll a car")


func test_a_dim_thing_pulls_nobody(t):
	stall()
	fill(crate_in, {"stone": 10})
	land.traffic.work_out_lit()
	land.traffic.sign_roll = 0.0
	var car := hurrying()
	land.traffic._drive(car, 0.05)
	t.eq([car.doing, car.has("read_sign")], [Traffic.DRIVING, false], "nothing lit: not even read")


func test_drivers_already_stopping_are_unaffected(t):
	stall()
	land.traffic.sign_roll = 0.0
	var car: Dictionary = land.traffic.add(true, "car", ["stone", "wood"])
	car.x = Promotion.sign_at(land.state) + 10.0
	land.traffic._drive(car, 0.05)
	t.eq([car.doing, car.wants, car.has("for_sign")], [Traffic.PULLING_IN, ["stone", "wood"], false], "")


func test_a_driver_after_something_else_can_still_be_pulled(t):
	stall()
	land.traffic.sign_roll = 0.0
	var car: Dictionary = land.traffic.add(true, "car", ["pumpkins"])
	car.x = Promotion.sign_at(land.state) + 10.0
	land.traffic._drive(car, 0.05)
	t.eq([car.doing, car.wants, car.for_sign], [Traffic.PULLING_IN, ["wood", "pumpkins"], "wood"], "")


func test_the_far_side_and_working_vehicles_never_read_it(t):
	stall()
	land.traffic.sign_roll = 0.0
	var far: Dictionary = land.traffic.add(false)
	var truck: Dictionary = land.traffic.add(true, "truck")
	for car in [far, truck]:
		t.ok(not land.traffic._may_read_sign(car), car.kind)


func test_no_sign_no_pull_and_the_list_stays(t):
	stall()
	var at: float = Promotion.sign_at(land.state)
	land.change({"do": "build", "id": sign, "build": null})
	land.traffic.sign_roll = 0.0
	var car: Dictionary = land.traffic.add(true, "car", ["x"])
	car.merge({"wants": [], "rests": false, "x": at + 10.0}, true)
	land.traffic._drive(car, 0.05)
	t.eq([car.doing, land.state.promotes, Promotion.sign_at(land.state)], [Traffic.DRIVING, ["wood"], null], "")


func test_finding_it_gone_is_a_let_down(t):
	stall()
	land.traffic.sign_roll = 0.0
	var car := hurrying()
	land.traffic._drive(car, 0.05)
	fill(crate_in, {"stone": 10})
	land.take_changes()
	drive_until(func(): return not land.traffic.shopper(car.id).is_empty())
	drive(1.0)
	var said := land.take_changes().filter(func(c): return c.do == "says" and c.id == car.id)
	t.eq(said.map(func(c): return c.words), ["Sign said firewood, mate"], "")
	t.eq([land.today.let_down, land.today.get("gave_up", 0)], [{"wood": 1}, 0], "a let-down, not giving up")


func test_a_friend_taking_the_last_is_a_let_down_too(t):
	# Tempted, out of the car and on the way to the crate; the wood goes before they pick it up.
	...
	t.eq(said, ["Sign said firewood, mate"], "in place of \"Oh, you're out\"")


func test_someone_who_didnt_come_for_it_just_says_out(t):
	# The same, for a buyer who wanted wood anyway: "Oh, you're out", and no let_down.
	...


func test_cars_reading_the_sign_are_quick(t):
	stall()
	var cars := []
	for i in 60:
		var car := hurrying()
		car.x = Plot.SIZE.x + Traffic.BEYOND
		cars.append(car)
	# 200 steps of the check each car makes before it reaches the sign, best of five.
	...
	t.ok(each < 100, "under 0.1 ms a step for 60 cars: %d us" % each)
```

  The two `...` tests follow `test_finding_it_gone_is_a_let_down`: drive until the shopper's `doing` is `"in"` with
  `from` set, empty the crate, drive 3 s, and compare the `says` words and `land.today`.

  In `tests/test_morning_card.gd`:

```gdscript
func test_the_let_downs(t):
	var base := {"day": 2, "sold": {}, "stopped": 3, "no_space": 0, "no_way": 0, "gathered": {}, "passed_out": []}
	t.ok("1 driver found the sign's firewood gone." in MorningCard.notes(base.merged({"let_down": {"wood": 1}})), "")
	t.ok("3 drivers found the sign's firewood and garden salads gone." in MorningCard.notes(base.merged({"let_down": {"wood": 2, "garden_salad": 1}})), "")
	t.ok(MorningCard.notes(base).all(func(line): return not "sign's" in line), "none, no line")
```

- [ ] **Step 2: Run them and watch them fail.** Expected: FAIL (`sign_at` not found).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_traffic`, `test_served_goods`, `test_till_selling`, `test_morning_card`,
  `test_road_sign`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Promotion: a lit good on the sign pulls in drivers, and a let-down if it's gone"`.

---

### Task 3: Promoted dishes bring more hungry drivers

**Files:**
- Modify: `game/sim/traffic.gd` (`_send_hungry`, `_think_about_eating`, `_join_queue`, `_queues`; new `came_for_roll`,
  `hungry_rate`, `can_feed`, `_plate_near`)
- Modify: `game/rules/promotion.gd` (new `hungry_more`, `came_for_share`)
- Test: `game/tests/test_promoted_dishes.gd` (new, `extends "res://tests/restaurant_land.gd"`)

**Interfaces:**
- Consumes: `Promotion.lit_dishes`, `on_offer_at`, `pulls`, `DISH_MORE`; `Traffic._let_down` (Task 2).
- Produces (`Promotion`): `static func hungry_more(lit_dishes: int) -> float` is `1.0 + DISH_MORE * lit_dishes`.
  `static func came_for_share(lit_dishes: int) -> float` is `DISH_MORE * k / (1.0 + DISH_MORE * k)`: the share of hungry
  drivers who are the extra the sign brought.
- Produces (`Traffic`):
  - `func hungry_rate() -> float`: `hungry_an_hour(hour) * more_hands() * Promotion.hungry_more(lit dishes)`.
    `_send_hungry` uses it in place of its own sum.
  - `var came_for_roll := -1.0` (tests). Each hungry driver `_send_hungry` adds is, at `came_for_share`, one the sign
    brought: a lit promoted dish (`_luck.randi()` among them) goes first in `hungry`, and the car has `for_sign` = it.
  - `_think_about_eating`: with `for_sign` set and some open counter's menu holding it, only those counters are
    considered and `ordered` is `for_sign`. With none holding it, `for_sign` is dropped and they decide as anyone does.
    `_join_queue` copies `for_sign` to the shopper.
  - `func can_feed(till: int, dish: String) -> bool`: `Promotion.on_offer_at`, or `_plate_near(till, dish)`.
  - `func _plate_near(till: int, dish: String) -> bool`: one of us here within `SERVES_WITHIN` of the till holding a
    servable plate of it (`Service.in_hand(person, dish) > 0`), or a staff walker carrying it (`Staff.is_servable`).
  - `_queues`: just before the hungry ticket is made, a front customer whose `for_sign` is what they ordered, at a till
    that can't feed it (`not can_feed`), is let down (`_let_down`) and no ticket is made. Once ticketed, step 2's rules
    hold unchanged (told it's out later, they choose again).

- [ ] **Step 1: Write the failing tests** in `tests/test_promoted_dishes.gd`:

```gdscript
extends "res://tests/restaurant_land.gd"

# A lit promoted dish brings more hungry drivers, who come for it.


func test_each_lit_dish_brings_a_tenth_more(t):
	t.eq([Promotion.hungry_more(0), Promotion.hungry_more(3)], [1.0, 1.3], "")
	t.eq(snappedf(Promotion.came_for_share(1), 0.0001), 0.0909, "one in eleven of them")
	cafe([SAM], false)
	land.state.hour = 12.5
	land.request(SAM, "promote", {"what": "garden_salad", "is_on": true})
	t.eq(land.traffic.hungry_rate(), Traffic.HUNGRY_AT_MEALS, "dim: no more")
	salads()
	land.traffic.work_out_lit()
	t.eq(land.traffic.hungry_rate(), Traffic.HUNGRY_AT_MEALS * 1.1, "")


func test_a_driver_the_sign_brought_wants_that_dish_first(t):
	cafe([SAM], false)
	salads()
	land.request(SAM, "promote", {"what": "garden_salad", "is_on": true})
	land.traffic.came_for_roll = 0.0
	land.traffic._until_hungry = 0.0
	land.traffic._send_hungry(0.05)
	var car: Dictionary = land.traffic.vehicles[-1]
	t.eq([car.for_sign, car.hungry[0]], ["garden_salad", "garden_salad"], "")
	land.traffic.came_for_roll = 0.99
	land.traffic._until_hungry = 0.0
	land.traffic._send_hungry(0.05)
	t.ok(not land.traffic.vehicles[-1].has("for_sign"), "")


func test_they_order_what_the_sign_said(t):
	cafe([SAM], false)
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	fill(fridge, {"garden_salad": 2, "fruit_cup": 2})
	land.request(SAM, "promote", {"what": "garden_salad", "is_on": true})
	var car := land.traffic.add_hungry(["fruit_cup", "garden_salad"])
	car.for_sign = "garden_salad"
	drive_until(func(): return car.has("hungry_for"))
	t.eq(car.ordered, "garden_salad", "")


func test_finding_the_dish_gone_at_the_front_is_a_let_down(t):
	cafe([SAM], false)
	salads(1)
	land.request(SAM, "promote", {"what": "garden_salad", "is_on": true})
	var car := land.traffic.add_hungry(["garden_salad"])
	car.for_sign = "garden_salad"
	drive_until(func(): return not land.traffic.shopper(car.id).is_empty())
	fill(fridge, {})
	land.take_changes()
	drive(20.0)
	t.eq(land.state.builds[counter].get("ticket"), null, "no ticket")
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == "Sign said garden salads, mate"), "")
	t.eq([land.today.get("let_down", {}), land.today.get("gave_up", 0)], [{"garden_salad": 1}, 0], "")


func test_a_plate_in_hand_behind_the_till_is_no_let_down(t):
	# As above, but Sam stands behind the counter holding a garden salad: a ticket is made, nobody's let down.
	...


func test_at_a_take_orders_till_make_it_keeps_the_promise(t):
	cafe()
	makings()
	land.request(SAM, "promote", {"what": "garden_salad", "is_on": true})
	var one := at_front(["garden_salad"])
	t.eq(land.state.builds[counter].ticket.dish, "garden_salad", "no plate, but it can be made")


func test_a_dish_gone_before_deciding_is_no_let_down(t):
	# for_sign garden_salad, the counter's list without it by the time they reach the sign: they order fruit cup, no
	# for_sign on the shopper, nothing in let_down.
	...
```

  `at_front(wants, dish)` is restaurant_land's existing helper; give the shopper `for_sign` before it drives where the
  test needs it. The `...` bodies follow the test above them.
- [ ] **Step 2: Run them and watch them fail.** Expected: FAIL (`hungry_more` not found).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_kitchen`, `test_road_sign`, `test_take_orders` (whichever step 2 files hold
  ordering: `test_till_orders`, `test_meal_orders`), `test_bell`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Promotion: a lit promoted dish brings a tenth more hungry drivers, who come for it"`.

---

### Task 4: The menu board: its till, its meal, and old saves

**Files:**
- Modify: `game/rules/promotion.gd` (new `till_by`, `boards`, `boards_of`, `till_of`, `meals_at`, `board_meal`; `lit`
  fills `boards`; words `NOT_ON_LIST`, `NO_TILL`)
- Modify: `game/rules/old_shops.gd` (`_counter_for` calls `Promotion.till_by`; `MENU_WITHIN := Promotion.BOARD_WITHIN`)
- Modify: `game/sim/homestead.gd` (`ANYWHERE` gains `"board_meal"`; `_request`: `"board_meal"`; new `_board_meal`; `_init`:
  the boards' first dish once, behind `state.board_meals`)
- Modify: `game/rules/things.gd` (the menu board's `about`)
- Test: `game/tests/test_menu_board.gd` (new, `extends "res://tests/kitchen_land.gd"`); `game/tests/test_old_shops.gd`;
  `game/tests/test_session.gd`; `game/tests/test_promotion.gd` (the timing test gains boards)

**Interfaces:**
- Produces (`Promotion`):
  - `static func till_by(state: Dictionary, board: Dictionary) -> int`: the four-tile rule, uncached: the finished
    serving spot (`Dishes.is_serving_spot`, so never a box) whose first queue spot (`Dishes.queue_spots(...)[0]`) is
    nearest the board's middle, within `BOARD_WITHIN`; the lower id on a tie; 0 for none. `OldShops._counter_for` is this
    now (its loop's tie went to whichever came last).
  - `static func boards(state: Dictionary) -> Array`: `[{"id": int, "till": int}]` for every finished menu board, lowest
    id first, from `Zones.index(state)`'s `boards` lists (every zone, and 0), with each `till` from `till_by` looking only
    at `Zones.serving_in` of every zone. Cached until `Zones.index(state)` is a new dictionary.
  - `static func boards_of(state: Dictionary, till: int) -> Array`: the board ids whose till it is, lowest first.
  - `static func till_of(state: Dictionary, board: int) -> int`.
  - `static func meals_at(state: Dictionary, till: int) -> Array`: the dishes in `Tills.sells(state, till)`, in that
    order, open or shut.
  - `static func board_meal(state: Dictionary, board: int) -> String`: the board's `meal` while it's set, its till is
    there and `meals_at` holds it; otherwise `""` (blank). **A board with no `meal` field is blank.**
  - `lit` now also gives `"boards": {board id: {"meal": String, "till": int, "lit": bool}}` for every board whose
    `board_meal` isn't blank, `lit` being `on_offer_at(state, till, meal)`.
  - Words: `const NOT_ON_LIST := "That isn't on the list there."`, `const NO_TILL := "Stand it by a counter or bell first."`
- Produces (request): `board_meal {id: int, dish: String}`, from anyone, anywhere:
  - Not a finished menu board: `Homestead.GONE`. `dish` neither `""` nor a dish: `Homestead.NONSENSE`.
  - No till (`till_of` 0): `Promotion.NO_TILL`. A dish not in `meals_at`: `Promotion.NOT_ON_LIST`.
  - Otherwise `set_build(id, {"meal": dish})` (`""` is None), then `traffic.work_out_lit()`.
- Produces (old saves): in `_init`, after `Zones.builds_changed()`, once for a save without `state.board_meals`: every
  finished menu board gets `meal` = the first of `meals_at(state, till_by(...))`, or `""` with none; its old `menu` and
  `is_open` fields go. Then `state.board_meals = true`. `Homestead.start` sets it, so new games and test lands never run
  it, and boards built from now on start blank.
- `Things.BUILDS.menu_board.about`: "Shows one meal its counter or bell sells, so more people order it. Pick the meal in
  Business."

- [ ] **Step 1: Write the failing tests** in `tests/test_menu_board.gd`:

```gdscript
extends "res://tests/kitchen_land.gd"

# A menu board shows one meal, chosen on its counter's card.


func test_a_board_belongs_to_the_till_nearest_its_front(t):
	kitchen()
	t.eq(Promotion.till_of(land.state, board), counter, "")
	var nearer := put("counter", Vector2i(25, 5))
	t.eq(Promotion.till_of(land.state, board), nearer, "a nearer front")
	var far := put("menu_board", Vector2i(60, 30))
	t.eq(Promotion.till_of(land.state, far), 0, "")
	put(Tills.BOX, Vector2i(60, 31), {"till": Tills.only(["wood"]), "coins": 0, "notes": []})
	t.eq(Promotion.till_of(land.state, far), 0, "never a box")


func test_a_new_board_is_blank_and_picking_sets_it(t):
	kitchen()
	t.eq(Promotion.board_meal(land.state, board), "", "")
	for i in 2:
		t.eq(land.request(SAM, "board_meal", {"id": board, "dish": "garden_salad"}), "", "")
	t.eq([land.state.builds[board].meal, Promotion.board_meal(land.state, board)], ["garden_salad", "garden_salad"], "")
	land.request(SAM, "board_meal", {"id": board, "dish": ""})
	t.eq(Promotion.board_meal(land.state, board), "", "None")
	t.ok("board_meal" in Homestead.ANYWHERE, "")


func test_only_a_meal_its_till_sells(t):
	kitchen()
	t.eq(land.request(SAM, "board_meal", {"id": board, "dish": "fruit_cup"}), Promotion.NOT_ON_LIST, "")
	t.eq(land.request(SAM, "board_meal", {"id": board, "dish": "wood"}), Homestead.NONSENSE, "")
	t.eq(land.request(SAM, "board_meal", {"id": counter, "dish": ""}), Homestead.GONE, "not a board")
	var alone := put("menu_board", Vector2i(60, 30))
	t.eq(land.request(SAM, "board_meal", {"id": alone, "dish": "garden_salad"}), Promotion.NO_TILL, "")


func test_a_meal_taken_off_the_list_leaves_it_blank(t):
	kitchen()
	land.request(SAM, "board_meal", {"id": board, "dish": "garden_salad"})
	land.request(SAM, "till_sells", {"id": counter, "what": "garden_salad", "is_on": false})
	t.eq([land.state.builds[board].meal, Promotion.board_meal(land.state, board)], ["garden_salad", ""], "kept, blank")
	land.request(SAM, "till_sells", {"id": counter, "what": "garden_salad", "is_on": true})
	t.eq(Promotion.board_meal(land.state, board), "garden_salad", "back")


func test_a_board_moved_to_another_counter_goes_blank_unless_sold_there(t):
	kitchen()
	land.request(SAM, "board_meal", {"id": board, "dish": "garden_salad"})
	var other := put("counter", Vector2i(40, 8), {"till": Tills.only(["fruit_cup"])})
	land.change({"do": "build", "id": board, "build": land.state.builds[board].merged({"cell": Vector2i(42, 7)})})
	t.eq([Promotion.till_of(land.state, board), Promotion.board_meal(land.state, board)], [other, ""], "")
	land.request(SAM, "till_sells", {"id": other, "what": "garden_salad", "is_on": true})
	t.eq(Promotion.board_meal(land.state, board), "garden_salad", "")
	land.change({"do": "build", "id": other, "build": null})
	t.eq(Promotion.board_meal(land.state, board), "", "its counter gone")


func test_a_board_showing_a_meal_is_in_what_is_lit(t):
	kitchen()
	land.request(SAM, "board_meal", {"id": board, "dish": "garden_salad"})
	t.eq(land.state.promo_lit.boards, {board: {"meal": "garden_salad", "till": counter, "lit": false}}, "dim: no plate")
	fill_fridge(1)
	land.traffic.work_out_lit()
	t.eq(land.state.promo_lit.boards[board].lit, true, "")
	land.request(SAM, "board_meal", {"id": board, "dish": ""})
	t.eq(land.state.promo_lit.boards, {}, "blank boards aren't sent")


func test_the_pairs_are_kept_until_a_build_moves(t):
	kitchen()
	var first := Promotion.boards(land.state)
	t.ok(is_same(Promotion.boards(land.state), first), "kept")
	put("crate", Vector2i(30, 12))
	t.ok(not is_same(Promotion.boards(land.state), first), "worked out again")


func test_old_boards_start_with_the_first_dish_on_their_tills_list(t):
	kitchen()
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	var alone := put("menu_board", Vector2i(60, 30), {"menu": ["fruit_cup"], "is_open": true})
	var save := land.saved()
	save.state.erase("board_meals")
	var loaded := Homestead.new(save.state, save.today)
	t.eq([loaded.state.builds[board].meal, loaded.state.builds[alone].meal], ["garden_salad", ""], "")
	t.ok(not loaded.state.builds[board].has("menu") and not loaded.state.builds[board].has("is_open"), "the old fields go")
	t.eq(loaded.state.board_meals, true, "once")
```

  `fill_fridge(n)` is a two-line helper in the file (`land.set_build(fridge, ...)` with `n` garden salads).
  In `tests/test_old_shops.gd`, `test_a_pre_tills_board_keeps_its_first_dish`: a pre-tills save with one counter and one
  board whose old `menu` is `["fruit_cup", "garden_salad"]`; after loading, the counter's list is the board's old menu and
  `board.meal == "fruit_cup"`. In `tests/test_session.gd`, `test_a_joiner_sees_the_sign_and_boards`, as
  `test_a_joiner_sees_the_orders` is written: the host promotes wood and sets a board's meal; Jo's `promotes`,
  `promo_lit` and the board's `meal` equal the host's in the welcome and after a later change. The timing test in
  `test_promotion.gd` gives each `full_land` board a meal its counter sells, so all eight are looked up too; same bar.
- [ ] **Step 2: Run them and watch them fail.** Expected: FAIL (`Promotion.till_of` not found).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_old_shops`, `test_promotion`, `test_session`, `test_tills`, `test_kitchen`,
  `test_bell`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Promotion: each menu board shows a meal its counter sells, and old boards start on the first"`.

---

### Task 5: The menu board tempts

**Files:**
- Modify: `game/sim/traffic.gd` (`_think_about_eating`'s pick; the once-a-second block calls `_tempt_walkers`; new
  `dish_roll`, `meal_roll`, `walk_roll`, `adds_meal`, `_tempt_walkers`, `_to_meal`, `_hungry_parked`, `has_hungry_room`)
- Modify: `game/sim/kitchen.gd` (`hand_over_goods`: one `adds_meal` call)
- Modify: `game/rules/promotion.gd` (new `pick_dish`, `lit_meals_at`)
- Test: `game/tests/test_board_tempts.gd` (new, `extends "res://tests/restaurant_land.gd"`)

**Interfaces:**
- Consumes: `Promotion.boards`, `board_meal`, `ADD_ON`, `WALK_BY`, `WALK_BY_WITHIN`, `BOARD_PULL`; `Traffic.can_feed`
  (Task 3); `Service.ticketed`, `Service.at_till` and `take_order` (step 2, unchanged).
- Produces (`Promotion`):
  - `static func lit_meals_at(state: Dictionary, till: int) -> Array`: the meals of lit boards whose till it is, from
    `state.promo_lit.boards`, lowest board id first, each once.
  - `static func pick_dish(wanted: Array, pulled: Array, roll: float) -> String`: a weighted pick, `BOARD_PULL` for a
    dish in `pulled`, 1 for the rest, walking `wanted` in order against `roll * total` (as `Wanting.draw` walks weights).
- Produces (`Traffic`):
  - `var dish_roll`, `var meal_roll`, `var walk_roll`, each `-1.0` (tests).
  - `_think_about_eating`: `ordered` is `for_sign` when Task 3 says so, else `Promotion.pick_dish(wanted,
    Promotion.lit_meals_at(state, best), roll)`.
  - `func _hungry_parked() -> int` (the count `_think_about_eating` makes today) and `func has_hungry_room() -> bool`
    (`_hungry_parked() < roundi(Dishes.MOST_PARKED * more_hands())`); `_think_about_eating` uses them.
  - `func adds_meal(id: int, till: int) -> bool`: called by `Kitchen.hand_over_goods` after a paid sale, before it clears
    the ticket. For a shopper at that till who isn't already hungry, with a meal in `lit_meals_at(till)` that
    `can_feed(till, meal)`, `has_hungry_room()`, and a roll under `ADD_ON` (`meal_roll` in tests): `_to_meal(...)`, a
    meal ticket at the till, and true. Otherwise false, and `hand_over_goods` goes on as today.
    - The ticket is `{"id", "dish"}`, or with `"order": true` at a till that takes orders only, and then
      `home.service.ticketed(till)`. `served_by` is `""`, so the next F (or staff) serves it as any meal ticket.
  - `func _to_meal(shopper: Dictionary, till: int, meal: String) -> void`: they've paid for their goods (`unpaid` false,
    `carries` the goods, `item` `""`, `bought` the goods), and become hungry for the meal: `hungry [meal]`, `ordered`
    meal, `orders_only` as the till is now, `tempted` true. Their car's `hungry_for` is the till, so the cap counts them.
    Their ring and patience carry on as they were.
  - `func _tempt_walkers() -> void`, once a second after `work_out_lit`: for each lit board (`promo_lit.boards`, its
    middle from `state.builds`), each shopper walking (`doing` `"back"` or `"to_seat"`, `way` not empty, not `is_stuck`)
    who is resting (`rests`) or has paid for goods (`item != ""` or `bought`, and not `unpaid`), isn't `tempted`, hasn't
    `ordered`, has no `counter` or `awaits`, and is within `WALK_BY_WITHIN` of the board's middle, rolls once for that
    board (`passed[board] = true`). Under `WALK_BY` (`walk_roll` in tests), with the place open, the till open
    (`Tills.is_open`), `can_feed`, `has_hungry_room()` and room in its line (`_in_queue(till).size() < Dishes.QUEUE`),
    they leave their seat or their way, `_to_meal` (with no ticket yet), and `_queue_at(shopper, till)`, joining the
    line as a hungry driver does.
- Produces (`Kitchen.hand_over_goods`): after the basket's sold, `if home.traffic.adds_meal(ticket.id, id): return ""`
  in place of clearing the ticket and `served`.

- [ ] **Step 1: Write the failing tests** in `tests/test_board_tempts.gd`:

```gdscript
extends "res://tests/restaurant_land.gd"

# The board's meal: twice as likely at its till, added at the counter, or ordered walking past.


# The café's counter selling wood too, the board on the garden salad, salads in the fridge, Sam behind the counter.
func board_cafe(takes_orders := false) -> void:
	cafe([SAM], takes_orders)
	fill(crate_in, {"wood": 20})
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land.request(SAM, "board_meal", {"id": board, "dish": "garden_salad"})
	salads()
	land.traffic.work_out_lit()
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	land.traffic.else_roll = 0.9


# A goods buyer with a ticket at the front. Gives the car.
func buyer_at_front() -> Dictionary:
	var car: Dictionary = land.traffic.add(true, "car", ["wood"])
	car.many = 2
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	return car


func test_the_board_doubles_its_meals_odds(t):
	t.eq([Promotion.pick_dish(["a", "b"], ["b"], 0.4), Promotion.pick_dish(["a", "b"], [], 0.4)], ["b", "a"], "")
	t.eq([Promotion.pick_dish(["a", "b"], ["a"], 0.66), Promotion.pick_dish(["a", "b"], ["a"], 0.67)], ["a", "b"], "2 in 3")


func test_hungry_drivers_at_its_till_favour_the_boards_meal(t):
	board_cafe()
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	fill(fridge, {"garden_salad": 3, "fruit_cup": 3})
	land.traffic.work_out_lit()
	land.traffic.dish_roll = 0.4
	var car := land.traffic.add_hungry(["fruit_cup", "garden_salad"])
	drive_until(func(): return car.has("hungry_for"))
	t.eq(car.ordered, "garden_salad", "")


func test_a_goods_buyer_may_add_the_boards_meal(t):
	board_cafe()
	land.traffic.meal_roll = 0.0
	var car := buyer_at_front()
	t.eq(land.kitchen.serve(SAM, counter), "", "")
	t.eq(land.state.money, 2 * Things.ITEMS.wood.price, "the goods paid for")
	t.eq(land.state.builds[counter].ticket, {"id": car.id, "dish": "garden_salad"}, "a meal ticket now")
	var one := land.traffic.shopper(car.id)
	t.eq([one.ordered, one.item, one.unpaid, one.carries, car.hungry_for], ["garden_salad", "", false, "wood", counter], "")
	land.request(SAM, "take_plate", {"id": fridge, "dish": "garden_salad"})
	t.eq(land.kitchen.serve(SAM, counter), "", "")
	t.eq(land.state.money, 2 * Things.ITEMS.wood.price + Dishes.price("garden_salad"), "")


func test_no_add_on_on_a_miss_or_with_nothing_to_hand(t):
	board_cafe()
	land.traffic.meal_roll = Promotion.ADD_ON
	buyer_at_front()
	land.kitchen.serve(SAM, counter)
	t.eq(land.state.builds[counter].get("ticket"), null, "a miss")
	land.traffic.meal_roll = 0.0
	fill(fridge, {})
	land.traffic.work_out_lit()
	buyer_at_front()
	land.kitchen.serve(SAM, counter)
	t.eq(land.state.builds[counter].get("ticket"), null, "nothing to hand: they pay and go")


func test_a_take_orders_till_puts_the_added_meal_on_the_orders_list(t):
	board_cafe(true)
	land.traffic.meal_roll = 0.0
	var car := buyer_at_front()
	land.kitchen.serve(SAM, counter)
	t.eq(land.state.builds[counter].ticket, {"id": car.id, "dish": "garden_salad", "order": true}, "")
	land.kitchen.serve(SAM, counter)
	t.eq(land.state.meal_orders[car.id].dish, "garden_salad", "on the Orders list")
	t.ok(land.traffic.shopper(car.id).has("awaits"), "off to wait")


func test_a_counter_hand_serves_the_added_meal(t):
	board_cafe()
	land._spots[SAM] = AWAY
	worker("counter", counter)
	land.traffic.meal_roll = 0.0
	var car := buyer_at_front()
	t.ok(drive_until(func(): return land.traffic.shopper(car.id).get("carries", "") == "garden_salad"), "")
	t.eq(land.today.sold.get("garden_salad", {}).get("many", 0), 1, "")


func test_giving_up_on_an_added_meal_keeps_the_goods_paid(t):
	board_cafe()
	land.traffic.meal_roll = 0.0
	var car := buyer_at_front()
	land.kitchen.serve(SAM, counter)
	land.traffic.shopper(car.id).patience = 0.01
	drive(0.2)
	t.eq([land.state.builds[counter].get("ticket"), land.state.money, land.today.get("gave_up", 0)],
		[null, 2 * Things.ITEMS.wood.price, 1], "")
	t.eq(land.traffic.shopper(car.id).doing, "back", "")


func test_a_rester_walking_by_may_order_it(t):
	board_cafe()
	land.traffic.walk_roll = 0.0
	var one := walker_by(Plot.middle_of(land.state.builds[board]) + Vector2(2.0, 0.0))
	land.traffic._tempt_walkers()
	t.eq([one.counter, one.ordered, one.doing, one.tempted], [counter, "garden_salad", "to_queue", true], "")
	t.eq(land.traffic._car_of(one).hungry_for, counter, "counted in the cap")


func test_one_roll_a_board_and_none_far_off_or_dim(t):
	board_cafe()
	land.traffic.walk_roll = 0.5
	var one := walker_by(Plot.middle_of(land.state.builds[board]) + Vector2(2.0, 0.0))
	land.traffic._tempt_walkers()
	land.traffic.walk_roll = 0.0
	land.traffic._tempt_walkers()
	t.eq([one.passed, one.has("counter")], [{board: true}, false], "one roll a board")
	var far := walker_by(Plot.middle_of(land.state.builds[board]) + Vector2(4.0, 0.0))
	fill(fridge, {})
	land.traffic.work_out_lit()
	var near := walker_by(Plot.middle_of(land.state.builds[board]) + Vector2(1.0, 0.0))
	land.traffic._tempt_walkers()
	t.eq([far.has("counter"), near.has("counter")], [false, false], "too far; dim")


func test_closing_dims_everything_and_tempts_nobody(t):
	board_cafe()
	land.request(SAM, "promote", {"what": "wood", "is_on": true})
	land.request(SAM, "open_up", {"is_closed": true})
	land.traffic.work_out_lit()
	t.eq([land.state.promo_lit.things, land.state.promo_lit.boards[board].lit], [[], false], "")
	land.traffic.walk_roll = 0.0
	var one := walker_by(Plot.middle_of(land.state.builds[board]) + Vector2(1.0, 0.0))
	land.traffic._tempt_walkers()
	t.ok(not one.has("counter"), "")


func test_the_cap_stops_every_temptation(t):
	board_cafe()
	land.traffic.meal_roll = 0.0
	land.traffic.walk_roll = 0.0
	for i in Dishes.MOST_PARKED:
		land.traffic.add_hungry(["garden_salad"]).merge({"hungry_for": counter, "doing": Traffic.PARKED}, true)
	t.ok(not land.traffic.has_hungry_room(), "")
	buyer_at_front()
	land.kitchen.serve(SAM, counter)
	t.eq(land.state.builds[counter].get("ticket"), null, "no add-on")
	var one := walker_by(Plot.middle_of(land.state.builds[board]) + Vector2(1.0, 0.0))
	land.traffic._tempt_walkers()
	t.ok(not one.has("counter"), "no walk-by")
```

  `walker_by(at)` is a helper in the file: a resting driver's car parked by the road (`add(true, "car")` with `rests`
  true, `doing` `PARKED`), and a shopper for it in `land.traffic.shoppers` standing at `at`, `doing` `"back"`, `rests`
  true, a `way` of one step, as `held_shopper` builds one. The cap test parks its four cars without stepping traffic, so
  they're never driven.
- [ ] **Step 2: Run them and watch them fail.** Expected: FAIL (`pick_dish` not found).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_served_goods`, `test_staff_orders`, `test_staff_tills`, `test_till_orders`,
  `test_kitchen`, `test_bell`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Promotion: the board's meal is likelier, added at its counter, or ordered walking past"`.

---

### Task 6: The balance check

**Files:**
- Test: `game/tests/test_promotion_balance.gd` (new, `extends "res://tests/kitchen_land.gd"`)

**Interfaces:**
- Consumes: `Traffic.add`, `_sign_pull`, `_send_hungry`, `IN_A_HURRY`, `RESTS`, `HUNGRY_AT_MEALS`; `Day.traffic`;
  `Promotion` figures. Nothing new is built: a reviewer can reject a number here without touching the code.

- [ ] **Step 1: Write the tests.** Each recomputes the spec's claim from the constants and checks it with seeded draws
  (`land.traffic._luck.seed = 2026`, or `var dice := RandomNumberGenerator.new(); dice.seed = 2026`), never luck left
  free.

```gdscript
extends "res://tests/kitchen_land.gd"

# The spec's numbers, worked out again from the code's constants and checked with fixed dice.


# "Three lit things bring in about a third more goods stops in a well-stocked place." Every good is on offer, so every
# driver with wants stops; the sign only adds drivers in a hurry who aren't resting.
func test_three_lit_things_bring_about_a_third_more_goods_stops(t):
	kitchen()
	land.traffic._luck.seed = 2026
	var base := 0
	var pulled := 0
	for i in 6000:
		var car: Dictionary = land.traffic.add(true)
		land.traffic.vehicles.pop_back()
		if car.rests:
			continue
		if not car.wants.is_empty():
			base += 1
		elif not land.traffic._sign_pull(car, [], ["wood", "pumpkins", "tomatoes"]).is_empty():
			pulled += 1
	var more := float(pulled) / base
	print("  three lit things: %d stops, %d more (%.3f)" % [base, pulled, more])
	t.eq(snappedf(Promotion.sign_share(3), 0.0001), 0.2297, "one of three pulls, a bit under a quarter of the time")
	t.ok(more > 0.25 and more < 0.40, "about a third more: %.3f" % more)
	var expected := Traffic.IN_A_HURRY * (1.0 - Traffic.RESTS.day) * Promotion.sign_share(3) / (1.0 - Traffic.IN_A_HURRY)
	t.ok(absf(more - expected) < 0.04, "and the dice agree with the sum %.3f" % expected)


# "Three lit dishes, about a third more" meals: hungry drivers an hour, over 400 lunch hours of fixed dice.
func test_three_lit_dishes_bring_about_a_third_more_meals(t):
	kitchen()
	land.state.hour = 12.5
	var counts := []
	for lit in [[], ["garden_salad", "fruit_cup", "salad_sandwich"]]:
		land.state.promo_lit = {"things": lit, "boards": {}}
		land.traffic._luck.seed = 2026
		land.traffic._until_hungry = 0.0
		var many := 0
		for i in 48000:
			var before := land.traffic.vehicles.size()
			land.traffic._send_hungry(0.5)
			many += land.traffic.vehicles.size() - before
			land.traffic.vehicles.clear()
		counts.append(many)
	var more := float(counts[1]) / counts[0]
	print("  three lit dishes: %d against %d (%.3f)" % [counts[1], counts[0], more])
	t.ok(more > 1.24 and more < 1.36, "about a third more: %.3f" % more)


# "The menu board's tempting adds about a fifth more meals, not two fifths", at dusk, solo, a goods-and-meal counter with
# its board, every goods buyer served there and every rester walking past it.
func test_the_menu_board_adds_about_a_fifth_more_meals_not_two_fifths(t):
	var cars := Day.traffic(18.0)
	var add_ons := cars * (1.0 - Traffic.IN_A_HURRY) * Promotion.ADD_ON
	var walk_bys := cars * Traffic.IN_A_HURRY * Traffic.RESTS.busy * Promotion.WALK_BY
	var more := (add_ons + walk_bys) / Traffic.HUNGRY_AT_MEALS
	print("  the board at dusk: %.2f add-ons and %.3f walk-bys an hour, against %.1f meals (%.3f)" % [add_ons, walk_bys, Traffic.HUNGRY_AT_MEALS, more])
	t.ok(more > 0.15 and more < 0.27, "about a fifth: %.3f" % more)
	t.ok(more < 0.3, "not two fifths")
	var dice := RandomNumberGenerator.new()
	dice.seed = 2026
	var hits := [0, 0]
	for i in 20000:
		hits[0] += 1 if Promotion.pulls(dice.randf(), Promotion.ADD_ON) else 0
		hits[1] += 1 if Promotion.pulls(dice.randf(), Promotion.WALK_BY) else 0
	t.ok(absf(hits[0] / 20000.0 - 0.1) < 0.01 and absf(hits[1] / 20000.0 - 0.05) < 0.01, "1 in 10, 1 in 20: %s" % str(hits))


# The fix check found three promoted dishes and the board nearly doubled dusk meals. Now well short of it.
func test_three_dishes_and_a_board_stay_well_short_of_doubling(t):
	var board := (Day.traffic(18.0) * ((1.0 - Traffic.IN_A_HURRY) * Promotion.ADD_ON + Traffic.IN_A_HURRY * Traffic.RESTS.busy * Promotion.WALK_BY)) / Traffic.HUNGRY_AT_MEALS
	var both := Promotion.hungry_more(3) * (1.0 + board)
	t.ok(both < 1.7, "three lit dishes and the board: %.2f times" % both)
```

- [ ] **Step 2: Run them.** `... -- tests/test_promotion_balance.gd`. Expected: PASS, with the printed figures. **If any
  fails, don't change a constant: report the printed numbers to the controller**, who takes them to the owner.
- [ ] **Step 3: Commit.** `git commit -m "Promotion: a balance check of the spec's numbers"`.

---

### Task 7: Y: the Sign tab's three things and the board on its counter's card

**Files:**
- Modify: `game/view/panels/business/sign_tab.gd` (the promoted things, under REST AREA and above Open/Close)
- Modify: `game/view/panels/business/till_card.gd` (a row per board, last on the card; `is_old` compares boards)
- Modify: `game/view/panels/business/business_panel.gd` (`refresh_for`: `"promotes"`, `"promo_lit"`, and a menu board's
  `"build"`)
- Modify: `game/view/main.gd` (the board's hint; F on a board opens Y on its till's zone)
- Test: `game/tests/test_business_panel.gd`; `game/tests/test_orders_view.gd` (`test_no_word_says_they` gains every new
  line)

**Interfaces:**
- Consumes: the `promote` and `board_meal` requests; `Promotion.promotable`, `lit_things`, `sign_words`, `DIM`,
  `boards_of`, `meals_at`, `board_meal`, `till_of` (Tasks 1 and 4).
- Produces (`SignTab`):
  - `const ON_THE_SIGN := "On the sign"`, `const PROMOTE := "+ Promote"`,
    `const NOTHING_ON := "Nothing on it yet. Pick up to three things for sale."`,
    `const NOTHING_SOLD := "Nothing's for sale yet."`, `const TAKE_OFF := "Take %s off the sign"`
  - `var promote_tiles := {}` (`{item: ChunkyPanel}`, in `state.promotes` order): the item's icon and its
    `sign_words`, then an x (`TillCard.Off`, tooltip `TAKE_OFF % name`) asking `promote {what, is_on: false}`. A tile
    that isn't lit has its words in `Chunky.FAINT` and a `Promotion.DIM` line under it (`var dim_words := {}`,
    `{item: PixelLabel}`).
  - `var promote_button: ChunkyButton` (`PROMOTE`), hidden at three. It opens `var promote_grid := {}`
    (`{item: ChunkyButton}`): an icon button for each of `Promotion.promotable`, `is_main` when promoted, asking
    `promote {what, is_on: true}`. With nothing promotable the grid is `NOTHING_SOLD`. `var is_promoting := false`.
  - `var nothing_on: PixelLabel` (`NOTHING_ON`), shown with nothing promoted.
  - `refresh()` redraws them from state.
- Produces (`TillCard`):
  - `const BOARD := "Menu board"`, `const BOARD_N := "Menu board %d"` (when its till has more than one),
    `const NO_MEAL := "None"`, `const BLANK := "Shows nothing: pick a meal sold here"`
  - For each of `Promotion.boards_of(state, till)`, a row last on the card, after Sells and + Add's grid: the label,
    then an icon button per dish of `meals_at(state, till)` and a `NO_MEAL` button, each asking
    `board_meal {id: board, dish}` through `_ask` (so `touched` fires). The board's `meal` (or None) is `is_main`. Under
    it, `BLANK` in `Chunky.FAINT` while `board_meal` is blank.
  - `var board_rows := {}`, `var meal_buttons := {}` (`{board: {dish: ChunkyButton}}`), `var none_buttons := {}`,
    `var blank_words := {}`, each keyed by board id.
  - `func has_board(id: int) -> bool`. `is_old()` also compares `[[board, its meal field]]` for `boards_of` with what was
    drawn.
- Produces (`BusinessPanel.refresh_for`): `"promotes"` and `"promo_lit"` refresh the Sign tab. A `"build"` whose id is a
  menu board now, or is `has_board` on a card, checks `is_old` on every card and redraws those that are.
- Produces (`Main`): `const BOARD_HINT := "Click to choose its meal"` in place of "Click to choose what's sold".
  `open_build` on a board opens Counters on the zone of `Promotion.till_of`, falling back to today's rule.

- [ ] **Step 1: Write the failing tests** in `tests/test_business_panel.gd`:

```gdscript
func test_the_sign_tab_promotes_up_to_three_things(t):
	in_session()
	a_cafe()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.SIGN, 0))
	var sign_tab := panel.sign_tab
	t.eq([sign_tab.promote_tiles.size(), sign_tab.nothing_on.visible], [0, true], "")
	sign_tab.promote_button.pressed.emit()
	await frames()
	sign_tab.promote_grid["garden_salad"].pressed.emit()
	await frames()
	t.eq(land.state.promotes, ["garden_salad"], "")
	t.eq(sign_tab.promote_tiles.keys(), ["garden_salad"], "redrawn")
	t.eq(sign_tab.dim_words["garden_salad"].text, Promotion.DIM, "nothing to hand: dim, and it says so")
	...  # promote two more: promote_button hidden; the x takes one off and it comes back
	panel.free()
	leave_session()


func test_a_card_picks_its_boards_meal(t):
	in_session()
	var cafe := a_cafe()
	var board := put("menu_board", ...)  # within four tiles of the café counter's front
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, cafe))
	var card: TillCard = panel.card_of(counter_id)
	t.eq(card.meal_buttons[board].keys(), Promotion.meals_at(land.state, counter_id), "")
	t.eq([card.none_buttons[board].is_main, card.blank_words[board].visible], [true, true], "a new board is blank")
	card.meal_buttons[board]["garden_salad"].pressed.emit()
	await frames()
	card = panel.card_of(counter_id)
	t.eq([land.state.builds[board].meal, card.meal_buttons[board]["garden_salad"].is_main, card.blank_words[board].visible],
		["garden_salad", true, false], "redrawn by the board's change")
	panel.free()
	leave_session()
```

  `test_every_tab_fits_the_smallest_window` also puts a board by the café counter and three promoted things up, and
  checks every Sign tab tile, `promote_button`, each board row's buttons and `blank_words` are whole and inside their
  card or tab. `test_f_opens_y_on_the_right_tab` checks the board opens on its till's zone. In
  `tests/test_orders_view.gd`, `test_no_word_says_they`'s list gains `Promotion.SIGN_SAID`, `DIM`, `NOT_SOLD`,
  `ROOM_FOR_THREE`, `NOT_ON_LIST`, `NO_TILL`, every `SignTab` and `TillCard` constant above, `Main.BOARD_HINT`,
  `MorningCard.LET_DOWN`, and the sign's and board's `about`.
- [ ] **Step 2: Run them and watch them fail.** Expected: FAIL (`promote_tiles` not found).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, `test_business_panel` and `test_orders_view`, then `test_business_jobs`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Promotion: the Sign tab's three things, and each board's meal on its counter's card"`.

---

### Task 8: Drawing the sign's lines and the board's picture

**Files:**
- Modify: `game/view/builds.gd` (`sign_rows`, `show_signs`, `_paint_sign`; new `board_says`, `_paint_board`,
  `_promo_picture`)
- Modify: `game/view/screen/icons.gd` (new `faded`)
- Modify: `game/view/main.gd` (`"promotes"` and `"promo_lit"` set `_signs_are_old`)
- Test: `game/tests/test_sign_face.gd`

**Interfaces:**
- Consumes: `state.promotes`, `state.promo_lit` (Tasks 1 and 4), `Promotion.sign_words`.
- Produces (`Builds`):
  - `sign_rows(state)`: after the top line, one row per promoted thing in order, `{"text": sign_words, "kind": "promo"}`
    while lit, `"promo_dim"` while not; then CLOSED (under a name) and REST AREA as today. `sign_says` follows.
  - `const PROMO_LINE := 0.16`, `const PROMO_GAP := 0.02`, `const SIGN_DIM := Color("bfb3a2")`: the three lines sit on
    the board under the name, the first `PROMO_GAP` under its bottom (`SIGN_TOP - SIGN_LINE`), each `PROMO_LINE` tall and
    `PROMO_GAP` apart, so the third ends at the board's bottom edge (1.04). Each is scaled to fit `SIGN_WIDE` as the name
    is. `_paint_sign` places rows by kind, not by index.
  - `static func _promo_picture(words: String, is_lit: bool) -> StandardMaterial3D`: as `_name_paint`, in `SIGN_INK` lit
    or `SIGN_DIM` dim, kept with `Blocks.keep("sign promo %s %s")`.
  - **Why dim, not hidden:** a sign with letters but no light is how a real roadside board says "not today"; the crew
    sees what's promised and that it's run out, and it can't be alpha (the faces are alpha-scissored), so it's a faded
    ink near the board's own colour.
  - `static func board_says(state: Dictionary, id: int) -> Array`: `[meal, is_lit]` from `state.promo_lit.boards`, or
    `["", false]`.
  - `show_signs` also gives each drawn menu board `says = [board_says, unfinished]` and calls `_paint_board` when it
    changes: the meal's `Icons.texture` (lit) or `Icons.faded` (dim) on a quad `BOARD_PICTURE := 0.3` square over the
    top of the A-frame's front board, tilted with it (`Basis(Vector3.RIGHT, 0.2)`) and facing out as the sign's faces do.
    Blank shows only the chalk lines, as today.
- Produces (`Icons`): `static func faded(name: String) -> ImageTexture`: `struck`'s fade without the red line, kept as
  `"faded " + name`.

- [ ] **Step 1: Write the failing tests** in `tests/test_sign_face.gd`:

```gdscript
func test_promoted_things_show_under_the_name(t):
	start()
	land.state.place_name = "Glasshouse Stop"
	land.state.promotes = ["wood", "garden_salad"]
	land.state.promo_lit = {"things": ["wood"], "boards": {}}
	land.state.rest_open = true
	t.eq(Builds.sign_says(land.state), ["Glasshouse Stop", "FIREWOOD", "GARDEN SALADS", "REST AREA"], "")
	t.eq(Builds.sign_rows(land.state).map(func(row): return row.kind), ["name", "promo", "promo_dim", "rest"], "")
	land.state.is_closed = true
	land.state.place_name = ""
	t.eq(Builds.sign_says(land.state), ["CLOSED", "FIREWOOD", "GARDEN SALADS", "REST AREA"], "")


func test_lit_and_dim_lines_are_different_inks(t):
	var lit := Builds._promo_picture("FIREWOOD", true).albedo_texture.get_image()
	var dim := Builds._promo_picture("FIREWOOD", false).albedo_texture.get_image()
	# The first inked pixel of each.
	t.eq([first_ink(lit), first_ink(dim)], [Builds.SIGN_INK, Builds.SIGN_DIM], "")


func test_three_lines_fit_on_the_board(t):
	# Paint a sign with a name and the three longest sign words: every face is inside 1.04..1.86 high and SIGN_WIDE wide,
	# none overlaps another, and the CLOSED and REST AREA plates sit where they did.
	...


func test_the_board_draws_its_meals_picture(t):
	start()
	land.state.promo_lit = {"things": [], "boards": {5: {"meal": "garden_salad", "till": 4, "lit": false}}}
	t.eq([Builds.board_says(land.state, 5), Builds.board_says(land.state, 6)], [["garden_salad", false], ["", false]], "")
	t.ok(Icons.faded("garden_salad") != Icons.texture("garden_salad"), "dim is its own picture")
	# And on a Builds node: a board's face appears with a meal, changes texture lit and dim, and goes when blank.
	...
```

  `first_ink(image)` is a small helper in the file: the colour of the first pixel with alpha 1. The `...` parts make a
  `Builds` node as `test_sign_face`'s other drawing tests do, call `show_all` and `show_signs`, and read the faces.
- [ ] **Step 2: Run them and watch them fail.** Expected: FAIL (`_promo_picture` not found).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, `test_sign_face`, then `test_road_sign`, `test_builds` (if it draws the sign). Expected:
  PASS.
- [ ] **Step 5: Commit.** `git commit -m "Promotion: the sign's promoted lines, lit or dim, and the board's meal"`.

---

### Task 9: Seen in the game, the changelog, the calls, and the whole suite

**Files:**
- Modify: `game/CHANGELOG.md`, `docs/superpowers/specs/2026-12-19-business-management-design.md` (a "Calls made for the
  owner while building step 3" section after the Sells tiles' calls, and step 2's decide-later item 13 marked as settled)
- A scratch driver script and screenshots in the scratchpad (not committed)

- [ ] **Step 1: Add to `game/CHANGELOG.md` under `## Next version`**, in its voice:

```markdown
- The road sign promotes up to three things, picked on Business (Y)'s Sign tab from what's for sale. Each line lights
  only while there's some to hand, and goes dim when there isn't. A lit good can bring in a driver who'd have driven
  past, and a lit dish brings a few more hungry drivers. Anyone who came for it and finds it gone says so, and the
  morning card counts them.
- A menu board shows one meal, picked on its counter's card in Y. Hungry drivers there are likelier to order it, someone
  buying goods at that counter may add it, and someone walking past may stop to order it. A new board starts blank; an
  old one shows the first meal its counter sells.
```

- [ ] **Step 2: Add the calls** from "Planner's calls" below to the spec, as step 2's were, each with its undo, plus any
  the build made.
- [ ] **Step 3: Run the game** on the side monitor (`--position 4640,90`, no focus,
  `Session.folder = "user://promotion_tests/"`) at 1090x617 and 1600x900. Use a driver script that builds:
  - a named place ("Glasshouse Stop"), a road sign, a produce stall (an honesty box, crates of wood and pumpkins);
  - a café zone: a counter selling garden salad and wood, a prep table, a fridge with salads, a menu board by the
    counter, and a second counter on Take orders only with its own board;
  - a picnic table near the board, and the hour at dusk.

  Promote wood, garden salad and fruit cup (fruit cup not to hand). Take screenshots of:
  - the road sign up close: the name, FIREWOOD and GARDEN SALADS lit, FRUIT CUPS dim, REST AREA, nothing cut off; then
    closed, with every line dim;
  - both boards with their meal's picture, one lit, one dim; a blank board;
  - Y's Sign tab with the three tiles, the dim one saying so, and + Promote's grid; Y's Counters tab with the board row
    last on the card, at both window sizes, nothing cut off;
  - a driver pulled in by the sign (the script sets `sign_roll = 0.0`), and one let down (the crate emptied while they
    walk) with "Sign said firewood, mate";
  - a goods buyer adding the board's meal at the counter (`meal_roll = 0.0`), with the ring and the meal icon over them,
    and at the Take orders only counter, the added meal on the Orders list;
  - a rester walking past the board turning to queue (`walk_roll = 0.0`);
  - the next morning's card with the let-down line.

  Look at every shot: the spec's words, pixel letters throughout, Male/Female icons only, nothing overflows.
- [ ] **Step 4: Close the game by its process id**, and check no Godot is left running.
- [ ] **Step 5: Ask the owner (through the controller) before the full suite.** With their yes, run it in the
  background: `timeout 2400 godot_console --headless --path . -s tests/all.gd`. Expected: all pass apart from the known
  timing checks (rerun those on their own).
- [ ] **Step 6: Commit.** `git commit -m "Promotion: the changelog and the calls made for step 3"`. Note what was seen,
  shot by shot, for the report to the owner.

---

## Planner's calls (for the owner)

These are where the spec leaves something open. Reviewers advise; the owner decides. Each goes into the spec in Task 9
with its undo.

1. **"Lit" means "on offer" by the rules steps 1a and 2 already use.** A good: some open till sells it and its zone has
   more than Keep back plus what drivers are carrying. A dish: a Ready plate for some open till that lists it (orders
   already waiting counted first), or at a Take orders only till, Ready or Make it. Worked out on the host once a second
   and sent as `state.promo_lit` only when it changes. *Undo:* count a dish as lit whenever a till lists it, so the
   sign never goes dim for food.
2. **Who the sign can pull:** a driver on the near side who wasn't going to stop: in a hurry (no wants), or with nothing
   they wanted on offer. One roll per lit good, once per car, at the sign. Resters, the delivery truck, staff, hungry
   drivers and drivers we rang are never rolled for. Drivers who were stopping anyway are untouched, wants in the same
   order. *Undo:* let resters whose rest area is full roll too.
3. **A pulled driver comes for the promoted thing first, with a fresh set of other wants** (a driver in a hurry had none),
   so "Anything else?" can apply. *Undo:* come for the promoted thing only.
4. **Promoted dishes: the extra hungry drivers come for them.** Of the hungry drivers the raised rate brings, the share
   that's extra (a tenth per lit dish, out of the whole) wants a lit promoted dish first and orders it where a till has
   it. *Undo:* raise the rate only, with everyone's wants drawn as before.
5. **The let-down:** a driver who came for a promoted thing and finds it gone (not on offer when they get out of the car,
   gone from the shelf before they pick it up or pay, or, for a dish, nothing to hand at the front of the line) leaves at
   once saying "Sign said firewood, mate", without looking for anything else. It's counted in `today.let_down`, shown on
   the morning card as "3 drivers found the sign's firewood and garden salads gone.", and not as giving up. Once a dish
   is ordered, step 2's rules hold (told it's out later, they choose again). *Undo:* let them look for their other wants
   first, and only say the line if they find nothing.
6. **The sign's words** are each good's `on_sign` ("FIREWOOD", "KINDLING") and each dish's name ("GARDEN SALADS"), in
   capitals; the line spoken is the same in lower case. *Undo:* add a short `on_sign` to long dishes ("PUMPKIN WRAPS").
7. **Dim, not hidden:** an unlit promoted line is drawn in a faded ink close to the board's colour, and an unlit board's
   picture faded. The crew sees what's promised and that it's run out, as on a real board with its letters but not its
   light. *Undo:* leave unlit lines off the sign.
8. **A promoted thing that no till sells any more stays on the sign, dim,** until someone takes it off. *Undo:* take it
   off automatically when the last till stops selling it.
9. **The sign's list belongs to the place, not the sign build** (`state.promotes`), so taking the sign down and putting it
   back keeps it. With no finished sign nobody is pulled. *Undo:* keep the list on the sign build.
10. **Changing the sign sends no news line** to the crew; the sign itself shows it. *Undo:* one line per person when Y
    closes, as tills have.
11. **New menu boards start blank.** Old saves' boards get the first dish on their till's list once, when the save is
    first opened (behind `state.board_meals`), and keep it after. *Undo:* give a new board the first dish its till sells
    when it's finished.
12. **The board's till** is the finished counter or bell whose front is nearest the board's middle, within 4 tiles, the
    lower id on a tie (today's `OldShops._counter_for`, which broke ties the other way). A board by no counter or bell
    shows nothing, and Y has no row for it. *Undo:* the old tie-break.
13. **A board shows its meal only while its till sells it.** Picking a meal sets it for good: taken off the list, the
    board goes blank and comes back with it. *Undo:* clear the pick when the meal comes off the list.
14. **The board's row is last on its till's card,** after the Sells tiles and + Add's grid, with one row per board ("Menu
    board 1", "Menu board 2" when there are two), icon buttons for the meals the till sells and None. *Undo:* put the row
    under the title, before Sells.
15. **The board pulls only while lit.** A board whose meal has nothing to hand still shows it, dim, and doesn't double the
    odds, add, or tempt. *Undo:* double the odds whenever it shows a meal.
16. **The add-on is only at the board's own till**, rolled once when the goods are handed over, only if the meal can be
    fed there now (a plate in hand behind it counts) and the cap has room. *Undo:* any till that sells the meal, with a
    board anywhere in its zone.
17. **The walk-by:** within 3 tiles of a lit board's middle, checked once a second, one roll per board per visit, for
    resters and goods buyers who've paid, while walking back to the car or to a seat. Not while sitting, eating or in a
    line. *Undo:* 2 or 4 tiles, or sitting near it counts.
18. **Promoted things can be changed any time** in Y, as the spec says until the Last Table is built. *Undo:* none needed
    now; the Last Table step revisits it.
19. **New words:** "On the sign", "+ Promote", "Nothing on it yet. Pick up to three things for sale.", "Nothing's for sale
    yet.", "Take %s off the sign", "Dim on the sign: none to hand", "No counter, bell or box sells that.", "The sign has
    room for three.", "Menu board", "Menu board %d", "None", "Shows nothing: pick a meal sold here", "That isn't on the
    list there.", "Stand it by a counter or bell first.", "Click to choose its meal", "%d %s found the sign's %s gone.",
    and the two `about` lines. *Undo:* reword any of them.

## For the owner, and out of scope

- **Repainting only at the Last Table** (game plan Part 2) waits for the Last Table. Promotions change any time until
  then, as the spec says.
- **The board at lunch adds about a tenth, not a fifth.** The fifth is at dusk, solo (Task 6). With more of us the hungry
  rate grows with `more_hands()` and the board's share shrinks. Worth a look at playtest.
- **Promotion doesn't grow with the crew** for goods, as goods drivers don't (step 1a: each buys more instead); a promoted
  dish's tenth grows with the hungry rate. Check at playtest that the sign matters as much with six as with one.
- **A let-down costs nothing but the line and the count.** When regulars and reputation arrive, should broken promises
  cost a little goodwill (game plan: "Broken promises cost you something")?
- **The Usual and regulars** don't interact with the board or the sign yet.
- **The sign's existing per-frame costs** (`_sign_ahead` and `_open_counters` look through every build for each deciding
  car) aren't touched here; the new checks avoid them. Worth caching after this step, with a measurement.
- **Step 2's decide-later item 13** (the board's meal at a Take orders only till goes on the Orders list) is settled by
  Task 5. The other step 2 items are unchanged.

## Self-review

- **Spec coverage:**
  - Up to three promoted things, goods or dishes, from what any till sells, set in Y's Sign tab: Tasks 1 and 7. Shown
    on the sign under its name in pixel letters: Task 8.
  - Each a promise, lit only while on offer, with the let-down line and the morning card: Tasks 1, 2 (goods) and 3
    (dishes).
  - 1 in 12 per lit good for drivers who weren't stopping, with their other wants; drivers already stopping untouched:
    Task 2. A tenth more hungry drivers per lit dish: Task 3.
  - Goods on an Everything here list count: Task 1 (`test_only_what_a_till_sells_can_go_up`).
  - Changed any time: Task 1's request.
  - The board's one meal as a picture, chosen on its till's card, the till by the four-tile rule: Tasks 4, 7, 8.
  - Twice as likely; 1 in 10 at the till with no second queue, on the Orders list at a Take orders only till; 1 in 20
    walking past; both within the cap: Task 5. "About a fifth, not two fifths": Task 6.
  - A blank board does nothing: Tasks 4 and 5.
  - Old saves: boards' first dish, no promoted things: Tasks 1 and 4. Late joiners: Task 4 (`test_session.gd`).
  - Seen in the game, the changelog and the calls: Task 9.
- **Each Review Focus line has its test** in the task that owns the code: 1 in Task 2, 2 in Task 1, 3 in Task 4, 4 and
  5 in Task 5.
- **Names line up across tasks:**
  - State: `promotes` (Array), `promo_lit` (`{things: Array, boards: {id: {meal, till, lit}}}`), `board_meals` (bool),
    a board's `meal` (String), `today.let_down` (`{item: n}`).
  - Changes: `promotes {list}`, `promo_lit {lit}`. Requests: `promote {what, is_on}`, `board_meal {id, dish}`.
  - `Promotion`: `can_promote`, `tidy`, `promotable`, `sign_words`, `said_words`, `on_offer_at`, `dish_on_offer`, `lit`,
    `lit_things`, `lit_goods`, `lit_dishes`, `pulls`, `sign_at`, `sign_share`, `hungry_more`, `came_for_share`,
    `till_by`, `boards`, `boards_of`, `till_of`, `meals_at`, `board_meal`, `lit_meals_at`, `pick_dish`.
  - `Traffic`: `work_out_lit`, `_may_read_sign`, `_think_about_promotion`, `_sign_pull`, `_let_down`, `_out_words`,
    `hungry_rate`, `can_feed`, `_plate_near`, `adds_meal`, `_to_meal`, `_tempt_walkers`, `_hungry_parked`,
    `has_hungry_room`; rolls `sign_roll`, `came_for_roll`, `dish_roll`, `meal_roll`, `walk_roll`; shopper and car fields
    `read_sign`, `for_sign`, `tempted`, `bought`, `passed`.
- **Timing tests:** `test_working_out_whats_lit_is_cheap` (Tasks 1 and 4) and `test_cars_reading_the_sign_are_quick`
  (Task 2), both measured first with a stop-and-report bar. The walk-by and add-on run once a second or once a serve.
- **Words:** every new player-facing line is a constant in `Promotion`, `SignTab`, `TillCard`, `Main` or `MorningCard`;
  `test_no_word_says_they` checks them all (Task 7).
- **Tests stay deterministic:** every roll has a test override; balance tests seed their dice. Existing test lands'
  boards have no `meal`, so they stay blank and change nothing in older tests.
- **Proportion:** nine tasks for a spec section of about 45 lines and six files' worth of change (the spec's estimate),
  plus Y and the drawing. Code blocks are tests and signatures; no function body is written out except the test helpers.

## Review changes

None yet. Reviewers' findings and what changed go here.
