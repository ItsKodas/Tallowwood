# Business Management Step 2 (Restaurant Service) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Counters and bells can Take orders only. The customer orders at the till without paying and goes to sit or
stand. The order goes on a shared Orders list (Ready, Make it, Out of it, or who's bringing it). Someone carries the
plate over, and the customer pays, with a $1 tip at a seat. Anyone can say a dish has run out, and staff do all of it by
themselves.

**Architecture:** One question that each dish already answers on the hot food branch, `Dishes.plates_in` and
`Dishes.made_at`, drives everything. A pure rule, `MealOrders.work_out`, gives each order its state from the plate
storage near the order's till and the stations of the dish's `made_at` kind, with no station-specific code. Orders live
in a new saved field, `state.meal_orders` (`{customer id: order}`). Only the host changes it, through a new `Service`
beside `Kitchen`. Service works states out again at most once a second after something changed, and every 2 s anyway.
Each order remembers its till's middle and kind, so it outlives the till and the till's zone. Traffic gains "waiting for
food" (seated or standing, with the ring). Staff gain taking, telling, carrying and making. The view draws the list
bottom left, tags over plates and stations, and F on a waiting customer.

**Tech Stack:** Godot 4.8, GDScript. Tests: the project's own runner, `tests/run.gd`, `func test_x(t):` with `t.eq` and
`t.ok`.

**Spec:** `docs/superpowers/specs/2026-12-19-business-management-design.md`, "Step 2: Restaurant service" (the binding
part), plus "For the builder", the step 1a and 1b calls and 1b's "For the owner to decide later". The hot food spec's "For
the Orders list" section (`git show claude/deeper-cooking:docs/superpowers/specs/2026-12-19-deeper-cooking-design.md`)
says what `plates_in` and `made_at` mean. Step 3 (promotion) is out of scope.

**Built on `claude/deeper-cooking` merged in.** The controller merges `claude/deeper-cooking` into this branch before
Task 1. That branch already contains main 96b590e (its merge 488067f), so the 1b merge notes are done there. Nothing here
builds on main alone. Its 8bc772f gives `Kitchen.fridges` and `Kitchen.cooks_from` an optional `near_table` (one
`Homestead.storage_for` look, shared); Task 8 uses it.

## Global Constraints

- All in-game words are pixel text (`Chunky`/`Brush` fonts, `PixelLabel`). Male/Female icons only. No "they", "them",
  "their" or "theirs" for a person in player-facing words. Every new line is a constant, and one test checks them all
  (Task 9).
- Test runs: from `game/`, `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/<file>.gd`. A
  gitignored `game/override.cfg` sets its own user folder, turns file logging off and sets no_focus. A list file (`@`)
  names whole files or `file#i/n` shards, never single tests.
- Builders run only the test files a change touches. **The full suite runs once, in Task 10, after the owner says yes**
  (the controller asks): `timeout 2400 godot_console --headless --path . -s tests/all.gd`. Known timing checks that fail
  under load (rerun them on their own before blaming the change): `test_car_parks` (two "quick"), `test_shapes` (listing
  quick), `test_stocking` (planning quick).
- Timing tests are named `..._is_quick`/`_are_quick`/`_is_cheap`/`_are_cheap` (so `--speed` finds them) or listed in the
  file's `const RUN_ALONE := [...]`. Best of five runs; the bar is twice the budget, as in 1b.
- Commit `.uid` files and keep files LF. Never bare `git stash`. Never push.
- Changelog lines go under `## Next version` in `game/CHANGELOG.md`.
- Figures, verbatim from the spec: patience while waiting for food is **150 seconds** (`MealOrders.WAITS`), longer at a
  good seat (planner: `+ Dishes.PATIENCE_SEAT`, 30); a **$1** tip (`MealOrders.TIP`) for someone served at their seat; at
  most **six** lines on the list, then "+3 more" (`MealOrders.MOST_LINES := 6`, `MORE := "+%d more"`). Queue patience is
  unchanged (90 s at the front, `Dishes.PATIENCE`).
- Words, verbatim from the spec: "Take and serve", "Take orders only", "Ready", "Make it", "Out of it", "%s's bringing
  it", "Inside", "Standing by the counter", "Make: %s", "Out of that", "No worries, another time". New words are listed in
  the tasks that add them and in Planner's calls.
- **The host owns everything:** `state.meal_orders` and each order's `state`, `plate`, `station` and `by`; the tickets'
  `order` and `out` flags; the Take orders only switch. Clients send requests (`till_orders`, `serve`, `bring`, `tell`)
  and draw from `state` and the traffic message. Staff claims live on walkers (`walker.order`), host only.
- **Sizes:** requests are tiny (`{id: int}` or `{id: int, takes_orders: bool}`), well under 2048 bytes, at the pace of
  key presses (under 30 a second). An order entry is about 220 bytes. Changes send one entry at a time
  (`{"do": "meal_order", "id", "order"}`), and only when it differs. The hungry-driver parking cap
  (`Dishes.MOST_PARKED * more_hands()`) keeps orders to about 4 solo and about 18 at ten players, so the list is a few KB
  in the welcome. Each waiting customer adds one ring (16 bytes) to the traffic message, well under its 16384 bytes;
  `Session.fitted_traffic` trims people, never rings. Markers and the list are drawn from `state` on each PC, so nothing
  new is sent for them.
- **Performance:** nothing new scans every build or person each step. `Service.step` does nothing while there are no
  orders and no till in its order-ticket set. When there are, `work_out` runs at most once a second, and only when
  `home.plan_marker` moved or `poke()` was called, plus every 2 s anyway (hot plates dry by the clock). `plan_marker`
  moves on every `set_build`, slot changes included, so on a busy land this means about once a second: the bar
  (4 ms warm with every order needing a station looked at, measured first in Task 2) is set for that. Plate stores, station candidates and each station's short list of nearby storage come from
  the `Zones` index (`storage_in`, a new `makers_in`). They're cached until `Zones.index` is rebuilt (any build placed,
  moved or taken down). Back-store storage (about 1,480 crates on `full_land`) is found through a grid of 16-tile
  squares built once per index, never by scanning all of it per station. Slots, and what a station reaches from its
  short list, are read fresh on every pass, so a newly filled fridge, a wall or a floor counts at once. Staff read `state.meal_orders` (about 18 entries at
  most). Making an order counts as the step's one slow look, under 1b's rule.
- **Where step 2 meets the hot food code** (both branches edit these; keep step 2's edits to the named functions):
  - `sim/staff.gd`: `_work` (an order branch before the `"fetching"` check), `_counter` (an order-ticket branch before
    `_plates_with`), `_take_plate` (the claim once the plate is in hand, keeping the hot food `warm`), `_prep` (an
    ordered dish first), `_needed` (tell, carry, make, before the restock), `is_free`, `_go_home`, `_release`, and the job
    change in `staff_set`. New functions go at the end. `_stock`, `wanted_dish`, `_plates_with`, `_put_back`,
    `_plate_back` and `plate_order` are **not** changed.
  - `sim/kitchen.gd`: `serve` (an order branch after the goods branch) and `take_plate` (one `service.took_plate` line at
    the end). Plates are read through `Kitchen.stores_for_counter`'s rule, `Kitchen.holds_plate` and
    `Kitchen.PLATES_FROM` as they are.
  - `sim/fryers.gd`: `_take` (one `service.took_plate` line where a player's plate goes into hands).
  - `rules/tills.gd`: only a new `takes_orders`. `dishes_kept`, `listed_here` and `sells` are not changed.
  - `rules/dishes.gd`: two new statics, `made_from` and `makers`. `ORDERS` is read, never changed.
  - `rules/zones.gd`: `_kind_of` and `index` gain a `makers` list. `is_kitchen` stays as the hot food branch has it.
- **The oven goes through the same question.** No code here names `"fryer"`, `"oven"` or `"microwave"`. Stations are
  found by `Dishes.made_at(dish)` through `Dishes.makers()`, and what a station needs by `Dishes.made_from(dish)` or
  `Dishes.takes(dish)`. When the hot food session adds an oven dish to `ORDERS` and `made_from`, it works here with no
  change. One test pins this (Task 2).
- Game windows: `--position 4640,90`, no keyboard focus; test saves set their own `Session.folder`. Never turn the
  camera. Close any Godot you start by its process id.

## Review Focus

1. **A waiting customer's seat is taken by one of us, or taken down.** They move to another seat or stand by the till.
   The order and its ring carry on, and the list's "where" changes. Test: `test_a_seat_taken_while_waiting_moves_them`
   (Task 4).
2. **The friend carrying the plate leaves, falls asleep, is knocked out, or the hot plate goes cold.** The claim ends and
   the order shows Ready or Make it again, so someone else can bring it. Tests:
   `test_a_claim_ends_when_the_carrier_cant_bring_it`, `test_a_cold_plate_cant_be_brought` (Task 5).
3. **The till is taken down, and its auto zone with it, or switched back to Take and serve, while orders wait.** The
   orders stay, are worked out around where the till stood, and are still carried. New customers are served as Take and
   serve. Tests: `test_orders_outlive_their_till_and_its_zone`, `test_switching_back_keeps_the_waiting_orders` (Task 3).
4. **The day ends, or a save is loaded, with orders waiting and plates claimed; a friend joins midway.** The list clears
   at day's end and on load, nothing stays claimed, and nothing errors. A joiner sees the same list. Tests:
   `test_orders_end_with_the_day_and_never_load` (Task 3), `test_a_joiner_sees_the_orders` (Task 3, `test_session.gd`).
5. **Two friends pick up plates of one dish for two orders, and one hands it to the other's customer.** Each pickup
   claims a different order. Whoever arrives first serves, and the other's claim moves to the next order. F on a customer
   who ordered something else is refused. Tests: `test_two_plates_claim_two_orders`,
   `test_whoever_gets_there_first_serves` (Task 5).

---

### Task 1: The Take orders only switch

**Files:**
- Modify: `game/rules/tills.gd` (new `takes_orders`)
- Modify: `game/sim/homestead.gd` (`_request`: `till_orders`; new `_till_orders` beside `_till_open`)
- Modify: `game/view/panels/business/till_card.gd` (a second row under the title row on counters and bells)
- Modify tests: `game/tests/test_business_panel.gd` (a new test; `test_every_tab_fits_the_smallest_window` checks the
  new row and line)
- Test: `game/tests/test_till_orders.gd` (new, `extends "res://tests/kitchen_land.gd"`)

**Interfaces:**
- Produces (`Tills`): `static func takes_orders(state: Dictionary, id: int) -> bool` gives
  `list_of(state, id).get("takes_orders", false)`, and false for an honesty box. A missing field means Take and serve,
  so old saves and `fresh()` need nothing.
- Produces (request): `till_orders {id: int, takes_orders: bool}`, from anyone, anywhere, as `till_open`.
  - Not a finished till: `Homestead.GONE`.
  - An honesty box or a wrong type: `Homestead.NONSENSE`.
  - Otherwise it **sets** the value: `_note_till_edit` first (so `till_news` names the till once on closing Y), then
    `set_build(id, {"till": list.merged({"takes_orders": v}, true)})`.
- Produces (`TillCard`):
  - `const TAKE_AND_SERVE := "Take and serve"`, `const TAKE_ORDERS := "Take orders only"`,
    `const PAYS_LATER := "Pay when the food arrives."`
  - `var order_buttons: Array`: `[take and serve, take orders only]` ChunkyButtons in a row under the title row, `[]` on
    an honesty box. The current one is `is_main`, and each asks `till_orders` with its own value.
  - `var pays_later: PixelLabel`: under the row, shown only while Take orders only is on; null on a box.
  - `is_old()` already compares the whole list, so a friend's switch redraws the card.

- [ ] **Step 1: Write the failing tests** in `tests/test_till_orders.gd`:

```gdscript
extends "res://tests/kitchen_land.gd"

# Each counter and bell takes orders only, or takes and serves as before.


func test_a_till_starts_on_take_and_serve(t):
	kitchen()
	t.eq(Tills.takes_orders(land.state, counter), false, "")
	t.ok(not Tills.fresh("counter").has("takes_orders"), "old lists and new ones read the same")


func test_the_switch_sets_a_value(t):
	kitchen()
	for i in 2:
		t.eq(land.request(SAM, "till_orders", {"id": counter, "takes_orders": true}), "", "set, not flipped")
	t.eq(Tills.takes_orders(land.state, counter), true, "")
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": false})
	t.eq(Tills.takes_orders(land.state, counter), false, "")


func test_only_counters_and_bells_take_orders(t):
	kitchen()
	var box := put(Tills.BOX, Vector2i(26, 9))
	t.eq(land.request(SAM, "till_orders", {"id": box, "takes_orders": true}), Homestead.NONSENSE, "")
	t.eq(land.request(SAM, "till_orders", {"id": table, "takes_orders": true}), Homestead.GONE, "")
	t.eq(land.request(SAM, "till_orders", {"id": counter, "takes_orders": 1}), Homestead.NONSENSE, "")


func test_switching_makes_one_line_on_closing_y(t):
	kitchen()
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": true})
	land.take_changes()
	land.request(SAM, "till_news", {"ids": [counter]})
	t.eq(land.take_changes().filter(func(c): return c.do == "till_changed").size(), 1, "")


func test_it_is_saved(t):
	kitchen()
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": true})
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	t.eq(Tills.takes_orders(land.state, counter), true, "")
```

  In `tests/test_business_panel.gd`, after `test_the_open_switch_sets_a_value`:

```gdscript
func test_the_take_orders_switch_sets_a_value(t):
	in_session()
	var panel: BusinessPanel = await shown(BusinessPanel.new(BusinessPanel.COUNTERS, a_cafe()))
	var card: TillCard = panel.card_of(counter_id)
	t.eq(card.order_buttons.map(func(b): return b.parts[0].words), ["Take and serve", "Take orders only"], "")
	t.eq([card.order_buttons.map(func(b): return b.is_main), card.pays_later.visible], [[true, false], false], "")
	card.order_buttons[1].pressed.emit()
	t.eq(Tills.takes_orders(land.state, counter_id), true, "")
	await frames()
	card = panel.card_of(counter_id)
	t.eq([card.order_buttons.map(func(b): return b.is_main), card.pays_later.visible], [[false, true], true], "redrawn")
	t.eq(card.pays_later.text, "Pay when the food arrives.", "")
	t.eq(panel.card_of(box_id).order_buttons, [], "a box takes no orders")
	panel.free()
	leave_session()
```

  `test_every_tab_fits_the_smallest_window` switches the counter to Take orders only first, then also checks that every
  `order_buttons` button and `pays_later` is whole and inside the card.
- [ ] **Step 2: Run them and watch them fail.**
  `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_till_orders.gd`.
  Expected: FAIL (`Tills.takes_orders` not found).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_business_panel`, `test_tills` and `test_till_selling`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Restaurant: a Take orders only switch on each counter and bell"`, with the files
  above and the new test's `.uid`.

---

### Task 2: Where each dish's plates are, and which station makes it

**Files:**
- Modify: `game/rules/dishes.gd` (new statics `made_from` and `makers`, after `fried_from`)
- Modify: `game/rules/zones.gd` (`_kind_of` gives `"maker"`; `index` keeps a `makers` list; new `makers_in`)
- Create: `game/rules/meal_orders.gd` (`class_name MealOrders`)
- Test: `game/tests/test_meal_orders.gd` (new, `extends "res://tests/stocking_land.gd"`)

**Interfaces:**
- Produces (`Dishes`):
  - `static func made_from(dish: String) -> Dictionary`: what one go at its station takes. That is a recipe's `takes`;
    `{fried_from: 1}` for a dish with `fried_from` (the fryer takes 1 to 4); `{}` for anything else. The hot food session
    extends it for the oven. Once that session's routes exist, it should read a route's last step instead.
  - `static func makers() -> Array`: every `made_at` named in `ORDERS`, once each, in `ORDERS` order, kept in a static
    var filled on first use. Today that is `["prep_table", "fryer"]`.
- Produces (`Zones`):
  - `_kind_of(what)` gives `"maker"` for a `what` in `Dishes.makers()` that has no kind of its own (the prep table keeps
    `"prep_table"`).
  - `index` gains `makers: []` per zone, holding prep tables and makers.
  - `static func makers_in(state: Dictionary, zone: int) -> Array` gives the finished ones, lowest id first.
- Produces (`MealOrders`, all static; its only state is caches, all dropped together when `Zones.index` is rebuilt):
  - Constants: `const READY := "ready"`, `const MAKE := "make"`, `const OUT := "out"`, `const WAITS := 150.0`,
    `const TIP := 1`, `const MOST_LINES := 6`
  - An order's anchor is its till while the till stands; otherwise its `at` (the till's middle, kept in the order) and
    `zone` (used only while `state.zones` still has it). Auto zones go when their last till does (`Zoning._clear`), so
    nothing may rely on the zone alone.
  - `static func in_order(orders: Dictionary) -> Array`: the customer ids, oldest first (by each order's `n`).
  - `static func stores_of(state: Dictionary, order: Dictionary) -> Array`: where the order's plates are fetched from,
    as `Kitchen.stores_for_counter` picks them for its till, nearest the anchor first.
    - Candidates come from `Zones.storage_in(state, zone)` and the back store near the anchor (`back_near`), never every
      build.
    - They are filtered by kind (`Kitchen.PLATES_FROM`) and by distance (`Staff.LOOKS_WITHIN` for back store).
    - There is **no `slots` filter** here; slots are checked when counting.
    - With the till gone: the back store and zone-less stores of those kinds within `LOOKS_WITHIN` of `at`, plus
      `order.zone`'s while that zone exists.
    - Cached per `[till, zone, at]` until `Zones.index(state)` is a new dictionary.
  - `static func makers_for(state: Dictionary, order: Dictionary, dish: String) -> Array`: finished builds whose `what` is
    `Dishes.made_at(dish)`, nearest the anchor first.
    - First those in `makers_in(state, zone)` (a prep table by `Zones.kitchen_zone`) while the zone exists.
    - Then those in `makers_in(state, 0)` within `Staff.LOOKS_WITHIN` of the anchor (a short list; no grid needed).
    - `[]` for a dish with no `made_at`. Cached with `stores_of`.
  - `static func can_make_at(state: Dictionary, station: int, dish: String) -> bool`: what the station cooks from holds
    all of `Dishes.made_from(dish)`, or all of `Dishes.takes(dish)` (raw makings for a whole batch, such as potatoes for
    chips).
    - The reach is `Kitchen.cooks_from(state, build, near_station(state, station))`, about 150 to 200 ids outdoors on
      `full_land`, not about 1,500.
    - It is read fresh on each pass from that list (walls, floors and slots all change it).
    - **Counted once per zone where stations share one** (planner's call): stations of one kind in one zone, all in the
      same building or all outdoors, share one reach per pass, the lowest id's. A per-call memo keyed
      `[zone, building or outdoors, kind]` holds it. Elsewhere (back store, or a zone with no till), each station has its
      own.
  - `static func near_station(state: Dictionary, station: int) -> Array`: every storage id the station could cook from,
    with **no `slots` filter**, using the game's own two reaches (`Homestead.storage_for`'s):
    - **`Homestead.USES_STORAGE_WITHIN` (16 tiles) outdoors, `Homestead.USES_INDOORS_WITHIN` (30) inside a building.**
      Which one is chosen by whether the station's cell is in a building (`Roofs.building`, as `storage_for` does through
      `_buildings_in`).
    - The list is `Zones.storage_in` of the station's zone within `Kitchen.COOKS_WITHIN` of its middle, plus
      `back_near(state, middle, that reach)`.
    - Cached per station until `Zones.index(state)` is a new dictionary, and also dropped when `state.floors` or
      `state.walls` is no longer the same dictionary (a building made or broken changes the reach). A new fridge joins
      the index when it's put down, so it's in the list before its first fill.
  - `static func back_near(state: Dictionary, spot: Vector2, within: float) -> Array`: back-store storage
    (`Zones.storage_in(state, 0)`) within `within` of `spot`.
    - It reads a `{Vector2i(cell / 16): [ids]}` grid built once per index (one pass over the back store), and only the
      squares the circle touches.
  - `static func plates_of(state: Dictionary, store: int, dish: String) -> int`: `0` unless the store is finished, has
    slots and its `what` is in `Dishes.plates_in(dish)`. A hotbox counts `Hot.hot_count`; anything else `Bag.count`.
  - `static func work_out(state: Dictionary, orders: Dictionary, tickets := {}) -> Dictionary`:
    - It gives `{"orders": {id: {"state", "plate", "station"}}, "tickets": {till: state}}`.
    - It keeps **one `{store: plates left}` per dish for the whole call** and goes through every order oldest first,
      across all tills. So two tills sharing one fridge never both see its last plate.
    - Orders with `by != ""` are skipped (their plate is in someone's hands).
    - For each order: **Ready**, with `plate` the nearest store still holding one; else **Make it**, with `station` the
      first of `makers_for` that `can_make_at`; else **Out of it**. `plate` and `station` are 0 when not used.
    - `tickets` is `{till: dish}` for order tickets at the front. They go after every order, as if ordered last.
  - Words:
    - `const ORDERS := "Orders"`, `const MORE := "+%d more"`
    - `const STATE_WORDS := {READY: "Ready", MAKE: "Make it", OUT: "Out of it"}`, `const BRINGING := "%s's bringing it"`
    - `const INSIDE := "Inside"`, `const STANDING := "Standing by the %s"`, `const BY := "%s by the %s"`,
      `const OUTSIDE := "%s outside"`
    - `const MAKE_TAG := "Make: %s"`, `const OUT_OF_THAT := "Out of that"`, `const WRONG_DISH := "Wrong dish."`,
      `const NO_WORRIES := "No worries, another time"`
    - `const SEAT_WORDS := {"picnic_table": "Table", "bench": "Bench", "log_bench": "Log bench", "stump": "Stump"}`
      (anything else is "Seat")
    - `const NEAR_WORDS := {"campfire": "fire", "lantern": "lantern", "string_lights": "lights", "planter": "planter",
      "birdbath": "birdbath", "pond": "pond", "bbq": "barbecue", "flowers": "flowers", "shade": "trees"}`
  - `static func dish_words(dish: String) -> String`: `Things.ITEMS[dish].one` with its first letter capitalised
    ("Garden salad", "Bag of hot chips").
  - `static func where_words(state: Dictionary, seat: Dictionary, kind: String) -> String`:
    - No seat: `STANDING % Tills.kind_word(kind)` ("Standing by the counter", "... bell").
    - A seat on a floor (`not Rest.is_outdoors`): `INSIDE`.
    - Outside: `BY % [seat word, NEAR_WORDS of the first of Rest.around(state, seat.at, state.hour)]`, or
      `OUTSIDE % seat word` when nothing's around.

- [ ] **Step 0: Measure first.** Before anything else in this task:
  - Build `back_near` (with its grid), `near_station` and a bare `can_make_at` over them.
  - Write `test_working_out_orders_is_cheap` and `test_a_station_list_holds_only_what_it_reaches` as below, with a
    stand-in `work_out` that just looks at the eight prep tables (one `cooks_from` each, sharing per zone as above).
  - Run them on the full land and **record in the task's report**: the warm and cold times, the list sizes per table
    (smallest, largest), and the time of one `cooks_from`.
  - The bars are 4 ms warm and 4 ms cold. **If a warm pass measures over 4 ms, stop and report to the controller** with
    the timing and which part costs: the list reads, `cooks_from`'s `_far_from_each`, `storage_for`'s `_buildings_in`, or
    the counting. **Never loosen the bar.**
  - Otherwise carry on; the stand-in becomes the real `work_out` in Step 3.
- [ ] **Step 1: Write the failing tests** in `tests/test_meal_orders.gd`:

```gdscript
extends "res://tests/stocking_land.gd"

# The one question each dish answers: where its ready plates are, and which station makes it.


func an_order(dish: String, n: int, by := "", till := 0) -> Dictionary:
	var id := till if till != 0 else counter
	return {"dish": dish, "till": id, "kind": land.state.builds[id].what, "at": Plot.middle_of(land.state.builds[id]),
		"zone": Zones.zone_of(land.state, id), "n": n, "where": "", "seated": false, "state": "", "by": by, "plate": 0, "station": 0}


func states(orders: Dictionary) -> Dictionary:
	var out := {}
	var worked: Dictionary = MealOrders.work_out(land.state, orders).orders
	for id in worked:
		out[id] = [worked[id].state, worked[id].plate, worked[id].station]
	return out


func test_every_dish_answers_the_question(t):
	for dish in Dishes.ALL:
		t.ok(Dishes.made_at(dish) in Dishes.makers(), dish)
	t.eq(Dishes.made_from("garden_salad"), Dishes.RECIPES.garden_salad.takes, "")
	t.eq([Dishes.made_from("hot_chips"), Dishes.made_from("chicken_wings")], [{"cut_chips": 1}, {"wings": 1}], "")
	t.eq(Dishes.made_from("wood"), {}, "")


func test_ready_when_a_plate_is_in_the_fridge(t):
	shop()
	fill(fridge, {"garden_salad": 1})
	t.eq(states({7: an_order("garden_salad", 1)}), {7: [MealOrders.READY, fridge, 0]}, "")


func test_an_earlier_order_has_the_plate(t):
	shop()
	fill(fridge, {"garden_salad": 1})
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 1})
	var got := states({9: an_order("garden_salad", 2), 7: an_order("garden_salad", 1)})
	t.eq(got, {7: [MealOrders.READY, fridge, 0], 9: [MealOrders.MAKE, 0, table]}, "the oldest has it, whatever the key order")
	t.eq(states({7: an_order("garden_salad", 1, "Sam"), 9: an_order("garden_salad", 2)}), {9: [MealOrders.READY, fridge, 0]},
		"one being brought takes no plate from the fridge")


# Builder review I1: one fridge, one salad, an order at the counter and an older one at a bell beside it.
func test_two_tills_never_share_one_plate(t):
	shop()
	var bell := put("bell", Vector2i(25, 8))
	assert(Zones.zone_of(land.state, bell) == zone, "move the bell into the zone")
	fill(fridge, {"garden_salad": 1})
	var got := states({7: an_order("garden_salad", 2), 8: an_order("garden_salad", 1, "", bell)})
	t.eq([got[8][0], got[7][0]], [MealOrders.READY, MealOrders.OUT], "")


func test_make_it_only_with_what_it_takes(t):
	shop()
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 1})
	t.eq(states({7: an_order("garden_salad", 1)}), {7: [MealOrders.MAKE, 0, table]}, "")
	fill(crate_in, {"lettuces": 1})
	give(SAM, {"tomatoes": 5, "radishes": 5})
	t.eq(states({7: an_order("garden_salad", 1)}), {7: [MealOrders.OUT, 0, 0]}, "what's in our bags doesn't count")


# Builder review I3: a fridge put down after the index was built gets its slots on its first fill, and counts at once.
func test_a_new_fridge_counts_once_filled(t):
	shop()
	var order := an_order("garden_salad", 1)
	t.eq(states({7: order})[7][0], MealOrders.OUT, "")
	var second := put("fridge", Vector2i(21, 10))
	states({7: order})
	fill(second, {"garden_salad": 1})
	t.eq(states({7: order}), {7: [MealOrders.READY, second, 0]}, "")


func test_a_hot_dish_reads_the_same_question(t):
	shop()
	var hotbox := put("hotbox", Vector2i(22, 10))
	var fryer := put("fryer", Vector2i(21, 11))
	assert(Zones.zone_of(land.state, hotbox) == zone and Zones.zone_of(land.state, fryer) == zone, "move them into the zone")
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.OUT, 0, 0]}, "nothing to fry")
	fill(fridge, {"cut_chips": 4})
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.MAKE, 0, fryer]}, "cut chips by the fryer")
	fill(fridge, {})
	fill(crate_in, {"potatoes": 4})
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.MAKE, 0, fryer]}, "or potatoes for a batch")
	# A hot stack, as test_hotbox's chips(count, hot) makes one, still hot by Ages.now; then one that has dried.
	land.set_build(hotbox, {"slots": [{"item": "hot_chips", "count": 1, "day": Ages.today, "hot": Ages.now + 5.0}] + Bag.empty(7)})
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.READY, hotbox, 0]}, "")
	land.set_build(hotbox, {"slots": [{"item": "hot_chips", "count": 1, "day": Ages.today, "hot": Ages.now - 1.0}] + Bag.empty(7)})
	t.eq(states({7: an_order("hot_chips", 1)})[7][0], MealOrders.MAKE, "a dried one isn't Ready")


# Player review 3: with nothing that fries in reach, a fried dish is Out of it, makings or not.
func test_a_fried_dish_with_no_fryer_is_out_of_it(t):
	shop()
	var hotbox := put("hotbox", Vector2i(22, 10))
	assert(Zones.zone_of(land.state, hotbox) == zone)
	fill(fridge, {"cut_chips": 4})
	fill(crate_in, {"potatoes": 4})
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.OUT, 0, 0]}, "")
	var far := put("fryer", Vector2i(60, 30))
	assert(Zones.zone_of(land.state, far) == 0)
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.OUT, 0, 0]}, "one out of reach doesn't count")


# No code names a station: any dish made at any station goes through the same question.
func test_any_station_works_through_made_at(t):
	var code := FileAccess.get_file_as_string("res://rules/meal_orders.gd") + FileAccess.get_file_as_string("res://sim/service.gd")
	for station in ["\"fryer\"", "\"oven\"", "\"microwave\""]:
		t.ok(not code.contains(station), station)


# Builder review C1: kitchen() makes an auto zone, which goes with its last till.
func test_the_till_and_its_zone_gone_go_by_where_it_stood(t):
	shop()
	fill(fridge, {"garden_salad": 1})
	var order := an_order("garden_salad", 1)
	land.request(SAM, "take_down", {"id": counter})
	t.eq(land.state.zones.has(zone), false, "the auto zone went with it")
	t.eq(states({7: order}), {7: [MealOrders.READY, fridge, 0]}, "the fridge by where it stood")
	fill(fridge, {})
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 1})
	t.eq(states({7: order}), {7: [MealOrders.MAKE, 0, table]}, "and the table there")


func test_a_painted_zone_outlives_its_till(t):
	shop()
	land.state.zones[zone].is_painted = true
	fill(fridge, {"garden_salad": 1})
	var order := an_order("garden_salad", 1)
	land.request(SAM, "take_down", {"id": counter})
	t.eq(land.state.zones.has(zone), true, "")
	t.eq(states({7: order}), {7: [MealOrders.READY, fridge, 0]}, "")


func test_where_words(t):
	shop()
	t.eq(MealOrders.where_words(land.state, {}, "counter"), "Standing by the counter", "")
	t.eq(MealOrders.where_words(land.state, {}, "bell"), "Standing by the bell", "")
	var bench := put("picnic_table", Vector2i(27, 12))
	var seat: Dictionary = Rest.seats(land.state).filter(func(s): return s.id == bench)[0]
	t.eq(MealOrders.where_words(land.state, seat, "counter"), "Table outside", "")
	put("campfire", Vector2i(27, 15))
	t.eq(MealOrders.where_words(land.state, seat, "counter"), "Table by the fire", "")
	t.eq(MealOrders.dish_words("garden_salad"), "Garden salad", "")


# Sixteen orders at eight tills, none with a plate, so all eight prep tables are looked at on every call: the worst case.
# The bars are 4 ms warm (eight cooks_from looks over each table's list, about 0.3 to 0.4 ms each outdoors, plus slot
# counts) and 4 ms cold (just after builds changed: the back-store grid and the lists are built again from the zones
# index, which other code rebuilds anyway, so it is built before timing). Never loosen them: see Step 1.
func test_working_out_orders_is_cheap(t):
	full_land()
	var orders := {}
	var n := 0
	for spot in Dishes.serving_spots(land.state):
		for dish in ["pumpkin_wrap", "fruit_cup"]:
			n += 1
			orders[n] = {"dish": dish, "till": spot, "kind": land.state.builds[spot].what, "at": Plot.middle_of(land.state.builds[spot]),
				"zone": Zones.zone_of(land.state, spot), "n": n, "where": "", "seated": false, "state": "", "by": "", "plate": 0, "station": 0}
	var warm := 1 << 30
	var cold := 1 << 30
	for i in 5:
		Zones.builds_changed()
		Zones.index(land.state)
		var began := Time.get_ticks_usec()
		MealOrders.work_out(land.state, orders)
		cold = mini(cold, Time.get_ticks_usec() - began)
		began = Time.get_ticks_usec()
		var worked: Dictionary = MealOrders.work_out(land.state, orders)
		warm = mini(warm, Time.get_ticks_usec() - began)
		t.ok(worked.orders.values().all(func(one): return one.state != MealOrders.READY), "nothing Ready: every table is looked at")
	print("  working out took %d us warm, %d us cold (bars 4 ms each)" % [warm, cold])
	t.ok(warm < 4000, "warm under 4 ms: %d us" % warm)
	t.ok(cold < 4000, "cold under 4 ms: %d us" % cold)


# Each list holds only storage the station could reach: its zone's within COOKS_WITHIN, the back store's within 16 tiles
# outdoors or 30 inside, and nothing else.
func test_a_station_list_holds_only_what_it_reaches(t):
	full_land()
	for spot in Dishes.serving_spots(land.state):
		for table in Zones.prep_tables_in(land.state, Zones.zone_of(land.state, spot)):
			var build: Dictionary = land.state.builds[table]
			var middle := Plot.middle_of(build)
			var reach := Homestead.USES_INDOORS_WITHIN if not Roofs.building(land.state, Vector2i(middle.floor())).is_empty() else Homestead.USES_STORAGE_WITHIN
			for id in MealOrders.near_station(land.state, table):
				var zone := Zones.zone_of(land.state, id)
				var far := Plot.middle_of(land.state.builds[id]).distance_to(middle)
				t.ok(Zones.is_storage(land.state.builds[id]), "%d: storage" % id)
				t.ok(zone == Zones.zone_of(land.state, table) and far <= Kitchen.COOKS_WITHIN or zone == 0 and Plot.far_from(middle, Plot.area(land.state.builds[id])) <= reach,
					"%d near %d: within reach" % [id, table])
```

  Adjust the hotbox, fryer and bell cells if `Zones.growth` puts them outside the shop's zone; the asserts say so.
- [ ] **Step 2: Run them and watch them fail.**
  `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_meal_orders.gd`.
  Expected: FAIL (`Dishes.made_from` not found).
- [ ] **Step 3: Implement** the interfaces above. Every cache is dropped together when
  `not is_same(cached_index, Zones.index(state))`. `work_out` counts each store's plates once per call per dish, and
  answers `can_make_at` once per `[station, dish]`.
- [ ] **Step 4: Run the tests**, then `test_zones_kitchen`, `test_zones_land`, `test_fryer` and `test_hotbox`.
  Expected: PASS.
- [ ] **Step 5: Commit.**
  `git commit -m "Restaurant: each order is Ready, Make it or Out of it, from where its plates are and what makes it"`.

---

### Task 3: Taking an order

**Files:**
- Create: `game/sim/service.gd` (`class_name Service`: the orders, on the host)
- Modify: `game/sim/homestead.gd`
  - `var service: Service`, made in `_init` after `kitchen`; `tick` calls `service.step` after `staff.step`.
  - `apply` handles `meal_order` and `meal_orders`.
  - `_init` sets `state.meal_orders = {}` beside `state.prepping = {}` ("Nor do customers").
  - `end_day` calls `service.end_of_day()` after `traffic.clear()`.
- Modify: `game/sim/kitchen.gd` (`serve`: an order ticket goes to `service.at_till`)
- Modify: `game/sim/traffic.gd`
  - `_think_about_eating` keeps `vehicle.orders_only`, and `_join_queue` copies it.
  - `_open_counters` and `_queues` (the ticket's `order` flag; `is_served` needs no fetching for one, and
    `service.ticketed(till)`).
  - New: `wait_for_food`, `_stand_spot`. `STAYS_PUT` gains `"awaiting"`.
  - `_head_back` drops the order.
- Modify tests: `game/tests/stocking_land.gd` (`shop(names := [SAM])` passes names to `kitchen`),
  `game/tests/test_session.gd` (a new test)
- Create tests: `game/tests/restaurant_land.gd` (`extends "res://tests/stocking_land.gd"`)
- Test: `game/tests/test_take_orders.gd` (new, `extends "res://tests/restaurant_land.gd"`)

In this task every customer stands by the till; Task 4 adds seats and patience.

**Interfaces:**
- Consumes: Task 1's `Tills.takes_orders`; Task 2's `MealOrders` (`work_out`, `where_words`, `in_order`, words).
- Produces (saved, sent): `state.meal_orders: Dictionary`.
  - Shape: `{customer id: {"dish": String, "till": int, "kind": String, "at": Vector2, "zone": int, "n": int, "where":
    String, "seated": bool, "state": String, "by": String, "plate": int, "station": int}}`.
  - Changes: `{"do": "meal_order", "id": int, "order": Dictionary}` (`{}` takes it off) and `{"do": "meal_orders"}` (all
    off).
  - Missing in old saves. Cleared on every load, since customers never last past a save, and at day's end.
- Produces (tickets): an order ticket is `{id, dish, order: true}`. Goods tickets at the same till are unchanged.
- Produces (`Service`, host only):
  - `const RECHECK_AFTER := 1.0`, `const RECHECKS_EVERY := 2.0`
  - `var rests := false`: for tests only; while true, `step` does nothing.
  - `func step(seconds: float) -> void`: nothing while there are no orders and `_ticketed` is empty. Otherwise
    `work_out_now()` when `RECHECK_AFTER` has passed since the last one and (`home.plan_marker` moved, or `poke()` was
    called), or when `RECHECKS_EVERY` has passed.
  - `func ticketed(till: int) -> void`: the till has an order ticket at its front. `_ticketed` is a `{till: true}` set;
    each pass prunes tills with no order ticket now (a handful at most).
  - `func poke() -> void`: something changed that could change a state; it's worked out at the next chance.
  - `func work_out_now() -> void`: `MealOrders.work_out` over the orders and `_ticketed`'s tickets. A `meal_order` change
    goes out only for an order whose `state`, `plate` or `station` changed. An order whose customer has gone
    (`traffic.shopper(id)` empty) comes off. (Task 5 adds carrier checks; Task 6 adds the tickets' `out`.)
  - `func at_till(name: String, till: int) -> String`: takes the front's order ticket with `take_order`. (Task 6 adds
    saying it's out.)
  - `func take_order(name: String, till: int) -> String`:
    - The order goes on the list, `n` one more than any there, with `till`, `kind`, `at` and `zone` from the till.
    - The ticket clears with `served_by: name`, and `traffic.wait_for_food` picks where they wait.
    - Then `work_out_now()` runs **at once**, so the new order never shows an empty state.
    - No money, no sale, no plate. Gives "".
  - `func drop(id: int) -> void`: their order comes off (gave up, went home), and `poke()`.
  - `func seated(id: int, where: String, is_seated: bool) -> void`: they've moved, so the order's `where` and `seated`
    change.
  - `func end_of_day() -> void`: sends `{"do": "meal_orders"}` when there are any.
- Produces (`Traffic`):
  - Shopper fields: `orders_only: bool` (whether the till took orders only when they decided at the sign, kept whatever
    changes after); `awaits: true` while waiting for food; `stand: Vector2` while standing.
  - `func wait_for_food(id: int, till: int) -> Dictionary`: gives `{"where": String, "seated": bool}`, and they set off
    for `_stand_spot`, doing `"to_wait"` then `"awaiting"`.
  - `func _stand_spot(till: Dictionary, taken: Dictionary) -> Vector2`. `taken` is `{tile: true}` from the other waiting
    customers' `stand`. It looks for the nearest walkable tile that isn't a queue spot or taken, within **3, then 5, then
    7** tiles of the till's first queue spot. With none, it gives that spot's own tile.
  - `_open_counters`: a till that `takes_orders` keeps a hot dish while `Tills.dishes_kept` has it, with or without a hot
    plate now (it can be made while they wait). Take and serve tills keep the hot food rule.
  - `_head_back` erases `awaits` and `stand`, and calls `service.drop`.

- [ ] **Step 1: Write the test land** `tests/restaurant_land.gd`:

```gdscript
extends "res://tests/stocking_land.gd"

# A café that takes orders: the kitchen's counter on Take orders only, a picnic table out front (from Task 4), and Sam
# away from it.

const AWAY := Vector2(5.5, 30.5)
var seat := 0


func cafe(names := [SAM], takes_orders := true, with_seat := false) -> void:
	shop(names)
	land._spots[SAM] = AWAY
	if with_seat:
		seat = put("picnic_table", Vector2i(27, 12))
	if takes_orders:
		assert(land.request(SAM, "till_orders", {"id": counter, "takes_orders": true}) == "")


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		land.kitchen.step(0.05)
		land.staff.step(0.05)
		land.service.step(0.05)


func salads(many := 5) -> void:
	fill(fridge, {"garden_salad": many})


# Enough in the crate for a salad, so an order with no plate is Make it, never Out of it (builder review I8).
func makings() -> void:
	fill(crate_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2})


# A hungry driver who has picked `dish` from `wants` (not left to the dice: builder review I9), driven until they have
# a ticket at the front. Gives them.
func at_front(wants := ["garden_salad"], dish := "") -> Dictionary:
	var car := land.traffic.add_hungry(wants)
	assert(drive_until(func(): return car.has("hungry_for"), 120.0))
	car.ordered = dish if dish != "" else wants[0]
	assert(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 240.0))
	return land.traffic.shopper(car.id)


func behind(name := SAM) -> void:
	land._spots[name] = Dishes.behind(land.state, land.state.builds[counter])


# At the front, and Sam takes the order, then steps away. Gives them.
func ordered(wants := ["garden_salad"], dish := "") -> Dictionary:
	var one := at_front(wants, dish)
	behind()
	assert(land.request(SAM, "serve", {"id": counter}) == "")
	land._spots[SAM] = AWAY
	return one


func order_of(one: Dictionary) -> Dictionary:
	return land.state.get("meal_orders", {}).get(one.id, {})


func beside(one: Dictionary, name := SAM) -> void:
	land._spots[name] = one.at + Vector2(0.7, 0.0)


# A plate from the fridge into someone's hands, standing by it.
func hold(dish := "garden_salad", name := SAM) -> String:
	land._spots[name] = Vector2(21.5, 10.5)
	return land.request(name, "take_plate", {"id": fridge, "dish": dish})


func piece(at: Vector2i, what: String) -> void:
	land.change({"do": "piece", "at": at, "piece": {"what": what, "drew": SAM, "built": SAM}})


# A closed room of timber floor round the counter's queue (x 21 to 25, y 3 to 7), with the counter outside below it
# serving through a serving window, a door at the top, and a stump inside. Gives the stump's id.
func in_a_room_with_a_stump() -> int:
	var tiles := Rect2i(21, 3, 5, 5)
	for cell in Plot.cells(tiles):
		piece(Edges.of_cell(cell), "timber_floor")
		for side in Plot.SIDES:
			if not tiles.has_point(cell + side):
				piece(Edges.between(cell, cell + side), "timber_wall")
	piece(Edges.between(Vector2i(23, 8), Vector2i(23, 7)), "serving_window")
	piece(Edges.between(Vector2i(23, 3), Vector2i(23, 2)), "door")
	var stump := put("stump", Vector2i(21, 4))
	assert(not Roofs.building(land.state, Vector2i(23, 7)).is_empty(), "the queue's first spot is inside")
	assert(Dishes.has_open_front(land.state, land.state.builds[counter]), "served through the window")
	return stump
```

  Move cells if reach or the zone needs it (the asserts say so). Keep the picnic table outdoors and within
  `Traffic.WALKS_TO_SIT` of the counter.
- [ ] **Step 2: Write the failing tests** in `tests/test_take_orders.gd`:

```gdscript
extends "res://tests/restaurant_land.gd"

# At a Take orders only till the customer orders, pays nothing yet, and waits for it.


func test_taking_an_order_needs_no_plate(t):
	cafe()
	salads()
	var one := at_front()
	t.eq(land.state.builds[counter].ticket.get("order", false), true, "")
	behind()
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "no plate in hand")
	var order := order_of(one)
	t.eq([order.dish, order.till, order.kind, order.zone, order.by], ["garden_salad", counter, "counter", zone, ""], "")
	t.eq([order.state, order.plate], [MealOrders.READY, fridge], "worked out at once, not at the next recheck")
	t.eq([land.state.money, land.today.sold.has("garden_salad")], [0, false], "paid when it arrives")
	t.eq([land.state.builds[counter].get("ticket"), land.state.builds[counter].served_by], [null, SAM], "the queue moves on")


func test_goods_are_still_paid_at_the_till(t):
	cafe()
	fill(crate_in, {"wood": 20})
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land.traffic.else_roll = 0.9
	land.traffic.add(true, "car", ["wood"]).many = 4
	t.ok(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 240.0), "")
	behind()
	land.request(SAM, "serve", {"id": counter})
	t.eq([land.state.money, land.state.get("meal_orders", {})], [16, {}], "")


func test_they_stand_by_the_till(t):
	cafe()
	salads()
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "awaiting", 60.0), "")
	t.ok(one.at.distance_to(Dishes.queue_spots(land.state, land.state.builds[counter])[0]) <= 3.5, "")
	t.eq([order_of(one).where, order_of(one).seated], ["Standing by the counter", false], "")


# Player review 4: a crowd with no seats spreads out to 7 tiles before anyone shares a tile.
func test_a_crowd_spreads_out_standing(t):
	cafe()
	var till: Dictionary = land.state.builds[counter]
	var queue := Dishes.queue_spots(land.state, till).map(func(spot): return Vector2i(spot.floor()))
	var first: Vector2 = Dishes.queue_spots(land.state, till)[0]
	var taken := {}
	for i in 25:
		var spot := land.traffic._stand_spot(till, taken)
		var tile := Vector2i(spot.floor())
		t.ok(not taken.has(tile) and not tile in queue, "%d: %s" % [i, tile])
		t.ok(spot.distance_to(first) <= 7.5, "%d within 7" % i)
		taken[tile] = true


func test_the_mode_is_kept_from_the_sign(t):
	cafe()
	salads()
	var car := land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return car.has("hungry_for"), 60.0), "decided at the sign")
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": false})
	t.ok(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 240.0), "")
	t.eq(land.state.builds[counter].ticket.get("order", false), true, "served as if nothing changed")


func test_take_and_serve_is_unchanged(t):
	cafe([SAM], false)
	salads()
	at_front()
	behind()
	t.eq(land.request(SAM, "serve", {"id": counter}), Dishes.NO_PLATE, "")


func test_states_follow_the_fridge(t):
	cafe()
	makings()
	var one := ordered()
	t.eq([order_of(one).state, order_of(one).station], [MealOrders.MAKE, table], "")
	salads(1)
	drive(1.1)
	t.eq([order_of(one).state, order_of(one).plate], [MealOrders.READY, fridge], "")


func test_service_rests_with_no_orders(t):
	cafe()
	var passes: int = land.service.passes
	drive(5.0)
	t.eq(land.service.passes, passes, "nothing worked out with nothing ordered")


func test_a_hot_dish_can_be_ordered_with_no_hot_plate_yet(t):
	cafe()
	var hotbox := put("hotbox", Vector2i(22, 10))
	assert(Zones.zone_of(land.state, hotbox) == zone)
	land.request(SAM, "till_sells", {"id": counter, "what": "hot_chips", "is_on": true})
	t.ok("hot_chips" in land.traffic._open_counters().get(counter, []), "")
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": false})
	t.ok(not "hot_chips" in land.traffic._open_counters().get(counter, []), "Take and serve keeps the hot food rule")


# Review focus 3, and builder review C1: kitchen()'s zone is an auto zone, which goes with the counter.
func test_orders_outlive_their_till_and_its_zone(t):
	cafe()
	makings()
	var one := ordered()
	land.request(SAM, "take_down", {"id": counter})
	t.eq(land.state.zones.has(zone), false, "")
	salads()
	drive(2.1)
	t.eq([order_of(one).state, order_of(one).plate, order_of(one).where], [MealOrders.READY, fridge, "Standing by the counter"], "")


func test_switching_back_keeps_the_waiting_orders(t):
	cafe()
	salads()
	var one := ordered()
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": false})
	drive(1.1)
	t.eq(order_of(one).state, MealOrders.READY, "")
	at_front()
	t.eq(land.state.builds[counter].ticket.has("order"), false, "the next customer is Take and serve")


# Review focus 4.
func test_orders_end_with_the_day_and_never_load(t):
	cafe()
	salads()
	var one := ordered()
	hold()
	var save := land.saved()
	t.eq(save.state.meal_orders[one.id].by, SAM, "saved as it is")
	var loaded := Homestead.new(save.state.duplicate(true), save.today)
	t.eq(loaded.state.meal_orders, {}, "the customers don't load, so nor do their orders")
	land.end_day()
	t.eq(land.state.meal_orders, {}, "")
```

  (`test_orders_end_with_the_day_and_never_load` needs Task 5's claim for the `by` line. Until then, check
  `save.state.meal_orders.has(one.id)`, and add the `hold()` and `by` line in Task 5.) `Service.passes` is a counter of
  `work_out_now` calls, for tests. In `tests/test_session.gd`:

```gdscript
# Review focus 4: the list is part of the world sent on joining, and changes reach everyone. The orders have no real
# customers, and the host's Service drops those on its next pass, so it is told to rest for this test (builder review I10).
func test_a_joiner_sees_the_orders(t):
	var sam := hosting()
	sam.world.service.rests = true
	var order := {"dish": "garden_salad", "till": 1, "kind": "counter", "at": Vector2(10.5, 10.5), "zone": 1, "n": 1,
		"where": "Inside", "seated": true, "state": "ready", "by": "", "plate": 2, "station": 0}
	sam.world.change({"do": "meal_order", "id": 7, "order": order})
	run(1.0)
	var jo := joining("Jo")
	run(1.5)
	t.eq(jo.state.meal_orders, {7: order}, "in the welcome")
	sam.world.change({"do": "meal_order", "id": 8, "order": order.merged({"n": 2}, true)})
	sam.world.change({"do": "meal_order", "id": 7, "order": {}})
	run(1.0)
	t.eq(jo.state.meal_orders, {8: order.merged({"n": 2}, true)}, "and in the changes after")
	sam.world.change({"do": "meal_orders"})
	run(1.0)
	t.eq(jo.state.meal_orders, {}, "")
```

  `Service.rests` is for tests only: while true, `step` does nothing. Check that the test fails without the `apply`
  branches.
- [ ] **Step 3: Run them and watch them fail.**
  `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_take_orders.gd`.
  Expected: FAIL (`land.service` not found).
- [ ] **Step 4: Implement** the interfaces above.
  - `Kitchen.serve`, after its goods branch: `if counter.ticket.get("order", false): return home.service.at_till(name, id)`.
  - In `_queues`, a front with `orders_only` and an `ordered` dish gets `{id, dish, order: true}` and
    `service.ticketed(till)`, and `is_served` treats it like goods (no fetching).
- [ ] **Step 5: Run the tests**, then the whole of `test_session`, `test_rings`, `test_kitchen`, `test_bell`,
  `test_served_goods`, `test_hungry_wants` and `test_hot_plates`. Expected: PASS.
- [ ] **Step 6: Commit.** `git commit -m "Restaurant: Take orders only, and waiting for the food by the till"`, with the
  files above and the new files' `.uid`s.

---

### Task 4: Seats, patience and the ring

**Files:**
- Modify: `game/sim/traffic.gd`
  - `wait_for_food` goes through the new `_wait_somewhere`.
  - `_shop` drains a waiting customer's patience, and their `"sitting"` branch does nothing while `awaits`.
  - `_check_seat` re-seats one; `packed` sends rings for them.
- Modify tests: `game/tests/test_take_orders.gd` (a few tests below)

**Interfaces:**
- Consumes: Task 3's `wait_for_food`, `_stand_spot`, `service.seated`, `service.drop`.
- Produces (`Traffic`):
  - `func _wait_somewhere(shopper: Dictionary, till: Dictionary, kind: String) -> Dictionary`:
    - **Inside** (the till's first queue spot is in `Roofs.building`): the free seat in that building nearest the till
      (`Rest.seats(state, true)`).
    - Otherwise, or with none inside, **outside**: free outdoor seats within `WALKS_TO_SIT` of the till, good spots
      first, then nearest the till.
    - Otherwise **stand**: `_stand_spot`.
    - Seated, they go `"to_seat"` then `"sitting"` as resters do, with `awaits`.
  - With the till gone, `at` and `kind` from the order stand in for it.
  - Patience starts again at `MealOrders.WAITS`, plus `Dishes.PATIENCE_SEAT` at a seat with `Rest.score >= Rest.GOOD`, and
    `patience_of` is the same. It drains every second from then on, walking too. At 0: `_give_up` (with a `GIVES_UP`
    line), which goes through `_head_back` and so `service.drop`.
  - `_check_seat`: a waiting customer who lost their seat goes to `_wait_somewhere` again, and `service.seated` updates
    the order.
  - `packed().rings` also has everyone with `awaits`, their icon being `ordered`.

- [ ] **Step 1: Add the failing tests** to `tests/test_take_orders.gd`:

```gdscript
func test_ordered_outside_they_sit_nearest_the_till(t):
	cafe([SAM], true, true)
	salads()
	put("picnic_table", Vector2i(40, 20))
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "sitting", 60.0), "")
	t.eq([one.seat.id, one.get("awaits", false)], [seat, true], "the nearer table")
	t.eq([order_of(one).where, order_of(one).seated], ["Table outside", true], "")


func test_ordered_inside_they_sit_in_that_building(t):
	cafe([SAM], true, true)
	var stump := in_a_room_with_a_stump()
	salads()
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "sitting", 60.0), "")
	t.eq([one.seat.id, order_of(one).where], [stump, "Inside"], "")
	var two := ordered()
	t.ok(drive_until(func(): return two.doing == "sitting", 60.0), "")
	t.eq(two.seat.id, seat, "the stump's taken: outside")


func test_waiting_patience_and_ring(t):
	cafe([SAM], true, true)
	salads()
	var one := ordered()
	t.eq(one.patience_of, MealOrders.WAITS, "the table's not at a good spot")
	var rings: PackedFloat32Array = land.traffic.packed().rings
	t.eq([int(rings[0]), Traffic.carried(int(rings[1]))], [one.id, "garden_salad"], "")


func test_they_give_up_and_their_order_comes_off(t):
	cafe([SAM], true, true)
	makings()
	var one := ordered()
	var gave_up: int = land.today.get("gave_up", 0)
	t.ok(drive_until(func(): return order_of(one).is_empty(), MealOrders.WAITS + 30.0), "")
	t.eq([one.doing in ["back", "gone"], land.today.gave_up], [true, gave_up + 1], "")


# Review focus 1.
func test_a_seat_taken_while_waiting_moves_them(t):
	cafe([SAM], true, true)
	makings()
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "sitting", 60.0), "")
	var patience: float = one.patience
	land.change({"do": "build", "id": seat, "build": null})
	drive(0.5)
	t.eq([one.get("awaits", false), order_of(one).where, order_of(one).seated], [true, "Standing by the counter", false], "")
	t.ok(one.patience <= patience, "the ring carries on")
```

  Also check that `test_they_stand_by_the_till` (Task 3) still passes: `cafe()` has no seat.
- [ ] **Step 2: Run them and watch them fail.** `... -- tests/test_take_orders.gd`. Expected: the new tests FAIL.
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_rings`, `test_comforts`, `test_sitting` (whichever of these exist) and
  `test_hungry_wants`. Expected: PASS.
- [ ] **Step 5: Commit.**
  `git commit -m "Restaurant: waiting for food at a seat, inside or out, with patience and a ring"`.

---

### Task 5: Carrying it over

**Files:**
- Modify: `game/sim/service.gd` (new `took_plate`, `bring`, `drop_claims`, `claim`, `rename`; `work_out_now` checks
  carriers and lets claims follow them)
- Modify: `game/sim/kitchen.gd` (`take_plate`: one `home.service.took_plate(name, id, dish)` line once the plate is in
  hand)
- Modify: `game/sim/fryers.gd` (`_take`: the same line for a player's plate, with the fryer's id)
- Modify: `game/sim/homestead.gd`
  - `_request`: `bring`.
  - `set_person` calls `service.drop_claims(name)` when `fields` has `plates`, `warm`, `here`, `asleep` or `out` (guarded
    by `service != null`).
  - `rename_person` calls `service.rename(old, new)`.
- Modify: `game/sim/traffic.gd` (new `fed`)
- Test: `game/tests/test_bring_orders.gd` (new, `extends "res://tests/restaurant_land.gd"`)

**Interfaces:**
- Consumes: Task 3's `Service`, `state.meal_orders` and `awaits`; Task 2's `stores_of` and `makers_for`.
- Produces (request): `bring {id: int}` (the customer) → `service.bring(name, id)`.
- Produces (`Service`):
  - `func took_plate(name: String, from: int, dish: String) -> void`: one of us took a plate of `dish` from store or
    station `from`.
    - It claims (`by` = name) the oldest order of that dish with `by` "" whose `stores_of` has `from`, or whose
      `makers_for` has it (a fryer basket).
    - It skips orders a staff walker has as `order`.
    - With none, no claim: a plate for a Take and serve ticket never claims an order across the land.
  - `func drop_claims(name: String) -> void`: it only drops; it never claims.
    - Someone not here, asleep or knocked out keeps no claim.
    - Otherwise, more claims of a dish than plates of it in their hands: the newest go (`by` "").
    - Then `poke()`.
  - `func bring(name: String, id: int) -> String`, for one of us:
    - `id` has no order: `Dishes.NOBODY_ORDERED`.
    - Further than `Homestead.REACH + Homestead.REACH_SLACK` from the customer: `Homestead.TOO_FAR`.
    - Their dish isn't in my plates: `MealOrders.WRONG_DISH`.
    - A hot dish with no hot one in hand (`Kitchen.soonest_cold`): `Kitchen.COLD_PLATE`.
    - Otherwise my plates change as `Kitchen.serve` changes them (yesterday's first; of hot ones, the one going cold
      first). They pay `Dishes.price(dish)`, plus `MealOrders.TIP` when `seated`, into the wallet. That adds
      `today.sold[dish]` (`many` 1, `paid` the lot) and one `sale` change (`paid` the lot, `by` name, `at` them).
    - The order comes off and `traffic.fed(id)`.
    - If I had claimed another order of that dish, that claim moves to this one's place: the other order keeps `by` =
      me only if I still hold another plate of it; otherwise `drop_claims`.
    - For staff (a name in `state.staff`) there's no reach check. Their walker's `carries` must be the dish and
      `Staff.is_servable`, and the walker's hands are emptied.
  - `func claim(name: String, id: int) -> bool`: for staff, this plate is for this order. Refused (false) when someone
    else already has `by`.
  - `func rename(old: String, new: String) -> void`: renames `by`.
  - `work_out_now` also:
    - ends a staff claim whose walker is gone or no longer has `order == id` and `carries == dish`;
    - ends a player's claim on a hot dish whose plate in hand is cold (`Hot.plate_is_hot`);
    - **lets a player's claim follow the carrier**: when they're within 4 tiles of a customer waiting for the same dish
      whose order has `by` "", and nearer that customer than their own claimed one's by more than `TIE := 0.05` tiles,
      the claim moves there.
      So "Sam's bringing it" names the customer Sam is walking to.
      - **A tie keeps the claim already held**: distances within 0.05 tiles of each other count as equal, so rounding
        at a midpoint never swaps it.
      - **It holds `FOLLOW_AFTER := 1.0` s first**: the move happens only once the same other customer has been the
        nearer one for that long (`_leaning = {name: [id, since]}`, host only). So the line doesn't jump while Sam walks
        between two tables.
- Produces (`Traffic`): `func fed(id: int) -> void`: `awaits` off, `carries` the dish.
  - Seated: `eats`, and a wait of `Dishes.EATS_FOR` where they sit, then up and away as any eater.
  - Standing: `"eating"` where they stand.

- [ ] **Step 1: Write the failing tests** in `tests/test_bring_orders.gd`:

```gdscript
extends "res://tests/restaurant_land.gd"

# Picking up a plate claims the oldest order for that dish, the claim follows the carrier, and F facing the customer
# hands it over.


func seated_one(wants := ["garden_salad"]) -> Dictionary:
	var one := ordered(wants)
	assert(drive_until(func(): return one.doing == "sitting", 60.0))
	return one


func test_picking_up_a_plate_claims_the_oldest_order(t):
	cafe()
	salads()
	var first := ordered()
	var second := ordered()
	t.eq(hold(), "", "")
	t.eq([order_of(first).by, order_of(second).by], [SAM, ""], "")


func test_a_plate_for_a_till_far_off_claims_nothing(t):
	cafe()
	salads()
	var one := ordered()
	var far := put("fridge", Vector2i(60, 30))
	fill(far, {"garden_salad": 1})
	land._spots[SAM] = Vector2(60.5, 29.5)
	land.request(SAM, "take_plate", {"id": far, "dish": "garden_salad"})
	t.eq(order_of(one).by, "", "")


func test_bringing_it_pays_with_a_tip_at_a_seat(t):
	cafe([SAM], true, true)
	salads()
	var one := seated_one()
	hold()
	beside(one)
	t.eq(land.request(SAM, "bring", {"id": one.id}), "", "")
	var paid := Dishes.price("garden_salad") + MealOrders.TIP
	t.eq([land.state.money, land.today.sold.garden_salad.paid], [paid, paid], "")
	t.eq([order_of(one), land.state.people[SAM].plates], [{}, []], "")
	t.eq([one.doing, one.get("eats", false), one.carries], ["sitting", true, "garden_salad"], "eats where it was brought")


func test_standing_pays_no_tip_and_eats_there(t):
	cafe()
	salads()
	var one := ordered()
	assert(drive_until(func(): return one.doing == "awaiting", 60.0))
	hold()
	beside(one)
	land.request(SAM, "bring", {"id": one.id})
	t.eq([land.state.money, one.doing], [Dishes.price("garden_salad"), "eating"], "")


func test_only_the_right_customer_takes_it(t):
	cafe()
	salads()
	fill(fridge, {"garden_salad": 5, "fruit_cup": 1})
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	var cup := ordered(["fruit_cup"])
	hold()
	beside(cup)
	t.eq(land.request(SAM, "bring", {"id": cup.id}), MealOrders.WRONG_DISH, "")
	land._spots[SAM] = AWAY
	t.eq(land.request(SAM, "bring", {"id": cup.id}), Homestead.TOO_FAR, "")
	t.eq(land.request(SAM, "bring", {"id": 99999}), Dishes.NOBODY_ORDERED, "")


# Review focus 2, the cold half.
func test_a_cold_plate_cant_be_brought(t):
	cafe()
	var hotbox := put("hotbox", Vector2i(22, 10))
	assert(Zones.zone_of(land.state, hotbox) == zone)
	land.request(SAM, "till_sells", {"id": counter, "what": "hot_chips", "is_on": true})
	land.set_build(hotbox, {"slots": [{"item": "hot_chips", "count": 2, "day": Ages.today, "hot": Ages.now + 5.0}] + Bag.empty(7)})
	var one := ordered(["hot_chips"])
	land._spots[SAM] = Vector2(22.5, 9.5)
	t.eq(land.request(SAM, "take_plate", {"id": hotbox, "dish": "hot_chips"}), "", "")
	t.eq(order_of(one).by, SAM, "")
	Ages.cook_now = land.state.people[SAM].warm[0].cold_at + 1.0
	beside(one)
	t.eq(land.request(SAM, "bring", {"id": one.id}), Kitchen.COLD_PLATE, "")
	drive(2.1)
	t.eq(order_of(one).by, "", "a cold plate claims nothing")
	_reset_ages()


func test_putting_the_plate_back_lets_the_order_go(t):
	cafe()
	salads()
	var one := ordered()
	hold()
	land.request(SAM, "put_plates", {"id": fridge})
	t.eq(order_of(one).by, "", "")


# Review focus 5.
func test_two_plates_claim_two_orders(t):
	cafe([SAM, JO])
	salads()
	var first := ordered()
	var second := ordered()
	hold("garden_salad", JO)
	hold("garden_salad", SAM)
	t.eq([order_of(first).by, order_of(second).by], [JO, SAM], "")


func test_whoever_gets_there_first_serves(t):
	cafe([SAM, JO])
	salads()
	var first := ordered()
	var second := ordered()
	hold("garden_salad", JO)
	hold("garden_salad", SAM)
	beside(first)
	t.eq(land.request(SAM, "bring", {"id": first.id}), "", "Sam got to Jo's first")
	t.eq(order_of(second).by, JO, "Jo's claim moves on")


# Player review 6: the list names the customer the plate is going to.
func test_the_claim_follows_the_carrier(t):
	cafe()
	salads()
	var first := ordered()
	var second := ordered()
	assert(drive_until(func(): return first.doing == "awaiting" and second.doing == "awaiting", 60.0))
	hold()
	t.eq(order_of(first).by, SAM, "")
	beside(second)
	land.service.work_out_now()
	t.eq(order_of(first).by, SAM, "held a moment first")
	drive(2.1)
	t.eq([order_of(first).by, order_of(second).by], ["", SAM], "")


# Player re-check: a carrier halfway between two customers doesn't swap the line back and forth.
func test_a_tie_keeps_the_claim(t):
	cafe()
	salads()
	var first := ordered()
	var second := ordered()
	assert(drive_until(func(): return first.doing == "awaiting" and second.doing == "awaiting", 60.0))
	hold()
	land._spots[SAM] = (first.at + second.at) / 2.0
	land.take_changes()
	drive(4.1)
	t.eq(order_of(first).by, SAM, "")
	t.eq(land.take_changes().filter(func(c): return c.do == "meal_order").size(), 0, "nothing sent")


# Review focus 2.
func test_a_claim_ends_when_the_carrier_cant_bring_it(t):
	for how in ["leaves", "sleeps", "knocked out"]:
		cafe()
		salads()
		var one := ordered()
		hold()
		match how:
			"leaves":
				land.set_person(SAM, {"here": false})
			"sleeps":
				land.set_person(SAM, {"asleep": true})
			"knocked out":
				land.set_person(SAM, {"out": {"since": 0.0}})
		t.eq(order_of(one).by, "", how + ": at once, not at the next recheck")
		drive(1.1)
		t.eq(order_of(one).state, MealOrders.READY, how + ": four salads left, so someone else can bring one")


func test_a_new_name_keeps_the_claim(t):
	cafe()
	salads()
	var one := ordered()
	hold()
	land.rename_person(SAM, "Samuel")
	t.eq(order_of(one).by, "Samuel", "")
```

  `_reset_ages()` restores `Ages` as `test_hotbox`'s `_reset` does (put it in `restaurant_land.gd`). Use the request
  name and fields `rename_person` really has; check `homestead.gd`. In `test_take_orders.gd`, add Task 3's held-plate
  lines to `test_orders_end_with_the_day_and_never_load`.
- [ ] **Step 2: Run them and watch them fail.**
  `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_bring_orders.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_take_orders`, `test_kitchen`, `test_hot_plates`, `test_fryer` and
  `test_names` (if renames have their own file). Expected: PASS.
- [ ] **Step 5: Commit.**
  `git commit -m "Restaurant: a plate claims an order, the claim follows the carrier, and F hands it over"`.

---

### Task 6: Running out

**Files:**
- Modify: `game/sim/service.gd` (`at_till` says it's out; `tell`; `work_out_now` keeps each order ticket's `out`)
- Modify: `game/sim/homestead.gd` (`_request`: `tell`)
- Modify: `game/sim/traffic.gd` (new `choose_again`, `_leave_politely`)
- Test: `game/tests/test_running_out.gd` (new, `extends "res://tests/restaurant_land.gd"`)

**Interfaces:**
- Consumes: Task 2's `work_out` with `tickets`; Task 3's order ticket; Task 5's `bring` checks (reach).
- Produces (tickets): an order ticket has `out: true` while its dish is Out of it at that till. The host sets it when the
  ticket is made and in `work_out_now`, with a `set_build` only when it changes.
- Produces (`Service`):
  - `at_till(name, till)`: with `ticket.out`, the customer is told. That is
    `traffic.choose_again(id, till, out)`, where `out` is every dish Out of it there now.
    - A dish comes back: the ticket becomes `{id, dish, order: true}` with its own `out`.
    - "" comes back: the ticket clears.
    - Gives "". Otherwise, `take_order`.
  - `func tell(name: String, id: int) -> String`:
    - The order isn't Out of it: `Homestead.NONSENSE`.
    - Reach is checked as in `bring` (staff skip it).
    - Then their order comes off and `traffic.choose_again(id, order.till, out)`. A dish back goes on as a new order at
      the end of the list (`n` one more than any), with the same `till`, `kind`, `at`, `zone`, `where` and `seated`,
      worked out at once. "" means they've gone.
- Produces (`Traffic`):
  - `func choose_again(id: int, till: int, out: Array) -> String`: the first of their `hungry` dishes, in the order they
    drew them, that's on the till's menu (with the till gone, the dishes of their old order's zone) and not in `out`. It
    becomes `ordered`. With none: `_leave_politely` with `MealOrders.NO_WORRIES`, and "". Their ring carries on as it
    was.
  - `func _leave_politely(shopper: Dictionary, words: String) -> void`: `says` the words, then `_head_back`. It is not
    counted as giving up, nor anywhere else.
- Produces (request): `tell {id: int}`.

- [ ] **Step 1: Write the failing tests** in `tests/test_running_out.gd`:

```gdscript
extends "res://tests/restaurant_land.gd"

# Saying we can't make it, at the till or where they wait. They choose again, or go without a fuss.


func two_dishes() -> void:
	cafe()
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})


func test_the_ticket_says_out_of_that(t):
	cafe()
	at_front()
	t.eq(land.state.builds[counter].ticket.get("out", false), true, "no salad and nothing to make one")
	salads()
	drive(2.1)
	t.eq(land.state.builds[counter].ticket.get("out", false), false, "")


func test_at_the_till_they_choose_again(t):
	two_dishes()
	fill(fridge, {"fruit_cup": 2})
	var one := at_front(["garden_salad", "fruit_cup"], "garden_salad")
	behind()
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "F says we're out")
	t.eq([land.state.builds[counter].ticket.dish, land.state.builds[counter].ticket.get("out", false)], ["fruit_cup", false], "")
	t.eq(land.state.get("meal_orders", {}), {}, "not ordered yet")
	land.request(SAM, "serve", {"id": counter})
	t.eq(order_of(one).dish, "fruit_cup", "F again takes it")


func test_with_everything_out_they_leave_politely(t):
	cafe()
	at_front(["garden_salad"])
	var gave_up: int = land.today.get("gave_up", 0)
	land.take_changes()
	behind()
	land.request(SAM, "serve", {"id": counter})
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == MealOrders.NO_WORRIES), "")
	t.eq([land.today.get("gave_up", 0), land.state.builds[counter].get("ticket")], [gave_up, null], "not giving up")


func test_after_ordering_anyone_can_say_its_out(t):
	two_dishes()
	makings()
	fill(fridge, {"fruit_cup": 1})
	var one := ordered(["garden_salad", "fruit_cup"], "garden_salad")
	var other := ordered(["fruit_cup"])
	beside(one)
	t.eq(land.request(SAM, "tell", {"id": one.id}), Homestead.NONSENSE, "it can still be made")
	fill(crate_in, {})
	drive(2.1)
	t.eq(order_of(one).state, MealOrders.OUT, "")
	beside(one)
	t.eq(land.request(SAM, "tell", {"id": one.id}), "", "")
	t.eq(order_of(one).dish, "fruit_cup", "")
	t.ok(order_of(one).n > order_of(other).n, "on the end of the list")
	t.ok(order_of(one).state != "", "worked out at once")
```

- [ ] **Step 2: Run them and watch them fail.**
  `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_running_out.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** the interfaces above. The ticket's `out` is worked out with
  `MealOrders.work_out(state, orders, {till: dish})` once when the ticket is made, then by the recheck.
- [ ] **Step 4: Run the tests**, then `test_take_orders` and `test_bring_orders`. Every test there orders with makings
  or plates, so nothing is Out of it by accident. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Restaurant: say we're out, at the till or where they wait, and they choose again"`.

---

### Task 7: Staff take, tell and carry

**Files:**
- Modify: `game/sim/staff.gd`
  - `_work`: an order branch before the `"fetching"` check.
  - `_counter`: an order-ticket branch.
  - `_take_plate`: the claim.
  - `_needed`: tell and carry after the claimed till.
  - `is_free`.
  - `_go_home`, `_release` and the job change in `staff_set`: erase `order` and `telling` after `_plate_back`.
  - New, at the end: `_carry_order`, `_next_order`.
- Modify: `game/sim/traffic.gd` (new `customer_spot`)
- Test: `game/tests/test_staff_orders.gd` (new, `extends "res://tests/restaurant_land.gd"`)

**Interfaces:**
- Consumes: Tasks 3 to 6 (`service.at_till`, `bring`, `tell`, `claim`); 1b's `covers`, `works`, `handy`, `worker`.
- Produces (`Traffic`): `func customer_spot(id: int) -> Variant`: where to stand to hand it over. That is their seat's
  `front`, or where they stand; null once they've gone.
- Produces (`Staff`), walker fields, host only: `order: int` (the customer they're fetching for, carrying to or
  telling) and `telling: bool`.
  - `var orders_looked := 0`: how many times `_next_order` ran, for tests.
  - `func _next_order(walker: Dictionary, one: Dictionary) -> int`:
    - Scope. A Counter hand at a Take orders only till: that till's orders. Whatever's needed: orders whose till they
      `covers`; with the till gone, orders whose `zone` they work in, or any order for an Anywhere hand.
    - First the oldest Out of it order nobody's `telling`, **unless its till is gone**: those are left for us.
    - Then the oldest Ready order with `by` "" that no other walker has as `order`.
    - 0 for none.
  - `func _carry_order(walker: Dictionary) -> void`:
    - The order's gone, or someone else's `by`: `_plate_back` and drop `order`.
    - Telling: walk to `customer_spot`, then `service.tell`.
    - Carrying: set `walker.counter = order.till` (so `_plate_back` tries that till's stores), then walk to the order's
      `plate` store (`"fetching"`, as `_counter` does).
    - The store holds none when they get there: drop `order`.
    - `_take_plate`, then `service.claim` once the plate is in hand. If that's refused, it goes to the oldest other
      unclaimed order of that dish in scope, else `_plate_back`.
    - Walk to `customer_spot`; within `Homestead.REACH`, `service.bring`. A refusal means `_plate_back`.
    - Then drop `order`.
  - `is_free` is false while a walker has `order`.
- Order of work (spec):
  - **Counter** at a Take orders only till: an order ticket is taken by `service.at_till` after the usual `SERVES_AFTER`
    moment, never fetched for. When it's out, they say so first, then wait a fresh `SERVES_AFTER`. With nobody waiting:
    `_next_order` (tell, then carry) before `_help`.
  - **Whatever's needed**: the claimed till (take an order), then `_next_order` (tell, then carry). Making comes in
    Task 8.

- [ ] **Step 1: Write the failing tests** in `tests/test_staff_orders.gd`:

```gdscript
extends "res://tests/restaurant_land.gd"

# Staff take orders, say what's run out, and carry the food out when it's quiet.


func hungry(wants := ["garden_salad"], dish := "") -> Dictionary:
	var car := land.traffic.add_hungry(wants)
	assert(drive_until(func(): return car.has("hungry_for"), 120.0))
	car.ordered = dish if dish != "" else wants[0]
	assert(drive_until(func(): return land.traffic.shopper(car.id).has("id"), 120.0))
	return land.traffic.shopper(car.id)


func test_a_counter_hand_takes_orders_without_fetching(t):
	cafe()
	salads()
	var kim := worker("counter", counter, "Kim")
	var one := hungry()
	var fetched := false
	for i in int(240.0 / 0.05):
		drive(0.05)
		fetched = fetched or (kim.doing == "fetching" and not kim.has("order"))
		if not order_of(one).is_empty():
			break
	t.eq([order_of(one).dish, fetched], ["garden_salad", false], "")


func test_when_its_quiet_the_counter_hand_carries_it_out(t):
	cafe([SAM], true, true)
	salads()
	worker("counter", counter, "Kim")
	hungry()
	t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 300.0), "")
	t.eq(land.state.money, Dishes.price("garden_salad") + MealOrders.TIP, "brought to the table")


func test_staff_say_when_its_out(t):
	cafe()
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	fill(fridge, {"fruit_cup": 1})
	worker("counter", counter, "Kim")
	var one := hungry(["garden_salad", "fruit_cup"], "garden_salad")
	t.ok(drive_until(func(): return order_of(one).get("dish", "") == "fruit_cup", 240.0), "told at the till, chose again")


func test_staff_leave_telling_to_us_when_the_till_is_gone(t):
	cafe()
	var ash := handy("Ash")
	var one := ordered()
	land.request(SAM, "take_down", {"id": counter})
	drive(10.0)
	t.eq([order_of(one).state, ash.get("telling", false)], [MealOrders.OUT, false], "")


func test_a_hand_with_a_plate_let_go_puts_it_back(t):
	cafe()
	salads()
	var kim := worker("counter", counter, "Kim")
	var one := hungry()
	t.ok(drive_until(func(): return kim.carries != "" and kim.has("order"), 300.0), "")
	land.request(SAM, "staff_set", {"name": "Kim", "fields": {"job": "stocker"}})
	drive(1.1)
	t.eq([order_of(one).by, Bag.count(land.state.builds[fridge].slots, "garden_salad"), kim.has("order"), land.staff.is_free(kim)],
		["", 5, false, true], "")


func test_a_players_pickup_leaves_a_staff_order_alone(t):
	cafe()
	salads()
	var kim := worker("counter", counter, "Kim")
	var one := hungry()
	t.ok(drive_until(func(): return kim.get("order", 0) == one.id and kim.doing == "fetching", 300.0), "")
	hold()
	t.eq(order_of(one).by, "", "Kim's on it")
```

- [ ] **Step 2: Run them and watch them fail.**
  `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_staff_orders.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** the interfaces and order of work above. In `_take_plate`, once the hot food branch's plate is
  in hand and the walker has `order`: `service.claim(walker.name, walker.order)`, then `doing = "to_customer"`.
- [ ] **Step 4: Run the tests**, then `test_staff`, `test_staff_needed`, `test_staff_tills`, `test_staff_helping`,
  `test_staff_fryer`, `test_kitchen`, `test_take_orders`, `test_bring_orders` and `test_running_out`. Expected: PASS.
- [ ] **Step 5: Commit.**
  `git commit -m "Restaurant: staff take orders, say what's out, and carry food out when it's quiet"`.

---

### Task 8: Staff make what's ordered

**Files:**
- Modify: `game/sim/staff.gd` (`_prep`: an ordered dish first; `_needed`: make after carrying, before the restock; new
  `_make_order` at the end)
- Modify: `game/sim/service.gd` (new `make_next`)
- Test: `game/tests/test_staff_making.gd` (new, `extends "res://tests/restaurant_land.gd"`)

**Interfaces:**
- Consumes: Task 7; 1b's `_planned`, `_is_table_free`, `_unwanted`; 8bc772f's `near_table`.
- Produces (`Service`): `func make_next(table: int) -> String`: the dish of the oldest Make it order that matches all of
  these:
  - its `Dishes.made_at` is the table's `what`;
  - its `station` is this table, or a table in the same `Zones.kitchen_zone`;
  - nobody is making it already (no `state.prepping` entry for that dish at a table of that zone).

  "" for none. It reads `state.meal_orders` and `state.prepping` only.
- Produces (`Staff`):
  - `var make_looks := 0`: how many make checks ran, for tests.
  - `func _make_order(walker: Dictionary, table: int) -> bool`:
    - Asked only of a free table (`_is_table_free`) in the walker's Works in, with `service.make_next(table) != ""`.
    - It is **the step's one slow look**, through `_planned` as `_ask` is, so it never adds to a Stocking.plan or a
      `wanted_dish` in the same step.
    - The look: `near = Homestead.storage_for(state, middle, true)` once, then `Kitchen.cooks_from(state, table, null,
      near)` and `Kitchen.fridges(state, table, near)` with `near_table` (8bc772f). Then a room check as `wanted_dish`
      makes it, before `kitchen.prep`.
    - Refused (no room, nothing to make it from): remember `{table: plan_marker}` in `_unmade`, as `_unwanted` does, and
      **end that hand's step there**: the look was the step's one slow look, so `wanted_dish` and the restock wait for a
      later step. Until the marker moves, `_make_order` skips that table without looking, so the next step goes straight
      to `wanted_dish` or the restock.
    - Gives whether they're on it.
- Order of work (spec):
  - **Prep**: `_make_order(post)` before `wanted_dish`.
  - **Whatever's needed**: the claimed till, then `_next_order`, then `_make_order` (first table in their Works in that
    `make_next` names), then the restock and today's prep.
  - Staff never fry (as the hot food branch has it). A fried order is made by one of us, and Prep hands still cut chips
    through `wanted_dish`.

- [ ] **Step 1: Write the failing tests** in `tests/test_staff_making.gd`:

```gdscript
extends "res://tests/restaurant_land.gd"

# Prep and Whatever's needed hands make what's ordered first, with no more slow looks than before.


func test_prep_staff_make_whats_ordered_first(t):
	cafe()
	fill(crate_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2, "strawberries": 4, "pineapples": 1})
	fill(fridge, {"garden_salad": 1})
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	# wanted_dish alone would make fruit cups (none in the fridge, one salad). The first order holds the one salad, so
	# the second is Make it from the moment it's taken: that's what Pat makes.
	ordered(["garden_salad"])
	var two := ordered(["garden_salad"])
	assert(order_of(two).state == MealOrders.MAKE)
	worker("prep", table, "Pat")
	t.ok(drive_until(func(): return land.state.get("prepping", {}).has("Pat"), 60.0), "")
	t.eq(land.state.prepping.Pat.dish, "garden_salad", "the ordered dish, not the emptiest")


func test_whatevers_needed_takes_makes_and_carries(t):
	cafe()
	makings()
	var ash := handy("Ash")
	var car := land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return not land.state.meal_orders.is_empty(), 240.0), "took it")
	t.ok(drive_until(func(): return land.state.get("prepping", {}).get("Ash", {}).get("dish", "") == "garden_salad", 120.0), "made it")
	t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 300.0), "and carried it out")


# Builder review I6: a full fridge refuses the batch, so the hand gets on with something else, asking once per marker.
func test_a_full_fridge_doesnt_stall_the_prep_hand(t):
	cafe()
	makings()
	fill(fridge, {"fruit_cup": 999})
	var one := ordered()
	assert(order_of(one).state == MealOrders.MAKE)
	worker("prep", table, "Pat")
	var looks := land.staff.make_looks
	for i in int(5.0 / 0.05):
		var slow: int = land.staff.make_looks + land.staff.trips.plans_made + land.staff.asks_made
		drive(0.05)
		t.ok(land.staff.make_looks + land.staff.trips.plans_made + land.staff.asks_made - slow <= 1, "one slow look a step")
	t.ok(land.staff.make_looks - looks <= 2, "asked once, not every step: %d" % (land.staff.make_looks - looks))
	t.ok(not land.state.get("prepping", {}).has("Pat") or land.state.prepping.Pat.dish != "garden_salad", "")


# Builder review I11: 1b's four-hands test, with an order at each till to make. Everything that would let a hand skip
# the work is reset each run, and the counts check the work was done.
func test_staff_with_orders_are_quick(t):
	full_land()
	land.state.hour = 12.0
	for spot in Dishes.serving_spots(land.state):
		land.set_build(spot, {"till": Tills.list_of(land.state, spot).merged({"takes_orders": true}, true)})
	for name in ["Ash", "Bo", "Cy", "Di"]:
		handy(name)
	var n := 0
	for spot in Dishes.serving_spots(land.state):
		n += 1
		land.change({"do": "meal_order", "id": 90000 + n, "order": {"dish": "fruit_cup", "till": spot, "kind": land.state.builds[spot].what,
			"at": Plot.middle_of(land.state.builds[spot]), "zone": Zones.zone_of(land.state, spot), "n": n, "where": "", "seated": false,
			"state": MealOrders.MAKE, "by": "", "plate": 0, "station": Zones.prep_tables_in(land.state, Zones.zone_of(land.state, spot))[0]}})
	var warm := 1 << 30
	for i in 5:
		land.state.prepping = {}
		land.staff._unmade.clear()
		for one in land.staff.walkers:
			one.plan_in = 0.0
			one.marker = -1
			one.wait = 0.0
			for field in ["table", "looking", "order", "telling"]:
				one.erase(field)
			land.staff.trips.put_away_now(one)
		var looked: int = land.staff.orders_looked
		var made: int = land.staff.make_looks + land.staff.trips.plans_made + land.staff.asks_made
		var began := Time.get_ticks_usec()
		land.staff.step(0.05)
		warm = mini(warm, Time.get_ticks_usec() - began)
		t.ok(land.staff.orders_looked - looked >= 4, "every hand looked at the orders")
		t.eq(land.staff.make_looks + land.staff.trips.plans_made + land.staff.asks_made - made, 1, "one slow look a step")
	# 1b's bar for four hands (6 ms budget): the orders add only reads of state.meal_orders, and a make look is the one
	# slow look in place of a plan.
	print("  four hands with orders took %d us warm (budget 6 ms)" % warm)
	t.ok(warm < 12000, "warm under 12 ms: %d us" % warm)
```

  In `test_a_full_fridge_doesnt_stall_the_prep_hand`, fill the fridge with whatever `fill` allows so `fridge_room` for a
  salad is 0. The point is that the hand doesn't ask every step.
- [ ] **Step 2: Run them and watch them fail.**
  `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_staff_making.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** the interfaces and order of work above.
- [ ] **Step 4: Run the tests**, then `test_staff`, `test_staff_needed`, `test_staff_helping`, `test_staff_fryer`,
  `test_staff_orders` and `test_kitchen`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Restaurant: staff make what's ordered first, as the step's one slow look"`.

---

### Task 9: The Orders list, markers and F on a customer

**Files:**
- Create: `game/view/screen/orders_list.gd` (`class_name OrdersList`)
- Modify: `game/view/main.gd`
  - Adds the list beside the HUD and refreshes it on `meal_order`/`meal_orders` changes, build mode and the map.
  - `_hint`: the order-ticket and waiting-customer lines.
  - The `use_facing` branch: F on a waiting customer.
  - New statics and constants below.
- Modify: `game/view/screen/overlay.gd` (order marks; `_draw_counters` adds "Out of that" to an order ticket through
  `ticket_parts`)
- Test: `game/tests/test_orders_view.gd` (new, `extends "res://tests/build_main.gd"`)

**Interfaces:**
- Consumes: `state.meal_orders`, `MealOrders` words, the ticket's `order`/`out`, requests `bring`, `tell`, `serve`.
- Produces (`OrdersList extends Control`):
  - `static func lines(state: Dictionary) -> Array`: each line is `[dish words, where, state words]`. The state words are
    `MealOrders.STATE_WORDS.get(state, "")`, or `BRINGING % by` while `by` isn't "".
    - With six orders or fewer: all of them, oldest first.
    - With more, the six shown are **every Out of it order first** (up to six, oldest first among them), then the oldest
      of the rest, all shown oldest first. Then a last line `[MealOrders.MORE % rest]`.
  - `func refresh(state: Dictionary, is_shown: bool) -> void`: redraws only when `lines` changed. Shown while there are
    orders, not in build mode and not on the map.
  - `func keep_clear_of(bar: Rect2) -> void`: bottom left at `Hud.MARGIN`, lifted above the hotbar when its rect would
    overlap it.
  - Drawn with `Brush` in pixel letters: the heading `MealOrders.ORDERS`, then each line in three columns. State words are
    `Overlay.BOARD_OPEN` green for Ready, `Overlay.BOARD_CLOSED` red for Out of it, and `Brush.LIGHT` otherwise. Words
    only: no icons, no timers, no ticket cards.
- Produces (`Overlay`):
  - `static func order_marks_of(state: Dictionary) -> Array`: `{id, dish, is_make}`, one per build per dish. Ready orders
    go over their `plate` and Make it orders over their `station`. They're drawn as storage marks are: Ready as the
    dish's icon and `dish_words`, Make it as `MealOrders.MAKE_TAG % dish_words`.
  - `func order_marks() -> Array`: none in build mode or while a panel is open, and only builds `_main.can_see`.
  - `static func ticket_parts(ticket: Dictionary) -> Array`: what `_draw_counters` writes on a ticket. An order ticket
    with `out` adds `{"words": MealOrders.OUT_OF_THAT}`.
- Produces (`Main`; constants and statics, so they test without a window):
  - `const TAKE_ORDER := "Take the order"`, `const OUT_HERE := "Out of that."`, `const SAY_OUT := "Say we're out of it"`,
    `const HAND_OVER := "Hand over the %s"`, `const WAITING_FOR := "Waiting for the %s"`. "the" fits every dish name, so
    there's no a/an to get wrong.
  - `static func taking_hint(ticket: Dictionary) -> Array`: for an order ticket,
    `[Keys.part("use_facing"), {"words": TAKE_ORDER}]`; with `out`,
    `[{"words": OUT_HERE}, Keys.part("use_facing"), {"words": SAY_OUT}]`. `_serving_hint` uses it for order tickets.
  - `static func order_hint(state: Dictionary, me: String, id: int) -> Array`:
    - Out of it: `[Keys.part("use_facing"), {"words": SAY_OUT}]`.
    - Their dish in my plates: `[Keys.part("use_facing"), {"words": HAND_OVER % one}]`.
    - Otherwise: `[{"words": WAITING_FOR % one}]`.
  - `static func customer_ahead(state: Dictionary, at: Vector2, facing: float, spots: Dictionary) -> int`: the waiting
    customer nearest me among those within **1.3 tiles** and **inside a 60° cone** either side of where I face. That is,
    an id in `state.meal_orders`, with `spots` being `_highway.steps()`'s `{id: {at}}`. 0 for none.
  - F, with no panel and no hand mode:
    - Behind a till with a ticket (the `_serving_hint` case), **the till wins**.
    - Otherwise a `customer_ahead` whose order is Out of it, or whose dish is in my plates, comes before sitting down and
      before `hands.usable()`: `Session.ask("tell" if out else "bring", {"id": id})`.
    - The hint line shows `order_hint` for any `customer_ahead`.

- [ ] **Step 1: Write the failing tests** in `tests/test_orders_view.gd`:

```gdscript
extends "res://tests/build_main.gd"

# The Orders list bottom left, tags over where to get or make each order, and F on a waiting customer.


func order(dish: String, n: int, state: String, where := "Inside", by := "", plate := 0, station := 0) -> Dictionary:
	return {"dish": dish, "till": 1, "kind": "counter", "at": Vector2(10.5, 10.5), "zone": 1, "n": n, "where": where, "seated": true,
		"state": state, "by": by, "plate": plate, "station": station}


func test_lines_oldest_first_with_where_and_state(t):
	var state := {"meal_orders": {9: order("fruit_cup", 2, MealOrders.MAKE, "Standing by the counter"),
		7: order("garden_salad", 1, MealOrders.READY, "Table by the fire"), 8: order("garden_salad", 3, MealOrders.OUT, "Inside", "Sam")}}
	t.eq(OrdersList.lines(state), [["Garden salad", "Table by the fire", "Ready"], ["Fruit cup", "Standing by the counter", "Make it"],
		["Garden salad", "Inside", "Sam's bringing it"]], "")
	t.eq(OrdersList.lines({"meal_orders": {7: order("fruit_cup", 1, "")}}), [["Fruit cup", "Inside", ""]], "no error before it's worked out")


func test_six_lines_then_more(t):
	var orders := {}
	for n in 9:
		orders[n + 1] = order("garden_salad", n + 1, MealOrders.READY)
	var shown := OrdersList.lines({"meal_orders": orders})
	t.eq([shown.size(), shown[6]], [7, ["+3 more"]], "")


# Player review 1: with more than six, every Out of it order is shown, and the six stay oldest first.
func test_out_of_it_is_never_hidden(t):
	var orders := {}
	for n in 9:
		orders[n + 1] = order("garden_salad", n + 1, MealOrders.READY, "Inside", "Jo")
	orders[8].state = MealOrders.OUT
	orders[8].by = ""
	orders[9].dish = "fruit_cup"
	orders[9].state = MealOrders.OUT
	orders[9].by = ""
	var shown := OrdersList.lines({"meal_orders": orders})
	t.eq(shown.slice(0, 6).map(func(line): return line[2]), ["Jo's bringing it", "Jo's bringing it", "Jo's bringing it",
		"Jo's bringing it", "Out of it", "Out of it"], "the four oldest, then the two out, in order")
	t.eq(shown[6], ["+3 more"], "")


func test_marks_over_plates_and_stations(t):
	var state := {"meal_orders": {7: order("garden_salad", 1, MealOrders.READY, "Inside", "", 5), 8: order("garden_salad", 2, MealOrders.READY, "Inside", "", 5),
		9: order("fruit_cup", 3, MealOrders.MAKE, "Inside", "", 0, 6), 10: order("fruit_cup", 4, MealOrders.OUT)}}
	t.eq(Overlay.order_marks_of(state), [{"id": 5, "dish": "garden_salad", "is_make": false}, {"id": 6, "dish": "fruit_cup", "is_make": true}], "once each, nothing for Out of it")
	t.eq(MealOrders.MAKE_TAG % MealOrders.dish_words("garden_salad"), "Make: Garden salad", "")


func test_the_ticket_says_out_of_that(t):
	var parts := Overlay.ticket_parts({"id": 7, "dish": "garden_salad", "order": true, "out": true})
	t.ok(parts.any(func(part): return part.get("words", "") == "Out of that"), "")
	t.ok(not Overlay.ticket_parts({"id": 7, "dish": "garden_salad", "order": true}).any(func(part): return part.get("words", "") == "Out of that"), "")


func test_hints(t):
	t.eq(Main.taking_hint({"id": 7, "dish": "garden_salad", "order": true})[1].words, "Take the order", "")
	t.eq(Main.taking_hint({"id": 7, "dish": "garden_salad", "order": true, "out": true})[0].words, "Out of that.", "")
	var state := {"meal_orders": {7: order("garden_salad", 1, MealOrders.READY)}, "people": {"Sam": {"plates": ["garden_salad"]}}}
	t.eq(Main.order_hint(state, "Sam", 7)[1].words, "Hand over the garden salad", "")
	state.people.Sam.plates = []
	t.eq(Main.order_hint(state, "Sam", 7)[0].words, "Waiting for the garden salad", "")
	state.meal_orders[7].state = MealOrders.OUT
	t.eq(Main.order_hint(state, "Sam", 7)[1].words, "Say we're out of it", "")


# Builder review I13: close and in front only, so a stander beside the counter never takes F from it.
func test_f_finds_the_customer_in_front(t):
	var state := {"meal_orders": {7: order("garden_salad", 1, MealOrders.READY), 9: order("garden_salad", 2, MealOrders.READY)}}
	var spots := {7: {"at": Vector2(11.0, 10.0)}, 8: {"at": Vector2(10.6, 10.0)}, 9: {"at": Vector2(10.0, 11.2)}}
	t.eq(Main.customer_ahead(state, Vector2(10.0, 10.0), 0.0, spots), 7, "8 isn't waiting for food; 9 is off to the side")
	t.eq(Main.customer_ahead(state, Vector2(10.0, 10.0), PI, spots), 0, "behind me")
	t.eq(Main.customer_ahead(state, Vector2(8.0, 10.0), 0.0, spots), 0, "too far")


# Every new word for players, and none says they, them, their or theirs, or "a" before a dish.
func test_no_word_says_they(t):
	var words := [MealOrders.ORDERS, MealOrders.MORE, MealOrders.BRINGING, MealOrders.INSIDE, MealOrders.STANDING, MealOrders.BY,
		MealOrders.OUTSIDE, MealOrders.MAKE_TAG, MealOrders.OUT_OF_THAT, MealOrders.WRONG_DISH, MealOrders.NO_WORRIES,
		TillCard.TAKE_AND_SERVE, TillCard.TAKE_ORDERS, TillCard.PAYS_LATER,
		Main.TAKE_ORDER, Main.OUT_HERE, Main.SAY_OUT, Main.HAND_OVER, Main.WAITING_FOR] + MealOrders.STATE_WORDS.values()
	for line in words:
		t.ok(not RegEx.create_from_string("(?i)\\bthe(y|m|ir|irs)\\b").search(line), line)
		t.ok(not RegEx.create_from_string("(?i)\\ban? %s").search(line), line + ": no a/an before a name")


func test_the_list_fits_beside_the_hotbar(t):
	await open_main()
	var window := main.get_window()
	var was := window.size
	for n in 7:
		land.change({"do": "meal_order", "id": 100 + n, "order": order("hot_chips", n + 1, MealOrders.READY, "Standing by the counter", "Christopher")})
	for change in land.take_changes():
		Session.changed.emit(change)
	for size in [Vector2i(UiSize.LEAST_ROOM), Vector2i(1600, 900)]:
		window.size = size
		await frames(3)
		var rect: Rect2 = main.orders_list.get_global_rect()
		var at := "%dx%d" % [size.x, size.y]
		t.ok(main.orders_list.visible, at)
		t.ok(Rect2(Vector2.ZERO, Vector2(main.get_viewport_rect().size.x, main.hud.top_of_bar())).encloses(rect), "above the hotbar: %s, %s" % [rect, at])
	main.build_mode_on()
	await frames(2)
	t.ok(not main.orders_list.visible, "hidden in build mode")
	window.size = was
	await close_main()
```

  Use whatever `main` really calls build mode (the B key's handler). `"Bag of hot chips"` with "Standing by the counter"
  and "Christopher's bringing it" is the widest line.
- [ ] **Step 2: Run them and watch them fail.**
  `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_orders_view.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_rings`, `test_bell_view`, `test_business_panel` and the overlay's storage
  marker tests. Expected: PASS.
- [ ] **Step 5: Commit.**
  `git commit -m "Restaurant: the Orders list bottom left, tags over plates and stations, and F on a customer"`.

---

### Task 10: Seen in the game, the changelog, the calls, and the whole suite

**Files:**
- Modify: `game/CHANGELOG.md`, `docs/superpowers/specs/2026-12-19-business-management-design.md` (a "Calls made for the
  owner while building step 2" section, after 1b's)
- A scratch driver script and screenshots in the scratchpad (not committed)

- [ ] **Step 1: Add to `game/CHANGELOG.md` under `## Next version`**, in its voice:

```markdown
- Counters and bells can Take orders only, set in Business (Y). The customer orders without paying, then sits at the
  nearest free seat (inside, if the counter is) or waits by the counter, and pays when the food arrives, with a $1 tip
  at a seat.
- The Orders list, bottom left, shows every order oldest first: where the customer is, and whether it's Ready, needs
  making, out, or who's bringing it. Anything out is always on it. Tags over the fridge, hotbox or prep table say where
  to get it or make it.
- Picking up a plate claims an order for that dish, so two of us never carry the same one. Press F facing the customer to
  hand it over.
- Run out of something? Press F to say so, at the counter or where the customer waits, and another dish gets picked.
- Staff take orders, say when something's out, carry food out when it's quiet, and make what's ordered first.
```

- [ ] **Step 2: Add the calls** from "Planner's calls" below to the spec, as 1a's and 1b's were, each with its undo.
- [ ] **Step 3: Run the game** on the side monitor (`--position 4640,90`, no focus,
  `Session.folder = "user://restaurant_tests/"`) at 1090x617 and 1600x900. Use a driver script that builds:
  - a café zone: a counter on Take orders only, a prep table, a fridge with a few salads, a crate of produce, a hotbox
    and a fryer;
  - a closed room with a second counter and a stump inside;
  - two picnic tables by a campfire outside, and a road sign;
  - two staff: a Counter hand at the café counter and a Whatever's-needed hand.

  Let lunch come. Take screenshots of:
  - Y's Counters tab with the Take and serve / Take orders only switch and "Pay when the food arrives.", nothing cut off;
  - a customer at the front with the ticket, then "Out of that" on a ticket for a dish with nothing to make it;
  - the Orders list bottom left with Ready, Make it, Out of it and "Kim's bringing it". With seven or more orders, "+N
    more" with every Out of it line shown, clear of the hotbar at 1090x617;
  - a "Make: Garden salad" tag over the prep table and a dish tag over the fridge; none in build mode;
  - customers seated outside ("Table by the fire"), inside ("Inside"), and standing by the counter, each with icon and
    ring;
  - Sam (driven by the script with mouse and `Input.parse_input_event`, never keyboard focus) picking up a plate, the
    list saying "Sam's bringing it" on the customer Sam walks to, and F on the customer: the ca-ching and the money
    going up by the price plus $1.

  Look at every shot: the spec's words, pixel letters throughout, Male/Female icons only, nothing overflows.
- [ ] **Step 4: Close the game by its process id**, and check no Godot is left running.
- [ ] **Step 5: Ask the owner (through the controller) before the full suite.** With their yes, run it in the
  background: `timeout 2400 godot_console --headless --path . -s tests/all.gd`. Expected: all pass apart from the known
  timing checks (rerun those on their own).
- [ ] **Step 6: Commit.** `git commit -m "Restaurant: the changelog and the calls made for step 2"`. Note what was seen,
  shot by shot, for the report to the owner.

---

## Planner's calls (for the owner)

These are where the spec leaves something open. Reviewers advise; the owner decides. Each goes into the spec in Task 10
with its undo.

1. **Orders are a new saved field, `state.meal_orders`, keyed by customer.** They're cleared on every load (customers
   never last past a save, as tickets and queues don't) and at day's end. *Undo:* keep them across a load, which needs
   customers saved too.
2. **Take orders only is fixed for each customer when they decide at the road sign,** so switching a till mid-rush
   serves everyone already on the way as before.
3. **A Take orders only till can take an order for a hot dish with no hot plate yet,** while the zone has a hotbox, since
   it can be fried while they wait. Take and serve keeps the hot food rule (only with a hot plate to hand). *Undo:* the
   same rule at both.
4. **Make it** means a finished station of the dish's `made_at` kind can reach one go's worth (`made_from`: a recipe, or
   one portion for the fryer) or a whole batch's raw makings (`takes`: potatoes for chips). The station is in the order's
   zone, or in the back store within 14 tiles of the till.
   - Fridge room isn't checked, and what's in our bags doesn't count.
   - So the fryer, which really takes from a player's bag, shows Out of it to someone holding cut chips with none in
     storage.
   - With only potatoes in reach, the tag says "Make: Bag of hot chips" over the fryer, though cutting comes first at
     the prep table.

   *Undo:* count bags, check room, or tag the first step (once the hot food session's routes exist).
5. **Ready plates** are those the till's staff would fetch from (`Kitchen.stores_for_counter`'s rule by `plates_in`).
   A hotbox's count only while hot.
6. **Orders outlive their till and its zone.** Each order keeps where its till stood and its kind. With the till gone,
   plates and stations are looked for around that spot, plus its zone while that zone still exists. Staff leave saying
   "we're out" to us for those orders.
7. **States are worked out on the host at most once a second after a change, and every 2 s anyway** (hot plates dry by
   the clock), and at once when an order is taken. It costs nothing with no orders.
8. **Where words:** "Table by the fire" (the seat, then the best thing around it as the rest area counts it), "Bench
   outside" with nothing around, "Inside", and "Standing by the counter" (or "... bell").
   - Seat words: Table, Bench, Log bench, Stump.
   - Nearby things: fire, lantern, lights, planter, birdbath, pond, barbecue, flowers, trees.
9. **Where they wait:**
   - Inside: the free seat in that building nearest the till.
   - Outside, or inside with no free seat: free outdoor seats within 22 tiles of the till, good spots first, then
     nearest.
   - With no seat: a free tile out of the queue within 3 tiles of its start, then 5, then 7, before sharing.
10. **Patience while waiting: 150 s from when the order's taken, plus 30 at a good spot** (as the queue's seat bonus).
    When an order turns out to be out, the ring carries on as it was. *Undo:* start it again on choosing again.
11. **The $1 tip is only for someone served at their seat**, as the spec says. A customer standing by the counter pays
    the price.
12. **Claims:**
    - A player's pickup claims the oldest unclaimed order of that dish that the store or fryer could have fed, leaving
      alone any order a staff hand is fetching for.
    - The claim then follows the carrier: within 4 tiles of another customer waiting for that dish, and nearer
      them by more than 0.05 tiles for 1 s, it moves there. A tie (within 0.05) keeps the claim already held.
    - Staff claim only the order they fetched for.
    - Whoever reaches the customer first serves, and the other carrier's claim moves on.
    - Asleep, knocked out, gone, or holding a cold hot plate: no claim.
13. **"That's not theirs" is worded "Wrong dish."** The spec's line uses a they-form for a person, which the owner's rule
    rules out.
14. **"Tell them" is worded "Say we're out of it"** for the same reason. The new hint lines are "Take the order", "Hand
    over the %s", "Waiting for the %s", and "Out of that." before it on the till. "The" fits every dish name.
15. **"Pay when the food arrives."** shows under the switch while Take orders only is on.
16. **Choosing again:** from their own wants, in the order they drew them, on that till's list and not out. With none,
    "No worries, another time", counted nowhere.
17. **Prep staff make the oldest Make it order's dish** at a table in that zone, unless someone's already making it
    there; a lot of five covers several orders. Making counts as the step's one slow look, and a refusal waits for the
    land to change. Staff never fry (as the hot food session built them), so a fried order waits for one of us.
18. **Counter hands work only their own till's orders; Whatever's-needed hands their zone's.** Saying it's out comes
    before carrying, because it's quick and frees the customer.
19. **The Orders list:**
    - It sits bottom left, hidden in build mode (the tray takes the bottom) and on the map, and lifted above the hotbar
      when they'd overlap. The heading is "Orders".
    - Dish words come from each dish's single name ("Garden salad", "Bag of hot chips"). Ready is green and Out of it red,
      the open and closed board colours.
    - With more than six orders, every Out of it order is among the six. The six still read oldest first. (The ruling
      said "before others"; this reads it as "picked first, shown in order".)
20. **Order tags** hide in build mode and behind a panel, as storage markers do; one tag per build per dish.
21. **F on a waiting customer** (within 1.3 tiles, in front) comes before sitting down when I hold their dish or their
    order is out. Behind a till with a ticket, the till comes first.
22. **Two small generic additions on hot food files:** `Dishes.made_from` and `Dishes.makers`, and a `makers` list in
    the zones index, so the oven needs no code here.

23. **Stations of one kind in one zone, in the same building or all outdoors, share one reach per pass** (the lowest id's),
    to keep the host's checks cheap. A table at the far edge of a big zone may be counted as reaching a crate only its
    neighbour reaches; staff still check their own table before making. *Undo:* one reach per table, if the timing allows.

## For the owner, and out of scope

- **Staff never fry, so a fried order can wait out its patience.** With only staff around, a chips order shows Make it
  (a player could fry it) until the customer gives up, and that counts as a give-up. Options: Out of it at a Take orders
  only till unless one of us is here; not counting those give-ups; or staff frying (the hot food session's).
- **Tip size.** The tip is a flat $1, as the spec has it after review. The player review suggests 10 to 15% of the price,
  at least $1, so a dear dish is worth the walk. Prices weren't checked.
- **Players may have nothing to carry at lunch.** With staff carrying Ready orders (and a player's pickup leaving a staff
  hand's order alone), players in a staffed shop may only make food. Check at playtest whether four staff leave one or
  two friends idle.
- **With seven or more orders all Out of it, the seventh is hidden** behind "+N more". It's rare and short-lived (those
  customers are told and choose again), so it's left as is.
- **Orders cleared at day's end aren't counted anywhere.** `today.gave_up` is counted but no screen shows it, so nothing
  was added. Should the morning card show them, and give-ups?
- **For the hot food session (stove and oven, after step 2):**
  - A cooked-to-order dish (`plates_in: []`) is never in `Tills.dishes_kept` today, so no till offers it.
    `dishes_kept` should count it by its `made_at` station in the zone.
  - Their spec asks about 4 minutes of waiting for cooked-to-order dishes. This step's figure is 150 s, so they'll want
    a per-dish wait.
  - Add each oven dish to `Dishes.made_from`, or have it read a route's last step.
- **Regulars on The Usual** ("Mick's usual" on the list, no icon over them) wait until The Usual is built.
- **Staff frying**, and the Cook job, are the hot food session's.
- **Counting run-outs on the morning card** (how many left with "No worries, another time"): not asked for; nothing
  counts them.
- **1b's decide-later #8** (`wanted_dish` cost): 8bc772f has since made it about 2.8 ms a table; nothing more here.
- **Step 3** (the menu board's meal at a Take orders only till goes on the Orders list) is planned with step 3.

## Self-review

- **Spec coverage:**
  - The Take orders only switch: Task 1.
  - The one question, by `plates_in`/`made_at` with no station-specific code: Task 2.
  - Ordering and standing: Task 3. Seats, 150 s patience and the ring: Task 4.
  - Claims, F to hand over, and pay plus $1 at a seat: Task 5.
  - Out of it at the till and after, choosing again, "No worries, another time": Task 6.
  - Staff taking, telling and carrying: Task 7. Staff making, in the spec's order: Task 8.
  - The list, tags, ticket words and hints: Task 9.
  - Seen in the game, the changelog and the calls: Task 10.
  - The Usual and step 3 are left out, as listed.
- **Each Review Focus line has its test** in the task that owns the code: 1 in Task 4; 2 and 5 in Task 5; 3 and 4 in
  Task 3 (the joiner in `test_session.gd`).
- **Names line up across tasks:**
  - `state.meal_orders` fields: `{dish, till, kind, at, zone, n, where, seated, state, by, plate, station}`.
  - `MealOrders.READY/MAKE/OUT`.
  - `Service`: `at_till`, `take_order`, `ticketed`, `took_plate`, `bring`, `tell`, `claim`, `drop_claims`, `rename`,
    `drop`, `seated`, `poke`, `work_out_now`, `make_next`, `end_of_day`.
  - `Traffic`: `wait_for_food`, `_stand_spot`, `_wait_somewhere`, `fed`, `choose_again`, `customer_spot`.
  - Requests: `till_orders`, `bring`, `tell`.
- **Timing tests:** `test_working_out_orders_is_cheap` (Task 2, warm and cold) and `test_staff_with_orders_are_quick`
  (Task 8, with work counts) match the runner's speed pattern. Nothing else keeps to the clock.
- **Words:** every new player-facing line is a constant in `MealOrders`, `TillCard` or `Main`. `test_no_word_says_they`
  checks them all for they-forms and for "a %s".
- **Tests stay deterministic:** dish draws are set by the helper, never left to `_luck`. Every order that should wait has
  plates or makings, so Task 6's Out of it never cuts it short.

## Review changes

**Builder review**
- **C1** (the till's auto zone goes with it): orders keep `kind` and `at`. With the till gone, plates and stations are
  looked for around `at`, plus the zone while it exists. Staff never tell for those orders. Tests cover an auto zone and a
  painted zone (Task 2), the flow (Task 3) and the staff (Task 7). This is the review's fix, plus `kind` for the words.
- **I1** (one fridge counted twice): one `{store: plates left}` per dish for the whole call, all orders oldest first,
  tickets last. Test `test_two_tills_never_share_one_plate`.
- **I2** (where a plate came from): `service.took_plate` in `Kitchen.take_plate` and `Fryers._take`. The `set_person`
  hook only drops claims (`drop_claims`).
- **I3** (stale reach): a cleaner way than the review's. Candidates are cached without the slots filter, and the reach is
  read fresh each pass from index-limited `among`. So walls, floors and slots all count at once, and no floors key is
  needed. Test `test_a_new_fridge_counts_once_filled`.
- **I4** (cold pass): stores come from `Zones.storage_in`. The timing test has a cold pass (3 ms budget) beside the warm
  one.
- **I5** (knowing there are order tickets): `Service.ticketed(till)` from `_queues`, pruned on each pass. Test
  `test_service_rests_with_no_orders`.
- **I6** (making bypassing the slow-look gate): `_make_order` is the step's one slow look, uses 8bc772f's `near_table`,
  checks room, and remembers refusals per `plan_marker`. Test `test_a_full_fridge_doesnt_stall_the_prep_hand`.
- **I7** (empty state for up to 1 s): `take_order` and `tell` work out at once, and `lines` tolerates "". Tests assert
  both.
- **I8** (Task 6 breaking Task 3's tests): `makings()` in every test that waits.
- **I9** (random dish draws): the helpers set `ordered` after the sign.
- **I10** (the joiner test): it compares with the host's own list.
- **I11** (a timing test that measured nothing): 1b's resets, plus counts that every hand looked and that one slow look
  ran.
- **I12** (tasks too big): Task 3 is split into 3 (ordering, standing) and 4 (seats, patience, ring), and Task 6 into 7
  (take, tell, carry) and 8 (make).
- **I13** (F taken from the counter): the till wins, and a customer counts only within 1.3 tiles and a 60° cone. Test
  `test_f_finds_the_customer_in_front`.
- **Minors taken:**
  - `asleep` added to the hook.
  - Whole `test_session` runs.
  - `order` and `telling` erased on job change, `_go_home` and `_release`.
  - `walker.counter = order.till`, and an empty store drops the order.
  - `claim` leaves another's claim alone.
  - `rename` renames `by`.
  - The fryer-bag and wrong-station notes in call 4.
  - The `made_from` route note.
  - The cold-plate, room and list-fits tests written out.
  - The `plan_marker` budget note.
  - The hint literals as constants checked by the words test.
  - `service != null` guard.
  - `STAYS_PUT` gains `"awaiting"`.
- **Minors left:** none.

**Second round (re-review and re-check)**
- **N1** (fresh reach costing 25–70 ms): each station caches a short list of storage it could cook from (`near_station`),
  rebuilt whenever the zones index is, with no slots filter. Reach is read fresh from that list each pass. Back-store
  storage is found through a 16-tile grid built once per index, so neither the cold nor the warm pass scans about 1,480
  crates per station. Task 2's speed test now has budgets of 2 ms warm and 4 ms cold with every table looked at, and it
  checks the lists are short. Step 1 says what to time first if it runs over.
- **I10 leftover:** the joiner test now sets `Service.rests` (for tests only), so the host doesn't drop the fake orders.
  It checks the welcome, a later add and remove, and the clear.
- **Claim ties and flicker:** a tie keeps the claim already held, and a move waits until the other customer has been the
  nearer one for 1 s (`FOLLOW_AFTER`). Tests `test_the_claim_follows_the_carrier` (held first) and
  `test_a_tie_keeps_the_claim`.
- **Two slow looks:** a refused make look ends that hand's step; the next step skips the table until the marker moves.
  `test_a_full_fridge_doesnt_stall_the_prep_hand` checks one slow look a step.
- **Owner list:** players possibly idle at lunch with staff carrying, and the seventh all-Out-of-it order hidden.

**Third round (re-review 2)**
- **N1** (lists of 450 to 600 crates, about 8 ms warm):
  - `near_station` now uses the game's own two reaches, 16 tiles outdoors and 30 inside a building, chosen by whether
    the station is in a building. Its cache is also dropped when walls or floors change.
  - Stations of one kind in one zone, in the same building or all outdoors, share one reach per pass.
  - Task 2 opens with Step 0, measure first: build the lists, time warm and cold passes on the full land in the worst
    case, and record the numbers. The bars are 4 ms warm and 4 ms cold, and a warm pass over 4 ms means stop and report
    which part costs. Never loosen the bar.
  - The fixed `size() < 200` check is gone. `test_a_station_list_holds_only_what_it_reaches` asserts every id is storage
    within the reach.
- **Claim ties:** distances within 0.05 tiles count as a tie, so the held claim stays.

**Player review**
- **1** (the wrong six on the list): oldest first stays. With more than six, every Out of it order is among the six
  (call 19). Test `test_out_of_it_is_never_hidden`.
- **2** (Take orders only as a solo trap): "Pay when the food arrives." under the switch (call 15). The tip stays $1, and
  tip scaling is on the owner list.
- **3** (fried orders with staff who never fry): Make it kept for fried dishes; the give-up risk is on the owner list.
  Test `test_a_fried_dish_with_no_fryer_is_out_of_it`.
- **4** (standers stacking on one tile): standing widens 3, 5, 7. Test `test_a_crowd_spreads_out_standing`.
- **5** (words):
  - "Wrong dish."
  - "Waiting for the %s", with no a/an.
  - The words test covers `Main`'s hint constants.
- **6** (the list naming the wrong customer): the claim follows the carrier. Test `test_the_claim_follows_the_carrier`.
- **7** (staff and players racing for one plate): a player's pickup leaves a staff order alone. Test
  `test_a_players_pickup_leaves_a_staff_order_alone`.
- **Day's-end orders as give-ups:** no screen shows give-ups today, so this is on the owner list.
- **Not taken:**
  - Sorting the whole list by need (player 1's first fix): the owner's oldest-first rule, per the ruling.
  - Tip scaling (player 2): owner list, per the ruling.
  - Not counting stranded fried give-ups (player 3): owner list, since it's a choice between three fixes.
