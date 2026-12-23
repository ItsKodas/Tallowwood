# Business Management step 3: Promotion

Written and reviewed on 20 December 2026, and brought up to date on 23 December against `2387e2c`. It's three parts,
built in order, each by one agent from this file. Line numbers are from `2387e2c` and only say where to look.

**Goal.** The road sign shows up to three promoted things under its name, each lit only while it's on offer. A lit good
can pull in a passing driver who wasn't stopping (1 in 12 each), and a lit dish brings a tenth more hungry drivers. A
menu board shows one meal's picture: hungry drivers at its till are twice as likely to order it, a goods buyer served
there may add it (1 in 10), and a rester or paid-up buyer walking past may stop for it (1 in 20). Someone who came for a
promoted thing and finds it gone says "Sign said firewood, mate", and the morning card counts it.

**Spec.** `docs/superpowers/specs/2026-12-19-business-management-design.md`, "Step 3: Promotion", with its notes of 23
December.

**What keeps it ours.** Theme-park and Kairosoft games sell timed campaigns that raise demand whatever's in stock. This is a
free sign by the road whose lines light only while the thing is really there, and a broken promise is said out loud by the
driver. Don't add a campaign screen, a budget, a timer or a popularity bar.

## Rules for every part

- **No tests.** The owner said so. Write no test files and run none. Each part ends with "Try it": what a throwaway
  script outside the repo should show. The scripts set their own `Session.folder` and an override user folder.
- Game windows open on the side monitor (`--position 4640,90`) without keyboard focus. Never turn the camera. Close any
  Godot you started by its process id.
- **The host owns everything.** Clients only ask. Both new requests **set** a value and never flip one, and work from
  town.
- Words are pixel text. Never "they", "them" or "their" for one person, and no "a" or "an" before a name. Every new line
  is a constant.
- **Any making path must work for any business.** Never loop over `Things.GOODS` (it holds 432 pastries) in anything that
  runs more than once a click. Use `Things.IS_GOOD` and what tills sell.
- Nothing new goes in the traffic packet. Commit `.uid` files, keep files LF, no bare `git stash`, no push.
- New functions in `traffic.gd` go just before the barbecue section (about line 3576).

### What can be promoted, and what each kind does

| Kind | On the sign | On a menu board | What the sign does |
|---|---|---|---|
| Goods (wood, pumpkins, flour, wheat) | yes | no | goods pull: 1 in 12 passing drivers |
| Bread and baked pastries ("shelf food") | yes | yes | goods pull, as they're picked off a shelf and paid for |
| Dishes (salads, chips, wings) | yes | yes | hungry pull: a tenth more hungry drivers |

Hungry drivers only ever want dishes (`Wanting.draw(Dishes.ALL, ...)`), which is why bread and pastries pull as goods do.
Tools, planks, raw pastries and town goods can be on a till, but no driver comes for them, so they can't be promoted.

### On offer, and lit

- **A till lists a thing** (`Promotion.lists`) when `Tills.sells` has it, or it's a good and the till's Everything here
  applies (`Tills.everything_applies`), or it's a baked pastry and Every pastry applies (`Tills.every_pastry_applies`).
  `Tills.sells` alone isn't enough: under those two chips it only gives what's in stock now, so a pie that's sold out
  would say "no till sells it" when it's only out.
- **A good is on offer** when `Homestead.on_offer(state, traffic.carried_goods())` would have it. `lit` asks only the shops
  that list it, for the same answer.
- **What's to hand for a dish at a till** (`Promotion.to_hand`): one pretend order, asked of what's left once every
  waiting order's worked out, so a plate an older order has spoken for doesn't count. It gives `READY`, `MAKE` or `OUT`, and
  doesn't look at whether anything's open. It takes no plate, so any number can be asked, each as if it were the only one.
- **The waiting orders are worked out once for each `lit`**, not once for each till and dish. `MealOrders.work_out` is in two
  parts for this: `work_out_waiting(state, orders)` does everyone waiting and keeps what's left, and `one_more(state, order,
  so_far)` asks one more of it. `work_out` is built on the same rules and gives what it always did.
- **A dish is on offer at a till** when the place isn't closed, `Tills.menu(state, till)` has it, and it's `READY`, or
  `MAKE` with someone on staff who could make it now (`Staff.could_make_now`). This is the same at Take and serve and at
  Take orders only, because staff now cook for both. A dish only a player could make stays dim.
- **Lit** means on offer: a promoted thing anywhere, a board's meal at its own till. **Dim** means shown but not lit. A dim
  thing pulls nobody and has one reason, the first that applies: `"closed"` (the whole stop), `"unsold"` (no finished
  till lists it), `"off"` (every finished till that lists it is closed: switched off, or its front's walled in), `"unmade"` (a
  dish some open till could have made from what's here, but nobody on staff would) or `"out"`. Goods and dishes alike.
- **Can feed** (`Traffic.can_feed`) is looser, for people already here: `READY` or `MAKE`, or it's in the fryer (cooking,
  or hanging hot), or a plate of it's in hand within `MealOrders.HELD_WITHIN` of the till. It ignores open and shut, so
  closing lets down nobody who's already queueing.

### State, changes and requests

| | What | Kept |
|---|---|---|
| `state.promotes` | `[item]`, at most three, in the order they went up | saved |
| `state.promoted_by` | `{item: name}` | saved |
| `state.promo_lit` | `{"things": [item], "dim": {item: reason}, "boards": {id: {meal, till, lit, why}}}` | reset on load |
| `state.board_meals` | true once old boards have their meal | saved |
| a menu board's `meal` | item, or `""` | saved |
| `today.let_down`, `today.boards_sold` | `{item: how many}` | the day |
| `today.sign_brought` | how many drivers | the day |

- Changes: `{"do": "promotes", "list", "by"}` and `{"do": "promo_lit", "lit"}`. A board's meal goes by `set_build`.
- Requests, both in `Homestead.ANYWHERE`: `promote {what: String, is_on: bool}` and `board_meal {id: int, meal: String}`.
- Joiners get it all in the welcome, which sends the whole state. `end_day` merges all of `today` into the report, so the
  three counts reach the morning card with no more work. Use `today.get_or_add`, as `_blank_day` needn't change.

---

## Part A: the sign

**Files:** new `game/rules/promotion.gd`; `game/sim/homestead.gd`, `game/sim/traffic.gd`, `game/sim/staff.gd`,
`game/view/panels/morning_card.gd`.

### A1. `rules/promotion.gd` (`class_name Promotion`, all static)

Figures, from the spec unless marked:

```gdscript
const MOST := 3
const SIGN_PULL := 1.0 / 12.0
const DISH_MORE := 0.1
const BOARD_PULL := 2.0
const ADD_ON := 0.1
const WALK_BY := 0.05
const WALK_BY_WITHIN := 3.0  # planner's: "a few tiles"
const BOARD_WITHIN := 4.0    # was OldShops.MENU_WITHIN
const NOTHING_LIT := {"things": [], "dim": {}, "boards": {}}  # stored only as duplicate(true)
```

Words:

```gdscript
const SIGN_SAID := "Sign said %s, mate"
const NOT_SOLD := "No counter, bell or box sells that."
const ROOM_FOR_THREE := "The sign has room for three."
const UP_BY := "Up by %s"
const DIM_WORDS := {"out": "out of that", "unmade": "none made yet", "off": "its till is closed", "unsold": "no till sells it now",
	"closed": "we're closed"}
const DIM := "Dim: %s"  # Y's; the tags in the world put the reason in brackets
```

Functions:

- `can_promote(item) -> bool`: `Things.IS_GOOD.has(item) or Dishes.is_dish(item)`. Neither has cut chips or raw pastries.
- **`seen`**, the last argument of `lists`, `to_hand` and `on_offer_at`: `{}` unless given. It
  keeps what each till sells (`Tills.sells_once`), whether it's open (`Tills.is_open_once`), what the waiting orders leave and
  which dishes only we could make (`unmade`, for `_why_dim`).
  Hand the same one to every question asked at one moment, then drop it: it's wrong once anything changes. `lit` makes one.
- `lists(state, till, item, seen := {}) -> bool`: as above.
- `promotable(state) -> Array`: everything finished tills in any zone sell now (`Tills.sells`, open or shut) that
  `can_promote`, each once: dishes in `Dishes.ALL` order, then goods in the order the tills list them.
- `tidy(list: Variant) -> Array` and `tidy_by(by: Variant, list: Array) -> Dictionary`: a broken save made sound. Strings
  that `can_promote`, each once, the first `MOST`; names only for those. Anything of the wrong type gives `[]` or `{}`.
- `sign_words(item) -> String`: what the sign says, in capitals. `on_sign` if it has one, a baked pastry's short name, or
  else `name`.
  - **A pastry's short name** comes from `Pastries.parts_of`: its different fillings in `Pastries.FILLINGS` order, by their
    `word`, at most two, joined by " & ", then `SHAPES[shape].words`. No "plain-crust", "double" or "triple". So
    `CHICKEN & PUMPKIN PIES`, never the 48-letter full name, which would be drawn at 0.05 m a letter. The longest is
    `STRAWBERRY & PINEAPPLE PASTIES` (149 dots, letters about 0.08 m). `PixelFont` has "&", "," and "-".
- `said_words(item)`: the same in lower case, for speech and the card. `one_words(item)`: one of it: a pastry's short name
  with `SHAPES[shape].word` ("chicken & pumpkin pie"), or else `Things.ITEMS[item].one` ("garden salad", "loaf of bread").
- `to_hand(state, till, dish, seen := {}) -> Dictionary`: `{state, plate, station, order}`. `order` is the pretend order,
  `MealOrders.entry(dish, till, kind, Plot.middle_of(build), Zones.zone_of(state, till), n)` with `n` one past the highest
  waiting order's, given to `MealOrders.one_more`.
- `on_offer_at(state, till, dish, can_make: Callable, seen := {}) -> bool`: as above. `can_make` is called with `(till, order)`, only on
  `MAKE`.
- `lit(state, carried, can_make) -> Dictionary`: the whole of `promo_lit`. Returns `NOTHING_LIT.duplicate(true)` at once with
  nothing promoted and no board showing a meal. A good is on offer when an open till that `lists` it has one in its own shop
  past what's kept and what's being carried (`Tills.spare_in`): `Homestead.on_offer`'s rule, without going through every
  shop's shelves for every good, which takes 2.7 ms on a big land. A dish stops at the first till it's on offer at. Part A leaves `boards` empty.
- `lit_goods(state)`, `lit_dishes(state)`: `promo_lit.things`, split. `dim_words(state, item)`: its line, or `""`.
- `sign_at(state) -> Variant`: the x of the finished road sign's middle, or null. There's only ever one
  (`Homestead.ONE_SIGN`). Cached while `is_same(Zones.index(state), ...)`: any build put up, moved, finished or taken down
  makes a new index.
- `hungry_more(lit: int) -> float`: `1.0 + DISH_MORE * lit`. `came_for_share(lit)`:
  `DISH_MORE * lit / hungry_more(lit)`, the share of hungry drivers who are the extra ones.

### A2. `sim/homestead.gd`

- `start` (197): `"promotes": []`, `"promoted_by": {}`, `"board_meals": true`.
- `_init` (218): tidy `promotes` and `promoted_by`, and set `promo_lit` to `NOTHING_LIT.duplicate(true)` beside
  `rest_open`. An old save has none of them and starts with nothing promoted.
- `apply` (beside `"rest_open"`, 652): the two changes.
- `ANYWHERE` (101) gains `"promote"`. `_request` gains it beside `"till_orders"`, checked with `_are`.
- `_promote(name, what, is_on)`: not `can_promote`: `NONSENSE`. On and already up: `""`, and whoever put it up stays. On and
  not in `promotable`: `NOT_SOLD`. On with three up: `ROOM_FOR_THREE`. Off: gone, with its name. Then
  `traffic.work_out_lit()`, so the asker sees it light at once.
- `box_sale` (3119) gains a last argument, `is_extra := false`, which puts `"extra": true` on its sale as `sell_goods` does.
  Part B needs it.

### A3. `sim/staff.gd`: `could_make_now(till: int, order: Dictionary) -> bool`

True when some station could make the order's dish and someone here would. It follows `_call_cook`, `_call_keeper` and
`_make_for_order` (2082–2240), without changing them:

- The dish is made at a prep table (`Dishes.made_at(dish) == "prep_table"`). Staff never fry.
- Go through **every** station in `MealOrders.makers_for(state, order, dish)`, not just the first: it must pass
  `MealOrders.can_make_at` and have fridge room (`service._lands_near(station, order)`).
- For that station, some walker who's on shift (`is_on`) and not `"home"` or `"gone"` is one of:
  - a Prep hand whose post is the station;
  - a Whatever's needed hand: at Take and serve, one who `covers` the till; at Take orders only, one whose `works_in` is
    `ANYWHERE` or the station's `Zones.kitchen_zone`;
  - a Counter hand who `covers` the till. Hands keeping a till make a dish when nobody else can. At Take orders only, not while
    a Whatever's needed hand here covers the till too: `_call_keeper` leaves it to that hand, even one whose Works in doesn't
    reach the table. (That gap is older, and stays.)

### A4. `sim/traffic.gd`: what's lit, and pulling drivers in

- `work_out_lit()`: `Promotion.lit(state, carried_goods(), _home().staff.could_make_now)`, sent only when it differs from
  `state.promo_lit`. Sets `_lit_goods` every time (host only), `_sign_x` (`sign_at`), and with a good lit `_reads_early`: the
  kinds in `KINDS` with a bay they could use (`Parking.has_usable`, which keeps the land's bays until something's built) or,
  for `USES_SPACES`, a car space with a way in and out. Called last in `step`'s once-a-second block (312–320), and
  by the two requests.
- Rolls for scripts to force, beside `else_roll` (209), each `-1.0` for luck: `sign_roll`, `came_for_roll`.
- **`hurried`**: set in `add` (1140) on a near-side car with `kind == ""` that drew no wants and isn't resting. Everything
  else that calls `add` (staff, trucks, the ambulance, `add_hungry`, `call_in`) passes a kind, so is never hurried.
- `_may_read_sign(vehicle) -> bool`, cheapest first: `hurried`; `_lit_goods` isn't empty; `sign_at` isn't null and the car
  is ahead of it by less than `READS_FROM`, or its kind is in `_reads_early` and `x < Plot.SIZE.x + DECIDES_BEFORE`. That's
  where `_can_decide` has everyone else decide: any later and the car park or bays up the road are behind them. It must not
  call `_can_decide`, `_sign_ahead` or `Parking.usable`, which go through every build, so it reads what `work_out_lit` last
  had. It's a new last `elif` in `_drive`'s DRIVING chain (1296), calling `_think_about_stopping`.
- `_think_about_stopping` (1568): take the "on offer, with a till for it" filter out as a Callable, `is_sold`. After it
  gives `wanted`, and before `vehicle.wants = []`, call `wanted = _sign_pull(vehicle, wanted, is_sold)`.
- `_sign_pull(vehicle, wanted, is_sold) -> Array`:
  - A car with something in `wanted`, or that we rang, gets it back untouched. Drivers already stopping are unaffected.
  - Otherwise erase `hurried` and roll once for each of `_lit_goods` that passes `is_sold` now, against `SIGN_PULL`.
  - None pulled: `[]`, and they drive on. Both ways the car never rolls again, because its mark and its wants are gone.
  - Some pulled: `vehicle.for_sign` is the first. Give the pulled ones, then other wants that pass `is_sold`: a fresh
    `_pick_wants()` if the car was hurried, so "Anything else?" can apply.
- `_send_in` (2714) and `_join_queue` (569) copy `for_sign` to the shopper.
- **A pulled driver buys one or two of a promoted pastry** (`PASTRIES_FOR_SIGN := [1, 2]` in `Promotion`), not the two to
  six an ordinary buyer does. That's times the square root of `more_hands()`, rounded (`Promotion.pastries_for_sign`): 1 or 2
  alone, 1 or 3 with four here, 2 or 3 with six. Everything else grows by `more_hands()` in full. It holds only for the baked pastry in `for_sign`: other goods, their other wants, and
  drivers who were stopping anyway buy as they always do.

### A5. `sim/traffic.gd`: paying, and the let-down

- `_paid(shopper)`: called once for each sale a shopper pays for: in `served` (755), both branches; in `fed` (792); and in
  `_pay_at_box` (3067) when `got > 0`. If they have `for_sign`, `today.sign_brought` goes up by one and `for_sign` is
  erased, so it counts once. Then `bought = true`.
- `_let_down(shopper, item)`: out of any line (`_off_the_line`), says `SIGN_SAID % said_words(item)`, adds one to
  `today.let_down[item]`, and `_head_back`. It isn't giving up.
- Goods. `_find_goods` (2769): `for_sign` set and not in the offer any more: `_let_down`, and look for nothing else.
  If the whole stop closed while they parked, they leave as anyone does there, saying and counting nothing.
  `_pick_up` (2864), `sold_out` (3013) and `_pay_at_box`: where they say `OUT` to someone whose `item == for_sign`, count the
  let-down and say `SIGN_SAID` instead. Anyone else still hears "Oh, you're out".
- Dishes. `_queues` (590): just before a front customer's meal ticket is made, if `for_sign` is what they ordered and
  `can_feed` is false, `_let_down` and make no ticket. Once there's a ticket, step 2's rules hold.
- `can_feed(till, dish)` and `_plate_near(till, dish)`: one of us within `MealOrders.HELD_WITHIN` of the
  till, awake and not knocked out (`Service._can_bring`), with more in `Service.in_hand(person, dish)` than they're bringing to
  orders, or a walker that near carrying it for nobody's order who `Staff.is_servable`. In `can_feed` only, a fryer in
  `MealOrders.makers_for` with the dish cooking (not burnt) or hanging hot counts too (`Frying.has_coming`).

### A6. `sim/traffic.gd`: promoted dishes

- `_send_hungry` (433): `many` is multiplied by `Promotion.hungry_more(lit dishes)`. Each driver it adds is, at
  `came_for_share`, one the sign brought: a lit dish picked at random goes first in `hungry` and is their `for_sign`.
- `_think_about_eating` (516): with `for_sign` set, narrow `ids` to counters whose menu has it and that `can_feed` it.
  Do this **after** `_can_decide` passes, just before the shortest line is picked, as `can_feed` is too dear for every
  step. `ordered` is then `for_sign`. With no such counter, erase `for_sign` and decide as anyone does; that isn't a
  let-down, because they never stopped.

### A7. `view/panels/morning_card.gd`

Two notes in `noted` after `"no_way"`, read with `report.get` so old reports still load:

- `SIGN_BROUGHT := "The sign brought in %d %s."` (driver, drivers), when over 0.
- `LET_DOWN := "%d %s found the sign's %s gone."`, with the total, then `Things.names` of `said_words`, each once.

`DROPS` gains `"sign_brought"` and `"let_down"`, in that order, after `"no_space"`.

### Try it (Part A)

- **The numbers:** 6,000 near-side cars at noon with three lit goods and everything on offer: about 30% more goods stops
  (32% at dusk). 400 lunch hours with three lit dishes: about 30% more hungry drivers.
- **Reading the sign once:** with `sign_roll` 0, a car that has stopped and left, given up its space, missed its roll, or been
  turned away from a rest or a feed never pulls in for the sign afterwards.
- **Already stopping:** a car that wants stone and wood, both on sale, keeps both in that order with wood promoted.
- **Let-downs:** empty the crate while a pulled driver walks, and again just before the pick-up: "Sign said firewood, mate"
  each time, `let_down` 1 each, no give-up. A buyer who wanted wood anyway says "Oh, you're out".
- **Sold out, not unsold:** a counter on Every pastry sells its last promoted pie: the reason is `"out"`. Take Every pastry
  off: `"unsold"`. Close the place: `"closed"`.
- **Its till is closed:** switch off the only till that lists a thing, with the stop open: `"off"`, whether there's any left or
  not. With a second till open that lists it: lit, or `"out"` with none left.
- **Make it:** a promoted garden salad with makings and no plate is dim with nobody hired, and lights with a Prep hand at
  that table, a Whatever's needed hand covering the till, or only a Counter hand at it. Hot chips never light that way.
- **Closing while someone queues** for a promoted dish: they're still served. Closing while a pulled goods driver parks: they
  leave, with nothing said or counted.
- **A car park up the road:** with the roadside marked No parking and a car park near the far edge, a pulled car or ute books a
  space, as an ordinary one does. Caravans and semis still decide 32 tiles from the sign, unless there's a bay for them.
- **A plate on its way:** a friend 8 tiles off with the last salad: the driver at the front gets a ticket. Asleep, knocked out or
  31 tiles off: let down.
- **No sign:** take it down with things promoted: nobody's pulled, and the list stays.
- **Old saves and joiners:** a save with no `promotes` opens with `[]`, one with rubbish in it opens tidied, and a PC that
  joins has the same `promotes`, `promoted_by` and `promo_lit` as the host.
- **Cost on a big land** (thousands of builds, three things promoted): `work_out_lit` under 4 ms, and `_may_read_sign` for 60
  cars under 0.1 ms a step. If either's over, stop and report which part costs it.

---

## Part B: the menu board

**Files:** `game/rules/promotion.gd`, `game/rules/old_shops.gd`, `game/sim/homestead.gd`, `game/sim/traffic.gd`,
`game/sim/kitchen.gd`, `game/sim/service.gd`, `game/view/panels/morning_card.gd`.

### B1. Its till and its meal (`Promotion`)

- `can_show(item) -> bool`: a dish, or shelf food: `item == "loaves" or Pastries.is_baked(item)`. It's in `Things.ITEMS` too,
  as for `can_promote`: `is_baked` only looks at how the name starts, so a broken save could put up a pastry that isn't real. Raw produce, flour and
  wood aren't meals.
- `till_by(state, board: Dictionary) -> int`: the finished counter or bell (`Dishes.is_serving_spot`, never a box) whose first
  queue spot is nearest the board's middle, within `BOARD_WITHIN`; the lower id on a tie; 0 for none.
  `OldShops._counter_for` becomes a call to it, and `MENU_WITHIN` goes.
- `boards(state) -> Array`: `{id, till}` for each finished board, lowest id first, from the `boards` lists of
  `Zones.index(state)` (every zone, and 0). Those lists hold unfinished boards too, so check `left`. Cached on the index,
  as `sign_at` is. `till_of(state, board)` and `boards_of(state, till)` read it.
- `meals_at(state, till) -> Array`: what the till sells now that `can_show`, **dishes first**.
- `board_meal(state, board) -> String`: its `meal` while it has a till that `lists` it, else `""` (blank). Using `lists`
  keeps a sold-out pie on the board, dim, rather than blank.
- `lit` now fills `boards` for every board that isn't blank: a dish is lit when `on_offer_at` its till; shelf food when
  the till's open and `Tills.spare_in` its zone finds one past what's kept and what's being carried to a till. That's
  `Homestead.on_offer`'s own rule asked of one shop, not all of them, so a board alone doesn't cost its 2.7 ms. Ask with the `seen` that `lit` already has
  (and `Tills.is_open_once`), so the waiting orders and each till's list aren't worked out again for each board.
- `lit_meals_at(state, till) -> Array`: meals of that till's lit boards, lowest board first, each once.
- Words: `NOT_ON_LIST := "That isn't on the list there."`, `NO_TILL := "Stand it by a counter or bell first."`,
  `ADDS_ON := "Throw in the %s too"`, `WALKS_IN := "That %s looks the go"` (both with `one_words`).

### B2. The request, and old saves (`Homestead`)

- `ANYWHERE` and `_request` gain `"board_meal"`. `_board_meal`: not a finished menu board: `GONE`. `meal` neither `""` nor
  `can_show`: `NONSENSE`. No till: `NO_TILL`. Not in `meals_at`: `NOT_ON_LIST`. Otherwise `set_build(id, {"meal": meal})`
  and `traffic.work_out_lit()`. `""` is None, and is always allowed on a finished board.
- `_init`, after the old shops are converted and `Zones.builds_changed()`: once, for a save without `state.board_meals`,
  every finished board's `meal` is the first of `meals_at` its till, or `""`; its old `menu` and `is_open` go. Then
  `board_meals = true`. (`Discovered.for_old` runs after this, in `net/session.gd` 268. That's fine: land with no record
  knows every dish.)
- Boards built from now on start blank.

### B3. Better odds (`Traffic._think_about_eating`)

`ordered` is `for_sign` if Part A says so, else `Promotion.pick_dish(wanted, lit_meals_at(state, best), roll)`: a weighted
pick, `BOARD_PULL` for the board's meal and 1 for the rest. `dish_roll`, and `meal_roll` and `walk_roll` below, are
`-1.0` for luck, as Part A's rolls are. A board showing shelf food changes nothing
here, because hungry drivers don't order it.

Take the count of parked hungry cars out as `_hungry_parked()`, and `has_hungry_room()` for the cap
(`roundi(Dishes.MOST_PARKED * more_hands())`), and use them here.

### B4. The add-on (`Traffic.adds_meal`, called by `Kitchen.hand_over_goods`)

`adds_meal(id, till, by, basket) -> bool`, called after the basket's sold and before the ticket's cleared. True means they're
staying for a meal, so `hand_over_goods` returns `""` there. Otherwise it goes on as today.

- Roll `meal_roll` against `ADD_ON` for one of `lit_meals_at(till)` that aren't in the basket, each as likely
  (`Promotion.pick_meal`). None: false.
- Not for someone already `tempted`, nor if the place or till has closed or the meal's come off the list since the board was
  last worked out (up to a second ago).
- Mark **every** board of that till in the shopper's `passed`, whatever the roll and even with nothing to add, so nobody who said no at the counter is
  asked again by the same board on the way out.
- Then, for the meal picked:
  - **Shelf food:** if `Tills.spare_in` has one that nobody else is carrying, `sell_goods(meal, 1, till, by, true)`. If it sold, they say `ADDS_ON` and it's one more in
    `today.boards_sold`, and they're marked `has_added`: no board asks them again, and it isn't counted twice. Give false: it's in the same basket, with no ticket and no cap.
  - **A dish:** only if `can_feed` and `has_hungry_room()`, and at Take and serve, when it's `MAKE`, only with
    `Dishes.STAFF_MAKE_IN` (60 s) of patience left. Staff took 50 to 56 s from the start: 45 at the table, the rest walking. At Take orders
    only they go and wait, with new patience. `_to_meal(shopper, till, meal)`, they say `ADDS_ON`, and the
    till's ticket becomes `{"id", "dish"}` with `served_by` `""`. At Take orders only it has `"order": true` too, and then
    `service.ticketed(till)`; at Take and serve, `service.plated(till)`, so staff make it if there's no plate. Give true.
- `_to_meal`: if they were buying goods, `unpaid` is false and `_paid` runs first (`served` doesn't, on this path). Then
  `item` `""`, `hungry` `[meal]`, `ordered` meal, `orders_only` as the till is now, `tempted` true, and their car's
  `hungry_for` is the till, so the cap counts them. They stay at the front, and their ring goes on as it was.

**One customer, counted once.** `_count_deeds` counts every sale without `extra` as another customer served. Add
`has_bought(id)` (the shopper's `bought`), and pass it as `is_extra`, or merge `"extra": true` into the sale, in
`Kitchen.hand_over` (466), the first `sell_goods` of `hand_over_goods` (485), `Service.bring` (434) and `_pay_at_box`'s
`box_sale`. `bought` is set after the sale, so a first sale still counts.

### B5. The walk-by (`Traffic._tempt_walkers`)

Once a second, straight after `work_out_lit`. For each lit board, each shopper who:

- is walking (`doing` `"back"` or `"to_seat"`, `way` not empty) and not `is_stuck`, `eats`, chatting, `tempted` or `has_added`;
- is resting or has `bought`, and isn't `put_off`: that's set on anyone who gives up, is let down, finds it gone or finds every
  line full, so a rester who did is left alone too;
- has no `counter`, `awaits`, `ordered` or `unpaid`, isn't carrying a plate, and isn't `applying` or
  stepping out of a car's way;
- is within `WALK_BY_WITHIN` of the board's middle and hasn't it in `passed`.

Mark every board of its till `passed`, so a lot of boards round one till stop nobody more than one does, and roll `walk_roll`
once against `WALK_BY` for one of `lit_meals_at` that till (`pick_meal`, as the add-on does). If the place and till are open, they give up their seat
(`_leave_seat`), lose `ends_at` and any `wait`, say `WALKS_IN`, and:

- **A dish** (needs `can_feed`, `has_hungry_room()` and a line shorter than `Dishes.QUEUE`): `_to_meal`, then
  `_queue_at(shopper, till)`.
- **Shelf food** (needs `has_till_for` it in the board's zone, before the seat's given up): they buy one off the shelf:
  `tempted` true, `many` 1, `adds` false, `doing` `"in"`, then
  `_find_goods(shopper, [meal], zone)`. `_find_goods` gains a last argument, `in_zone := 0`, that keeps it to storage in the
  board's zone. If that leaves them `"back"`, there was no way to it: `_head_back`. `paid_for` keeps what was in their hands already, so if the pie's gone or can't be paid
  for they walk off with that (`_put_down`).

Boards are put in squares first, so each walker only looks at those in their own square.

`_paid` adds one to `today.boards_sold[ordered or item]` for a `tempted` shopper. They're never tempted twice. A rester who was
goes home after, rather than shopping on getting up: they'd still have `ordered`, and be given the dish again for goods. And
`_make_room` doesn't pick a rester who's eating or waiting for food.

### B6. The morning card

`BOARDS_SOLD := "The menu boards sold %s."`, after `"sign_brought"`: `Things.names` of `Promotion.counted(boards_sold)` ("3 garden
salads and 1 fruit cup"): `Things.some`, but a pastry by its short name, and two called the same added together. It goes in `DROPS` just before `"sign_brought"`.

### B7. The numbers, worked out again from today's constants

| Case | More | How |
|---|---|---|
| Three lit goods, noon / dusk | +30% / +32% goods stops | 0.6 × (0.88 or 0.92) × 0.2297 ÷ 0.4 |
| Three lit dishes | +30% hungry drivers | 3 × a tenth |
| The board, dusk, solo | +21% meals | 0.6 add-ons and 0.036 resters, against 3 meals an hour |
| The board, lunch, solo | +8% | fewer cars go by |
| The board, dusk, if every paid-up buyer walks past one too | about +31% | up to 0.3 more an hour |
| Three dishes and the board, dusk | about 1.5 times | 3.9 + 0.64, against 3 |

The old plan said 1.58 for the last one: it multiplied where it should have added. **A figure that comes out different is
reported, not tuned.**

What one sign pull earns, at the four an ordinary driver buys: grass $4, bread $12, wood $16, stone $20, flour $24; $18 to
$24 for the bulky crops; $28 to $72 for sausage rolls; $120 for chicken & pumpkin pies ($30 each), and up to $180 for the
dearest. At dusk three lit goods bring about 1.9 drivers an hour, so everyday goods make about $30 an hour, three dishes
about $7, and three pies about $85 at one or two each (it would be $230 to $340 at two to six). See "For the owner".

### Try it (Part B)

- **Which till:** a board near two counters picks the nearer front, never a box. Move it, or take the counter down, and it
  goes to the next one, or blank.
- **Off the list:** take its meal off and it's blank; put it back and the meal's back. On Every pastry, a sold-out pie stays,
  dim.
- **Old saves:** a save from 0.11.0 with a board by a counter opens on that counter's first dish, and picking None
  survives a save and load. A board built after that starts blank. A joiner sees the same.
- **Add-on, a dish** (`meal_roll` 0): wood paid for, a garden salad ticket at the front, the line said; served by a player
  and, in another run, by a Counter hand, with the plate made if there's none. At Take orders only it goes on the
  Orders list. Giving up keeps the wood's money. `today.served` goes up by one, not two.
- **Add-on, a pie:** two sales, no ticket, one customer.
- **Nothing to hand, or over the cap:** they pay and go.
- **Walk-by** (`walk_roll` 0): a rester and a paid-up buyer turn back for it, and someone who found the shelf empty doesn't.
  A missed roll isn't rolled again at the same board. Closed, dim, or four tiles away: nobody turns.
- **The table above,** with 6,000 seeded dusk cars.

---

## Part C: what players see

**Files:** `game/view/panels/business/sign_tab.gd`, `till_card.gd`, `business_panel.gd`, new `pick_grid.gd` beside them;
`game/view/builds.gd`, `game/view/screen/icons.gd`, `game/view/main.gd`, `game/rules/things.gd`; `game/CHANGELOG.md`,
`docs/code-map.md` (a line for `promotion.gd`), the spec.

### C1. A grid to pick from

`PickGrid` (`pick_grid.gd`, a `GridContainer`, two columns, `TillCard.WIDTH` wide): a `ShopPicker.Pick` for each thing, so
each has its icon, name and price. Pastries look alike as icons, so icons alone won't do. `_init(items, lit, on_pick)`;
`picks` is `{item: Pick}`; those in `lit` have `is_main`. Pass `shows_in` as `ShopPicker` does if the list scrolls.

### C2. Y's Sign tab

Between `name_words` and `rest_words`. The tab has no Open button of its own (it's at the top right of Y).

- A tile for each promoted thing, in order: icon, its **full** name (`Things.ITEMS[item].name`, as the sign shortens a
  pastry's), and an x (`TillCard.Off`, tooltip `TAKE_OFF`) that asks `promote` off. Under it `UP_BY`, faint, if there's a
  name. Under its name it says `LIT := "Lit"`, or while it's dim, with the name faint, `Promotion.DIM % Promotion.dim_words`.
- Under the tiles, faint: `WHAT_FOR := "Lit ones bring drivers in. Dim ones don't."` With no road sign up, the tab's first line is
  `NO_SIGN := "No road sign up. Build one by the highway to bring drivers in."`, and every tile's dim: `NOT_UP := "no road sign up"`.
- `NOTHING_ON` when there are none. `PROMOTE` button, hidden at three, opens a `PickGrid` of `Promotion.promotable`. Picking
  asks `promote` on. Nothing to pick: `NOTHING_SOLD`.
- Words: `PROMOTE := "+ Promote"`, `TAKE_OFF := "Take %s off the sign"`,
  `NOTHING_ON := "Nothing on it yet. Pick up to three things to bring drivers in."`, `NOTHING_SOLD := "Nothing's for sale yet."`
- `refresh()` runs on every change of money, so **redraw the tiles only when** `promotes` or `promoted_by` has changed
  since they were drawn, and change what's lit in place: stock at its Keep back can flip every second. The open grid looks again once a second and only adds, as
  `ShopPicker._process` does, so nothing moves under the pointer.

### C3. The board on its till's card

Last on the card, under the tiles and the Keep line, one row for each of `Promotion.boards_of(state, till)`:

- `BOARD := "Menu board"`, or `BOARD_N := "Menu board %d"` with more than one; then a button with the meal's icon and name,
  or `NO_MEAL := "None"`. While the board's blank, `BLANK := "Shows nothing: pick a meal sold here"`, faint, under it.
- The button opens a `PickGrid` of `Promotion.meals_at` with a None button, each asking `board_meal`. It closes on a pick.
  Ask with `Session.ask` directly, not `_ask`: that emits `touched`, which is for the news about what a till sells.
- `has_board(id)`, for the panel. `is_old()` also compares each board's id and `meal`. Whether a grid's open is kept over a
  redraw, as `keep_boxes` is.

`BusinessPanel.refresh_for`: `"promotes"` and `"promo_lit"` refresh the Sign tab. A `"build"` that's a menu board now, or that
some card `has_board`, redraws the cards that are `is_old()`.

### C4. The board in the world (`main.gd`)

- The hint (2999) is `BOARD_HINT := "Click to choose its meal"`, or `Promotion.why_no_pick`: no till, or a till in no shop.
- `open_build` (1950) opens Counters on the zone of `Promotion.till_of`, and with no till, as today.
- `"promotes"` and `"promo_lit"` set `_signs_are_old`, beside `"rest_open"` (1602).

### C5. Drawing (`builds.gd`, `icons.gd`)

- `sign_rows` (356): after the top line, a row for each of `state.get("promotes", [])`:
  `{"text": sign_words, "kind": "promo"}` lit, `"promo_dim"` not. Then CLOSED and REST AREA as today. Closed, all are dim.
- `_paint_sign` (848) places rows by place in the list now (`elif i > 0` is always CLOSED). **Go by kind:** the first row is
  the top line, `"promo"` rows are the new lines, a later `"closed"` is the plate.
- `PROMO_LINE := 0.16`, `PROMO_GAP := 0.02`. The first line starts `PROMO_GAP` under the name's (`SIGN_TOP - SIGN_LINE`), so
  the third ends at 1.04, the bottom of the white board. The CLOSED and REST AREA plates don't move.
- Work out the dot from nine rows (seven of letters and the edge), not the picture's height, and from `SIGN_WIDE`. A comma's
  tail makes a taller picture, and would shrink its line.
- `_promo_picture(words, is_lit)`: as `_name_paint`, in `SIGN_INK`, or `SIGN_DIM := Color("bfb3a2")` for dim, kept by
  `Blocks.keep`. Faded ink, not see-through: the faces are cut out by alpha.
- `show_signs` (373) does menu boards too: `one.says = [meal, is_lit, is_unfinished]` from `promo_lit.boards`, and
  `_paint_board` when it changes: the meal's `Icons.texture`, or `Icons.faded`, 0.3 square, over the top of the dark front
  board (`BuildLook` 502: middle `(0, 0.5, -0.142)`, leaning by `Basis(Vector3.RIGHT, 0.2)`), just in front of it and facing
  out as the sign's faces do. Blank is today's chalk lines. `faces` and `says` are on every drawn build already.
- `Icons.faded(name)`: `_strike`'s fade without the red line, kept as `"faded " + name`. It works on pastries, as
  `texture` does.

### C6. Words on the build cards (`things.gd`)

- The sign (286): "Goes beside the highway, so drivers stop. Promote up to three things on it in Business to bring more in."
- The board (307): "Shows one meal its counter or bell sells, so more people order it. Pick the meal in Business."

### C7. The changelog, and the spec's calls

`game/CHANGELOG.md` has no `## Next version` now: 0.11.0 is at the top. Add the heading above it (or use it, if another
branch has added one), with:

```markdown
- The road sign promotes up to three things: goods, bread, pastries or dishes, picked on Business (Y)'s Sign tab from
  what's for sale. Each line lights only while there's some to be had, and Y says why when it's dim. A lit good can bring
  in a driver who'd have gone past, and a lit dish brings a few more hungry ones. Anyone who came for it and finds it gone
  says so.
- A menu board shows one meal, picked on its counter's card in Business: a dish, bread or a pastry. Hungry drivers there are
  likelier to order it, someone buying goods may add it, and someone walking past may stop for it. A new board starts
  blank. An old one shows the first dish its counter sells.
- The morning card says how many drivers the sign brought in, what the menu boards sold, and who found something gone.
```

In the spec, add "Calls made for the owner while building step 3" after the Sells tiles' calls: the planner's calls below, each
with its undo, and any the build made. Mark step 2's decide-later item 13 as settled: the board's meal at a Take orders only
till goes on the Orders list.

### Existing tests that name what this changes (edit, don't run)

- `test_old_shops.gd` 94: the comment names `MENU_WITHIN`; it's `Promotion.BOARD_WITHIN` now.
- Nothing asserts the sign's or board's `about`, or the board's hint. `test_sign_face.gd`, `test_business_panel.gd`
  (`test_the_sign_tab`, `test_f_opens_y_on_the_right_tab`) and `test_morning_card.gd` (`test_which_notes_can_go`) have
  nothing promoted, so their expectations stand. Boards in the test lands have no `meal`, so they stay blank.

### Try it (Part C): look at it in the game

At 1090x617 and 1600x900: a named place with a road sign and an honesty box selling wood; a café with a counter (garden salad
and wood), a prep table, a fridge and a menu board; a bakery counter on Every pastry with its own board; a Take orders
only counter; a picnic table by a board; dusk. Take a picture of each and look at it:

- the sign from the usual camera distance with FIREWOOD lit, GARDEN SALADS dim and CHICKEN & PUMPKIN PIES lit: can lit and
  dim be told apart? Then the longest lines, PUMPKIN AND TOMATO WRAPS and STRAWBERRY & PINEAPPLE PASTIES: can they be read?
  Then closed, all dim, with the CLOSED and REST AREA plates clear of them;
- a board lit, dim and blank, one with a pie on it;
- the Sign tab with none, with three (one dim, "Up by" a long name) and with the grid open; the till card with one board
  and with two, and its grid open; nothing cut off, and the tab scrolls;
- a let-down, an add-on and a walk-by, with their words over them;
- a second PC joined midway shows the same sign and boards, and changing either shows on both;
- the next morning's card with all three new lines.

---

## Planner's calls

Reviewers advise; the owner decides. **New or changed on 23 December** is marked.

1. **Lit means on offer now**, by the rules selling already uses. *Undo:* lit whenever a till lists it.
2. **(Changed) Make it lights at Take and serve too, and a Counter hand at the till counts.** On 20 December staff only
   cooked for Take orders only, so it lit only there. Now they cook for both. A dish only a player could make still stays
   dim. *Undo:* only plates count at Take and serve.
3. **(New) Bread, flour, wheat and pastries pull as goods, not as hungry drivers**, since that's how they're bought. *Undo:* a
   pull of their own.
4. **(New) A menu board can show bread or a pastry**, so a bakery's board works. It's added in the same basket, or bought off
   the shelf by someone walking past. The "twice as likely" part does nothing for it. *Undo:* dishes only, and a bakery's
   board stays blank.
5. **(New) Pastries are shortened on the sign**: no "plain-crust" or "double", and two fillings at most. Two different pies
   could read the same there; Y shows full names. *Undo:* the full name, in tiny letters.
6. **(New) "Out of that" even under Everything here and Every pastry**, where what's sold out drops off the till's list.
   *Undo:* "no till sells it now".
7. **Who the sign can pull:** ordinary near-side cars in a hurry, or with nothing they wanted on offer. One roll a lit good,
   once a car. Never resters, staff, trucks, hungry drivers or anyone we rang. *Undo:* let turned-away resters roll.
8. **A pulled driver wants the promoted thing first**, then others on offer. *Undo:* only the promoted thing.
9. **The extra hungry drivers come for the dish**, and go to a counter that has it. *Undo:* only raise the rate.
10. **Let down, they leave at once**, and it isn't a give-up. Closing lets down nobody already queueing. *Undo:* they look
    for something else first.
11. **The morning card says what promotion brought in and sold.** Doubled odds can't be told from ordinary orders, so aren't
    counted. *Undo:* only let-downs.
12. **Dim, not hidden, and Y gives one reason.** Something no till sells stays up, dim, until it's taken off. *Undo:* hide it,
    or take it off by itself.
13. **The list belongs to the place, not the sign**, so it's kept if the sign's taken down. *Undo:* keep it on the build.
14. **"Up by Sam" on each line in Y**, and no news to everyone. *Undo:* drop the names.
15. **New boards start blank.** Old ones get their till's first dish, once. *Undo:* give new ones a dish too.
16. **A board belongs to the nearest counter or bell within four tiles**, the lower id on a tie, and shows its meal only
    while that till has it listed. *Undo:* clear the pick when it comes off the list.
17. **A dim board does nothing.** *Undo:* it still doubles the odds.
18. **The add-on is only at the board's own till**, one roll, and that till's boards don't roll again as they leave. *Undo:*
    any till that sells it.
19. **The walk-by is within three tiles**, one roll a board, for resters and people who've paid. *Undo:* two or four tiles.
20. **(New) Someone who adds a meal is one customer, not two**, for the deeds that open builds. *Undo:* count each sale.
21. **Things can be changed any time**, until the Last Table is built.
22. **(New) One or two pastries for a driver the sign pulled in.** See "For the owner". *Undo:* two to six, as usual.

## For the owner

**Call made for the owner (23 December): a driver the sign pulled in for a pastry buys one or two.** Every good pulls at the
same 1 in 12, so the dearest wins the sign's three places. At two to six each, three pies at dusk could bring $230 to $340
an hour, against about $30 for everyday goods. At one or two they bring about $85, less than half of it if the bakery
can't keep up: still the best line for the most work, but not ten times the rest. *Undo:* drop `PASTRIES_FOR_SIGN`.
With more friends here it grows by the square root of `more_hands()`. With six, a driver spends about $113 on the dearest pies,
against $72 to $80 on flour or pineapples. Left at one or two it'd be $68, less than flour for far more work.
Cheaper goods pulling more often is the other way to even it out.

**Raised by the reviewers, not built here:**

- Dishes still come a long way behind goods on the sign, and between meals a promoted dish adds next to nothing. A lit dish
  could pull passing drivers at meal times.
- Someone who adds a meal keeps the ring they had, so it can run out on a customer who's already paid. It could be topped
  up.
- Take orders only gets more out of this than Take and serve: an add-on there doesn't hold up the front.
- A let-down costs nothing yet. When regulars arrive, it could cost a little goodwill.
- To watch in play: a line flickering as stock sits at its Keep back, and the same let-down line heard all night.
- The sign's older per-car checks (`_sign_ahead`, `_open_counters`) still go through every build. Worth caching later.

## What the reviews found (20 December), and where it went

- **C1, a car read the sign twice:** `hurried`, set once and erased by the roll (A4).
- **I1, a dear parking check for every car:** `_may_read_sign` never calls it (A4).
- **I2, people sent home unserved were tempted:** only `_paid` sets `bought` (A5, B5).
- **I3, closing let down people queueing:** `can_feed` ignores open and shut (A5).
- **I4, diners sent to a counter with none:** counters are narrowed first (A6).
- **I5, timing blamed the zones index:** warm it before measuring. **I6, two rules for wants:** one `_sign_pull` (A4).
- **Players 1 to 5:** a reason for dim, the card's good news, words for the tempted, Make it only with staff to make it, and
  names on the lines. All kept.
