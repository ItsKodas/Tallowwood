# Business Management Step 2 (Restaurant Service) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Counters and bells can Take orders only: the customer orders at the till without paying, goes to sit or stand,
the order goes on a shared Orders list (Ready, Make it, Out of it, or who's bringing it), someone carries the plate to them
and they pay with a $1 tip at a seat; anyone can say a dish has run out, and staff do all of it by themselves.

**Architecture:** One question each dish already answers on the hot food branch, `Dishes.plates_in` and `Dishes.made_at`,
drives everything: a pure rule, `MealOrders.work_out`, gives each order its state from the till's plate storage and the
stations of the dish's `made_at` kind, with no station-specific code. Orders live in a new saved field,
`state.meal_orders` (`{customer id: order}`), owned and changed only by the host through a new `Service` (beside
`Kitchen`), which re-works states at most once a second after something changed and every 2 s anyway. Traffic gains a
"waiting for food" state (seated or standing, with the ring), Staff gain order-taking, carrying, telling and making, and
the view draws the list bottom left, tags over plates and stations, and F on a waiting customer.

**Tech Stack:** Godot 4.8, GDScript. Tests: the project's own runner, `tests/run.gd`, `func test_x(t):` with `t.eq` and
`t.ok`.

**Spec:** `docs/superpowers/specs/2026-12-19-business-management-design.md`, "Step 2: Restaurant service" (the binding
part), plus "For the builder", the step 1a and 1b calls and 1b's "For the owner to decide later". The hot food spec's "For
the Orders list" section (`git show claude/deeper-cooking:docs/superpowers/specs/2026-12-19-deeper-cooking-design.md`)
says what `plates_in` and `made_at` mean. Step 3 (promotion) is out of scope.

**Built on main merged with `claude/deeper-cooking`.** This plan is written against `main` (96b590e, steps 1a and 1b)
**merged with the hot food branch** (fryer, hotbox, food age, `Dishes.ORDERS`). The controller does that merge before
Task 1; nothing here builds on main alone. See "Before Task 1".

## Global Constraints

- All in-game words are pixel text (`Chunky`/`Brush` fonts, `PixelLabel`). Male/Female icons only. No "they", "them",
  "their" or "theirs" for a person in player-facing words (see the reworded spec line in Planner's calls, 12).
- Test runs: from `game/`, `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/<file>.gd`. A
  gitignored `game/override.cfg` sets its own user folder, turns file logging off and sets no_focus.
- Builders run only the test files a change touches. **The full suite runs once, in Task 8, after the owner says yes**
  (the controller asks): `timeout 2400 godot_console --headless --path . -s tests/all.gd`. Known timing checks that fail
  under load (rerun on their own before blaming the change): `test_car_parks` (two "quick"), `test_shapes` (listing
  quick), `test_stocking` (planning quick).
- Timing tests are named `..._is_quick`/`_are_quick`/`_is_cheap`/`_are_cheap` (so `--speed` finds them) or listed in the
  file's `const RUN_ALONE := [...]`. Best of five warm runs; the bar is twice the budget, as in 1b.
- Commit `.uid` files and keep files LF. Never bare `git stash`. Never push.
- Changelog lines go under `## Next version` in `game/CHANGELOG.md`.
- Figures, verbatim from the spec: patience while waiting for food **150 seconds** (`MealOrders.WAITS`), longer at a good
  seat (planner: `+ Dishes.PATIENCE_SEAT`, 30); a **$1** tip (`MealOrders.TIP`) for someone served at their seat; at most
  **six** lines on the list, then "+3 more" (`MealOrders.MOST_LINES := 6`, `MORE := "+%d more"`). Queue patience is
  unchanged (90 s at the front, `Dishes.PATIENCE`).
- Words, verbatim from the spec: "Take and serve", "Take orders only", "Ready", "Make it", "Out of it", "%s's bringing
  it", "Inside", "Standing by the counter", "Make: %s", "Out of that", "No worries, another time". New words this plan
  adds are listed in Task 7's Interfaces and in Planner's calls.
- **The host owns everything:** `state.meal_orders`, each order's state, `plate`, `station` and `by`, the tickets' `order`
  and `out` flags, and the Take orders only switch. Clients send requests (`till_orders`, `serve`, `bring`, `tell`) and
  draw from `state` and the traffic message. Staff claims on orders live on walkers (`walker.order`), host only.
- **Sizes:** requests are tiny (`{id: int}` or `{id: int, takes_orders: bool}`), well under 2048 bytes, at the pace of
  key presses (under 30 a second). An order entry is about 200 bytes; changes send one entry at a time
  (`{"do": "meal_order", "id", "order"}`), and only when it differs. Orders are capped by the hungry-driver parking cap
  (`Dishes.MOST_PARKED * more_hands()`, about 4 solo and about 20 at ten players), so the list is a few KB in the welcome.
  Waiting customers add one ring each (16 bytes) to the traffic message, under its 16384 bytes; `Session.fitted_traffic`
  trims people, never rings. Markers and the list are drawn from `state` on each PC: nothing new is sent for them.
- **Performance:** nothing new scans every table or person each step. `Service.step` does nothing while there are no
  orders and no order tickets. When there are, `work_out` runs at most once a second, and only when `home.plan_marker`
  moved or an order event happened, plus every 2 s anyway (hot plates dry by the clock). It looks only at the tills that
  have orders, and at stations through the `Zones` index. Each till's plate storage and each station's reach are cached
  until `Zones.index` is rebuilt (builds come, go or move; slot changes don't rebuild it), so a warm pass only counts
  slots. Staff read `state.meal_orders` (at most about 20 entries) and never call `wanted_dish` for an order.
- **Where step 2 meets the hot food code** (both branches edit these; keep step 2's edits to the named functions):
  - `sim/staff.gd`: `_work` (an order branch before the `"fetching"` check; job-change and `_go_home` releases use
    `_plate_back`), `_counter` (an order-ticket branch before `_plates_with`), `_take_plate` (a claim once the plate is
    in hand; keeps the hot food `warm`), `_prep` (an ordered dish first), `_needed` (carry, then make, before the
    restock), `is_free`; new functions appended at the end. `_stock`, `wanted_dish`, `_plates_with`, `_put_back`,
    `_plate_back`, `plate_order` are **not** changed.
  - `sim/kitchen.gd`: only `serve` (an order branch after the goods branch). Plates are read through
    `Kitchen.stores_for_counter`, `Kitchen.holds_plate` and `Kitchen.PLATES_FROM` as they are.
  - `rules/tills.gd`: only a new `takes_orders`. `dishes_kept`, `listed_here`, `sells` are not changed.
  - `rules/dishes.gd`: two new statics, `made_from` and `makers`. `ORDERS` is read, never changed.
  - `rules/zones.gd`: `_kind_of` and `index` gain a `makers` list; `is_kitchen` is left as the hot food branch has it.
- **The oven goes through the same question.** No code here names `"fryer"`, `"oven"` or `"microwave"`: stations are
  found by `Dishes.made_at(dish)` through `Dishes.makers()`, and what a station needs by `Dishes.made_from(dish)` or
  `Dishes.takes(dish)`. When the hot food session adds an oven dish to `ORDERS` (and to `made_from`), it works here with
  no change. One test pins this (Task 2).
- Game windows: `--position 4640,90`, no keyboard focus; test saves set their own `Session.folder`. Never turn the
  camera. Close any Godot you start by its process id.

## Before Task 1: the merge (the controller's)

The controller merges `main` and `claude/deeper-cooking` into this branch before building, and runs the files both
touched (`test_staff`, `test_staff_needed`, `test_staff_tills`, `test_kitchen`, `test_tills`, `test_bell`,
`test_served_goods`, `test_hot_plates`, `test_staff_fryer`). The 1b plan's merge notes still apply: `_put_back` becomes
`_plate_back` in `_work` (a Counter hand who lost the till) and `_release`; the zoned Stocker's zone goes into all four
`_stock` plans; `_help` with zone 0 still does bin runs; `_needed` runs the zoned shop `bin_run` before its plan. Also:
main's `_counter` calls `_fridge_with`, which becomes the hot food branch's `_plates_with` with its `is_servable` check;
`Traffic._serves_at` keeps main's `home.staff.works`; `_open_counters` keeps the hot food branch's filters. If the merge
is not done, stop and say so: no task here works on main alone.

## Review Focus

1. **A waiting customer's seat is taken by one of us, or taken down.** They move to another seat or stand by the till,
   the order and its ring carry on, and the list's "where" changes. Test: `test_a_seat_taken_while_waiting_moves_them`
   (Task 3).
2. **The friend carrying the plate leaves, falls asleep, is knocked out, or the hot plate goes cold.** The claim ends and
   the order shows Ready or Make it again, so someone else can bring it. Test:
   `test_a_claim_ends_when_the_carrier_cant_bring_it` (Task 4).
3. **The till is taken down, or switched back to Take and serve, while orders wait.** The orders stay, are worked out
   from their zone, and are still carried; new customers are served as Take and serve. Tests:
   `test_orders_outlive_their_till`, `test_switching_back_keeps_the_waiting_orders` (Task 3).
4. **The day ends, or a save is loaded, with orders waiting and plates claimed; a friend joins midway.** The list clears
   at day end and on load, nothing stays claimed, no error; a joiner sees the same list. Tests:
   `test_orders_end_with_the_day_and_never_load` (Task 3), `test_a_joiner_sees_the_orders` (Task 3, `test_session.gd`).
5. **Two friends pick up plates of one dish for two orders, and one hands it to the other's customer.** Each pickup
   claims a different order; whoever arrives first serves, and the other's claim moves to the next order; F on a
   customer who ordered something else is refused. Tests: `test_two_plates_claim_two_orders`,
   `test_whoever_gets_there_first_serves` (Task 4).

---

### Task 1: The Take orders only switch

**Files:**
- Modify: `game/rules/tills.gd` (new `takes_orders`)
- Modify: `game/sim/homestead.gd` (`_request`: `till_orders`; new `_till_orders` beside `_till_open`)
- Modify: `game/view/panels/business/till_card.gd` (a second row under the title row on counters and bells)
- Modify tests: `game/tests/test_business_panel.gd` (a new test; `test_every_tab_fits_the_smallest_window` checks the
  new row)
- Test: `game/tests/test_till_orders.gd` (new, `extends "res://tests/kitchen_land.gd"`)

**Interfaces:**
- Produces (`Tills`): `static func takes_orders(state: Dictionary, id: int) -> bool` — `list_of(state, id).get("takes_orders",
  false)`, and false for an honesty box. A missing field is Take and serve, so old saves and `fresh()` need nothing.
- Produces (request): `till_orders {id: int, takes_orders: bool}` — anyone, from anywhere, as `till_open`. Not a finished
  till → `Homestead.GONE`; an honesty box or a wrong type → `Homestead.NONSENSE`. It **sets** the value, calls
  `_note_till_edit` first (so `till_news` names the till once on closing Y), and
  `set_build(id, {"till": list.merged({"takes_orders": v}, true)})`.
- Produces (`TillCard`): `const TAKE_AND_SERVE := "Take and serve"`, `const TAKE_ORDERS := "Take orders only"`,
  `var order_buttons: Array` — `[take and serve, take orders only]` ChunkyButtons in a row under the title row, `[]` on
  an honesty box; the current one `is_main`; each asks `till_orders` with its own value. `is_old()` already compares the
  whole list, so a friend's switch redraws the card.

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
	t.eq(card.order_buttons.map(func(b): return b.is_main), [true, false], "")
	card.order_buttons[1].pressed.emit()
	t.eq(Tills.takes_orders(land.state, counter_id), true, "")
	await frames()
	t.eq(panel.card_of(counter_id).order_buttons.map(func(b): return b.is_main), [false, true], "redrawn")
	t.eq(panel.card_of(box_id).order_buttons, [], "a box takes no orders")
	panel.free()
	leave_session()
```

  `test_every_tab_fits_the_smallest_window` also checks every `order_buttons` button is whole and inside the card.
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_till_orders.gd`.
  Expected: FAIL (`Tills.takes_orders` not found).
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_business_panel`, `test_tills`, `test_till_selling`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Restaurant: a Take orders only switch on each counter and bell"` with the files
  above and the new test's `.uid`.

---

### Task 2: Where each dish's plates are, and which station makes it

**Files:**
- Modify: `game/rules/dishes.gd` (new statics `made_from`, `makers` after `fried_from`)
- Modify: `game/rules/zones.gd` (`_kind_of` gives `"maker"`; `index` keeps a `makers` list; new `makers_in`)
- Create: `game/rules/meal_orders.gd` (`class_name MealOrders`)
- Test: `game/tests/test_meal_orders.gd` (new, `extends "res://tests/stocking_land.gd"`)

**Interfaces:**
- Produces (`Dishes`):
  - `static func made_from(dish: String) -> Dictionary` — what one go at its station takes: a recipe's `takes`; for a
    dish with `fried_from`, `{fried_from: 1}` (the fryer takes 1 to 4); `{}` for anything else. The hot food session
    extends it for the oven.
  - `static func makers() -> Array` — every `made_at` named in `ORDERS`, once each, in `ORDERS` order (a static var
    filled on first use): today `["prep_table", "fryer"]`.
- Produces (`Zones`): `_kind_of(what)` gives `"maker"` for a `what` in `Dishes.makers()` that isn't already a kind of its
  own (the prep table keeps `"prep_table"`). `index` gains `makers: []` per zone, holding prep tables and makers.
  `static func makers_in(state: Dictionary, zone: int) -> Array` — the finished ones, lowest id first.
- Produces (`MealOrders`, all static, no state of its own beyond two caches):
  - `const READY := "ready"`, `const MAKE := "make"`, `const OUT := "out"`, `const WAITS := 150.0`, `const TIP := 1`,
    `const MOST_LINES := 6`
  - `static func in_order(orders: Dictionary) -> Array` — the customer ids, oldest first (by each order's `n`).
  - `static func stores_of(state: Dictionary, till: int, zone: int) -> Array` — where the till's staff fetch plates
    from: `Kitchen.stores_for_counter`'s rule over `Kitchen.PLATES_FROM` kinds, nearest the till first, but without its
    `has("slots")` check (made when counting). With the till gone, the zone's own storage of those kinds. Cached per
    `[till, zone]` until `Zones.index(state)` is a new dictionary.
  - `static func makers_for(state: Dictionary, till: int, zone: int, dish: String) -> Array` — finished builds whose
    `what` is `Dishes.made_at(dish)`: those in `makers_in(state, zone)` (a prep table by `Zones.kitchen_zone`), then
    those in `makers_in(state, 0)` within `Staff.LOOKS_WITHIN` of the till, nearest the till first. `[]` for a dish
    with no `made_at`.
  - `static func reach_of(state: Dictionary, station: int) -> Array` — `Kitchen.cooks_from(state, build, among)` with
    `among` = `Zones.storage_in(state, zone of the station) + Zones.storage_in(state, 0)`, never every build. Cached
    per station as `stores_of` is.
  - `static func can_make_at(state: Dictionary, station: int, dish: String) -> bool` — the station's reach holds all of
    `Dishes.made_from(dish)`, or all of `Dishes.takes(dish)` (raw enough for a whole batch: potatoes for chips).
  - `static func plates_of(state: Dictionary, store: int, dish: String) -> int` — `0` unless the store is finished, has
    slots and its `what` is in `Dishes.plates_in(dish)`; a hotbox counts `Hot.hot_count`, anything else `Bag.count`.
  - `static func work_out(state: Dictionary, orders: Dictionary, tickets := {}) -> Dictionary` — `{"orders": {id:
    {"state", "plate", "station"}}, "tickets": {till: state}}`. Orders with `by != ""` are left out (their plate is in
    someone's hands). Going oldest first per `[till, dish]`: **Ready** with `plate` the nearest store still holding one
    not handed to an earlier order; else **Make it** with `station` the first of `makers_for` that `can_make_at`; else
    **Out of it**. `plate`/`station` are 0 when not used. `tickets` is `{till: dish}` for order tickets at the front:
    each is worked out as one more order after that till's waiting ones.
  - Words: `const ORDERS := "Orders"`, `const MORE := "+%d more"`, `const STATE_WORDS := {READY: "Ready", MAKE: "Make
    it", OUT: "Out of it"}`, `const BRINGING := "%s's bringing it"`, `const INSIDE := "Inside"`, `const STANDING :=
    "Standing by the %s"`, `const BY := "%s by the %s"`, `const OUTSIDE := "%s outside"`, `const MAKE_TAG := "Make: %s"`,
    `const OUT_OF_THAT := "Out of that"`, `const WRONG_ORDER := "Wrong order."`, `const NO_WORRIES := "No worries,
    another time"`, `const SEAT_WORDS := {"picnic_table": "Table", "bench": "Bench", "log_bench": "Log bench", "stump":
    "Stump"}` (else "Seat"), `const NEAR_WORDS := {"campfire": "fire", "lantern": "lantern", "string_lights": "lights",
    "planter": "planter", "birdbath": "birdbath", "pond": "pond", "bbq": "barbecue", "flowers": "flowers", "shade":
    "trees"}`.
  - `static func dish_words(dish: String) -> String` — `Things.ITEMS[dish].one` with its first letter capitalised
    ("Garden salad", "Bag of hot chips").
  - `static func where_words(state: Dictionary, seat: Dictionary, till: Dictionary) -> String` — no seat: `STANDING %
    Tills.kind_word(till.what)` ("Standing by the counter", "... bell"); a seat on a floor (`not Rest.is_outdoors`):
    `INSIDE`; outside: `BY % [seat word, NEAR_WORDS of the first of Rest.around(state, seat.at, state.hour)]`, or
    `OUTSIDE % seat word` when nothing's around.

- [ ] **Step 1: Write the failing tests** in `tests/test_meal_orders.gd`:

```gdscript
extends "res://tests/stocking_land.gd"

# The one question each dish answers: where its ready plates are, and which station makes it.


func an_order(dish: String, n: int, by := "", till := 0) -> Dictionary:
	return {"dish": dish, "till": till if till != 0 else counter, "zone": zone, "n": n, "where": "", "seated": false,
		"state": "", "by": by, "plate": 0, "station": 0}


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


func test_make_it_only_with_what_it_takes(t):
	shop()
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 1})
	t.eq(states({7: an_order("garden_salad", 1)}), {7: [MealOrders.MAKE, 0, table]}, "")
	fill(crate_in, {"lettuces": 1})
	give(SAM, {"tomatoes": 5, "radishes": 5})
	t.eq(states({7: an_order("garden_salad", 1)}), {7: [MealOrders.OUT, 0, 0]}, "what's in our bags doesn't count")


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
	# A hot stack, as test_hotbox's chips(count, hot) makes it, still hot by Ages.now; then one that has dried.
	land.set_build(hotbox, {"slots": [{"item": "hot_chips", "count": 1, "day": Ages.today, "hot": Ages.now + 5.0}] + Bag.empty(7)})
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.READY, hotbox, 0]}, "")
	land.set_build(hotbox, {"slots": [{"item": "hot_chips", "count": 1, "day": Ages.today, "hot": Ages.now - 1.0}] + Bag.empty(7)})
	t.eq(states({7: an_order("hot_chips", 1)})[7][0], MealOrders.MAKE, "a dried one isn't Ready")


# No code names a station: a made-up dish made at a made-up station goes through the same question.
func test_any_station_works_through_made_at(t):
	t.ok(not FileAccess.get_file_as_string("res://rules/meal_orders.gd").contains("\"fryer\""), "")
	t.ok(not FileAccess.get_file_as_string("res://rules/meal_orders.gd").contains("\"oven\""), "")


func test_the_till_gone_goes_by_its_zone(t):
	shop()
	fill(fridge, {"garden_salad": 1})
	var order := an_order("garden_salad", 1)
	land.change({"do": "build", "id": counter, "build": null})
	t.eq(states({7: order}), {7: [MealOrders.READY, fridge, 0]}, "")


func test_where_words(t):
	shop()
	var till: Dictionary = land.state.builds[counter]
	t.eq(MealOrders.where_words(land.state, {}, till), "Standing by the counter", "")
	var bench := put("picnic_table", Vector2i(27, 12))
	var seat: Dictionary = Rest.seats(land.state).filter(func(s): return s.id == bench)[0]
	t.eq(MealOrders.where_words(land.state, seat, till), "Table outside", "")
	put("campfire", Vector2i(27, 15))
	t.eq(MealOrders.where_words(land.state, seat, till), "Table by the fire", "")
	t.eq(MealOrders.dish_words("garden_salad"), "Garden salad", "")


func test_working_out_orders_is_cheap(t):
	full_land()
	var orders := {}
	var n := 0
	for spot in Dishes.serving_spots(land.state):
		for dish in ["pumpkin_wrap", "fruit_cup"]:
			n += 1
			orders[n] = {"dish": dish, "till": spot, "zone": Zones.zone_of(land.state, spot), "n": n, "where": "", "seated": false,
				"state": "", "by": "", "plate": 0, "station": 0}
	MealOrders.work_out(land.state, orders)
	var warm := 1 << 30
	for i in 5:
		var began := Time.get_ticks_usec()
		MealOrders.work_out(land.state, orders)
		warm = mini(warm, Time.get_ticks_usec() - began)
	# Sixteen orders at eight tills. Budget 1 ms warm: the caches leave only slot counting.
	print("  working out took %d us warm (budget 1 ms)" % warm)
	t.ok(warm < 2000, "warm under 2 ms: %d us" % warm)
```

  (Adjust the hotbox and fryer cells if `Zones.growth` puts them outside the shop's zone; the assert says so.)
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_meal_orders.gd`.
  Expected: FAIL (`Dishes.made_from` not found).
- [ ] **Step 3: Implement** the interfaces above. Both caches are dropped together when `not is_same(cached_index,
  Zones.index(state))`. `work_out` builds a `{store: plates left}` count per `[till, dish]` once per call, and one
  `can_make_at` answer per `[station, dish]`.
- [ ] **Step 4: Run the tests**, then `test_zones_kitchen`, `test_zones_land`, `test_fryer`, `test_hotbox`. Expected:
  PASS.
- [ ] **Step 5: Commit.** `git commit -m "Restaurant: each order is Ready, Make it or Out of it, from where its plates are and what makes it"`.

---

### Task 3: Taking orders, and waiting for food

**Files:**
- Create: `game/sim/service.gd` (`class_name Service`: the orders, on the host)
- Modify: `game/sim/homestead.gd` (`var service: Service` made in `_init` after `kitchen`; `tick` calls `service.step`
  after `staff.step`; `apply` handles `meal_order` and `meal_orders`; `_init` sets `state.meal_orders = {}` beside
  `state.prepping = {}` ("Nor do customers"); `end_day` calls `service.end_of_day()` after `traffic.clear()`)
- Modify: `game/sim/kitchen.gd` (`serve`: an order ticket goes to `service.at_till`)
- Modify: `game/sim/traffic.gd` (`_think_about_eating` keeps `vehicle.orders_only`; `_join_queue` copies it;
  `_open_counters`; `_queues` (the ticket's `order` flag, and `is_served` needs no fetching for one); `wait_for_food`,
  `_stand_spot`, `_wait_somewhere` new; `_shop` drains a waiting customer's patience; `_check_seat` re-seats one;
  `_head_back` and `_give_up` drop the order; `packed` sends rings for them)
- Modify tests: `game/tests/stocking_land.gd` (`shop(names := [SAM])` passes names to `kitchen`),
  `game/tests/test_session.gd` (a new test)
- Create tests: `game/tests/restaurant_land.gd` (`extends "res://tests/stocking_land.gd"`)
- Test: `game/tests/test_take_orders.gd` (new, `extends "res://tests/restaurant_land.gd"`)

**Interfaces:**
- Consumes: Task 1's `Tills.takes_orders`; Task 2's `MealOrders` (`work_out`, `where_words`, `in_order`, `WAITS`, words).
- Produces (saved, sent): `state.meal_orders: Dictionary` — `{customer id: {"dish": String, "till": int, "zone": int,
  "n": int, "where": String, "seated": bool, "state": String, "by": String, "plate": int, "station": int}}`. Changes:
  `{"do": "meal_order", "id": int, "order": Dictionary}` (`{}` takes it off) and `{"do": "meal_orders"}` (all off).
  Missing in old saves; cleared on every load, since customers never last past a save; cleared at day end.
- Produces (tickets): an order ticket is `{id, dish, order: true}`. Goods tickets at the same till are unchanged.
- Produces (`Service`, host only):
  - `const RECHECK_AFTER := 1.0`, `const RECHECKS_EVERY := 2.0`
  - `func step(seconds: float) -> void` — nothing while there are no orders and no order tickets; otherwise
    `work_out_now()` when `RECHECK_AFTER` has passed since the last and (`home.plan_marker` moved, or `poke()` was
    called), or `RECHECKS_EVERY` has passed.
  - `func poke() -> void` — something changed that could change a state; worked out at the next chance.
  - `func work_out_now() -> void` — `MealOrders.work_out` over the orders and order tickets; a `meal_order` change only
    for an order whose `state`, `plate` or `station` changed. (Task 4 adds carrier checks, Task 5 the tickets' `out`.)
  - `func at_till(name: String, till: int) -> String` — the front's order ticket is taken: `take_order`. (Task 5 adds
    saying it's out.)
  - `func take_order(name: String, till: int) -> String` — the order goes on the list (`n` one more than any there),
    the ticket clears with `served_by: name`, `traffic.wait_for_food` picks where they wait, and `poke()`. No money, no
    sale, no plate. Gives "".
  - `func drop(id: int) -> void` — their order comes off (gave up, went home), and `poke()`.
  - `func seated(id: int, where: String, is_seated: bool) -> void` — they've moved: the order's `where` and `seated`.
  - `func end_of_day() -> void` — `{"do": "meal_orders"}` when there are any.
- Produces (`Traffic`):
  - shopper fields: `orders_only: bool` (from the sign: whether the till took orders only when they decided, kept
    whatever changes after); `awaits: true` while waiting for food; `stand: Vector2` while standing.
  - `func wait_for_food(id: int, till: int) -> Dictionary` — `{"where": String, "seated": bool}`, and they're on their
    way: `_wait_somewhere`. Patience starts again at `MealOrders.WAITS`, plus `Dishes.PATIENCE_SEAT` at a seat with
    `Rest.score >= Rest.GOOD`; `patience_of` the same. It drains every second from here, walking too.
  - `func _wait_somewhere(shopper: Dictionary, till: Dictionary) -> Dictionary` — **inside** (the till's first queue
    spot is in `Roofs.building`): the free seat in that building nearest the till (`Rest.seats(state, true)`); else, or
    with none, **outside**: free outdoor seats within `WALKS_TO_SIT` of the till, good spots first, then nearest the
    till; else **stand**: `_stand_spot(till)`. Seated, they go `"to_seat"` then `"sitting"` as resters do, with
    `awaits`; standing, `"to_wait"` then `"awaiting"`.
  - `func _stand_spot(till: Dictionary) -> Vector2` — the nearest walkable tile within 3 of the till's first queue spot
    that isn't a queue spot or another waiting customer's `stand`; with none, the first queue spot's own tile.
  - `_open_counters`: a till that `takes_orders` keeps a hot dish while `Tills.dishes_kept` has it, with or without a
    hot plate now (it can be made while they wait). Take and serve tills keep the hot food rule.
  - `packed().rings` also has everyone with `awaits`, their icon being `ordered`.

- [ ] **Step 1: Write the test land** `tests/restaurant_land.gd`:

```gdscript
extends "res://tests/stocking_land.gd"

# A café that takes orders: the kitchen's counter on Take orders only, a picnic table out front, and Sam away from it.

const AWAY := Vector2(5.5, 30.5)
var seat := 0


func cafe(names := [SAM], takes_orders := true) -> void:
	shop(names)
	land._spots[SAM] = AWAY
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


# A hungry driver for these dishes, driven until they have a ticket at the front. Gives them.
func at_front(wants := ["garden_salad"]) -> Dictionary:
	var car := land.traffic.add_hungry(wants)
	assert(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 240.0))
	return land.traffic.shopper(car.id)


func behind(name := SAM) -> void:
	land._spots[name] = Dishes.behind(land.state, land.state.builds[counter])


# At the front, and Sam takes the order, then steps away. Gives them.
func ordered(wants := ["garden_salad"]) -> Dictionary:
	var one := at_front(wants)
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
```

  (Move the picnic table or Sam's spot by the fridge if reach or the zone needs it; keep the table outdoors and within
  `Traffic.WALKS_TO_SIT` of the counter.)
- [ ] **Step 2: Write the failing tests** in `tests/test_take_orders.gd`:

```gdscript
extends "res://tests/restaurant_land.gd"

# At a Take orders only till the customer orders, pays nothing yet, and goes to wait for it.


func test_taking_an_order_needs_no_plate(t):
	cafe()
	salads()
	var one := at_front()
	t.eq(land.state.builds[counter].ticket.get("order", false), true, "")
	behind()
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "no plate in hand")
	var order := order_of(one)
	t.eq([order.dish, order.till, order.zone, order.by], ["garden_salad", counter, zone, ""], "")
	t.eq([land.state.money, land.today.sold.has("garden_salad")], [0, false], "they pay when it reaches them")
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


func test_ordered_outside_they_sit_nearest_the_till(t):
	cafe()
	salads()
	put("picnic_table", Vector2i(40, 20))
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "sitting", 60.0), "")
	t.eq([one.seat.id, one.get("awaits", false)], [seat, true], "the nearer table")
	t.eq([order_of(one).where, order_of(one).seated], ["Table outside", true], "")


func test_with_no_seat_they_stand_by_the_till(t):
	cafe()
	land.change({"do": "build", "id": seat, "build": null})
	salads()
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "awaiting", 60.0), "")
	t.ok(one.at.distance_to(Dishes.queue_spots(land.state, land.state.builds[counter])[0]) <= 3.5, "")
	t.eq(order_of(one).where, "Standing by the counter", "")


# The counter's queue on a building's floor: a closed room of timber floor and walls with a door, the counter inside with
# its front open, and a stump inside and a table outside.
func test_ordered_inside_they_sit_in_that_building(t):
	cafe()
	var stump := in_a_room_with_a_stump()
	salads()
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "sitting", 60.0), "")
	t.eq([one.seat.id, order_of(one).where], [stump, "Inside"], "")
	var two := ordered()
	t.ok(drive_until(func(): return two.doing == "sitting", 60.0), "")
	t.eq(two.seat.id, seat, "the stump's taken: elsewhere")


func test_waiting_patience_and_ring(t):
	cafe()
	salads()
	var one := ordered()
	t.eq(one.patience_of, MealOrders.WAITS, "the table's not at a good spot")
	var rings: PackedFloat32Array = land.traffic.packed().rings
	t.eq([int(rings[0]), Traffic.carried(int(rings[1]))], [one.id, "garden_salad"], "")


func test_they_give_up_and_their_order_comes_off(t):
	cafe()
	var one := ordered()
	var gave_up: int = land.today.get("gave_up", 0)
	t.ok(drive_until(func(): return order_of(one).is_empty(), MealOrders.WAITS + 30.0), "")
	t.eq([one.doing in ["back", "gone"], land.today.gave_up], [true, gave_up + 1], "")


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
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 1})
	var one := ordered()
	drive(1.1)
	t.eq([order_of(one).state, order_of(one).station], [MealOrders.MAKE, table], "")
	salads(1)
	drive(1.1)
	t.eq([order_of(one).state, order_of(one).plate], [MealOrders.READY, fridge], "")


func test_a_hot_dish_can_be_ordered_with_no_hot_plate_yet(t):
	cafe()
	var hotbox := put("hotbox", Vector2i(22, 10))
	assert(Zones.zone_of(land.state, hotbox) == zone)
	land.request(SAM, "till_sells", {"id": counter, "what": "hot_chips", "is_on": true})
	t.ok("hot_chips" in land.traffic._open_counters().get(counter, []), "")
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": false})
	t.ok(not "hot_chips" in land.traffic._open_counters().get(counter, []), "Take and serve keeps the hot food rule")


# Review focus 1.
func test_a_seat_taken_while_waiting_moves_them(t):
	cafe()
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "sitting", 60.0), "")
	var patience: float = one.patience
	land.change({"do": "build", "id": seat, "build": null})
	drive(0.5)
	t.eq([one.get("awaits", false), order_of(one).where, order_of(one).seated], [true, "Standing by the counter", false], "")
	t.ok(one.patience <= patience, "the ring carries on")


# Review focus 3.
func test_orders_outlive_their_till(t):
	cafe()
	var one := ordered()
	land.change({"do": "build", "id": counter, "build": null})
	salads()
	drive(2.1)
	t.eq([order_of(one).state, order_of(one).plate], [MealOrders.READY, fridge], "worked out from its zone")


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
	var save := land.saved()
	t.eq(save.state.meal_orders.has(one.id), true, "saved as it is")
	var loaded := Homestead.new(save.state.duplicate(true), save.today)
	t.eq(loaded.state.meal_orders, {}, "the customers don't load, so nor do their orders")
	land.end_day()
	t.eq(land.state.meal_orders, {}, "")
```

  `in_a_room_with_a_stump() -> int` goes in `restaurant_land.gd`: timber floor under a 5x4 room round the counter,
  timber walls on its edges with a door on one and a serving window where the counter's queue goes out (or the queue
  inside: the counter faces into the room), a stump inside; it asserts `Roofs.building` has the queue's first tile and
  gives the stump's id. In `tests/test_session.gd`:

```gdscript
# Review focus 4: the list is part of the world sent on joining, and changes reach everyone.
func test_a_joiner_sees_the_orders(t):
	var sam := hosting()
	var order := {"dish": "garden_salad", "till": 1, "zone": 1, "n": 1, "where": "Inside", "seated": true, "state": "ready", "by": "", "plate": 2, "station": 0}
	sam.world.change({"do": "meal_order", "id": 7, "order": order})
	run(1.0)
	var jo := joining("Jo")
	run(1.5)
	t.eq(jo.state.meal_orders, {7: order}, "")
	sam.world.change({"do": "meal_order", "id": 7, "order": order.merged({"by": "Sam"}, true)})
	run(1.0)
	t.eq(jo.state.meal_orders[7].by, "Sam", "")
```

- [ ] **Step 3: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_take_orders.gd`.
  Expected: FAIL (`land.service` not found).
- [ ] **Step 4: Implement** the interfaces above. `_shop`, for a shopper with `awaits`, takes `seconds` off `patience`
  before its wait check, and at 0 calls `_give_up` with a `GIVES_UP` line. Their `"sitting"` match branch does nothing
  while `awaits` (no `_get_up`); `"to_wait"` becomes `"awaiting"`. `_check_seat` sends a waiting customer who lost their
  seat to `_wait_somewhere` and `service.seated`. `_head_back` (and so `_give_up`) erases `awaits` and calls
  `service.drop`. `Kitchen.serve`, after its goods branch: `if counter.ticket.get("order", false): return
  home.service.at_till(name, id)`. In `_queues`, a front with `orders_only` and an `ordered` dish gets `{id, dish, order:
  true}`, and `is_served` treats it like goods (no fetching).
- [ ] **Step 5: Run the tests**, then `test_session` (only `test_a_joiner_sees_the_orders` and
  `test_someone_joins_midway_and_sees_the_same`, through a list file: `@` and a file in the scratchpad), `test_rings`,
  `test_kitchen`, `test_bell`, `test_served_goods`, `test_hungry_wants`, `test_hot_plates`. Expected: PASS.
- [ ] **Step 6: Commit.** `git commit -m "Restaurant: Take orders only, and waiting for food at a seat or by the till"`
  with the files above and the new files' `.uid`s.

---

### Task 4: Carrying it over

**Files:**
- Modify: `game/sim/service.gd` (`bring`, `reclaim`, `claim`; `work_out_now` checks carriers)
- Modify: `game/sim/homestead.gd` (`_request`: `bring`; `set_person` calls `service.reclaim(name)` when `fields` has
  `plates`, `warm`, `here` or `out`)
- Modify: `game/sim/traffic.gd` (new `fed`)
- Test: `game/tests/test_bring_orders.gd` (new, `extends "res://tests/restaurant_land.gd"`)

**Interfaces:**
- Consumes: Task 3's `Service`, `state.meal_orders`, `awaits`.
- Produces (request): `bring {id: int}` (the customer) → `service.bring(name, id)`.
- Produces (`Service`):
  - `func bring(name: String, id: int) -> String` — for one of us: `id` has no order → `Dishes.NOBODY_ORDERED`; further
    than `Homestead.REACH + Homestead.REACH_SLACK` from them → `Homestead.TOO_FAR`; their dish not in my plates →
    `MealOrders.WRONG_ORDER`; a hot dish with no hot one (`Kitchen.soonest_cold`) → `Kitchen.COLD_PLATE`. Then my plates
    change as `Kitchen.serve` changes them (yesterday's first, the hot one going cold first), and they pay:
    `Dishes.price(dish)`, plus `MealOrders.TIP` when `seated`, into the wallet, `today.sold[dish]` (`many` 1, `paid` the
    lot), one `sale` change (`paid` the lot, `by` name, `at` them); the order comes off; `traffic.fed(id)`; then
    `reclaim` for each of us holding that dish. For staff (a name in `state.staff`) there's no reach check: their walker's
    `carries` must be the dish and `Staff.is_servable`; the walker's hands are emptied.
  - `func reclaim(name: String) -> void` — the orders `by` one of us match the plates in their hands: someone not here,
    asleep or knocked out holds none; a hot plate counts only while `Hot.plate_is_hot`. Too many claims: the newest go
    (`by` ""). Fewer claims than plates of a dish: the oldest unclaimed orders for that dish whose `plate` store, or any
    of whose till's stores (`MealOrders.stores_of`), is where a plate could have come from are claimed, so a plate for a
    Take and serve ticket never claims an order across the land. `poke()` when anything changed.
  - `func claim(name: String, id: int) -> void` — for staff: their plate is for this order (`by` = name).
  - `work_out_now` also ends a staff claim whose walker is gone or no longer has `order == id` and `carries == dish`,
    and calls `reclaim` for each of us with a claim (cold plates go by the clock).
- Produces (`Traffic`): `func fed(id: int) -> void` — `awaits` off, `carries` the dish; seated, `eats` and a wait of
  `Dishes.EATS_FOR` where they sit (then up and away as any eater); standing, `"eating"` where they stand.

- [ ] **Step 1: Write the failing tests** in `tests/test_bring_orders.gd`:

```gdscript
extends "res://tests/restaurant_land.gd"

# Picking up a plate claims the oldest order for that dish; F facing the customer hands it over.


func seated() -> Dictionary:
	var one := ordered()
	assert(drive_until(func(): return one.doing == "sitting", 60.0))
	return one


func test_picking_up_a_plate_claims_the_oldest_order(t):
	cafe()
	salads()
	var first := ordered()
	var second := ordered()
	t.eq(hold(), "", "")
	t.eq([order_of(first).by, order_of(second).by], [SAM, ""], "")
	drive(1.1)
	t.eq(order_of(first).state, MealOrders.READY, "the list says who: Task 7 draws it")


func test_bringing_it_pays_with_a_tip_at_a_seat(t):
	cafe()
	salads()
	var one := seated()
	hold()
	beside(one)
	t.eq(land.request(SAM, "bring", {"id": one.id}), "", "")
	var paid := Dishes.price("garden_salad") + MealOrders.TIP
	t.eq([land.state.money, land.today.sold.garden_salad.paid], [paid, paid], "")
	t.eq([order_of(one), land.state.people[SAM].plates], [{}, []], "")
	t.eq([one.doing, one.get("eats", false), one.carries], ["sitting", true, "garden_salad"], "they eat where they are")


func test_standing_they_pay_no_tip_and_eat_there(t):
	cafe()
	land.change({"do": "build", "id": seat, "build": null})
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
	fill(crate_in, {"strawberries": 4, "pineapples": 1})
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	var cup := ordered(["fruit_cup"])
	hold()
	beside(cup)
	t.eq(land.request(SAM, "bring", {"id": cup.id}), MealOrders.WRONG_ORDER, "")
	t.ok(not MealOrders.WRONG_ORDER.contains("their") and not MealOrders.WRONG_ORDER.contains("they"), "")
	land._spots[SAM] = AWAY
	t.eq(land.request(SAM, "bring", {"id": cup.id}), Homestead.TOO_FAR, "")
	t.eq(land.request(SAM, "bring", {"id": 99999}), Dishes.NOBODY_ORDERED, "")


func test_a_cold_plate_cant_be_brought(t):
	# A hot chips order, a hot plate in Sam's hands whose warm has gone cold (cold_at behind Ages.cook_now).
	...
	t.eq(land.request(SAM, "bring", {"id": one.id}), Kitchen.COLD_PLATE, "")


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
		drive(1.1)
		t.eq(order_of(one).by, "", how)
		t.eq(order_of(one).state, MealOrders.READY, how + ": four salads left in the fridge, so someone else can bring one")
```

  The cold-plate test sets up as `test_hot_plates` does on the hot food branch (a hotbox in the zone, a hot chips order,
  the plate taken with `take_plate`, then `Ages.cook_now` moved past its `cold_at`); after `drive(2.1)` the claim has
  also ended. Use `JO` from `helper.gd` (add `const JO := "Jo"` there if it isn't).
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_bring_orders.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_take_orders`, `test_kitchen`, `test_hot_plates`, `test_fryer` (taking from
  the fryer into hands goes through `set_person` too). Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Restaurant: a plate claims the oldest order, and F hands it over with a tip at a seat"`.

---

### Task 5: Running out

**Files:**
- Modify: `game/sim/service.gd` (`at_till` says it's out; `tell`; `work_out_now` keeps each order ticket's `out`)
- Modify: `game/sim/homestead.gd` (`_request`: `tell`)
- Modify: `game/sim/traffic.gd` (new `choose_again`, `_leave_politely`)
- Test: `game/tests/test_running_out.gd` (new, `extends "res://tests/restaurant_land.gd"`)

**Interfaces:**
- Consumes: Task 2's `work_out` with `tickets`; Task 3's order ticket; Task 4's `bring` checks (reach).
- Produces (tickets): an order ticket has `out: true` while its dish is Out of it at that till, set by the host when the
  ticket is made and in `work_out_now` (a `set_build` only when it changes).
- Produces (`Service`):
  - `at_till(name, till)`: with `ticket.out`, they're told: `traffic.choose_again(id, till, out)` where `out` is every
    dish Out of it there now; a dish back → the ticket becomes `{id, dish, order: true}` with its own `out`; "" → the
    ticket clears. Gives "". Otherwise `take_order`.
  - `func tell(name: String, id: int) -> String` — the order isn't Out of it → `Homestead.NONSENSE`; reach as `bring`
    (staff skip it); then their order comes off and `traffic.choose_again(id, order.till, out)`: a dish back goes on as
    a new order at the end of the list (`n` one more than any), with the same `where` and `seated`; "" → they've gone.
- Produces (`Traffic`):
  - `func choose_again(id: int, till: int, out: Array) -> String` — the first of their `hungry` dishes, in the order
    they drew them, that's on the till's menu and not in `out`; it becomes `ordered`. None: `_leave_politely` with
    `MealOrders.NO_WORRIES`, and "". Their ring carries on as it was.
  - `func _leave_politely(shopper: Dictionary, words: String) -> void` — `says` the words, then `_head_back`, not
    counted as giving up (nor anywhere else).
- Produces (request): `tell {id: int}`.

- [ ] **Step 1: Write the failing tests** in `tests/test_running_out.gd`:

```gdscript
extends "res://tests/restaurant_land.gd"

# Saying we can't make it, at the till or at the table. They choose again, or go without a fuss.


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
	var one := at_front(["garden_salad", "fruit_cup"])
	assert(land.state.builds[counter].ticket.dish == "garden_salad", "drawn in that order")
	behind()
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "F says we're out")
	t.eq([land.state.builds[counter].ticket.dish, land.state.builds[counter].ticket.get("out", false)], ["fruit_cup", false], "")
	t.eq(land.state.get("meal_orders", {}), {}, "not ordered yet")
	land.request(SAM, "serve", {"id": counter})
	t.eq(order_of(one).dish, "fruit_cup", "F again takes it")


func test_with_everything_out_they_leave_politely(t):
	cafe()
	var one := at_front(["garden_salad"])
	var gave_up: int = land.today.get("gave_up", 0)
	land.take_changes()
	behind()
	land.request(SAM, "serve", {"id": counter})
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == MealOrders.NO_WORRIES), "")
	t.eq([land.today.get("gave_up", 0), land.state.builds[counter].get("ticket")], [gave_up, null], "not giving up")


func test_after_ordering_anyone_can_say_its_out(t):
	two_dishes()
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 1})
	fill(fridge, {"fruit_cup": 1})
	var one := ordered(["garden_salad", "fruit_cup"])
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
```

- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_running_out.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** the interfaces above. The ticket's `out` is worked out with `MealOrders.work_out(state,
  orders, {till: dish})` once when the ticket is made, then by the recheck.
- [ ] **Step 4: Run the tests**, then `test_take_orders`, `test_bring_orders`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Restaurant: say we're out, at the till or the table, and they choose again"`.

---

### Task 6: Staff in a restaurant

**Files:**
- Modify: `game/sim/staff.gd` (`_work`: an order branch before the `"fetching"` check, and releases on a job change;
  `_go_home`; `_counter`: an order-ticket branch; `_take_plate`: the claim; `_prep`: an ordered dish first; `_needed`:
  carry, then make, before the restock; `is_free`; new `_carry_order`, `_next_order`, `_make_order` at the end)
- Modify: `game/sim/service.gd` (new `make_next`)
- Modify: `game/sim/traffic.gd` (new `customer_spot`)
- Test: `game/tests/test_staff_restaurant.gd` (new, `extends "res://tests/restaurant_land.gd"`)

**Interfaces:**
- Consumes: Tasks 3–5 (`service.at_till`, `bring`, `tell`, `claim`), 1b's `covers`, `works`, `handy`, `worker`.
- Produces (`Service`): `func make_next(table: int) -> String` — the dish of the oldest Make it order whose
  `Dishes.made_at` is the table's `what`, whose `station` is this table or a table in the same `Zones.kitchen_zone`,
  that nobody is making already (no `state.prepping` entry for that dish at a table of that
  zone). "" for none. Reads `state.meal_orders` and `state.prepping` only.
- Produces (`Traffic`): `func customer_spot(id: int) -> Variant` — where to stand to hand it over: their seat's `front`,
  or where they stand; null once they've gone.
- Produces (`Staff`), walker fields host only: `order: int` (the customer they're fetching for, carrying to or telling),
  `telling: bool`.
  - `func _next_order(walker: Dictionary, one: Dictionary) -> int` — for a Counter hand at a Take orders only till: that
    till's orders; for Whatever's needed: orders whose till (or zone, with the till gone) they `covers`. First the oldest
    Out of it one nobody's telling (`telling`), then the oldest Ready one with `by` "" that no other walker has as
    `order`. 0 for none.
  - `func _carry_order(walker: Dictionary) -> void` — the order's gone or taken by someone else: `_plate_back` and
    drop `order`. Telling: walk to `customer_spot`, then `service.tell`. Carrying: walk to the order's `plate` store
    (`"fetching"`, as `_counter` does); `_take_plate`; once the plate's in hand `service.claim`; walk to
    `customer_spot`; within `Homestead.REACH`, `service.bring`; a refusal → `_plate_back`. Then drop `order`.
  - `func _make_order(walker: Dictionary, one: Dictionary) -> bool` — a free prep table (`_is_table_free`) in their Works
    in with `service.make_next(table) != ""`: walk there and `kitchen.prep` that dish; gives whether they're on it.
  - `is_free` is false while a walker has `order`.
- Order of work (spec): **Counter** at a Take orders only till: an order ticket is taken after the usual `SERVES_AFTER`
  moment by `service.at_till` (saying it's out first when it is, then a fresh `SERVES_AFTER`), never fetched; with
  nobody waiting, `_next_order` (tell, then carry) before `_help`. **Prep**: `make_next(post)` before `wanted_dish`.
  **Whatever's needed**: the claimed till (take an order); then `_next_order` (tell, then carry); then `_make_order`;
  then the restock and today's prep. Staff never fry (as the hot food branch has it): a fried order is made by one of
  us, and Prep hands still cut chips through `wanted_dish`.

- [ ] **Step 1: Write the failing tests** in `tests/test_staff_restaurant.gd`:

```gdscript
extends "res://tests/restaurant_land.gd"

# Staff take orders, say what's run out, carry the food out when it's quiet, and make what's ordered first.


func hungry(wants := ["garden_salad"]) -> Dictionary:
	var car := land.traffic.add_hungry(wants)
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
	cafe()
	salads()
	worker("counter", counter, "Kim")
	var one := hungry()
	t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 300.0), "")
	t.eq(land.state.money, Dishes.price("garden_salad") + MealOrders.TIP, "brought to the table")


func test_prep_staff_make_whats_ordered_first(t):
	cafe()
	fill(crate_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2, "strawberries": 4, "pineapples": 1})
	fill(fridge, {"garden_salad": 1})
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	# wanted_dish alone would make fruit cups (none in the fridge, one salad). The first order holds the one salad, so
	# the second is Make it: that's what Pat makes.
	ordered(["garden_salad"])
	var two := ordered(["garden_salad"])
	worker("prep", table, "Pat")
	t.ok(drive_until(func(): return land.state.get("prepping", {}).has("Pat"), 60.0), "")
	t.eq(land.state.prepping.Pat.dish, "garden_salad", "the ordered dish, not the emptiest")


func test_whatevers_needed_takes_carries_then_makes(t):
	cafe()
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 1})
	handy("Ash")
	var one := hungry()
	t.ok(drive_until(func(): return not order_of(one).is_empty(), 240.0), "took it")
	t.ok(drive_until(func(): return land.state.get("prepping", {}).get("Ash", {}).get("dish", "") == "garden_salad", 120.0), "made it")
	t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 300.0), "and carried it out")


func test_staff_say_when_its_out(t):
	cafe()
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	fill(fridge, {"fruit_cup": 1})
	worker("counter", counter, "Kim")
	var one := hungry(["garden_salad", "fruit_cup"])
	t.ok(drive_until(func(): return order_of(one).get("dish", "") == "fruit_cup", 240.0), "told at the till, chose again")


func test_a_hand_with_a_plate_let_go_puts_it_back(t):
	cafe()
	salads()
	var kim := worker("counter", counter, "Kim")
	var one := hungry()
	t.ok(drive_until(func(): return kim.carries != "" and kim.has("order"), 300.0), "")
	land.request(SAM, "staff_set", {"name": "Kim", "fields": {"job": "stocker"}})
	drive(1.1)
	t.eq([order_of(one).by, Bag.count(land.state.builds[fridge].slots, "garden_salad")], ["", 5], "")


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
		land.change({"do": "meal_order", "id": 90000 + n, "order": {"dish": "fruit_cup", "till": spot, "zone": Zones.zone_of(land.state, spot),
			"n": n, "where": "", "seated": false, "state": MealOrders.MAKE, "by": "", "plate": 0, "station": 0}})
	var warm := 1 << 30
	for i in 5:
		for one in land.staff.walkers:
			one.plan_in = 0.0
			one.marker = -1
			one.erase("table")
			one.erase("order")
		var began := Time.get_ticks_usec()
		land.staff.step(0.05)
		warm = mini(warm, Time.get_ticks_usec() - began)
	# 1b's bar for four hands (6 ms budget): orders add only reads of state.meal_orders.
	print("  four hands with orders took %d us warm (budget 6 ms)" % warm)
	t.ok(warm < 12000, "warm under 12 ms: %d us" % warm)
```

  (The orders in the timing test have no customers; `_carry_order` drops them, which is fine for timing.) In
  `test_prep_staff_make_whats_ordered_first`, set the fridge so `wanted_dish` alone would pick fruit cups; the
  assertion is that the ordered dish wins.
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_staff_restaurant.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** the interfaces and order of work above. In `_take_plate`, after the hot food branch's plate
  is in hand and the walker has `order`: `service.claim(walker.name, walker.order)` and `doing = "to_customer"`.
- [ ] **Step 4: Run the tests**, then `test_staff`, `test_staff_needed`, `test_staff_tills`, `test_staff_helping`,
  `test_staff_fryer`, `test_kitchen`, `test_take_orders`, `test_bring_orders`, `test_running_out`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Restaurant: staff take orders, say what's out, carry food out and make what's ordered first"`.

---

### Task 7: The Orders list, markers and F on a customer

**Files:**
- Create: `game/view/screen/orders_list.gd` (`class_name OrdersList`)
- Modify: `game/view/main.gd` (adds the list beside the HUD and refreshes it on `meal_order`/`meal_orders` changes,
  build mode and the map; `_hint`: the order-ticket and waiting-customer lines; the `use_facing` branch: F on a waiting
  customer; new statics below)
- Modify: `game/view/screen/overlay.gd` (order marks; `_draw_counters` adds "Out of that" to an order ticket)
- Test: `game/tests/test_orders_view.gd` (new, `extends "res://tests/build_main.gd"`)

**Interfaces:**
- Consumes: `state.meal_orders`, `MealOrders` words, the ticket's `order`/`out`, requests `bring`, `tell`, `serve`.
- Produces (`OrdersList extends Control`):
  - `static func lines(state: Dictionary) -> Array` — oldest first, at most `MealOrders.MOST_LINES`: `[dish words,
    where, state words]` with state words `MealOrders.STATE_WORDS[state]`, or `BRINGING % by` while `by` isn't "".
    More than six: a last line `[MealOrders.MORE % rest]`.
  - `func refresh(state: Dictionary, is_shown: bool) -> void` — redraws only when `lines` changed. Shown while there are
    orders, not in build mode and not on the map.
  - `func keep_clear_of(bar: Rect2) -> void` — bottom left at `Hud.MARGIN`; lifted above the hotbar when its rect would
    overlap it.
  - Drawn with `Brush` in pixel letters: the heading `MealOrders.ORDERS`, then each line as three columns; state words
    in `Overlay.BOARD_OPEN` green for Ready, `Overlay.BOARD_CLOSED` red for Out of it, `Brush.LIGHT` otherwise. Words
    only: no icons, no timers, no ticket cards.
- Produces (`Overlay`):
  - `static func order_marks_of(state: Dictionary) -> Array` — `{id, dish, is_make}`, one per build per dish: Ready
    orders over their `plate`, Make it orders over their `station`. Drawn as storage marks are: Ready as the dish's icon
    and `dish_words`, Make it as `MealOrders.MAKE_TAG % dish_words`.
  - `func order_marks() -> Array` — none in build mode or while a panel is open, and only builds `_main.can_see`.
- Produces (`Main`, statics so they test without a window):
  - `static func taking_hint(ticket: Dictionary) -> Array` — an order ticket: `[Keys.part("use_facing"), {"words":
    "Take the order"}]`, or with `out`: `[{"words": "Out of that."}, Keys.part("use_facing"), {"words": "Say we're out of
    it"}]`. `_serving_hint` uses it for order tickets.
  - `static func order_hint(state: Dictionary, me: String, id: int) -> Array` — Out of it: `[Keys.part("use_facing"),
    {"words": "Say we're out of it"}]`; their dish in my plates: `[Keys.part("use_facing"), {"words": "Hand over the
    %s" % one}]`; otherwise `[{"words": "Waiting for a %s" % one}]`.
  - `static func customer_ahead(state: Dictionary, at: Vector2, facing: float, spots: Dictionary) -> int` — the waiting
    customer (an id in `state.meal_orders`; `spots` is `_highway.steps()`'s `{id: {at}}`) nearest `at +
    Vector2.from_angle(facing) * 0.6` within `Homestead.REACH`, or 0.
  - F: with no panel and no hand mode, a `customer_ahead` whose order is Out of it, or whose dish is in my plates, comes
    before sitting down and before `hands.usable()`: `Session.ask("tell" if out else "bring", {"id": id})`. The hint
    line shows `order_hint` for any `customer_ahead`.

- [ ] **Step 1: Write the failing tests** in `tests/test_orders_view.gd`:

```gdscript
extends "res://tests/build_main.gd"

# The Orders list bottom left, tags over where to get or make each order, and F on a waiting customer.


func order(dish: String, n: int, state: String, where := "Inside", by := "", plate := 0, station := 0) -> Dictionary:
	return {"dish": dish, "till": 1, "zone": 1, "n": n, "where": where, "seated": true, "state": state, "by": by, "plate": plate, "station": station}


func test_lines_oldest_first_with_where_and_state(t):
	var state := {"meal_orders": {9: order("fruit_cup", 2, MealOrders.MAKE, "Standing by the counter"),
		7: order("garden_salad", 1, MealOrders.READY, "Table by the fire"), 8: order("garden_salad", 3, MealOrders.OUT, "Inside", "Sam")}}
	t.eq(OrdersList.lines(state), [["Garden salad", "Table by the fire", "Ready"], ["Fruit cup", "Standing by the counter", "Make it"],
		["Garden salad", "Inside", "Sam's bringing it"]], "")


func test_six_lines_then_more(t):
	var orders := {}
	for n in 9:
		orders[n + 1] = order("garden_salad", n + 1, MealOrders.READY)
	var shown := OrdersList.lines({"meal_orders": orders})
	t.eq([shown.size(), shown[6]], [7, ["+3 more"]], "")


func test_marks_over_plates_and_stations(t):
	var state := {"meal_orders": {7: order("garden_salad", 1, MealOrders.READY, "Inside", "", 5), 8: order("garden_salad", 2, MealOrders.READY, "Inside", "", 5),
		9: order("fruit_cup", 3, MealOrders.MAKE, "Inside", "", 0, 6), 10: order("fruit_cup", 4, MealOrders.OUT)}}
	t.eq(Overlay.order_marks_of(state), [{"id": 5, "dish": "garden_salad", "is_make": false}, {"id": 6, "dish": "fruit_cup", "is_make": true}], "once each, nothing for Out of it")
	t.eq(MealOrders.MAKE_TAG % MealOrders.dish_words("garden_salad"), "Make: Garden salad", "")


func test_hints(t):
	t.eq(Main.taking_hint({"id": 7, "dish": "garden_salad", "order": true})[1].words, "Take the order", "")
	t.eq(Main.taking_hint({"id": 7, "dish": "garden_salad", "order": true, "out": true})[0].words, "Out of that.", "")
	var state := {"meal_orders": {7: order("garden_salad", 1, MealOrders.READY)}, "people": {"Sam": {"plates": ["garden_salad"]}}}
	t.eq(Main.order_hint(state, "Sam", 7)[1].words, "Hand over the garden salad", "")
	state.people.Sam.plates = []
	t.eq(Main.order_hint(state, "Sam", 7)[0].words, "Waiting for a garden salad", "")
	state.meal_orders[7].state = MealOrders.OUT
	t.eq(Main.order_hint(state, "Sam", 7)[1].words, "Say we're out of it", "")


func test_f_finds_the_customer_in_front(t):
	var state := {"meal_orders": {7: order("garden_salad", 1, MealOrders.READY)}}
	var spots := {7: {"at": Vector2(10.6, 10.0)}, 8: {"at": Vector2(10.6, 10.2)}}
	t.eq(Main.customer_ahead(state, Vector2(10.0, 10.0), 0.0, spots), 7, "8 isn't waiting for food")
	t.eq(Main.customer_ahead(state, Vector2(10.0, 10.0), PI, spots), 0, "behind me")


# Every new word for players, and none says they, them, their or theirs.
func test_no_word_says_they(t):
	var words := [MealOrders.ORDERS, MealOrders.MORE, MealOrders.BRINGING,
		MealOrders.INSIDE, MealOrders.STANDING, MealOrders.BY, MealOrders.OUTSIDE, MealOrders.MAKE_TAG, MealOrders.OUT_OF_THAT,
		MealOrders.WRONG_ORDER, MealOrders.NO_WORRIES, TillCard.TAKE_AND_SERVE, TillCard.TAKE_ORDERS] + MealOrders.STATE_WORDS.values()
	for line in words:
		t.ok(not RegEx.create_from_string("(?i)\\bthe(y|m|ir|irs)\\b").search(line), line)


func test_the_list_fits_the_smallest_window_beside_the_hotbar(t):
	await open_main()
	# Seven orders with the longest where words, then the list is shown and lifted clear of the hotbar.
	...
	t.ok(not main.orders_list.get_global_rect().intersects(main.hud.bar.get_global_rect()), "")
	t.ok(get_root_rect().encloses(main.orders_list.get_global_rect()), "")
	await close_main()
```

  Fill in the last test with `land.change({"do": "meal_order", ...})` for seven orders with "Standing by the counter",
  `Session.changed.emit` for each change as `test_show_me_where_under_works_in` does, `await frames()`, at
  `UiSize.LEAST_ROOM` (1090x617) and at 1600x900; `get_root_rect()` is the root window's rect. Also there: with an
  order ticket at a counter, `main.overlay._draw_counters` puts "Out of that" on it (check through a `Brush` spy or the
  ticket parts the overlay builds; add `static func ticket_parts(ticket: Dictionary) -> Array` to `Overlay` if that's
  simpler, and test it).
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_orders_view.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run the tests**, then `test_rings`, `test_bell_view`, `test_business_panel`, `test_storage_marks` (if
  present; otherwise the overlay's own tests). Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Restaurant: the Orders list bottom left, tags over plates and stations, and F on a customer"`.

---

### Task 8: Seen in the game, the changelog, the calls, and the whole suite

**Files:**
- Modify: `game/CHANGELOG.md`, `docs/superpowers/specs/2026-12-19-business-management-design.md` (a "Calls made for the
  owner while building step 2" section, after 1b's)
- A scratch driver script and screenshots in the scratchpad (not committed)

- [ ] **Step 1: Add to `game/CHANGELOG.md` under `## Next version`**, in its voice:

```markdown
- Counters and bells can Take orders only, set in Business (Y). The customer orders without paying, then sits at the
  nearest free seat (inside, if the counter is) or waits by the counter, and pays when the food reaches the table, with
  a $1 tip at a seat.
- The Orders list, bottom left, shows every order oldest first: where the customer is, and whether it's Ready, needs
  making, out, or who's bringing it. Tags over the fridge, hotbox or prep table say where to get it or make it.
- Picking up a plate claims the oldest order for that dish, so two of us never carry the same one. Press F facing the
  customer to hand it over.
- Run out of something? Press F to say so, at the counter or at the table, and the customer picks something else.
- Staff take orders, say when something's out, carry food to the tables when it's quiet, and Prep staff make what's
  ordered first.
```

- [ ] **Step 2: Add the calls** from "Planner's calls" below to the spec, as 1a's and 1b's were, each with its undo.
- [ ] **Step 3: Run the game** on the side monitor (`--position 4640,90`, no focus, `Session.folder =
  "user://restaurant_tests/"`), at 1090x617 and 1600x900, with a driver script that builds a café zone (a counter on
  Take orders only, a prep table, a fridge with a few salads, a crate of produce, a hotbox and a fryer), a closed room
  with a second counter and a stump inside, two picnic tables by a campfire outside, a road sign, and two staff (a
  Counter hand at the café counter, a Whatever's-needed hand). Let lunch come. Screenshot:
  - Y's Counters tab with the Take and serve / Take orders only switch, nothing cut off;
  - a customer at the front with the ticket, then "Out of that" on a ticket for a dish with nothing to make it;
  - the Orders list bottom left with Ready, Make it, Out of it and "Kim's bringing it", and with seven or more orders
    "+N more", clear of the hotbar at 1090x617;
  - a "Make: Garden salad" tag over the prep table and a dish tag over the fridge; none in build mode;
  - customers seated outside "Table by the fire", inside "Inside", and one standing by the counter, each with icon and
    ring;
  - Sam (driven by the script with mouse and `Input.parse_input_event`, never keyboard focus) picking up a plate, the
    list saying "Sam's bringing it", and F on the customer: the ca-ching and the money going up by the price plus $1.
  Look at every shot: the spec's words, pixel letters throughout, Male/Female icons only, nothing overflows.
- [ ] **Step 4: Close the game by its process id** and check no Godot is left running.
- [ ] **Step 5: Ask the owner (through the controller) before the full suite.** With their yes, run it in the
  background: `timeout 2400 godot_console --headless --path . -s tests/all.gd`. Expected: all pass apart from the known
  timing checks (rerun those on their own).
- [ ] **Step 6: Commit.** `git commit -m "Restaurant: the changelog and the calls made for step 2"`. Note what was seen,
  shot by shot, for the report to the owner.

---

## Planner's calls (for the owner)

Where the spec leaves something open. Reviewers advise; the owner decides. Each goes into the spec in Task 8 with its
undo.

1. **Orders are a new saved field, `state.meal_orders`, keyed by customer**, cleared on every load (customers never last
   past a save, as tickets and queues don't) and at day end. *Undo:* keep them across a load, which needs customers
   saved too.
2. **Take orders only is fixed for each customer when they decide at the road sign,** so switching a till mid-rush
   serves everyone already on the way as before.
3. **At a Take orders only till a hot dish can be ordered with no hot plate yet,** while the zone has a hotbox, since it
   can be fried while they wait. Take and serve keeps the hot food rule (only with a hot plate to hand). *Undo:* the same
   rule at both.
4. **Make it** means a finished station of the dish's `made_at` kind in the till's zone (or the back store within 14
   tiles) has, in the storage it cooks from, one go's worth (`made_from`: a recipe, or one portion for the fryer) or a
   whole batch's raw makings (`takes`: potatoes for chips). Fridge room isn't checked, and what's in our bags doesn't
   count. *Undo:* count bags, or check room.
5. **Ready plates** are those the till's staff would fetch from (`Kitchen.stores_for_counter` by `plates_in`); a hotbox's
   only while hot. An order whose till was taken down goes by its zone.
6. **States are worked out on the host at most once a second after a change, and every 2 s anyway** (hot plates dry by
   the clock), and cost nothing with no orders.
7. **Where words:** "Table by the fire" (the seat, then the best thing around it as the rest area counts it), "Bench
   outside" with nothing around, "Inside", "Standing by the counter" or "... bell". Seat words: Table, Bench, Log bench,
   Stump. Things: fire, lantern, lights, planter, birdbath, pond, barbecue, flowers, trees.
8. **Where they wait:** inside, the free seat in that building nearest the till; outside (or inside with none), free
   outdoor seats within 22 tiles of the till, good spots first, then nearest; with no seat, a free tile within 3 of the
   queue's start, out of the queue.
9. **Patience while waiting: 150 s from when the order's taken, plus 30 at a good spot** (as the queue's seat bonus). Told
   an order's out, their ring carries on as it was. *Undo:* start it again on choosing again.
10. **The $1 tip is only for someone served at their seat**, as the spec says; a customer standing by the counter pays
    the price. *Undo:* tip anyone carried to.
11. **Claims:** a plate picked up by one of us claims the oldest unclaimed order of that dish that could have been fed
    from that store; staff claim only the order they fetched for. Whoever reaches the customer first with the dish
    serves them, and the other carrier's claim moves to the next order. Asleep, knocked out, gone, or a cold hot plate:
    no claim.
12. **"That's not theirs" is worded "Wrong order."** The spec's line uses a they-form for a person, which the owner's
    rule rules out. *Undo:* another wording the owner picks.
13. **"Tell them" is worded "Say we're out of it"** on hints, for the same reason. Other new hint lines: "Take the
    order", "Hand over the %s", "Waiting for a %s", and "Out of that." before it on the till.
14. **Choosing again:** from their own wants, in the order they drew them, on that till's list and not out; with none,
    "No worries, another time", counted nowhere.
15. **Prep staff make the oldest Make it order's dish** at a table in that zone unless someone's already making it there;
    a lot of five covers several orders. Staff never fry (as the hot food session built them), so a fried order waits
    for one of us.
16. **Counter hands carry only their own till's orders; Whatever's-needed hands their zone's.** Saying it's out comes
    before carrying, because it's quick and frees the customer.
17. **The Orders list:** bottom left, hidden in build mode (the tray takes the bottom) and on the map, lifted above the
    hotbar when they'd overlap; heading "Orders"; dish words from each dish's single name ("Garden salad", "Bag of hot
    chips"); Ready in green and Out of it in red, the open-and-closed board colours.
18. **Order tags** hide in build mode and behind a panel, as storage markers do; one tag per build per dish.
19. **F on a waiting customer** in front of me comes before sitting down, when I hold a plate or their order is out.
20. **Two small generic additions on hot food files:** `Dishes.made_from` and `Dishes.makers`, and a `makers` list in
    the zones index, so the oven needs no code here.

## For the owner, and out of scope

- **For the hot food session (stove and oven, after step 2):** a cooked-to-order dish (`plates_in: []`) is never in
  `Tills.dishes_kept` today, so no till would offer it; `dishes_kept` should count it by its `made_at` station in the
  zone. Their spec asks about 4 minutes of waiting for cooked-to-order dishes; this step's figure is 150 s, so they'll
  want a longer wait for those (a per-dish figure). Add each oven dish to `Dishes.made_from`.
- **Regulars on The Usual** ("Mick's usual" on the list, no icon over them) wait until The Usual is built.
- **Staff frying**, and the Cook job, are the hot food session's.
- **Counting run-outs on the morning card** (how many left with "No worries, another time"): not asked for; nothing
  counts them.
- **1b's decide-later #8** (wanted_dish costing 10 to 18 ms a step on a big land): this step's caches (plate stores and
  a station's reach per `Zones.index`) could serve `wanted_dish` too; not done here.
- **Step 3** (the menu board's meal at a Take orders only till goes on the Orders list): planned with step 3.

## Self-review

- **Spec coverage:** the Take orders only switch (Task 1); the one question by `plates_in`/`made_at` with no
  station-specific code (Task 2); order, sit or stand, 150 s patience, ring (Task 3); claims, F to hand over, pay plus
  $1 at a seat (Task 4); Out of it at the till and after, choosing again, "No worries, another time" (Task 5); staff
  take, tell, carry and make, in the spec's order (Task 6); the list, tags, ticket words, hints (Task 7); seen in the
  game, changelog, calls (Task 8). The Usual and step 3 are left out, as listed.
- **Each review focus line has its test** in the task that owns the code: 1 and 3 and 4 in Task 3 (the joiner in
  `test_session.gd`), 2 and 5 in Task 4.
- **Names line up across tasks:** `state.meal_orders` fields `{dish, till, zone, n, where, seated, state, by, plate,
  station}`; `MealOrders.READY/MAKE/OUT`; `Service.at_till/take_order/bring/tell/claim/reclaim/drop/seated/poke/
  work_out_now/make_next/end_of_day`; `Traffic.wait_for_food/fed/choose_again/customer_spot`; requests `till_orders`,
  `bring`, `tell`.
- **Timing tests:** `test_working_out_orders_is_cheap` (Task 2) and `test_staff_with_orders_are_quick` (Task 6) match
  the runner's speed pattern; nothing else keeps to the clock.
- **Words:** every new player-facing line is in `MealOrders`, `TillCard` or `Main`'s hint statics, and
  `test_no_word_says_they` checks the constants.
