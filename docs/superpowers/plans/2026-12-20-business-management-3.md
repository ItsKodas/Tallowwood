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
- Words, verbatim from the spec: "Sign said %s, mate" (`Promotion.SIGN_SAID`). The add-on and walk-by lines follow it:
  "Throw in the %s too" (`Promotion.ADDS_ON`) and "That %s looks the go" (`Promotion.WALKS_IN`), each with the dish's
  `one` words ("garden salad"). No "a %s": `test_no_word_says_they` refuses an article before a name. New words are
  listed in the tasks that add them and in Planner's calls.
- **The host owns everything:** `state.promotes`, `state.promoted_by`, `state.promo_lit`, each board's `meal`, every
  roll, and `today.let_down`, `today.sign_brought` and `today.boards_sold`.
  Clients send `promote {what: String, is_on: bool}` and `board_meal {id: int, dish: String}`, both in
  `Homestead.ANYWHERE` (Y works from town), each **setting** a value, never flipping one.
- **Sizes:** both requests are under 100 bytes, at the pace of clicks. `promo_lit` is at most three items and three dim
  reasons plus one entry per board showing a meal (about 60 bytes each; boards have no cap, but eight are under 600
  bytes), sent only when it changes, at most once a second. `promoted_by` is three names at most. Nothing is added to the
  traffic packet (16384 bytes). The welcome carries `promotes`, `promo_lit` and each board's `meal` in state.
- **Performance:** nothing new runs per frame for nothing.
  - What's lit is worked out once a second on the host (`Traffic.work_out_lit`), and at once after `promote` or
    `board_meal`. With nothing promoted and no board showing a meal it returns at once. Budget 2 ms warm, bar 4 ms, on
    `full_land` with three things promoted and eight boards (Tasks 1 and 4, measured first). The `Zones.index` and
    MealOrders caches are warmed before either pass is timed: they're existing costs, recorded on their own, never
    counted against Promotion's bar.
  - A passing car's check before the sign (`_may_read_sign`) is a flag, an empty-array test and a distance against the
    cached sign x, in that order. It never calls `_can_decide`, `_sign_ahead` or `Parking.usable` (which looks through
    every build): a hurried car reaches `_think_about_stopping` only once it's within `READS_FROM` of the sign, where
    `_can_decide` answers at once, and only once. Budget 0.05 ms a step for 60 cars spread along the plot on `full_land`,
    bar 0.1 ms (Task 2, measured first, beside today's DRIVING-chain cost as the baseline).
  - Board-to-till pairs are cached until `Zones.index(state)` is a new dictionary (any build placed, moved, finished or
    taken down), as step 2's caches are. The walk-by check runs in the once-a-second block over walkers × lit boards.
- **Where step 3 meets steps 1a and 2** (keep edits to the named functions):
  - `sim/traffic.gd`: `add` (sets `hurried`), `_pull_in` and every place a car is set to `passes` (erase `hurried`),
    `step` (the once-a-second block), `_drive` (one `elif` at the end of the DRIVING chain), `_think_about_stopping`
    (one `_sign_pull` call, its filter taken out as a Callable), `_send_hungry`, `_think_about_eating`, `_join_queue`
    and `_send_in` (copy `for_sign`), `_queues` (one check before the hungry ticket), `served` and `fed` (one `_paid`
    call), `_find_goods`, `_pick_up`, `sold_out`, `_pay_at_box` (the `OUT` words and one `_paid` call). New functions
    go at the end, before the barbecue section.
  - `sim/kitchen.gd`: `hand_over_goods` only (one `adds_meal` call).
  - `sim/staff.gd`: one new function, `could_make_now`, built from `is_on`, `works_in` and `Dishes.RECIPES` (step 2's
    rules for who makes for orders). Nothing else in Staff changes.
  - `rules/old_shops.gd`: `_counter_for` calls `Promotion.till_by`; `MENU_WITHIN` becomes `Promotion.BOARD_WITHIN`.
  - `rules/tills.gd`, `rules/meal_orders.gd`, `sim/service.gd`, `rules/dishes.gd`: **not changed**. They're called.
- Game windows: `--position 4640,90`, no keyboard focus; test saves set their own `Session.folder`. Never turn the
  camera. Close any Godot you start by its process id.

### What "on offer" and "lit" mean (used by every task)

- **A good is on offer** when `Homestead.on_offer(state, traffic.carried_goods())` has it: an open till in some zone sells
  it (`Tills.sells`, Everything here included), and that zone's shop storage holds more than its Keep back plus what
  drivers are already carrying to pay for. Nothing while the place is closed. (Step 1a's rule, unchanged.)
- **What's to hand for a dish at a till** (`Promotion.to_hand(state, till, dish) -> Dictionary`, `{state, station}`):
  step 2's `MealOrders.work_out` with a pretend order for the dish at that till, numbered after every waiting order
  (`MealOrders.entry(dish, till, kind, middle, zone, n)` with `n` one past the highest waiting order's, id `-till`), read
  from `.orders[-till]`. Orders already waiting are counted first, so a plate an older order has spoken for isn't to
  hand. `READY` is a plate to hand, `MAKE` is a station that could make it (`station` says which), `OUT` is neither.
  It doesn't look at whether the place or the till is open. `meal_orders.gd` isn't changed.
- **Staff can make it now** (`Staff.could_make_now(station, dish)`, host): the dish has a recipe (`Dishes.RECIPES`, so
  never a fried dish: staff never fry), and someone on staff is here and on shift (`is_on`) who makes for orders at that
  station by step 2's rules: a Prep hand whose post is the station, or a Whatever's needed hand whose Works in is
  Anywhere or the station's zone.
- **A dish is on offer at a till** (`Promotion.on_offer_at(state, till, dish, can_make: Callable)`) when the place isn't
  closed, the dish is in `Tills.menu(state, till)` (the till's open and sells it; a hot dish only where it's kept), and
  `to_hand` is `READY`, or `MAKE` at a till that `Tills.takes_orders` with `can_make.call(station, dish)` true. **A dish
  only a player could make doesn't light**, because nobody may be there to make it. (Step 2's ticket rules are
  unchanged: a Take orders only till still takes an order it can only make by hand.)
- **A dish is on offer** when it's on offer at some till.
- **Lit:** a promoted thing is lit while it's on offer. A menu board is lit while the meal it shows is on offer at its
  till. A board **shows** a meal only when its `meal` is set and on its till's list now (`Tills.sells`); otherwise it's
  blank and does nothing.
- **Drawn dim:** a promoted thing or a board's meal that's shown but not lit is drawn in faded ink, and pulls nobody. A
  dim promoted thing has one reason, first that applies: the place is closed (`"closed"`), no till sells it now
  (`"unsold"`), or none is to hand (`"out"`).
- **Can feed, at the front** (`Traffic.can_feed(till, dish)`): `to_hand` is `READY` or `MAKE`, or a plate of it is in
  hand near the till. Whether the place or the till is open doesn't count here: whoever's queueing is still served after
  closing (`Tills.why_shown_closed`), so closing never lets anyone down.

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
- Modify: `game/sim/staff.gd` (new `could_make_now`)
- Modify: `game/rules/things.gd` (the sign's `about`)
- Test: `game/tests/test_promotion.gd` (new, `extends "res://tests/stocking_land.gd"`)

**Interfaces:**
- Produces (`Promotion`, all static):
  - The figures in Global Constraints, and `const NOTHING_LIT := {"things": [], "dim": {}, "boards": {}}`. It's a
    read-only const: anything that stores it stores `NOTHING_LIT.duplicate(true)`.
  - Words: `const SIGN_SAID := "Sign said %s, mate"`, `const NOT_SOLD := "No counter, bell or box sells that."`,
    `const ROOM_FOR_THREE := "The sign has room for three."`, `const UP_BY := "Up by %s"`, and the dim reasons:
    `const DIM_OUT := "Dim: out of that"` (step 2's `MealOrders.OUT_OF_THAT`, lower case),
    `const DIM_UNSOLD := "Dim: no till sells it now"`, `const DIM_CLOSED := "Dim: we're closed"`, with
    `const DIM_WORDS := {"out": DIM_OUT, "unsold": DIM_UNSOLD, "closed": DIM_CLOSED}`.
  - `static func can_promote(item: String) -> bool`: in `Things.GOODS` or `Dishes.ALL`.
  - `static func tidy(list: Variant) -> Array`: an old or broken save's list made sound: strings that `can_promote`, each
    once, in order, the first `MOST`. Anything but an Array gives `[]`.
  - `static func tidy_by(by: Variant, list: Array) -> Dictionary`: `{item: name}` kept only for items in `list` with a
    String name; anything but a Dictionary gives `{}`.
  - `static func promotable(state: Dictionary) -> Array`: everything some finished till in any zone sells
    (`Tills.sells`, open or shut) that `can_promote`, in `Things.GOODS + Dishes.ALL` order.
  - `static func sign_words(item: String) -> String`: `on_sign` if it has one, else `name`, upper case ("FIREWOOD",
    "GARDEN SALADS"). `static func said_words(item: String) -> String`: the same, lower case ("firewood").
    `static func one_words(dish: String) -> String`: the dish's `one` ("garden salad").
  - `static var work_outs := 0`: how many `MealOrders.work_out` calls Promotion has made, for the timing test (so
    `meal_orders.gd` isn't touched). `static func forget() -> void` drops Promotion's own caches, for the cold pass.
  - `static func to_hand(state: Dictionary, till: int, dish: String) -> Dictionary`: as defined above.
  - `static func on_offer_at(state: Dictionary, till: int, dish: String, can_make: Callable) -> bool`: as defined above.
  - `static func dish_on_offer(state: Dictionary, dish: String, can_make: Callable) -> bool`: `on_offer_at` some till in
    `Tills.in_zone` of any zone in `Zones.index(state)`, stopping at the first.
  - `static func lit(state: Dictionary, carried: Dictionary, can_make: Callable) -> Dictionary`: `{"things": [lit promoted
    things, in state.promotes order], "dim": {item: "closed" | "unsold" | "out"} for each promoted thing not lit, "boards":
    {}}` (Task 4 fills `boards`). `NOTHING_LIT.duplicate(true)` at once when nothing's promoted and no board shows a meal.
    Goods are looked up in one `Homestead.on_offer(state, carried)`. A dim reason is the first that applies: closed, not
    in `promotable`, otherwise out.
  - `static func lit_things(state: Dictionary) -> Array`: `state.get("promo_lit", NOTHING_LIT).things`.
    `static func lit_goods(state) -> Array` and `static func lit_dishes(state) -> Array` split it.
    `static func dim_words(state: Dictionary, item: String) -> String`: the `DIM_WORDS` line for a dim thing, `""` if lit.
  - `static func pulls(roll: float, chance: float) -> bool`: `roll < chance`.
- Produces (`Staff`, host): `func could_make_now(station: int, dish: String) -> bool`: as "Staff can make it now" above.
- Produces (state and requests):
  - `state.promotes: Array` and `state.promoted_by: Dictionary` (`{item: name}`, who put each line up; both saved).
    `state.promo_lit: Dictionary` (reset to `NOTHING_LIT.duplicate(true)` on every load, like `rest_open`).
  - `_init` tidies them: `promotes = Promotion.tidy(...)`, `promoted_by = Promotion.tidy_by(..., promotes)`. A save from
    before step 3 has neither and gets `[]` and `{}`. A joiner gets all three in the welcome, as they are.
  - Changes: `{"do": "promotes", "list": Array, "by": Dictionary}` sets `to.promotes` and `to.promoted_by`;
    `{"do": "promo_lit", "lit": Dictionary}` sets `to.promo_lit`.
  - Request `promote {what: String, is_on: bool}`, from anyone, anywhere:
    - `not Promotion.can_promote(what)`: `Homestead.NONSENSE`.
    - On, already on: `""`, nothing sent (set, not flip; who put it up stays). On, not in `promotable`:
      `Promotion.NOT_SOLD`. On, three already: `Promotion.ROOM_FOR_THREE`. Otherwise the list plus it, put up by the
      asker.
    - Off: the list without it, and its name gone (`""` whether or not it was on).
    - Then `traffic.work_out_lit()`.
- Produces (`Traffic`): `func work_out_lit() -> void`: `Promotion.lit(state, carried_goods(), _home().staff.could_make_now)`,
  sent as `promo_lit` only when it differs from `state.promo_lit`. It sets `_lit_goods` (host only, for Task 2's per-car
  guard) on every call, changed or not. `func offers_at(till: int, dish: String) -> bool` is `Promotion.on_offer_at` with
  the same staff check, for Tasks 3 and 5.
- `Things.BUILDS.sign.about`: "Goes beside the highway, so drivers stop. Promote up to three things on it in Business."

- [ ] **Step 0: Measure first.** Write `Promotion.lit`, `to_hand` and `on_offer_at` bare, then
  `test_working_out_whats_lit_is_cheap` below. Run it and **record in the task's report**: the warm time, the cold time
  (Promotion's own caches dropped with `Promotion.forget()`, with `Zones.index` and MealOrders' caches already warm), the
  `Zones.index` rebuild on its own (after `Zones.changed()`, printed, not barred: it's an existing cost), and
  `Promotion.work_outs` for one pass. Budget 2 ms, bar 4 ms, for warm and cold. **If either is over 4 ms, stop and
  report to the controller** which part costs (`on_offer`, `Tills.menu`, `work_out`). Never loosen a bar. The likely
  fix, to try only after reporting: one `work_out` call per dish, with a pretend order at each till that lists it.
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
	t.eq([land.state.promotes, land.state.promoted_by], [[], {}], "")
	t.ok("promote" in Homestead.ANYWHERE, "from town too")


func test_each_line_says_who_put_it_up(t):
	stall()
	land.arrive(JO, Looks.clean({"name": JO}))
	land.request(SAM, "promote", {"what": "wood", "is_on": true})
	land.request(JO, "promote", {"what": "wood", "is_on": true})
	t.eq(land.state.promoted_by, {"wood": SAM}, "already up: still Sam's")
	t.eq(Promotion.UP_BY % land.state.promoted_by.wood, "Up by Sam", "")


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
	t.eq([land.state.promo_lit.things, land.state.promo_lit.dim], [[], {"wood": "out"}], "all kept back")
	t.eq(Promotion.dim_words(land.state, "wood"), "Dim: out of that", "")
	land.request(SAM, "keep", {"item": "wood", "many": 0})
	land.request(SAM, "open_up", {"is_closed": true})
	land.traffic.work_out_lit()
	t.eq([land.state.promo_lit.things, land.state.promo_lit.dim], [[], {"wood": "closed"}], "closed")


func test_a_promoted_dish_is_lit_with_a_plate_to_hand(t):
	shop()
	land.request(SAM, "promote", {"what": "garden_salad", "is_on": true})
	t.eq(land.state.promo_lit.things, [], "Take and serve with no plate")
	fill(fridge, {"garden_salad": 1})
	land.traffic.work_out_lit()
	t.eq(land.state.promo_lit.things, ["garden_salad"], "")
	t.ok(land.traffic.offers_at(counter, "garden_salad"), "")
	# An order already waiting for the last plate.
	land.change({"do": "meal_order", "id": 99, "order": MealOrders.entry("garden_salad", counter, "counter", Plot.middle_of(land.state.builds[counter]), zone, 1)})
	t.ok(not land.traffic.offers_at(counter, "garden_salad"), "spoken for")
	t.eq(Promotion.to_hand(land.state, counter, "garden_salad").state, MealOrders.OUT, "")
	land.change({"do": "meal_order", "id": 99, "order": {}})


# At a Take orders only till, Make it lights only while someone on staff could make it now.
func test_make_it_lights_only_with_staff_to_make_it(t):
	shop()
	fill(crate_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2})
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": true})
	var made := Promotion.to_hand(land.state, counter, "garden_salad")
	t.eq([made.state, made.station], [MealOrders.MAKE, table], "")
	t.ok(not land.traffic.offers_at(counter, "garden_salad"), "only a player could make it: dim")
	worker("prep", table)
	t.ok(land.staff.could_make_now(table, "garden_salad"), "a Prep hand at that table")
	t.ok(land.traffic.offers_at(counter, "garden_salad"), "lit")
	t.ok(not land.staff.could_make_now(table, "hot_chips"), "staff never fry")
	land.state.hour = 20.0
	t.ok(not land.staff.could_make_now(table, "garden_salad"), "off shift")


func test_a_needed_hand_makes_in_their_works_in(t):
	shop()
	handy("Ash", zone)
	t.ok(land.staff.could_make_now(table, "garden_salad"), "their zone")
	land.change({"do": "staff", "name": "Ash", "by": SAM, "staff": land.state.staff.Ash.merged({"works_in": zone + 1}, true)})
	t.ok(not land.staff.could_make_now(table, "garden_salad"), "another zone")


func test_a_promoted_thing_nobody_sells_stays_dim(t):
	var box := stall()
	land.request(SAM, "promote", {"what": "wood", "is_on": true})
	land.request(SAM, "till_sells", {"id": box, "what": "wood", "is_on": false})
	land.traffic.work_out_lit()
	t.eq([land.state.promotes, land.state.promo_lit.things, land.state.promo_lit.dim], [["wood"], [], {"wood": "unsold"}], "still on the sign, dim")
	t.eq(Promotion.dim_words(land.state, "wood"), "Dim: no till sells it now", "")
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
	t.eq(Promotion.one_words("garden_salad"), "garden salad", "")


func test_old_saves_start_with_nothing_promoted_and_bad_lists_are_tidied(t):
	start()
	var save := land.saved()
	save.state.erase("promotes")
	t.eq(Homestead.new(save.state.duplicate(true), save.today).state.promotes, [], "")
	save.state.promotes = ["wood", "wood", 5, "planks", "pumpkins", "radishes", "stone"]
	save.state.promoted_by = {"wood": SAM, "planks": SAM, "pumpkins": 3}
	save.state.promo_lit = {"things": ["wood"], "dim": {}, "boards": {}}
	var loaded := Homestead.new(save.state, save.today)
	t.eq(loaded.state.promotes, ["wood", "pumpkins", "radishes"], "")
	t.eq(loaded.state.promoted_by, {"wood": SAM}, "names only for what's up")
	t.eq(loaded.state.promo_lit, Promotion.NOTHING_LIT, "worked out again after loading")


func test_working_out_whats_lit_is_cheap(t):
	full_land()
	# In every zone: plates in the fridge, wood in the crates and an order waiting.
	...
	for item in ["fruit_cup", "pumpkin_wrap", "pumpkins"]:
		land.state.promotes.append(item)
	# Zones.index and MealOrders warmed first: one pass, thrown away. Then best of five warm; then best of five cold, each
	# after Promotion.forget(). The index rebuild after Zones.changed() is timed and printed on its own, not barred.
	# Prints the times and Promotion.work_outs for one pass.
	t.ok(warm < 4000, "warm under 4 ms: %d us" % warm)
	t.ok(cold < 4000, "cold under 4 ms: %d us" % cold)
```

  The `...` is the builder's: fill each `full_land` zone's fridge with a few of each dish, each box's crates with
  pumpkins, and add one `meal_order` per zone, so every promoted dish is looked up at every counter.
  `land.staff` stands in for the staff check in tests that don't step staff; `worker` and `handy` are stocking_land's.
- [ ] **Step 2: Run them and watch them fail.** `... -- tests/test_promotion.gd`. Expected: FAIL (`Promotion` not found).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_tills`, `test_till_selling`, `test_road_sign`, `test_staff_orders`.
  Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Promotion: the road sign's three things, and what's lit"`, with the files above
  and the new `.uid`s.

---

### Task 2: The sign pulls passing drivers in, and the let-down

**Files:**
- Modify: `game/sim/traffic.gd` (`add`, `_drive`, `_think_about_stopping`, `_send_in`, `served`, `_find_goods`, `_pick_up`,
  `sold_out`, `_pay_at_box`; new `sign_roll`, `_may_read_sign`, `_sign_pull`, `_paid`, `_let_down`, `_out_words`)
- Modify: `game/rules/promotion.gd` (new `sign_at`, `sign_share`)
- Modify: `game/view/panels/morning_card.gd` (`LET_DOWN`, `SIGN_BROUGHT`, the `"let_down"` and `"sign_brought"` notes,
  `DROPS`)
- Test: `game/tests/test_sign_pull.gd` (new, `extends "res://tests/stocking_land.gd"`); `game/tests/test_morning_card.gd`

**Interfaces:**
- Consumes: `Promotion.lit_goods`, `pulls`, `SIGN_PULL`, `said_words`, `SIGN_SAID`; `Traffic._lit_goods` (Task 1).
- Produces (`Promotion`):
  - `static func sign_at(state: Dictionary) -> Variant`: the x of the finished road sign's middle, or null. Cached until
    `Zones.index(state)` is a new dictionary (the index is rebuilt whenever a build comes, goes, moves or is finished).
  - `static func sign_share(lit: int) -> float`: `1.0 - pow(1.0 - SIGN_PULL, lit)`, the chance one of `lit` pulls.
- Produces (`Traffic`):
  - `var sign_roll := -1.0`: at 0 or more, what every roll at the sign is, in place of luck. For tests.
  - **`hurried`**, a car field set once, in `add()`: true for a near-side car of ordinary traffic (`kind` argument `""`)
    that drew no wants and isn't resting. Everything else that `add()`s a car passes a kind or merges fields after
    (`add_hungry`, `call_in`, staff, the delivery truck, the ambulance), so it's never hurried. It's erased when the car
    reads the sign (`_sign_pull`, hit or miss), in `_pull_in`, and wherever a car is set to `passes`. So a car that has
    stopped, left, given up its space, been turned away from a rest or a feed, or already rolled never reads the sign
    again.
  - `func _may_read_sign(vehicle: Dictionary) -> bool`: in this order, cheapest first: `vehicle.get("hurried", false)`;
    `not _lit_goods.is_empty()`; `Promotion.sign_at(state)` isn't null and `0 < vehicle.x - at < READS_FROM`. It never
    calls `_can_decide`, `_sign_ahead` or `Parking.usable`. It's the last `elif` of `_drive`'s DRIVING chain, which then
    calls `_think_about_stopping(vehicle)`: once a car, since `_sign_pull` erases `hurried` there.
  - **One rule for a pulled driver's wants**, `func _sign_pull(vehicle: Dictionary, wanted: Array, is_sold: Callable) ->
    Array`, called by `_think_about_stopping` after it filters the car's wants into `wanted` and before it gives
    `vehicle.wants = []`. `is_sold` is the filter `_think_about_stopping` already uses (on offer, with
    `has_till_for`), taken out as a Callable so both uses are the same test.
    - It rolls only for a car that's `hurried`, or whose `wanted` came out empty and isn't `rung`, and that hasn't
      `read_sign`. Anyone else gets `wanted` back untouched: **a car whose wants are on offer is never rolled for, and
      its wants keep their order** ("drivers already stopping are unaffected").
    - It sets `read_sign` and erases `hurried`. The lit goods it rolls for are `_lit_goods` filtered by `is_sold` now
      (up to a second stale otherwise). One roll per good, in order.
    - None pulled: `wanted` back (empty). Some pulled: `vehicle.for_sign` is the first, and it gives the pulled ones,
      then the car's other wants that pass `is_sold` and weren't pulled. A hurried car's other wants are a fresh
      `_pick_wants()` (it had none), so "Anything else?" can apply; a car that came for something else keeps its own.
      Wants not on offer are dropped, exactly as for any driver who stops.
  - `_send_in` copies `for_sign` to the shopper.
  - `func _paid(shopper: Dictionary) -> void`: called once for each sale a shopper pays for: `served()`'s goods branch,
    and `_pay_at_box` when `got > 0`. Sets `bought = true` (Task 5's walk-by reads it). A shopper with `for_sign` adds
    one to `today.sign_brought` the first time (`counted` set on them). Tasks 3 and 5 call it for meals too.
  - `func _let_down(shopper: Dictionary, item: String) -> void`: says `SIGN_SAID % said_words(item)`, adds one to
    `today.let_down[item]` (`today.get_or_add("let_down", {})`), and `_head_back`. Not giving up.
  - `func _out_words(shopper: Dictionary) -> String`: for a shopper whose `item == for_sign` (nothing's held yet at
    `_pick_up`), counts the let-down and gives the `SIGN_SAID` line; otherwise `OUT`. `_pick_up`, `sold_out` and
    `_pay_at_box` say it where they said `OUT`.
  - `_find_goods`: a shopper whose `for_sign` isn't in the offer by now is let down (`_let_down`) and looks for nothing
    else.
- Produces (`MorningCard`), both reading `report.get(..., {})` / `report.get(..., 0)` so old reports still load:
  - `const LET_DOWN := "%d %s found the sign's %s gone."`, a `["let_down", ...]` note after `"no_way"`: the sum of
    `report.let_down`, "driver"/"drivers", and the things by `Things.names` of `said_words`, in the order first let down.
  - `const SIGN_BROUGHT := "The sign brought in %d %s."` ("driver"/"drivers"), a `["sign_brought", ...]` note just before
    `"let_down"`, from `report.sign_brought`, only when it's more than 0. Task 5 adds the board's line to it.
  - `DROPS` gains `"sign_brought"` and `"let_down"` after `"no_space"`.

- [ ] **Step 0: Measure first.** Write `_may_read_sign` and `test_cars_reading_the_sign_are_quick` below, run it, and
  **record** the time a step for 60 hurried cars spread along the plot on `full_land`, beside the baseline: the same
  cars stepped through today's DRIVING chain with nothing lit. Budget 0.05 ms, bar 0.1 ms. Over the bar: stop and
  report.
- [ ] **Step 1: Write the failing tests** in `tests/test_sign_pull.gd`:

```gdscript
extends "res://tests/stocking_land.gd"

# A lit promoted good on the road sign can pull in a driver who wasn't stopping.

var box := 0


func stall() -> void:
	shop()
	fill(crate_in, {"wood": 20, "stone": 10, "pumpkins": 5})
	box = till_selling(["wood", "stone", "pumpkins"], Vector2i(26, 9))
	land.request(SAM, "promote", {"what": "wood", "is_on": true})


# A car in a hurry (no wants), just close enough to read the sign.
func hurrying() -> Dictionary:
	var car: Dictionary = land.traffic.add(true, "car", ["x"])
	car.merge({"wants": [], "rests": false, "hurried": true, "x": Promotion.sign_at(land.state) + 10.0}, true)
	return car


func test_only_hurried_traffic_is_marked(t):
	stall()
	land.traffic._luck.seed = 2026
	for i in 300:
		var car: Dictionary = land.traffic.add(true)
		t.eq(car.get("hurried", false), car.wants.is_empty() and not car.rests, "car %d" % i)
	for car in [land.traffic.add(false), land.traffic.add_hungry(["garden_salad"]), land.traffic.call_in(9001, "car"), land.traffic.add(true, "truck")]:
		t.ok(not car.get("hurried", false), str(car.kind))


func test_a_driver_in_a_hurry_may_stop_for_what_the_sign_says(t):
	stall()
	land.traffic.sign_roll = 0.0
	var car := hurrying()
	land.traffic._drive(car, 0.05)
	t.eq([car.doing, car.for_sign, car.wants[0], car.has("hurried")], [Traffic.PULLING_IN, "wood", "wood", false], "the promoted thing first")
	t.ok(car.wants.all(func(item): return item in ["wood", "stone", "pumpkins"]), "fresh wants, only what's on offer")
	land.traffic.sign_roll = Promotion.SIGN_PULL
	var other := hurrying()
	land.traffic._drive(other, 0.05)
	t.eq([other.doing, other.read_sign, other.has("for_sign"), other.has("hurried")], [Traffic.DRIVING, true, false, false], "a miss: drives on")
	land.traffic.sign_roll = 0.0
	land.traffic._drive(other, 0.05)
	t.eq(other.doing, Traffic.DRIVING, "one roll a car")


func test_a_car_far_from_the_sign_isnt_read_yet(t):
	stall()
	var car := hurrying()
	car.x = Promotion.sign_at(land.state) + Traffic.READS_FROM + 1.0
	t.ok(not land.traffic._may_read_sign(car), "")
	car.x = Promotion.sign_at(land.state) - 1.0
	t.ok(not land.traffic._may_read_sign(car), "past it")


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


# The same rule as a hurried car: the pulled thing first, then their own wants that are on offer (none, or they'd have
# stopped anyway).
func test_a_driver_after_something_else_can_still_be_pulled(t):
	stall()
	land.traffic.sign_roll = 0.0
	var car: Dictionary = land.traffic.add(true, "car", ["tomatoes"])
	car.x = Promotion.sign_at(land.state) + 10.0
	land.traffic._drive(car, 0.05)
	t.eq([car.doing, car.wants, car.for_sign], [Traffic.PULLING_IN, ["wood"], "wood"], "tomatoes aren't on offer: dropped")


# Builder review C1: a car that has decided never reads the sign again.
func test_a_car_leaving_after_it_stopped_doesnt_read_it_again(t):
	stall()
	land.traffic.sign_roll = 0.0
	var car := hurrying()
	land.traffic._drive(car, 0.05)
	land.traffic._leave(car)
	car.merge({"doing": Traffic.DRIVING, "x": Promotion.sign_at(land.state) + 5.0}, true)
	t.ok(not land.traffic._may_read_sign(car), "")


func test_a_rester_turned_away_isnt_rolled_for(t):
	stall()
	var car: Dictionary = land.traffic.add(true, "car", ["x"])
	car.merge({"wants": [], "rests": true, "x": Promotion.sign_at(land.state) + 10.0}, true)
	land.traffic._think_about_resting(car)
	t.eq([car.rests, land.traffic._may_read_sign(car)], [false, false], "rest area shut: no roll")


func test_a_hungry_driver_turned_away_isnt_rolled_for(t):
	stall()
	var car := land.traffic.add_hungry(["fruit_cup"])
	car.x = Promotion.sign_at(land.state) + 10.0
	land.traffic._drive(car, 0.05)
	t.eq([car.hungry, land.traffic._may_read_sign(car)], [[], false], "")


func test_a_car_that_gave_up_its_space_isnt_rolled_for(t):
	stall()
	land.traffic.sign_roll = 0.0
	var car := hurrying()
	land.traffic._drive(car, 0.05)
	land.traffic._give_up_its_space(car)
	t.ok(not land.traffic._may_read_sign(car), "")


func test_the_far_side_and_working_vehicles_never_read_it(t):
	stall()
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
	car.merge({"wants": [], "rests": false, "hurried": true, "x": at + 10.0}, true)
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
	t.eq([land.today.let_down, land.today.get("gave_up", 0), land.today.get("sign_brought", 0)], [{"wood": 1}, 0, 0], "a let-down, not giving up, and not brought in")


func test_a_friend_taking_the_last_is_a_let_down_too(t):
	# Tempted, out of the car and on the way to the crate; the wood goes before they pick it up.
	...
	t.eq(said, ["Sign said firewood, mate"], "in place of \"Oh, you're out\"")


func test_someone_who_didnt_come_for_it_just_says_out(t):
	# The same, for a buyer who wanted wood anyway: "Oh, you're out", and no let_down.
	...


func test_paying_counts_once_as_brought_in(t):
	# A pulled driver pays at the box (box_roll 0): today.sign_brought is 1, the shopper's bought is true. A second
	# sale to them (else_roll 0 at a counter, in test_served_goods' way) doesn't count again.
	...


func test_cars_reading_the_sign_are_quick(t):
	full_land()
	land.request(SAM, "promote", {"what": "pumpkins", "is_on": true})
	land.traffic.work_out_lit()
	var cars := []
	var at: float = Promotion.sign_at(land.state)
	for i in 60:
		var car: Dictionary = land.traffic.add(true, "car", ["x"])
		# Spread from where cars appear to just past the sign, so some are between DECIDES_BEFORE and READS_FROM.
		car.merge({"wants": [], "rests": false, "hurried": true, "x": lerpf(Plot.SIZE.x + Traffic.BEYOND, at - 1.0, i / 59.0)}, true)
		cars.append(car)
	# 200 rounds of _may_read_sign over every car, best of five; then the baseline: the same 60 cars with nothing lit
	# through _drive, printed beside it.
	...
	t.ok(each < 100, "under 0.1 ms a step for 60 cars: %d us" % each)
```

  The three `...` tests follow `test_finding_it_gone_is_a_let_down`: drive until the shopper's `doing` is `"in"` with
  `from` set, empty the crate, drive 3 s, and compare the `says` words and `land.today`. `full_land` needs a road sign
  if it hasn't one: `put("sign", ...)` as kitchen_land does.

  In `tests/test_morning_card.gd`:

```gdscript
func test_the_let_downs_and_who_the_sign_brought_in(t):
	var base := {"day": 2, "sold": {}, "stopped": 3, "no_space": 0, "no_way": 0, "gathered": {}, "passed_out": []}
	t.ok("1 driver found the sign's firewood gone." in MorningCard.notes(base.merged({"let_down": {"wood": 1}})), "")
	t.ok("3 drivers found the sign's firewood and garden salads gone." in MorningCard.notes(base.merged({"let_down": {"wood": 2, "garden_salad": 1}})), "")
	t.ok("The sign brought in 5 drivers." in MorningCard.notes(base.merged({"sign_brought": 5})), "")
	t.ok(MorningCard.notes(base).all(func(line): return not "sign" in line), "none, no line, and an old report still loads")
```

- [ ] **Step 2: Run them and watch them fail.** Expected: FAIL (`sign_at` not found).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_traffic`, `test_served_goods`, `test_till_selling`, `test_morning_card`,
  `test_road_sign`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Promotion: a lit good on the sign pulls in drivers, and a let-down if it's gone"`.

---

### Task 3: Promoted dishes bring more hungry drivers

**Files:**
- Modify: `game/sim/traffic.gd` (`_send_hungry`, `_think_about_eating`, `_join_queue`, `_queues`, `served`, `fed`; new
  `came_for_roll`, `hungry_rate`, `can_feed`, `_plate_near`)
- Modify: `game/rules/promotion.gd` (new `hungry_more`, `came_for_share`)
- Test: `game/tests/test_promoted_dishes.gd` (new, `extends "res://tests/restaurant_land.gd"`)

**Interfaces:**
- Consumes: `Promotion.lit_dishes`, `to_hand`, `pulls`, `DISH_MORE`; `Traffic._let_down`, `_paid` (Task 2).
- Produces (`Promotion`): `static func hungry_more(lit_dishes: int) -> float` is `1.0 + DISH_MORE * lit_dishes`.
  `static func came_for_share(lit_dishes: int) -> float` is `DISH_MORE * k / (1.0 + DISH_MORE * k)`: the share of hungry
  drivers who are the extra the sign brought.
- Produces (`Traffic`):
  - `func hungry_rate() -> float`: `hungry_an_hour(hour) * more_hands() * Promotion.hungry_more(lit dishes)`.
    `_send_hungry` uses it in place of its own sum.
  - `var came_for_roll := -1.0` (tests). Each hungry driver `_send_hungry` adds is, at `came_for_share`, one the sign
    brought: a lit promoted dish (`_luck.randi()` among them) goes first in `hungry`, and the car has `for_sign` = it.
  - `_think_about_eating`: with `for_sign` set, the counters it considers are narrowed, **before** the shortest-queue
    pick, to those whose menu holds `for_sign` and that `can_feed(id, for_sign)`; `ordered` is `for_sign`. So a diner is
    never sent to an empty counter while another has plates. With none, `for_sign` is dropped and they decide as anyone
    does (not a let-down: they haven't stopped). `_join_queue` copies `for_sign` to the shopper.
  - `func can_feed(till: int, dish: String) -> bool`: `Promotion.to_hand(state, till, dish).state` is `READY` or `MAKE`,
    or `_plate_near(till, dish)`. It ignores whether the place or the till is open (see "Can feed, at the front").
  - `func _plate_near(till: int, dish: String) -> bool`: one of us here within `SERVES_WITHIN` of the till holding a
    servable plate of it (`Service.in_hand(person, dish) > 0`), or a staff walker carrying it (`Staff.is_servable`).
  - `_queues`: just before the hungry ticket is made, a front customer whose `for_sign` is what they ordered, at a till
    that can't feed it (`not can_feed`), is let down (`_let_down`) and no ticket is made. Closing never does it, since
    `can_feed` doesn't look at open or shut. Once ticketed, step 2's rules hold unchanged (told it's out later, they
    choose again).
  - `served()`'s meal branch and `fed()` call `_paid(shopper)`, so a diner who came for the sign's dish counts in
    `today.sign_brought` when the meal's handed over.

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


# Builder review I3: whoever's queueing is still served after closing, so closing lets nobody down.
func test_closing_lets_down_nobody_already_queueing(t):
	cafe([SAM], false)
	salads(2)
	land.request(SAM, "promote", {"what": "garden_salad", "is_on": true})
	var car := land.traffic.add_hungry(["garden_salad"])
	car.for_sign = "garden_salad"
	drive_until(func(): return not land.traffic.shopper(car.id).is_empty())
	land.request(SAM, "open_up", {"is_closed": true})
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq([land.state.builds[counter].ticket.dish, land.today.get("let_down", {})], ["garden_salad", {}], "")


# Builder review I4: the counter with plates, not the one with the shorter line and none.
func test_a_diner_the_sign_brought_goes_where_it_is(t):
	cafe([SAM], false)
	var bare := put("counter", Vector2i(40, 8), {"till": Tills.only(["garden_salad"])})
	salads(2)
	land.request(SAM, "promote", {"what": "garden_salad", "is_on": true})
	# Two in line at the café counter, nobody at the bare one, whose zone has no plates.
	...
	var car := land.traffic.add_hungry(["garden_salad"])
	car.for_sign = "garden_salad"
	drive_until(func(): return car.has("hungry_for"))
	t.eq(car.hungry_for, counter, "not %d" % bare)


func test_a_plate_in_hand_behind_the_till_is_no_let_down(t):
	# As above, but Sam stands behind the counter holding a garden salad: a ticket is made, nobody's let down.
	...


func test_at_a_take_orders_till_make_it_keeps_the_promise(t):
	cafe()
	makings()
	land.request(SAM, "promote", {"what": "garden_salad", "is_on": true})
	# The shopper has for_sign garden_salad (set on the car before at_front drives it), and nobody on staff.
	var one := at_front(["garden_salad"])
	t.eq(one.for_sign, "garden_salad", "")
	t.eq([land.state.builds[counter].ticket.dish, land.today.get("let_down", {})], ["garden_salad", {}], "no plate, but it can be made: no let-down")


func test_a_dish_gone_before_deciding_is_no_let_down(t):
	# for_sign garden_salad, the counter's list without it by the time they reach the sign: they order fruit cup, no
	# for_sign on the shopper, nothing in let_down.
	...
```

  `at_front(wants, dish)` is restaurant_land's existing helper; give the car `for_sign` before it drives where the test
  needs it (a small `for_sign` argument on the helper is fine). The `...` bodies follow the test above them; the two in
  line at the café counter are `held_shopper()`s put back with `_queue_at`.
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
    `board_meal` isn't blank, `lit` being `on_offer_at(state, till, meal, can_make)`.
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
- Modify: `game/rules/promotion.gd` (new `pick_dish`, `lit_meals_at`; words `ADDS_ON`, `WALKS_IN`)
- Modify: `game/view/panels/morning_card.gd` (`BOARDS_SOLD`, a `"boards_sold"` note, `DROPS`)
- Test: `game/tests/test_board_tempts.gd` (new, `extends "res://tests/restaurant_land.gd"`); `game/tests/test_morning_card.gd`

**Interfaces:**
- Consumes: `Promotion.boards`, `boards_of`, `board_meal`, `one_words`, `ADD_ON`, `WALK_BY`, `WALK_BY_WITHIN`,
  `BOARD_PULL`; `Traffic.can_feed` (Task 3), `_paid` (Task 2); `Service.ticketed`, `Service.at_till` and `take_order`
  (step 2, unchanged).
- Produces (`Promotion`):
  - `static func lit_meals_at(state: Dictionary, till: int) -> Array`: the meals of lit boards whose till it is, from
    `state.promo_lit.boards`, lowest board id first, each once.
  - `static func pick_dish(wanted: Array, pulled: Array, roll: float) -> String`: a weighted pick, `BOARD_PULL` for a
    dish in `pulled`, 1 for the rest, walking `wanted` in order against `roll * total` (as `Wanting.draw` walks weights).
  - Words: `const ADDS_ON := "Throw in the %s too"` and `const WALKS_IN := "That %s looks the go"`, each with
    `one_words(meal)`.
- Produces (`Traffic`):
  - `var dish_roll`, `var meal_roll`, `var walk_roll`, each `-1.0` (tests).
  - `_think_about_eating`: `ordered` is `for_sign` when Task 3 says so, else `Promotion.pick_dish(wanted,
    Promotion.lit_meals_at(state, best), roll)`.
  - `func _hungry_parked() -> int` (the count `_think_about_eating` makes today) and `func has_hungry_room() -> bool`
    (`_hungry_parked() < roundi(Dishes.MOST_PARKED * more_hands())`); `_think_about_eating` uses them.
  - `func adds_meal(id: int, till: int) -> bool`: called by `Kitchen.hand_over_goods` after a paid sale, before it clears
    the ticket. For a shopper at that till who isn't already hungry, with a meal in `lit_meals_at(till)` that
    `can_feed(till, meal)`, `has_hungry_room()`, and a roll under `ADD_ON` (`meal_roll` in tests): `_to_meal(...)`, a
    meal ticket at the till, they say `ADDS_ON % one_words(meal)`, and true. Otherwise false, and `hand_over_goods` goes
    on as today. **Rolled or not, once it's looked, every board of that till (`Promotion.boards_of`) is marked in the
    shopper's `passed`**, so a buyer who missed at the counter doesn't roll the walk-by for the same board on the way out
    (that would make it 0.1 + 0.9 × 0.05, not 0.1).
    - The ticket is `{"id", "dish"}`, or with `"order": true` at a till that takes orders only, and then
      `home.service.ticketed(till)`. `served_by` is `""`, so the next F (or staff) serves it as any meal ticket.
  - `func _to_meal(shopper: Dictionary, till: int, meal: String) -> void`: at the counter, their goods are paid for first
    (`unpaid` false, `carries` the goods, `_paid(shopper)`, since `served()` isn't called on this path), then `item` is
    `""`. They become hungry for the meal: `hungry [meal]`, `ordered` meal, `orders_only` as the till is now, `tempted`
    true. Their car's `hungry_for` is the till, so the cap counts them. Their ring and patience carry on as they were
    (see "For the owner").
  - `_paid` also adds one to `today.boards_sold[meal]` when a `tempted` shopper's meal is handed over (`served()`'s meal
    branch, `fed()`).
  - `func _tempt_walkers() -> void`, once a second after `work_out_lit`: for each lit board (`promo_lit.boards`, its
    middle from `state.builds`), each shopper walking (`doing` `"back"` or `"to_seat"`, `way` not empty, not `is_stuck`)
    who is resting (`rests`) or has `bought` (set only by `_paid`: a real sale, so never someone who gave up, found it
    out, was let down or was told "Busy, eh"), isn't `unpaid` or `tempted`, hasn't `ordered`, has no `counter` or
    `awaits`, hasn't that board in `passed`, and is within `WALK_BY_WITHIN` of the board's middle, rolls once for that
    board (`passed[board] = true`). Under `WALK_BY` (`walk_roll` in tests), with the place open, the till open
    (`Tills.is_open`), `can_feed`, `has_hungry_room()` and room in its line (`_in_queue(till).size() < Dishes.QUEUE`),
    they leave their seat or their way, say `WALKS_IN % one_words(meal)`, become hungry as `_to_meal` makes them (no
    goods to pay for, no ticket yet), and `_queue_at(shopper, till)`, joining the line as a hungry driver does.
- Produces (`Kitchen.hand_over_goods`): after the basket's sold, `if home.traffic.adds_meal(ticket.id, id): return ""`
  in place of clearing the ticket and `served`.
- Produces (`MorningCard`): `const BOARDS_SOLD := "The menu boards sold %s."`, a `["boards_sold", ...]` note right
  after `"sign_brought"`, from `report.get("boards_sold", {})`: `Things.names` of `Things.some(meal, n)` ("3 garden
  salads and 1 fruit cup"), only when there are some. `"boards_sold"` goes in `DROPS` beside `"sign_brought"`. With the
  sign's line that's two lines at most about what promotion brought in.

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
	t.eq([one.ordered, one.item, one.unpaid, one.carries, one.bought, car.hungry_for], ["garden_salad", "", false, "wood", true, counter], "")
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.id == car.id and c.words == "Throw in the garden salad too"), "")
	# Fetched from the fridge, then back behind the counter (builder review: take_plate from behind it is out of reach).
	hold()
	behind()
	t.eq(land.kitchen.serve(SAM, counter), "", "")
	t.eq(land.state.money, 2 * Things.ITEMS.wood.price + Dishes.price("garden_salad"), "")
	t.eq(land.today.get("boards_sold", {}), {"garden_salad": 1}, "")


func test_no_add_on_on_a_miss_or_with_nothing_to_hand(t):
	board_cafe()
	land.traffic.meal_roll = Promotion.ADD_ON
	var missed := buyer_at_front()
	land.kitchen.serve(SAM, counter)
	t.eq(land.state.builds[counter].get("ticket"), null, "a miss")
	t.eq(land.traffic.shopper(missed.id).passed, {board: true}, "no second roll walking past the same board")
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
	land.take_changes()
	land.traffic._tempt_walkers()
	t.eq([one.counter, one.ordered, one.doing, one.tempted], [counter, "garden_salad", "to_queue", true], "")
	t.eq(land.traffic._car_of(one).hungry_for, counter, "counted in the cap")
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == "That garden salad looks the go"), "")


# Builder review I2: only a real sale makes a goods buyer someone the board can tempt.
func test_someone_sent_home_unserved_isnt_tempted(t):
	board_cafe()
	land.traffic.walk_roll = 0.0
	var one := walker_by(Plot.middle_of(land.state.builds[board]) + Vector2(1.0, 0.0))
	# A goods buyer heading back with nothing: item still set, never paid (as _head_back leaves a let-down or OUT).
	one.merge({"rests": false, "item": "wood", "unpaid": false}, true)
	one.erase("bought")
	land.traffic._tempt_walkers()
	t.ok(not one.has("counter"), "")
	one.bought = true
	land.traffic._tempt_walkers()
	t.eq(one.get("counter", 0), counter, "paid: may be tempted")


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
		# Out of the way at the far end, so they never block the buyer's spawn.
		land.traffic.add_hungry(["garden_salad"]).merge({"hungry_for": counter, "doing": Traffic.PARKED, "x": -Traffic.BEYOND}, true)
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

  In `tests/test_morning_card.gd`:

```gdscript
func test_what_the_boards_sold(t):
	var base := {"day": 2, "sold": {}, "stopped": 3, "no_space": 0, "no_way": 0, "gathered": {}, "passed_out": []}
	t.ok("The menu boards sold 3 garden salads and 1 fruit cup." in MorningCard.notes(base.merged({"boards_sold": {"garden_salad": 3, "fruit_cup": 1}})), "")
```
- [ ] **Step 2: Run them and watch them fail.** Expected: FAIL (`pick_dish` not found).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_served_goods`, `test_staff_orders`, `test_staff_tills`, `test_till_orders`,
  `test_kitchen`, `test_bell`, `test_morning_card`. Expected: PASS.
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
	land.state.hour = 12.0
	# Well stocked: everything lit, and everything passes the on-offer test.
	land.traffic._lit_goods = ["wood", "pumpkins", "tomatoes"]
	var sold := func(_item): return true
	land.traffic._luck.seed = 2026
	var base := 0
	var pulled := 0
	for i in 6000:
		var car: Dictionary = land.traffic.add(true)
		land.traffic.vehicles.pop_back()
		if not car.wants.is_empty():
			base += 1
		elif car.get("hurried", false) and not land.traffic._sign_pull(car, [], sold).is_empty():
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


# The fix check found three promoted dishes and the board nearly doubled dusk meals. Now well short of it.
func test_three_dishes_and_a_board_stay_well_short_of_doubling(t):
	var board := (Day.traffic(18.0) * ((1.0 - Traffic.IN_A_HURRY) * Promotion.ADD_ON + Traffic.IN_A_HURRY * Traffic.RESTS.busy * Promotion.WALK_BY)) / Traffic.HUNGRY_AT_MEALS
	var both := Promotion.hungry_more(3) * (1.0 + board)
	t.ok(both < 1.7, "three lit dishes and the board: %.2f times" % both)


# For the owner, not a pass or fail on balance: what one sign pull earns for each good, at the average 4 bought, so the
# "dear goods win the three slots" finding can be seen in numbers.
func test_what_a_pull_earns_for_each_good(t):
	for item in Things.GOODS:
		print("  %s: about $%d a pull" % [item, Things.ITEMS[item].price * 4])
	t.ok(true, "printed")
```

  **Tests 3 and 4 are arithmetic on the constants, said plainly.** They check the spec's claim, not the code's rolls:
  the code paths behind `ADD_ON` and `WALK_BY` are pinned by Task 5's tests with fixed rolls, including the `passed`
  mark that keeps a missed add-on from rolling the walk-by too (without it, dusk would be about 0.30, not 0.21). Tests
  1 and 2 drive the real `add`, `_sign_pull` and `_send_hungry` with seeded dice.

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
- Consumes: the `promote` and `board_meal` requests; `state.promoted_by`; `Promotion.promotable`, `lit_things`,
  `sign_words`, `dim_words`, `UP_BY`, `boards_of`, `meals_at`, `board_meal`, `till_of` (Tasks 1 and 4).
- Produces (`SignTab`):
  - `const ON_THE_SIGN := "On the sign"`, `const PROMOTE := "+ Promote"`,
    `const NOTHING_ON := "Nothing on it yet. Pick up to three things for sale."`,
    `const NOTHING_SOLD := "Nothing's for sale yet."`, `const TAKE_OFF := "Take %s off the sign"`
  - `var promote_tiles := {}` (`{item: ChunkyPanel}`, in `state.promotes` order): the item's icon and its
    `sign_words`, then an x (`TillCard.Off`, tooltip `TAKE_OFF % Things.ITEMS[item].name`) asking
    `promote {what, is_on: false}`. Under the words, `UP_BY % name` from `state.promoted_by` (`var up_by := {}`,
    `{item: PixelLabel}`, in `Chunky.FAINT`; no line when there's no name). A tile that isn't lit has its words in
    `Chunky.FAINT` and its reason under them, `Promotion.dim_words(state, item)` (`var dim_words := {}`,
    `{item: PixelLabel}`): "Dim: out of that", "Dim: no till sells it now" or "Dim: we're closed".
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
	t.eq(sign_tab.dim_words["garden_salad"].text, "Dim: out of that", "nothing to hand: dim, and it says why")
	t.eq(sign_tab.up_by["garden_salad"].text, "Up by %s" % SAM, "")
	land.request(SAM, "open_up", {"is_closed": true})
	land.traffic.work_out_lit()
	await frames()
	t.eq(sign_tab.dim_words["garden_salad"].text, "Dim: we're closed", "")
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
  `tests/test_orders_view.gd`, `test_no_word_says_they`'s list gains `Promotion.SIGN_SAID`, `ADDS_ON`, `WALKS_IN`,
  `DIM_OUT`, `DIM_UNSOLD`, `DIM_CLOSED`, `UP_BY`, `NOT_SOLD`, `ROOM_FOR_THREE`, `NOT_ON_LIST`, `NO_TILL`, every `SignTab`
  and `TillCard` constant above, `Main.BOARD_HINT`, `MorningCard.LET_DOWN`, `SIGN_BROUGHT`, `BOARDS_SOLD`, and the sign's
  and board's `about`. The fit test puts a player named "Alexandra" (a long name) as the one who put a line up, so "Up
  by Alexandra" and "Dim: no till sells it now" are checked whole inside their tile at 1090x617.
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
- The road sign promotes up to three things, picked on Business (Y)'s Sign tab from what's for sale, each with the name
  of whoever put it up. Each line lights only while there's some to hand, and goes dim when there isn't; Y says why. A
  lit good can bring in a driver who'd have driven past, and a lit dish brings a few more hungry drivers. Anyone who came
  for it and finds it gone says so. The morning card counts who the sign brought in, and who found it gone.
- A menu board shows one meal, picked on its counter's card in Y. Hungry drivers there are likelier to order it, someone
  buying goods at that counter may add it, and someone walking past may stop to order it. The morning card says what
  the boards sold. A new board starts blank; an old one shows the first meal its counter sells.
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
  - the sign from the normal camera distance, lit and dim side by side: can they be told apart? (player review);
  - the sign with "PUMPKIN AND TOMATO WRAPS" promoted, the longest line, scaled to about 0.09 tall: still readable?
    (builder review);
  - both boards with their meal's picture, one lit, one dim; a blank board;
  - Y's Sign tab with the three tiles, "Up by ..." on each, the dim one giving its reason, and + Promote's grid; then
    closed, with "Dim: we're closed"; Y's Counters tab with the board row last on the card, at both window sizes,
    nothing cut off;
  - a driver pulled in by the sign (the script sets `sign_roll = 0.0`), and one let down (the crate emptied while they
    walk) with "Sign said firewood, mate";
  - a goods buyer adding the board's meal at the counter (`meal_roll = 0.0`), saying "Throw in the garden salad too",
    with the ring and the meal icon over them, and at the Take orders only counter, the added meal on the Orders list;
  - a rester walking past the board turning to queue (`walk_roll = 0.0`), saying "That garden salad looks the go";
  - at the Take orders only counter with no staff, a promoted garden salad dim with no plate; then a Prep hand hired at
    its table, and the line lit;
  - the next morning's card with the sign's, the boards' and the let-down lines.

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
   already waiting counted first), or, at a Take orders only till, Make it **only while someone on staff could make it
   now** (a Prep hand at that table, or a Whatever's needed hand whose Works in covers it; never a fried dish, since
   staff never fry). A dish only a player could make stays dim, because nobody may be there to make it. Worked out on
   the host once a second and sent as `state.promo_lit` only when it changes. *Undo:* count Make it as lit whoever could
   make it; or count a dish as lit whenever a till lists it.
2. **Who the sign can pull:** a near-side car of ordinary traffic that wasn't going to stop: in a hurry (no wants, not
   resting, marked `hurried` when it appears), or with nothing it wanted on offer. One roll per lit good, once per car,
   within reading distance of the sign. Resters, the delivery truck, staff, hungry drivers, drivers we rang, and any car
   that has already stopped, left, been turned away or rolled are never rolled for. Drivers who were stopping anyway are
   untouched, wants in the same order. *Undo:* let resters whose rest area is full roll too.
3. **One rule for a pulled driver's wants:** the promoted thing first, then their other wants that are on offer now (a
   hurried driver gets a fresh set, so "Anything else?" can apply). Wants not on offer are dropped, as for anyone who
   stops. *Undo:* come for the promoted thing only.
4. **Promoted dishes: the extra hungry drivers come for them.** Of the hungry drivers the raised rate brings, the share
   that's extra (a tenth per lit dish, out of the whole) wants a lit promoted dish first, and goes to a counter that can
   feed it (the shortest line among those). *Undo:* raise the rate only, with everyone's wants drawn as before.
5. **The let-down:** a driver who came for a promoted thing and finds it gone (not on offer when they get out of the car,
   gone from the shelf before they pick it up or pay, or, for a dish, no plate and no means to make it at the front)
   leaves at once saying "Sign said firewood, mate", without looking for anything else. Closing never lets down someone
   already queueing: they're still served. It's counted in `today.let_down`, on the morning card as "3 drivers found the
   sign's firewood and garden salads gone.", and not as giving up. Once a dish is ordered, step 2's rules hold. *Undo:*
   let them look for their other wants first, and only say the line if they find nothing.
6. **The morning card says what promotion brought in**, in two lines at most: "The sign brought in 5 drivers." (drivers
   it pulled or brought hungry, counted once each when they pay) and "The menu boards sold 3 garden salads." (meals
   added at the counter or ordered walking past; the doubled odds can't be told apart from an ordinary order, so they
   aren't counted). *Undo:* one combined line, or none.
7. **The sign's words** are each good's `on_sign` ("FIREWOOD", "KINDLING") and each dish's name ("GARDEN SALADS"), in
   capitals; the line spoken is the same in lower case. *Undo:* add a short `on_sign` to long dishes ("PUMPKIN WRAPS").
8. **Dim, not hidden, and Y says why:** an unlit promoted line is drawn in a faded ink close to the board's colour, and
   an unlit board's picture faded. Y's tile gives one reason: "Dim: out of that", "Dim: no till sells it now" or "Dim:
   we're closed". *Undo:* leave unlit lines off the sign.
9. **A promoted thing that no till sells any more stays on the sign, dim,** until someone takes it off. *Undo:* take it
   off automatically when the last till stops selling it.
10. **The sign's list belongs to the place, not the sign build** (`state.promotes`), so taking the sign down and putting
    it back keeps it. With no finished sign nobody is pulled. *Undo:* keep the list on the sign build.
11. **Each line says who put it up** ("Up by Sam" on its Y tile), kept in `state.promoted_by`. Promoting what's already up
    doesn't change the name. No news line goes to the crew; the sign and the tile show it. *Undo:* drop the names, or
    one news line per person when Y closes, as tills have.
12. **New menu boards start blank.** Old saves' boards get the first dish on their till's list once, when the save is
    first opened (behind `state.board_meals`), and keep it after. *Undo:* give a new board the first dish its till sells
    when it's finished.
13. **The board's till** is the finished counter or bell whose front is nearest the board's middle, within 4 tiles, the
    lower id on a tie (today's `OldShops._counter_for`, which broke ties the other way). A board by no counter or bell
    shows nothing, and Y has no row for it. *Undo:* the old tie-break.
14. **A board shows its meal only while its till sells it.** Picking a meal sets it for good: taken off the list, the
    board goes blank and comes back with it. *Undo:* clear the pick when the meal comes off the list.
15. **The board's row is last on its till's card,** after the Sells tiles and + Add's grid, with one row per board ("Menu
    board 1", "Menu board 2" when there are two), icon buttons for the meals the till sells and None. *Undo:* put the row
    under the title, before Sells.
16. **The board pulls only while lit.** A board whose meal has nothing to hand still shows it, dim, and doesn't double the
    odds, add, or tempt. *Undo:* double the odds whenever it shows a meal.
17. **The add-on is only at the board's own till**, rolled once when the goods are handed over, only if the meal can be
    fed there now (a plate in hand behind it counts) and the cap has room. The buyer says "Throw in the garden salad
    too". Once rolled, that till's boards don't roll again for them walking out. *Undo:* any till that sells the meal,
    with a board anywhere in its zone.
18. **The walk-by:** within 3 tiles of a lit board's middle, checked once a second, one roll per board per visit, for
    resters and goods buyers who've really paid, while walking back to the car or to a seat. Not while sitting, eating or
    in a line, and never someone sent home unserved. They say "That garden salad looks the go". *Undo:* 2 or 4 tiles, or
    sitting near it counts.
19. **Promoted things can be changed any time** in Y, as the spec says until the Last Table is built. *Undo:* none needed
    now; the Last Table step revisits it.
20. **New words:** "On the sign", "+ Promote", "Nothing on it yet. Pick up to three things for sale.", "Nothing's for sale
    yet.", "Take %s off the sign", "Up by %s", "Dim: out of that", "Dim: no till sells it now", "Dim: we're closed", "No
    counter, bell or box sells that.", "The sign has room for three.", "Throw in the %s too", "That %s looks the go",
    "Menu board", "Menu board %d", "None", "Shows nothing: pick a meal sold here", "That isn't on the list there.",
    "Stand it by a counter or bell first.", "Click to choose its meal", "%d %s found the sign's %s gone.", "The sign
    brought in %d %s.", "The menu boards sold %s.", and the two `about` lines. *Undo:* reword any of them.

## For the owner, and out of scope

These came from the reviews and are the owner's to decide; nothing here is built in step 3.

- **Picking the three things is nearly solved: dear goods beat dishes** (player review). Every good pulls at the same 1
  in 12 and slots and let-downs cost nothing, so price × stock decides. At dusk, solo, three lit goods bring about 1.9
  drivers an hour, each buying 2–6 of the good plus fresh wants, **about $30 an hour**. Three lit dishes bring about 0.9
  at $8–20, **about $7–18 an hour**, and between meals a dish adds 0.08 drivers an hour, nearly nothing. With six of us
  both grow about ×3, so the gap stays, and the cook's dish loses its slot to the grower's goods. Task 6 prints what a
  pull earns for each good. *Options:* weight each good's pull by how often drivers want it, so cheap staples compete;
  let a lit dish pull passing drivers at meal times as goods do; or accept it.
- **An added meal's ring "as it was" can run out on a buyer who has already paid** (player review). A buyer at 20% of
  the ring adds a salad, the solo player walks to the fridge, the ring runs out, and the morning card counts a give-up
  from someone who paid for their goods. *Options:* top up the ring for an added meal, or don't count it as giving up.
- **Step 3 widens Take orders only's lead** (player review). The add-on there goes on the Orders list and doesn't hold
  the front, and promoted dishes stay lit there longer (on Make it, now only with staff to make it). This sits on step
  2's open item about Take orders only rather than adding a new one.
- **Repainting only at the Last Table** (game plan Part 2) waits for the Last Table. Promotions change any time until
  then, as the spec says.
- **The board at lunch adds about a tenth, not a fifth.** The fifth is at dusk, solo (Task 6). With more of us the hungry
  rate grows with `more_hands()` and the board's share shrinks. Three lit dishes and the board together are 1.58× at
  dusk, which may meet the hungry cap (4 solo), so dishes may add less than the sums say.
- **For playtest** (player review): a good near Keep back may flicker lit and dim each second as drivers pick it up
  (ready fix: dim at once, light again after 10 s); one let-down line heard ten times a night may go stale (add two more,
  as `GIVES_UP` has).
- **Promotion doesn't grow with the crew** for goods, as goods drivers don't (step 1a: each buys more instead); a promoted
  dish's tenth grows with the hungry rate.
- **A let-down costs nothing but the line and the count.** When regulars and reputation arrive, should broken promises
  cost a little goodwill (game plan: "Broken promises cost you something")?
- **The Usual and regulars** don't interact with the board or the sign yet.
- **The sign's existing per-frame costs** (`_sign_ahead` and `_open_counters` look through every build for each deciding
  car, and `_can_decide` calls `Parking.usable`) aren't touched here; the new per-car check avoids them all. Worth
  caching after this step, with a measurement.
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
  - Old saves: boards' first dish, no promoted things, no names: Tasks 1 and 4. Late joiners: Task 4 (`test_session.gd`).
  - Seen in the game, the changelog and the calls: Task 9.
- **Each Review Focus line has its test** in the task that owns the code: 1 in Task 2, 2 in Task 1, 3 in Task 4, 4 and
  5 in Task 5. Each review finding fixed has its test too (see "Review changes").
- **Names line up across tasks:**
  - State: `promotes` (Array), `promoted_by` (`{item: name}`), `promo_lit` (`{things: Array, dim: {item: reason},
    boards: {id: {meal, till, lit}}}`), `board_meals` (bool), a board's `meal` (String), `today.let_down` (`{item: n}`),
    `today.sign_brought` (int), `today.boards_sold` (`{meal: n}`).
  - Changes: `promotes {list, by}`, `promo_lit {lit}`. Requests: `promote {what, is_on}`, `board_meal {id, dish}`.
  - `Promotion`: `can_promote`, `tidy`, `tidy_by`, `promotable`, `sign_words`, `said_words`, `one_words`, `to_hand`,
    `on_offer_at`, `dish_on_offer`, `lit`, `lit_things`, `lit_goods`, `lit_dishes`, `dim_words`, `pulls`, `forget`,
    `work_outs`, `sign_at`, `sign_share`, `hungry_more`, `came_for_share`, `till_by`, `boards`, `boards_of`, `till_of`,
    `meals_at`, `board_meal`, `lit_meals_at`, `pick_dish`.
  - `Staff`: `could_make_now`.
  - `Traffic`: `work_out_lit`, `offers_at`, `_may_read_sign`, `_sign_pull`, `_paid`, `_let_down`, `_out_words`,
    `hungry_rate`, `can_feed`, `_plate_near`, `adds_meal`, `_to_meal`, `_tempt_walkers`, `_hungry_parked`,
    `has_hungry_room`; rolls `sign_roll`, `came_for_roll`, `dish_roll`, `meal_roll`, `walk_roll`; car and shopper fields
    `hurried`, `read_sign`, `for_sign`, `counted`, `tempted`, `bought`, `passed`.
- **Timing tests:** `test_working_out_whats_lit_is_cheap` (Tasks 1 and 4, with existing caches warmed first) and
  `test_cars_reading_the_sign_are_quick` (Task 2, cars spread along `full_land`, beside today's baseline), both measured
  first with a stop-and-report bar. The walk-by and add-on run once a second or once a serve.
- **Words:** every new player-facing line is a constant in `Promotion`, `SignTab`, `TillCard`, `Main` or `MorningCard`;
  `test_no_word_says_they` checks them all (Task 7), and the spoken lines use "the %s", never "a %s".
- **Tests stay deterministic:** every roll has a test override; balance tests seed their dice. Existing test lands'
  boards have no `meal`, so they stay blank and change nothing in older tests.
- **Proportion:** nine tasks for a spec section of about 45 lines and six files' worth of change (the spec's estimate),
  plus Y, the drawing and the review fixes. Code blocks are tests and signatures; no function body is written out
  except the test helpers.

## Review changes

Two fresh reviewers read the first version (`.superpowers/sdd/3-plan/builder-review.md` and `player-review.md`). Each
claim was checked against the code before acting.

- **C1 (a car that has decided reads the sign again):** confirmed (`_leave`, `_rejoin` and `_give_up_its_space` set
  `passes`; `_think_about_resting` sets `rests = false`; a turned-away diner has `hungry = []`). Fixed with `hurried`, set
  once in `add()` only for ordinary traffic (`kind` argument `""`), so `add_hungry`, staff, trucks and the ambulance are
  never hurried, and erased on reading, pulling in or passing. Tests: `test_only_hurried_traffic_is_marked` and the four
  `..._isnt_rolled_for` / `..._doesnt_read_it_again` tests (Task 2).
- **I1 (`_can_decide` calls `Parking.usable` in the middle band):** confirmed (traffic.gd 1514–1521). `_may_read_sign`
  checks the distance to the cached sign x first and never calls `_can_decide`; the timing test spreads cars along
  `full_land` and records today's chain as a baseline (Task 2).
- **I2 (walk-by eligibility leaks):** confirmed. `bought` is set only by `_paid` (a real sale); the add-on marks
  `passed` for its till's boards. Tests: `test_someone_sent_home_unserved_isnt_tempted` and the `passed` check in
  `test_no_add_on_on_a_miss_or_with_nothing_to_hand` (Task 5).
- **I3 (closing lets down diners already queueing):** confirmed (`on_offer_at` is false while closed). `can_feed` now
  looks only at the plate or the means to make it. Test: `test_closing_lets_down_nobody_already_queueing` (Task 3).
- **I4 (a diner sent to an empty counter):** confirmed (`_open_counters` lists cold dishes whatever the fridge holds).
  Counters are narrowed by `can_feed` before the shortest-line pick. Test: `test_a_diner_the_sign_brought_goes_where_it_is`
  (Task 3).
- **I5 (the cold bar times the Zones index):** agreed. Existing caches are warmed first; the index rebuild is printed on
  its own; Promotion's caches are dropped with `Promotion.forget()` for the cold pass. No bar was loosened (Task 1).
- **I6 (the miss path is ambiguous):** confirmed (`vehicle.wants = []` comes before any fallback). One rule,
  `_sign_pull(vehicle, wanted, is_sold)`, serves both paths, with the lit goods filtered fresh. **Ruling** on the old
  test's expectation: unoffered wants are dropped, as for anyone who stops, so the test now expects `["wood"]`.
- **Minors taken:** `hold()` then `behind()` before serving; the cap test's cars at `-BEYOND`; the Take orders only test
  sets `for_sign`; `NOTHING_LIT` duplicated and `_lit_goods` set on every call; `Promotion.work_outs` counts calls;
  `_out_words` compares `item == for_sign`; `TAKE_OFF` uses the thing's name; `MorningCard` reads with `get` defaults;
  the longest sign line is a Task 9 shot; Task 6 says plainly which tests are arithmetic and drops the dice check that
  couldn't fail; Task 6 prints what a pull earns for each good. Noted, not changed: `promo_lit` grows with boards (eight
  are under 600 bytes).
- **Player 1 (one dim reason for three cases):** fixed: three reasons in `promo_lit.dim`, shown on the tile, using step
  2's "Out of that" (Tasks 1 and 7).
- **Player 2 (the card only counts failures):** fixed: `today.sign_brought` and `today.boards_sold`, two lines at most
  (Tasks 2 and 5).
- **Player 3 (tempted drivers say nothing):** fixed: "Throw in the %s too" and "That %s looks the go". **Ruling** on the
  suggested "Go on, a garden salad too": "a %s" fails the words test (no article before a name), so both lines use "the".
- **Player 4 (Make it lights with nobody to make it):** confirmed (hot dishes have no recipe, so staff never fry). Make
  it lights only with `Staff.could_make_now`, built from step 2's rules. Test:
  `test_make_it_lights_only_with_staff_to_make_it` (Task 1).
- **Player 5 (no names):** fixed: `state.promoted_by` and "Up by Sam", tidied for old saves, in the welcome for joiners.
  Test: `test_each_line_says_who_put_it_up` (Task 1), and the fit test with a long name (Task 7).
- **Player "for the owner" items:** the three the coordinator named are in "For the owner", with the reviewer's numbers;
  the playtest notes are there too.
