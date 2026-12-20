# Tallowwood, the town, step 2: Ray's, Col's and Dot's in person. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The three closed shopfronts on Tallowwood's main street open as Ray's Radio & Repairs, Col's Camping &
Disposals and Dot's Seeds & Sprouts. Ray, Col and Dot stand behind their counters, giving faces to the phone's voices.
They sell their phone stock at phone prices, carried home in your bag, plus town-only things: Ray's valve radio, Col's
camp chair, bunting and canvas awning, and Dot's potted plants. Each keeper remembers the last order from their shop
and names the friend who placed it. Bert gets eight more one-off finds, and big ones stand full size on his floor.

**Architecture:**
- **The street is still fixed data.** `Town.SHOPS` gains `"rays"`, `"cols"` and `"dots"` in the three closed-facade
  rects, so `Town.FACADES` empties. Each new shop is laid out as Lorna's is: displays with `"shows"`, a counter, and a
  keeper behind it.
- **Phone stock on a display is an ordinary item.** `TownStock` says what it costs, taken from
  `Pages.BUSINESSES[...].sells`, so the price can never drift from the phone's.
  - `TownTrade.buy` gains a count for phone stock.
  - Phone stock only ever goes into the buyer's bag, never on the town pallet.
- **Town-only things are town builds,** as in step 1: `"in": "Town"`, made only by setting them down, counted by
  `Rest._town_best`, and never sold.
  - The valve radio is a radio. Every `what == "wireless"` check becomes `RadioDial.is_radio(what)`.
- **A new display kind, `town_floor`,** is a low plinth where a ware stands at full size. Bert's three tables become
  floor spots, and a big find only ever goes on one of them.
- **Memory is one small field.** `state.town.remembers = {shop: {by, item, day}}` is written when a phone order from
  that business is delivered, or when someone buys at that shop in person.
  - It travels with `state.town`, through the existing `{"do": "town"}` change.
  - Each PC turns it into its own keeper's hello bubble.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-16-town-design.md`. Read all of it, especially:
- "In town", "What town things do", "The shopkeepers", "Bringing it home" and "Ten friends, one world";
- the dated sections at the end, where "Calls made after the whole step was reviewed (20 December 2026)" and its "Left
  for the owner to decide" set up this step.

Step 1's plan (`docs/superpowers/plans/2026-12-19-town-step-1-taxi-and-finds.md`) sets the conventions this plan follows,
and its "Later steps" outline is this step's starting scope.

**Builds on:** town step 1, merged into local main at a558407.

**Where to work:**
- A fresh worktree from `main`, made when building starts. Never push. Never use bare `git stash`.
- Paths below are relative to the worktree's `game/` folder.
- Write the same git-excluded `game/override.cfg` as step 1 did (its "Where to work").
- Tests run from `game/`, always under `timeout`:
  `timeout 900 godot_console --headless --path . -s tests/run.gd -- res://tests/<file>.gd`. After adding a `class_name`,
  first run `timeout 300 godot_console --headless --path . --import`.
- Game windows go on the side monitor, under a bounded timeout:
  `timeout 500 godot --path . --position 4640,90 -s <try-out script>`. Try-out scripts and pictures go in the scratchpad,
  never in git.
- Commit the `.gd.uid` file Godot makes beside each new script.

## Calls made for the owner

These come from the controller's brief, from "Left for the owner to decide" (N1 to N5), and from this plan. Task 8 copies
them into the spec as "Calls made for town step 2 (20 December 2026)". Each one says how to undo it.

1. **All three closed facades open.**
   - Col's takes the bank's rect `Rect2i(4, 8, 12, 8)`, Ray's the newsagency's `Rect2i(40, 8, 8, 8)` and Dot's the
     haberdashery's `Rect2i(50, 8, 10, 8)`. The street has no closed shopfront left.
   - The neon kookaburra stays on the raised middle of the same false front, which is now Ray's. It's still a town
     thing on show, in use, on someone else's shop.
   - Ray's verandah reads RAY'S RADIO. "RADIO & REPAIRS" doesn't fit 8 tiles at `TownGround.WORDS_LEAST` (it measured
     0.101), and a first word on the false front would sit on the kookaburra.
   - *Undo:* `Town.SHOPS`, `Town.FACADES`, `Town.NEON_ON` and the `"painted"` field.
2. **Phone stock at the same prices, with no markup, carried home in your bag only.**
   - It never goes on the town pallet. If it doesn't fit: "No room in your bag. Ring Ray's to have it delivered."
   - *Why:* only what fits in your bag comes home, and the trip takes someone away from the stop. The numbers are below.
   - *Undo:* a markup in `TownStock.price` for phone stock.
3. **What Ray, Col and Dot sell of their own** (prices are this plan's, checked against Lorna's).
   - Every repeatable town thing that counts near a seat costs $40 to $55, as Lorna's neon ($45) does.
   - *Undo:* `TownStock.RAYS`, `COLS` and `DOTS`. Bought items stay in saves under their ids, so add rather than remove.
4. **Bert's finds grow from 12 to 20 (N4).** Exactly eight new one-off road-heritage finds (Task 2's table). A keen crew
   sees them all in about three evenings, so later updates keep adding a few. *Undo:* `TownStock.FINDS`.
5. **Keepers remember the last order from their shop,** said as the keeper's hello bubble when you walk in.
   - Only the last order per shop is kept. It's a phone order once it's delivered, or a buy in person.
   - It's forgotten after `TownStock.REMEMBERS := 7` days, or once its friend isn't in the crew.
   - Cancelled orders are never remembered, because nothing was "got off" them.
   - With ten friends, each PC greets its own player, so everyone hears it once, on walking in. A renamed friend is
     named by their new name (the rename sweep).
   - *Undo:* `TownFolk.hello_for` goes back to `hellos` only.
6. **Big finds stand at full size on Bert's floor (N5).**
   - Bert's three tables (slots 3 to 5) become floor spots (`town_floor`). A big find is only ever put up on a floor
     spot. Small things can stand on either.
   - Col's awning, bunting and camp chair and Dot's frangipani stand on floor spots too.
   - *Undo:* `TownTrade.fits_slot` returns true, and Bert's floor spots go back to `town_table`.
7. **The morning card says "Bert's got 2 new things in."** (or "Bert's got a new thing in."), not what they are (N2).
   The "Found by" moments stay as they are. *Undo:* `TownWords.at_berts`.
8. **The town goes out to players when step 3 is done, not with step 2 alone (N1).** Step 2 is still built and played.
   *Why:* step 2 adds shops, not people. The street's three locals still stand still. *Undo:* release anyway; nothing
   breaks.
9. **The town is still first mentioned on the morning of day 2 (N3).** No task.
10. **Plan calls:**
    - You can buy up to a stack of stacking phone stock in one go (a count on the card). Otherwise 20 radish seeds would
      take 20 presses.
    - Bunting counts as string lights day and night, as the spec says ("bunting and neon both count as string lights"),
      and it's priced like neon.
    - The canvas awning is 2×1, so every display stays 2×1.
    - Buy wakes up again after 5 seconds with no answer from the host.
    - A price tag is left out where its display can't be seen.

### The town against the phone (the reviewers' check, recomputed)

The fees are verified in `rules/pages.gd`:
- Ray's (`radio`) and Col's (`camping`): standard $15 (tomorrow 10 am), express $35 (about 3 hours).
- Dot's (`seeds`): standard $8 (tomorrow 8 am), express $20 (about 3 hours).

The cab is `Taxi.FARE` $10 each way, a cab however many ride: $20 there and back.

| What | Phone, standard | Phone, express | Town trip |
|---|---|---|---|
| Ray's radio ($40) | $55 | $75 | $60 |
| Col's day pack ($40) | $55 | $75 | $60 |
| Col's hiking pack ($100) | $115 | $135 | $120 |
| Dot's 20 tomato seeds ($80) | $88 | $100 | $100 |
| A radio and a day pack | $110 | $150 | $100 |
| A radio, a day pack and 20 tomato seeds | $198 | $250 | $180 |

- **For one shop, standard is still cheapest:** by $5 at Ray's or Col's, and by $12 at Dot's.
- **Flag: the town beats express at Ray's and Col's while cabs run.**
  - It's $15 cheaper, and the thing is in hand about 2.5 hours sooner. The cab comes in 5 minutes, and the ride is 10 each
    way, plus shopping.
  - At Dot's it ties express on money.
  - Express keeps after 4 pm, and the days nobody can leave the stop.
- **For two or three shops, the town beats both.** A trip doesn't take one of the six phone orders.
- **Anyone going anyway for finds pays no fee at all.** That's the spec's "reward for going, and it's small".
- **Not clearly dominant:** it costs a person two to five real minutes away from the stop, and only bag-sized amounts.
  - Making the town no cheaper than express at Ray's would take a $15 markup on a $40 radio (37%).
  - So the call stands, and Task 8 adds a playtest question: "Does anyone still ring Ray's, Col's or Dot's?"

## Global Constraints

Everything below applies to every task.

**What the shops sell** (spec):
- "Ray's, Col's and Dot's sell their phone stock in person too, at the same prices."
- "Everything Ray's, Col's and Dot's sell on the phone fits in a bag." "Only town-only things are big."
  - Phone stock comes home in your bag or not at all (call 2).
- Names exactly: "Ray's Radio & Repairs", "Col's Camping & Disposals", "Dot's Seeds & Sprouts", with the same `name` and
  `short` as `Pages.BUSINESSES`. The keepers are "Ray", "Col" and "Dot".
- "Shops open 9 am to 5 pm" (`Town.OPENS`, `Town.SHUTS`).
- "Town buys and fares come from the shared money, with no limit". Town buys go through `Homestead.pay_town`.

**What town things do** (spec, "What town things do"):
- "A town item has no numbers of its own. Each counts as the same kind as the thing you can already make or order."
- "At most one town item counts near any seat."
- "Awnings count for nothing."
- "It can't be sold." It's never in `Things.GOODS`, never has a price in `Things.ITEMS`, and `Tills.can_list` refuses it.
- "Town items carry 'found by', never 'made by'." `_set_down` gives `by: ""`.
- Step 1's rule still holds: town things count after what friends made (`Rest._town_best`).

**The keepers and Bert's** (spec):
- "Ray, Col and Dot are behind their counters in person. They're the same voices as on the phone, now with faces."
- "They remember orders, and name the friend who placed them: 'Your mate Jo got the radio off me'".
- "Every find is road heritage from this stretch of Queensland, with one line about where it came from."
- "There's one of each for the whole crew. Once bought, it's gone for good." "It never runs dry."

**The host decides everything.**
- Requests go `Session.ask` → `Homestead.request` → `TownTrade.buy`, and state changes go through `change()`.
- Every request is checked for type (`_are`), range (counts, display ids) and place (in town, in reach, the shop open).
- There's no new change kind. `state.town` keeps changing through `{"do": "town", "town": Dictionary}`.

**Money is never lost or doubled.**
- A refused buy changes neither money nor bags.
- A buy pays exactly price × count once.
- Two asks in one tick are two buys, each checked against the money left.

**Saves.**
- `SAVE_FORMAT` stays 4.
- `TownTrade.fill_in` fills `state.town.remembers` for old and step-1 saves. Everything else in a step-1 town is kept as
  it is.
- Joiners midway get `state.town` with the rest of the state. The shops are layout, never saved.

**Names.** `state.town.remembers[*].by` goes into `People._rename_in_town`. `test_rename`'s sweep must pass.

**Words.**
- Every in-game word is pixel text, in Australian English. The exact copy is in each task.
- Nothing overflows at 1090×617 with names of `Looks.NAME_LETTERS` (16) letters.

**Looks.**
- Keep the One Dusk look: low-poly `Blocks` shapes in the existing palette, drawn at low resolution and dithered by the
  renderer, as `TownThingsLook` builds step 1's things.
- No real brands, and no words on the new finds.
- Keepers are Male or Female, as every figure is.

**Ten friends in one shop.** Up to `Session.MOST_PLAYERS` (10) can stand in one shop, buy in the same tick, and each be
greeted.

**A stop nobody leaves plays exactly as before.**
- The only expected edits to existing tests:
  - town lists grow (`TownStock.ALL`);
  - `Town.FACADES` is empty;
  - Bert's slots 3 to 5 are `town_floor`;
  - `TownWords.at_berts`' words change;
  - the keepers count five.
- New items don't have looks or icons until Task 3. `test_town_looks.gd` and `test_fryer_icons.gd` (every item has an
  icon) fail for their ids until then, so run them from Task 3.

**Tests.**
- Each task runs only the test files it touches.
- The whole suite (`timeout 3000 godot_console --headless --path . -s tests/run.gd -- res://tests 2700`) runs once, at
  the end of the step, after asking the owner.
- Each task ends by seeing it working in a game window, with pictures.

## Review Focus

1. **A full bag at Ray's, Col's or Dot's, or a client asking for phone stock on the pallet.**
   - Expected: refused with "No room in your bag. Ring Dot's to have it delivered.", or `NONSENSE` for `deliver: true`.
   - No money moves and nothing goes in any bag or on any pallet.
   - Pinned in Task 5: `test_phone_stock_never_goes_on_the_pallet`.
2. **A bad count from a client:** 0, −3, 21, 2.5, "5", or more than 1 of a town thing.
   - Expected: `NONSENSE`, with the money and bag unchanged.
   - Pinned in Task 5: `test_the_count_is_checked`.
3. **Ten friends buying in one shop in the same tick.**
   - Each buy is "" and paid once. The money falls by exactly the sum, and each bag holds its own.
   - With money for only some of them, the rest hear `Orders.TOO_DEAR` and pay nothing.
   - Pinned in Task 5 (`test_ten_buy_seeds_in_one_tick`) and across PCs in Task 8 (`test_ten_in_dots`).
4. **A keeper remembering a friend who's been renamed, has left, or ordered long ago.**
   - Renamed: the new name. Unknown, or more than `REMEMBERS` days ago: an ordinary hello, never a stale or empty name.
   - Pinned in Task 6: `test_keeper_names_the_new_name` and `test_keeper_forgets`.
5. **A step-1 save, with a big find on one of Bert's shelf slots and no `remembers`.**
   - It loads with `remembers: {}`. The shelf keeps its find, drawn shrunk as before. The next change only puts big finds
     on floor spots.
   - Pinned in Task 8: `test_step_one_save_loads`.

---

### Task 1: What Ray, Col and Dot sell, and the valve radio that plays

**Files:**
- Modify:
  - `rules/town_stock.gd`;
  - `rules/things.gd` (`ITEMS`, `BUILDS`, `FROM_TOWN`);
  - `rules/tops.gd` (`RIDERS`);
  - `rules/rest.gd` (`SITS`);
  - `rules/radio.gd` (`RadioDial.KINDS`, `is_radio`).
- Modify, each `== "wireless"` / `!= "wireless"` on a build becoming `RadioDial.is_radio(...)`:
  - `sim/homestead.gd:207`, `:1727`, `:1771` and `:1782`;
  - `view/builds.gd:533`;
  - `view/main.gd:1316` and `:1898`;
  - `view/hands.gd:795`;
  - `view/radio/radios.gd:374`.
- Test: `tests/test_town_stock.gd`, `tests/test_radio.gd`.

**Interfaces:**
- Consumes: `Pages.BUSINESSES` (`radio`, `camping`, `seeds`), step 1's `TownStock`.
- Produces:
  - Lists:
    - `TownStock.RAYS := ["valve_radio"]`;
    - `TownStock.COLS := ["camp_chair", "bunting", "canvas_awning"]`;
    - `TownStock.DOTS := ["pot_fern", "pot_frangipani"]`;
    - `TownStock.ALL: Array[String]` = `LORNAS + RAYS + COLS + DOTS + FINDS + ORDINARY`, equal to `Things.FROM_TOWN` in
      order.
  - `TownStock.BUSINESSES := {"rays": "radio", "cols": "camping", "dots": "seeds"}`: the phone business behind each shop.
  - `static func TownStock.business_of(item: String) -> String`: `"radio"`, `"camping"` or `"seeds"` for phone stock,
    else "".
  - `static func TownStock.is_phone_stock(item: String) -> bool`.
  - `static func TownStock.price(item: String) -> int`: `ABOUT`'s price, or for phone stock
    `Pages.BUSINESSES[business_of(item)].sells[item]`, else 0.
  - `static func TownStock.shop_of(item: String) -> String`: `"lornas"`, `"berts"`, `"rays"`, `"cols"`, `"dots"` or "".
    Phone stock gives its shop.
  - `TownStock.a(item)` and `the(item)`: a name ending in "s" is plural, and `a()` gives it with no article ("radish
    seeds", "bunting flags").
  - `const RadioDial.KINDS := ["wireless", "valve_radio"]` and `static func RadioDial.is_radio(what: String) -> bool`.

| Item id | Name | Shop | Price | Big | Size | Counts as | Build's `about` |
|---|---|---|---|---|---|---|---|
| `valve_radio` | Valve radio | Ray's | 70 | no | 1×1, foot 0.5×0.3 | – (a radio) | Plays the stations on the dial. From Ray's. |
| `camp_chair` | Camp chair | Col's | 25 | no | 1×1, foot 0.5×0.5 | – (`"seats": [0.0]`, `has_back`) | Folds up and seats one. From Col's. |
| `bunting` | Bunting flags | Col's | 45 | yes | 2×1, foot 1.9×0.12 | string_lights (no `lit`) | Flags on a line between two poles. From Col's. |
| `canvas_awning` | Canvas awning | Col's | 60 | yes | 2×1, foot 1.9×0.9 | – | Canvas on four poles, for the look of it. From Col's. |
| `pot_fern` | Potted fern | Dot's | 40 | no | 1×1, foot 0.4×0.4 | planter | A fern in a glazed pot. From Dot's. |
| `pot_frangipani` | Potted frangipani | Dot's | 55 | yes | 1×1, foot 0.6×0.6 | planter | A frangipani in a half-barrel. From Dot's. |

- `ABOUT[item].line` is "" for these six, as for Lorna's. The card shows the build's `about` instead (step 1's
  `BuyCard.story_of`).
- Each has `"stack": 1` and `"tags": ["Town"]` in `Things.ITEMS`, and a build of the same id with `"in": "Town"`,
  `"cost": {}` and `"item"`.
- `valve_radio` and `pot_fern` join `Tops.RIDERS`. The rule stays: small and not a seat rides; big or a seat stays on the
  ground.
- `Rest.SITS["camp_chair"] := [0.32, 0.04]`.
- A valve radio set down gets `RadioDial.fields({})`, and can be tuned, opened and heard as any radio. It counts for
  nothing near a seat.

- [ ] **Step 1: Write the failing tests** (in `test_town_stock.gd`, unless marked)

```gdscript
# Step 1's tests over LORNAS + FINDS + ORDINARY now go over TownStock.ALL: never sold, the Town tag, storable, and described
# once. ABOUT's keys equal ALL; Things.FROM_TOWN == TownStock.ALL; 2×1 for the bowser, enamel sign, mile post, bus bench,
# three boards, bunting and canvas awning, 1×1 for the rest. test_every_town_item_is_described_once's
# `t.eq(TownStock.shop_of("wireless"), "")` becomes "rays".

func test_ray_col_and_dot_sell_their_phone_stock_at_phone_prices(t):
	for shop in TownStock.BUSINESSES:
		var sells: Dictionary = Pages.BUSINESSES[TownStock.BUSINESSES[shop]].sells
		for item in sells:
			t.eq(TownStock.price(item), sells[item], item)
			t.ok(TownStock.is_phone_stock(item) and not TownStock.is_town(item) and not TownStock.is_big(item), item)
			t.eq(TownStock.shop_of(item), shop, item)
	t.eq(TownStock.price("wireless"), 40)
	t.eq(TownStock.price("hiking_pack"), 100)
	t.eq(TownStock.price("tomato_seeds"), 4)
	t.ok(not TownStock.is_phone_stock("flowers"), "Marlene's stays on the phone")
	t.eq(TownStock.price("flowers"), 0)

func test_what_rays_cols_and_dots_things_count_as(t):
	t.eq(Things.BUILDS.bunting.counts_as, "string_lights")
	t.ok(not Things.BUILDS.bunting.has("lit"), "bunting needs no light")
	t.eq(Things.BUILDS.pot_fern.counts_as, "planter")
	t.eq(Things.BUILDS.pot_frangipani.counts_as, "planter")
	for item in ["valve_radio", "canvas_awning", "camp_chair"]:
		t.ok(not Things.BUILDS[item].has("counts_as"), item)
	t.eq(Things.BUILDS.camp_chair.seats, [0.0])
	t.eq(Rest.SITS.camp_chair, [0.32, 0.04])
	t.eq(TownStock.a("bunting"), "bunting flags")
	t.eq(TownStock.a("radish_seeds"), "radish seeds")
	t.eq(TownStock.a("valve_radio"), "a valve radio")
	t.eq(TownStock.the("wireless"), "the radio")

func test_bunting_counts_by_day_and_night(t):
	# A bench with only bunting beside it: town_counts is string_lights at 12.0 (worth 0.1) and at 21.0 (worth 0.6).
	...

func test_an_awning_counts_for_nothing(t):
	# Only a canvas awning and a valve radio near a bench, day and night: town_counts is {}.
	...

# In test_radio.gd:
func test_the_valve_radio_plays(t):
	# SAM sets a valve_radio down from the hotbar: the build has RadioDial.fields({}) and by "".
	t.eq(land.request(SAM, "tune", {"id": radio, "is_on": true, "station": "jazz", "volume": 4}), "")
	t.eq([land.state.builds[radio].is_on, land.state.builds[radio].station], [true, "jazz"])
	t.ok(RadioDial.is_radio("valve_radio") and RadioDial.is_radio("wireless") and not RadioDial.is_radio("bell"))
```

- [ ] **Step 2: Run them to see them fail.**
  `timeout 900 godot_console --headless --path . -s tests/run.gd -- res://tests/test_town_stock.gd`, and the same for
  `test_radio.gd`. Expected: FAIL (`RAYS`, `valve_radio` and `is_radio` don't exist yet).
- [ ] **Step 3: Implement** the lists, the six items and builds, the phone-stock helpers and `RadioDial.is_radio`. Then
  sweep the `wireless` checks listed under Files.
- [ ] **Step 4: Run** `test_town_stock.gd`, `test_radio.gd`, `test_radios.gd`, `test_radio_panel.gd`,
  `test_radio_tops.gd`, `test_storing.gd` and `test_tills.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script that hosts alone and puts a valve radio in the bar:
  - Set it down on a table and press F: the radio panel opens. Tune it, and hear it.
  - It isn't drawn until Task 3, so the picture shows the panel.
  - Take a picture.
- [ ] **Step 6: Commit** "Town: what Ray, Col and Dot sell, at phone prices, and a valve radio that plays".

---

### Task 2: Bert's twenty finds, big ones on his floor, and a quieter morning card

**Files:**
- Modify:
  - `rules/town_stock.gd` (eight finds);
  - `rules/things.gd` (their items and builds, and the `town_floor` display kind);
  - `rules/tops.gd`;
  - `rules/town.gd` (Bert's slots 3 to 5 become `town_floor`);
  - `sim/town_trade.gd` (`fits_slot`, `fresh_shelves`, `morning`);
  - `rules/town_words.gd` (`at_berts`);
  - `rules/rest.gd` (the five hint lines in `remark` move into `const HINTS`, so the bubble test can read them).
- Test: `tests/test_town_stock.gd`, `tests/test_berts.gd`, `tests/test_town_words.gd`, `tests/test_morning_card.gd`.

**Interfaces:**
- Consumes: `TownStock.ALL` (Task 1).
- Produces:
  - `TownStock.FINDS` grows to 20. The eight below are appended, in this order.
  - `Things.BUILDS["town_floor"] := {"name": "Shop floor spot", "in": "Town", "cost": {}, "hits": 2, "size":
    Vector2i(2, 1), "about": "What's for sale, standing where you can walk round it."}`.
  - `static func TownTrade.fits_slot(item: String, slot: int) -> bool`: true unless `item` is big and Bert's display for
    `slot` isn't a `town_floor`.
  - `TownWords.AT_BERTS := "Bert's got %s in."`, and `at_berts(items)` gives "a new thing" or "%d new things".
  - `Rest.HINTS: Dictionary`, the five hint lines keyed by what they're about: `"dark"`, `"fire"`, `"colour"`,
    `"sun"` and `"water"`. `remark` reads them from there, with the same words and choices as now.

| Item id | Name | Price | Big | Size | Line |
|---|---|---|---|---|---|
| `find_phone_box` | Old phone box | 120 | yes | 1×1, foot 0.8×0.8 | Stood outside the post office till everyone had a mobile. |
| `find_truck_grille` | Old truck grille | 80 | yes | 2×1, foot 1.9×0.3 | Off a cattle truck that did the coast run for thirty years. |
| `find_wagon_wheel` | Wagon wheel | 60 | yes | 1×1, foot 0.9×0.3 | Off a bullock dray that hauled logs down the range. |
| `find_delivery_bike` | Delivery bike | 70 | yes | 2×1, foot 1.7×0.5 | The butcher's boy rode it round town with the Saturday orders. |
| `find_oil_rack` | Oil-tin rack | 50 | no | 1×1, foot 0.5×0.3 | Stood by the pumps till the servo went self-serve. |
| `find_water_bag` | Canvas water bag | 25 | no | 1×1, foot 0.3×0.2 | Hung off a bull bar on every trip to the coast. |
| `find_thermos` | Old thermos | 25 | no | 1×1, foot 0.2×0.2 | Kept a truckie's tea hot on the night run. |
| `find_school_bell` | School bell | 40 | no | 1×1, foot 0.24×0.24 | Rang the kids in at a one-teacher school up the range. |

- None of the eight counts near a seat or seats anyone, so the find pool adds looks, not numbers.
- The four small ones ride (`Tops.RIDERS`).
- Each build's `about` is its line, as step 1's finds have.

**The shelf rule:**
- **`fresh_shelves`:** shuffle the unfound finds as now. Then fill slots 0 to 5 in order. Each slot takes the first
  remaining find that `fits_slot`. Any slot left over gets an ordinary piece in turn.
- **`morning()` on a change day:** walk the slots in step 1's order (sold, then oldest ordinary, then oldest finds).
  - Skip any slot that no remaining pool find fits.
  - Each slot that changes takes the last pool find that fits it.
  - Stop once `CHANGES` slots have changed, or the order runs out.
- Ordinary pieces, being small, go on any slot.
- Some step-1 `test_berts` tests may set up pools where only big finds are left for a shelf slot. Set `found` in those
  tests so each one still tests what its name says.

- [ ] **Step 1: Write the failing tests**

```gdscript
# test_town_stock.gd
func test_twenty_finds_and_three_ordinary(t):
	t.eq(TownStock.FINDS.size(), 20)
	t.eq(TownStock.FINDS.slice(12), ["find_phone_box", "find_truck_grille", "find_wagon_wheel", "find_delivery_bike",
		"find_oil_rack", "find_water_bag", "find_thermos", "find_school_bell"])
	t.eq(TownStock.ORDINARY.size(), 3)
	for item in TownStock.FINDS + TownStock.ORDINARY:
		t.ok(TownStock.ABOUT[item].line != "", item)
	t.eq(TownStock.a("find_oil_rack"), "an oil-tin rack")
	t.eq(TownStock.price("find_phone_box"), 120)

# test_berts.gd
func test_berts_floor_spots(t):
	var kinds: Array = Town.displays("berts").map(func(id): return Town.layout().builds[id].what)
	t.eq(kinds, ["town_shelf", "town_shelf", "town_shelf", "town_floor", "town_floor", "town_floor"])
	t.ok(TownTrade.fits_slot("find_bowser", 3) and not TownTrade.fits_slot("find_bowser", 0))
	t.ok(TownTrade.fits_slot("find_thermos", 0) and TownTrade.fits_slot("old_milk_crate", 5))

func test_big_finds_go_up_only_on_the_floor(t):
	for seed in 200:
		var luck := RandomNumberGenerator.new()
		luck.seed = seed
		var shelves := TownTrade.fresh_shelves({}, 1, luck)
		for slot in 3:
			t.ok(not TownStock.is_big(shelves.shown[slot]), "seed %d slot %d: %s" % [seed, slot, shelves.shown[slot]])
		t.eq(shelves.shown.filter(func(i): return TownStock.is_find(i)).size(), 6, "six finds while twenty are left")

func test_a_change_day_puts_big_finds_on_the_floor(t):
	# Every small find found; six ordinary pieces on show, all since day 1; tomorrow is changes_on.
	# After morning(): slots 0..2 still ordinary, slots 3 and 4 hold big finds, slot 5 ordinary, and at_berts names two.
	...

# test_town_words.gd
func test_whats_new_at_berts_and_the_town(t):
	t.eq(TownWords.at_berts(["find_bowser"]), "Bert's got a new thing in.")
	t.eq(TownWords.at_berts(["find_bowser", "find_cream_can"]), "Bert's got 2 new things in.")
	# The rest of step 1's assertions here stay.

func test_the_longest_joined_bubble_fits(t):
	# A driver's praise or hint, then a find line, joined with a space, as Traffic._get_up does.
	# remark lines: every Rest.PRAISE and PRAISE_BY line ({by} as a 16-letter name) and every Rest.HINTS line.
	# find lines: every Rest.FIND_LINES line, for every find, {by} as a 16-letter name.
	# The longest pair, measured as Overlay draws it, stays within a third of the smallest window's height, so over a head
	# in the middle of the screen it never runs off the top:
	t.ok(Brush.note_size(longest, Overlay.SAYS_WIDTH).y + 18.0 <= UiSize.LEAST_ROOM.y / 3.0, "%s" % longest)
```

- [ ] **Step 2: Run them to see them fail.** Run `test_town_stock.gd`, `test_berts.gd` and `test_town_words.gd`.
  Expected: FAIL (12 finds, no `town_floor`, the old words).
- [ ] **Step 3: Implement** the eight finds, `town_floor`, Bert's floor spots, `fits_slot`, the two filling rules and
  the new words.
  - If the bubble test fails, cap the find line instead of the remark: a joined find line uses `FIND_LINES[0]` ("Who
    found {the}?"), the shortest.
- [ ] **Step 4: Run** `test_town_stock.gd`, `test_berts.gd`, `test_town_words.gd`, `test_morning_card.gd`,
  `test_town_trade.gd` and `test_town_layout.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script:
  - End a day on a change day, and see the morning card read "Bert's got 2 new things in.". Take a picture.
  - Bert's floor and the bubble are seen in Task 3, once they're drawn.
- [ ] **Step 6: Commit** "Town: Bert gets eight more finds, big ones on his floor, and the morning card keeps the
  surprise".

---

### Task 3: How the new things look

**Files:**
- Modify:
  - `view/town/town_things_look.gd`;
  - `view/town/town_folk.gd` (no shrinking on a floor spot);
  - `view/screen/icon_pictures.gd` (14 icons);
  - `view/build_look.gd` (`dial_light` takes where);
  - `view/builds.gd` (the valve radio's dial light).
- Test: `tests/test_town_looks.gd`, `tests/test_buy_card.gd`, `tests/test_fryer_icons.gd`.

**Interfaces:**
- Consumes: the items and builds from Tasks 1 and 2.
- Produces:
  - `TownThingsLook.make(item)` and `mesh(item)` draw all 37 town things, `town_floor`, and the phone stock on display
    (`wireless`, `day_pack`, `hiking_pack`, and the seven Dot's sells).
  - `TownThingsLook.TOPS["town_floor"] := 0.08`, and `SEAT_TOPS["camp_chair"] := 0.32`.
  - `TownThingsLook.VALVE_DIAL := Vector3(0.0, 0.2, -0.135)`, the middle of the valve radio's dial window.
  - `static func BuildLook.dial_light(at := GoodsLook.DIAL) -> Mesh`.
  - In `TownFolk._ware`, a ware on a `town_floor` is never shrunk. Anywhere else, `WARE_MOST` shrinks it, as now.

**The looks** (One Dusk: `Blocks` boxes, tubes, lumps and lofts in flat colours, front to −z, the middle of its cells at
0, 0). Colours are new constants in `TownThingsLook` unless they're from `Paint` or step 1.
- **Valve radio** (0.46 wide, 0.56 high, 0.26 deep): a cathedral-top case, its arched top a loft.
  - The case is honey timber `VALVE_WOOD := Color("b07a45")`, with darker edging `VALVE_EDGE := Color("6e4526")`.
  - A cloth grille `VALVE_CLOTH := Color("d8c39a")` fills the arch, crossed by three timber fret bars.
  - Under it is an amber dial window `Color("e8c05a")`, 0.3×0.07, with a dark needle, at `VALVE_DIAL`.
  - Two round knobs below it, and four little feet.
  - At night its dial light shows as the wireless's does.
- **Camp chair:** a folding chair.
  - Green canvas `CANVAS_GREEN := Color("5f7f4a")` is slung for the seat and back, on a `Paint.STEEL` frame.
  - Crossed legs show on each side, with arm rests, and a cup ring on the right arm.
  - Its seat top is at 0.32.
- **Bunting flags:** two thin timber poles, 1.5 high, at the ends of the two tiles.
  - Between them, a line sags 0.15 at the middle, drawn as `_rod` pieces along the curve.
  - Nine pennants hang from it, each a triangle drawn both sides. They run through
    `BUNTING := [Color("d94a3d"), Color("ffd45c"), Color("5f9fe0"), Color("4fa75a"), Color("fff3d6")]` in turn.
- **Canvas awning:** four timber poles, the front two 1.9 high and the back two 1.6.
  - A sheet of `CANVAS := Color("d8c9a0")` slopes between them, with a red stripe `Color("b8452f")` along its front edge
    and a scalloped valance of five small boxes.
  - Two guy ropes run from the front poles to pegs.
- **Potted fern:** a glazed pot `POT_GLAZE := Color("3f7f8c")`, a tube wider at the top, with a disc of soil.
  - Seven fronds arch out and droop, each a thin flattened lump in `Color("5f9a4a")` or `Color("4f8a3e")`.
  - 0.45 high in all.
- **Potted frangipani:** a `Paint.TIMBER` half-barrel with two `Paint.IRON` bands.
  - A grey trunk forks into three branches, 1.3 high in all.
  - Each branch ends in a cluster of long leaves (`Color("4f8a3e")`) and two or three five-petal flowers: a cross of
    cream boxes round a yellow middle.
- **Old phone box** (0.8×0.8×2.0):
  - A cream `Paint.CHINA` lower half and a red `PHONE_RED := Color("b8352c")` upper half, under a domed roof (a loft).
  - Small framed glass panes on three sides, through which a dark phone on a shelf shows.
  - No words.
- **Old truck grille** (1.7 wide, 0.9 high), on two short timber feet:
  - a `Paint.STEEL` frame with eleven upright slats;
  - two round headlamps at the ends, with `Paint.CHINA` glass in steel rims;
  - a dented `Paint.IRON` bull-bar rail across the bottom.
- **Wagon wheel** (1.0 across), upright and leaning back 10° against a short stake:
  - sixteen `Paint.IRON` boxes make the tyre, round a `Paint.TIMBER` rim;
  - twelve spokes (`_rod`) run from a hub tube.
- **Delivery bike**, side-on along x, on its stand:
  - a `Paint.IRON` frame on two 0.6 wheels, each a ring of boxes with six spokes;
  - a big wicker basket `Color("c9a46a")` over the front wheel, a leather saddle, and a rear carrier;
  - a plain red plate under the crossbar.
- **Oil-tin rack:** a wire rack of steel rods, two shelves high and 0.45 wide. It holds six oil tins (tubes): yellow
  `Color("e8c84a")`, green `Color("4f8a3e")` and `BOWSER_RED`. No words.
- **Canvas water bag:** a flattened lump `Color("c8b48a")` with a darker wet patch `Color("a8946a")` low down, a timber
  spout with a cork at its top corner, and a rope loop.
- **Old thermos** (0.32 high): a tube body `Color("2f6b45")` with two red bands and a `Paint.STEEL` cup for a lid.
- **School bell** (0.28 high): a brass `Color("c99a3a")` bell (a loft with a flared lip) standing on its lip, with a
  turned `Paint.TIMBER` handle.
- **Phone stock, as it stands on a display in town.** At the stop these keep their own looks.
  - `wireless` is `GoodsLook.radio(blocks, Vector3.ZERO)`, unfolded.
  - The packs stand upright, front to −z:
    - each has a canvas body lump, a top flap, a front pocket, and two dark shoulder straps at the back;
    - `day_pack` is 0.34×0.42×0.2 in `Color("4f7fa0")`;
    - `hiking_pack` is 0.4×0.62×0.26 in `Color("b8452f")`, with a rolled mat `Color("e0c060")` strapped under its flap.
  - Dot's seven are `GoodsLook.pile(blocks, item, Things.STACK / 2, AABB(Vector3(-0.8, 0.0, -0.35), Vector3(1.6, 0.3,
    0.7)))`: the piles a storage shelf shows.
- **`town_floor`:** a low 2×1 plinth, 0.08 high, of four boards along x in `Paint.SLATS` and `Paint.SLATS_SHADE` in turn,
  with dark gaps.
- **Icons** (11×11, using only `IconPictures.COLORS` letters):
  - valve radio: a `b`/`B` arched case with a `c` grille and a `y` dial;
  - camp chair: `G` canvas on an `S` frame;
  - bunting: `r y u g w` flags on a `k` line between `B` poles;
  - awning: `w`/`r` striped canvas on `B` poles;
  - fern: `G`/`g` fronds out of a `u` pot;
  - frangipani: `w`/`y` flowers on `G` leaves over a `b` barrel;
  - phone box: an `r` top, a `w` bottom and `s` panes;
  - truck grille: `s` slats in an `S` frame, with `w` lamps;
  - wagon wheel: a `B` rim with `b` spokes;
  - delivery bike: a `k` frame on two `k` wheels, with a `Y` basket;
  - oil rack: `S` wire holding `y`, `g` and `r` tins;
  - water bag: `t` canvas with a `b` spout;
  - thermos: `G` with `r` bands and an `s` cup;
  - school bell: a `Y` bell with a `b` handle.

- [ ] **Step 1: Write the failing tests**

```gdscript
# test_town_looks.gd: step 1's loops over every town item now go over TownStock.ALL (look, icon, cells, riders' feet, seat
# heights, lit parts).
func test_phone_stock_has_a_look_on_display(t):
	for shop in TownStock.BUSINESSES:
		for item in Pages.BUSINESSES[TownStock.BUSINESSES[shop]].sells:
			var node := TownThingsLook.make(item)
			t.ok(node.get_child_count() > 0 and TownThingsLook.mesh(item).get_aabb().size.y > 0.0, item)
			node.free()

func test_the_floor_spot_is_low(t):
	t.eq(TownThingsLook.TOPS.town_floor, 0.08)
	t.ok(TownThingsLook.mesh("town_floor").get_aabb().end.y <= 0.081)

func test_the_valve_radio_shows_its_dial(t):
	# A valve_radio build drawn by Builds has a dial node at TownThingsLook.VALVE_DIAL, shown while it's on at night.
	...

# test_buy_card.gd
func test_big_finds_stand_full_size_on_the_floor(t):
	# In town: find_bowser on Bert's slot 3 has scale Vector3.ONE; put on slot 0 (as a step-1 save may have it), it's shrunk.
	t.eq(main._town_folk._wares[Town.displays("berts")[3]].node.scale, Vector3.ONE)
	t.ok(main._town_folk._wares[Town.displays("berts")[0]].node.scale.x < 1.0)
```

- [ ] **Step 2: Run them to see them fail.** Run `test_town_looks.gd` and `test_buy_card.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** the looks, the icons, the dial and the floor rule.
- [ ] **Step 4: Run** `test_town_looks.gd`, `test_buy_card.gd`, `test_fryer_icons.gd`, `test_piles.gd` (every item in
  hand), `test_job_sheet.gd` (every item's name in a job line) and `test_radio_look.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script:
  - Set each of the 14 new things down at the stop, by day and at night. The valve radio goes on a table and its dial
    glows; the fern goes on a ledge.
  - In town, put the bowser, the phone box and the delivery bike on Bert's floor spots.
  - Make a driver say the longest joined bubble (Task 2's test names it), and take a picture of it over their head.
  - **Show the owner the pictures before the task counts as done.**
- [ ] **Step 6: Commit** "Town: the valve radio, Col's and Dot's things, eight finds and Bert's floor, drawn in the One
  Dusk look".

---

### Task 4: Three shops open on the main street, with Ray, Col and Dot behind the counters

**Files:**
- Modify:
  - `rules/town.gd` (`SHOPS`, `DOORS`, `FACADES`, `SHOWS`, `NEON_ON`, `painted`, `shop_for`, `street`, `_make`);
  - `view/town/town_ground.gd` (painted words, the kookaburra from `street.neon`, Dot's front);
  - `view/town/town_folk.gd` (three keepers).
- Test: `tests/test_town_layout.gd`, `tests/test_town_view.gd`.

**Interfaces:**
- Consumes: `TownStock.BUSINESSES`, `TownStock.RAYS`, `COLS` and `DOTS` (Task 1); `town_floor` (Task 2); the looks
  (Task 3).
- Produces:
  - `Town.SHOPS` in this order: `lornas`, `berts`, `rays`, `cols`, `dots`. Each new one has `name`, `short`, `rect`,
    `keeper` and `hellos`, as step 1's do. Ray's also has `"painted": "RAY'S RADIO"`. The phone business behind each is
    `TownStock.BUSINESSES`, never repeated here.
  - `Town.DOORS` gains `"rays": 45`, `"cols": 9` and `"dots": 54`.
  - `Town.FACADES := []`.
  - `const Town.NEON_ON := "rays"`. `Town.street()` gains `"neon": SHOPS[NEON_ON].rect`, and its `facades` is empty.
  - `Town.SHOWS: Dictionary`, each shop's display items in display order:
    - `"lornas": LORNAS_SHOWS`;
    - `"rays": ["wireless", "valve_radio", "wireless", "valve_radio"]`: two shelves, then two tables;
    - `"cols": ["day_pack", "hiking_pack", "camp_chair", "bunting", "canvas_awning"]`: two shelves, then three floor
      spots;
    - `"dots": ["radish_seeds", "lettuce_seeds", "tomato_seeds", "strawberry_runners", "pumpkin_seeds",
      "pineapple_tops", "seed_potatoes", "pot_fern", "pot_frangipani"]`: seven shelves, a table, then a floor spot.
  - `static func Town.painted(shop: String) -> String`: `SHOPS[shop].get("painted", SHOPS[shop].name.to_upper())`.
  - `static func Town.shop_for(business: String) -> String`: the key in `TownStock.BUSINESSES` whose value is
    `business` (`"rays"` for `"radio"`), or "".
  - `TownFolk.RAY := "town:ray"`, `COL := "town:col"` and `DOT := "town:dot"`, in `KEEPERS` and `LOOKS`.

The new shops:
- **Ray's Radio & Repairs** (`"radio"`, keeper "Ray").
  - Hellos: "G'day. Every set in here's been off and on again.", "They all come tuned and ready to go.", "Mind the
    valves. They get hot."
  - Look: male, skin "ivory", build "regular", height "short", hair "thinning", hair colour "grey", glasses "plain",
    top "cardigan", colour "stone", pants "jeans" in "charcoal".
- **Col's Camping & Disposals** (`"camping"`, keeper "Col").
  - Hellos: "Good on ya for coming in.", "Tested every one of these on a long walk to nowhere.", "Packs, swags and
    billies. Take your time."
  - Look: male, skin "bronze", build "larger", height "tall", hair "short", hair colour "black", beard "mustache", hat
    "cap", top "button", colour "sage", pants "shorts" in "khaki".
- **Dot's Seeds & Sprouts** (`"seeds"`, keeper "Dot").
  - Hellos: "Hello, love. If it grows, I've got it.", "If something won't grow, come and tell me about it.", "Lovely to
    see a face. Have a look round."
  - Look: female, skin "brown", build "larger", height "short", hair "short", hair colour "grey", hat "widebrim", top
    "tee", colour "rose", pants "shorts" in "olive".

The layout, within these rules:
- **Displays:** shelves stand against the north or side walls, facing into the room, as Lorna's do. Tables and floor
  spots stand on the floor.
- **The counter:** each shop has one (the stop's `"counter"` kind), with its keeper's spot behind it, clear of the door
  cell.
- **Room to shop:** every display's front cells stay free.
- **The street:** `town:local 2` still stands at (43.5, 16.6), looking in what's now Ray's window, which is clear of
  Ray's door at x 45.
- **Fronts:** `TownGround.FRONTS[50]` becomes Dot's green: board `Color("8fb573")`, trim `Color("f4ecd8")`, words
  `Color("2f4a2a")`, and `IRON`. The fronts at 4 and 40 keep their colours.

- [ ] **Step 1: Write the failing tests**

```gdscript
# test_town_layout.gd
func test_five_shops_and_no_closed_fronts(t):
	t.eq(Town.SHOPS.keys(), ["lornas", "berts", "rays", "cols", "dots"])
	t.eq(Town.FACADES, [])
	t.eq([Town.SHOPS.rays.rect, Town.SHOPS.cols.rect, Town.SHOPS.dots.rect], [Rect2i(40, 8, 8, 8), Rect2i(4, 8, 12, 8), Rect2i(50, 8, 10, 8)])
	for shop in TownStock.BUSINESSES:
		var phone: Dictionary = Pages.BUSINESSES[TownStock.BUSINESSES[shop]]
		t.eq([Town.SHOPS[shop].name, Town.SHOPS[shop].short], [phone.name, phone.short])
		t.eq(Town.shop_for(TownStock.BUSINESSES[shop]), shop)
	t.eq([Town.SHOPS.rays.keeper, Town.SHOPS.cols.keeper, Town.SHOPS.dots.keeper], ["Ray", "Col", "Dot"])
	t.eq(Town.street().neon, Rect2i(40, 8, 8, 8))

func test_each_shop_shows_what_it_sells(t):
	for shop in ["lornas", "rays", "cols", "dots"]:
		t.eq(Town.displays(shop).map(func(id): return Town.layout().builds[id].shows), Town.SHOWS[shop], shop)
	var own := {"rays": TownStock.RAYS, "cols": TownStock.COLS, "dots": TownStock.DOTS}
	for shop in own:
		var wanted: Array = own[shop] + Pages.BUSINESSES[TownStock.BUSINESSES[shop]].sells.keys()
		for item in wanted:
			t.ok(item in Town.SHOWS[shop], "%s shows %s" % [shop, item])
		for item in Town.SHOWS[shop]:
			t.ok(item in wanted, "%s sells %s" % [shop, item])

func test_big_things_stand_on_floor_spots(t):
	for shop in Town.SHOPS:
		for id in Town.displays(shop):
			var build: Dictionary = Town.layout().builds[id]
			if TownStock.is_big(build.get("shows", "")):
				t.eq(build.what, "town_floor", "%s in %s" % [build.shows, shop])

func test_painted_names_fit(t):
	for shop in Town.SHOPS:
		var width := float(Town.SHOPS[shop].rect.size.x)
		var lines := TownGround.sign_lines(Town.painted(shop), width)
		t.ok(TownGround.words_dot(lines[1], width, TownGround.SIGN_TO - TownGround.SIGN_FROM) >= TownGround.WORDS_LEAST, shop)
	t.eq(TownGround.sign_lines(Town.painted("rays"), 8.0), ["", "RAY'S RADIO"], "the kookaburra keeps Ray's false front")

# test_every_display_and_counter_can_be_walked_to and test_keepers_stand_behind_their_counters now go over all of
# Town.SHOPS: from every ARRIVES spot, Route.find reaches every display's front and all five counters.

# test_town_view.gd
func test_keepers_say_hello(t):
	# As step 1's, with five keepers and three locals. Walking into Dot's at 10 am, Dot (TownFolk.DOT) says one of
	# Town.SHOPS.dots.hellos, once a visit.
	...
```

- [ ] **Step 2: Run them to see them fail.** Run `test_town_layout.gd` and `test_town_view.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** the shops, their layouts, the painted words, the moved kookaburra and the three keepers.
- [ ] **Step 4: Run** `test_town_layout.gd`, `test_town_view.gd`, `test_buy_card.gd` (F picks displays in the new
  shops) and `test_town_trade.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script that sends me to town at 10 am:
  - Walk the street. Take pictures of the three new fronts, with the kookaburra on Ray's, at midday and at dusk light.
  - Go into each shop: its inside shows, the wares stand on their displays with price tags, and its keeper says hello.
  - Take pictures.
- [ ] **Step 6: Commit** "Town: Ray's, Col's and Dot's open, with Ray, Col and Dot behind their counters".

---

### Task 5: Buying phone stock in person

**Files:**
- Modify:
  - `sim/town_trade.gd` (`buy` with a count, `NO_ROOM`);
  - `sim/homestead.gd` (the `"buy"` request's `many`);
  - `rules/town_words.gd` (`things` with plural names).
- Test: `tests/test_town_trade.gd`, `tests/test_town_words.gd`.

**Interfaces:**
- Consumes: `TownStock.price`, `is_phone_stock` and `shop_of` (Task 1); `Town.SHOWS` and the new displays (Task 4).
- Produces:
  - `TownTrade.buy(name: String, display: int, deliver: bool, many := 1) -> String`.
  - The `"buy"` request: `{"display": int, "deliver": bool}`, plus an optional `"many": int`. If `many` is there and
    isn't `TYPE_INT`, the answer is `NONSENSE`.
  - `const TownTrade.NO_ROOM := "No room in your bag. Ring %s to have it delivered."`, with the shop's short name.
  - `town_bought` news gains `"many": int`.
  - `TownWords.things(items)`: a kind whose name ends in "s" is said with no count or article, and counts once in "N
    more things".

`buy` keeps step 1's order. These checks go in after "the item is on the display" and before the money:
1. `many` is from 1 to `Things.STACK`. Otherwise `NONSENSE`.
2. A town thing (`TownStock.is_town`) must have `many == 1`. Otherwise `NONSENSE`.
3. Phone stock with `deliver` true is `NONSENSE`. Phone stock never goes on the pallet.

Then:
- The money check is against `price × many` (`Orders.TOO_DEAR`).
- Phone stock: if `Carry.fits(carried, {item: many})` fails, the answer is `NO_ROOM % short`, and nothing is paid or put.
  Otherwise `Carry.put`, then `pay_town(price × many)`.
- `trips[name].carried` gets the item once for each of `many`.

- [ ] **Step 1: Write the failing tests.** Step 1's `open_up` gives $500 at 10 am. Add these helpers:
  - `shown_at(shop, item) -> int`: the first display in `shop` showing `item`;
  - `buy(name, display, deliver := false, many := 1)`, asking with `"many"`;
  - `count_of(name, item) -> int`: `Carry.count(land.state.people[name], item)`;
  - `fill_bag(name)`: a full stack of stone in every bar and pack slot.

```gdscript
func test_phone_stock_at_phone_prices(t):
	open_up()
	var radio := shown_at("rays", "wireless")
	at(SAM, radio)
	t.eq(buy(SAM, radio), "")
	t.eq(land.state.money, 460)
	t.eq(count_of(SAM, "wireless"), 1)
	t.eq(land.state.town.trips[SAM].carried, ["wireless"])
	t.eq(town_orders(), [], "nothing on the pallet")

func test_many_seeds_at_once(t):
	open_up()
	var tomato := shown_at("dots", "tomato_seeds")
	at(SAM, tomato)
	t.eq(buy(SAM, tomato, false, 5), "")
	t.eq([land.state.money, count_of(SAM, "tomato_seeds")], [480, 5])

func test_phone_stock_never_goes_on_the_pallet(t):  # Review Focus 1
	open_up()
	var tomato := shown_at("dots", "tomato_seeds")
	at(SAM, tomato)
	fill_bag(SAM)  # every bar and pack slot holds a stack of stone
	var bag := land.carried(SAM)
	t.eq(buy(SAM, tomato, false, 1), "No room in your bag. Ring Dot's to have it delivered.")
	t.eq(buy(SAM, tomato, true, 1), Homestead.NONSENSE)
	t.eq([land.state.money, land.carried(SAM), town_orders()], [500, bag, []])

func test_the_count_is_checked(t):  # Review Focus 2
	open_up()
	var tomato := shown_at("dots", "tomato_seeds")
	at(SAM, tomato)
	for many in [0, -3, 21, 2.5, "5"]:
		t.eq(land.request(SAM, "buy", {"display": tomato, "deliver": false, "many": many}), Homestead.NONSENSE, str(many))
	var radio := shown_at("rays", "valve_radio")
	at(SAM, radio)
	t.eq(buy(SAM, radio, false, 2), Homestead.NONSENSE, "one town thing at a time")
	t.eq([land.state.money, count_of(SAM, "tomato_seeds")], [500, 0])

func test_too_dear_for_that_many(t):
	# Money 10: five tomato seeds ($20) are TOO_DEAR, and nothing changes; two ($8) are bought, leaving $2.
	...

func test_ten_buy_seeds_in_one_tick(t):  # Review Focus 3
	# Ten players in Dot's in front of radish_seeds at 10 am with $500: all ten ask for 5 in one tick. Every answer is "",
	# money is 450, each bar holds 5 radish seeds. Again with $32: the first six asks are "", the rest TOO_DEAR; money 2.
	...

func test_rays_cols_and_dots_own_things(t):
	# valve_radio goes in the bag ($70); camp_chair in the bag ($25); canvas_awning on tomorrow's town pallet ($60).
	...

func test_dots_shut_before_nine(t):
	# 8.5: buying at Dot's is "Dot's is shut. Opens at 9."
	...

# test_town_words.gd
func test_back_from_town_with_phone_stock(t):
	t.eq(TownWords.things(["radish_seeds", "radish_seeds", "wireless"]), "radish seeds and a radio")
	var five: Array = ["tomato_seeds", "tomato_seeds", "tomato_seeds", "tomato_seeds", "tomato_seeds"]
	t.eq(TownWords.back("Koda", {"carried": five + ["wireless"], "coming": ["canvas_awning"]}),
		"Koda's back from town with tomato seeds and a radio. A canvas awning's coming tomorrow.")
	t.eq(TownWords.things(["wireless", "day_pack"] + five), "a radio, a day pack and 1 more thing")
```

- [ ] **Step 2: Run them to see them fail.** Run `test_town_trade.gd` and `test_town_words.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** `buy`'s count and phone-stock rules, the request's `many`, and the plural rule.
- [ ] **Step 4: Run** `test_town_trade.gd`, `test_town_words.gd`, `test_berts.gd` and `test_town_together.gd`.
  Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script that asks `buy` directly in Dot's and Ray's:
  - Five tomato seeds and a radio come into the bar, and the money goes down by $60.
  - Fill the bag, then try again: the refusal's words show in the news.
  - Ride home: "…'s back from town with tomato seeds and a radio."
  - Take pictures.
- [ ] **Step 6: Commit** "Town: buy Ray's, Col's and Dot's phone stock over the counter, carried home in your bag".

---

### Task 6: Keepers who remember

**Files:**
- Modify:
  - `sim/town_trade.gd` (`remember`, `main_item`, `fill_in`);
  - `sim/orders.gd` (`unload` remembers);
  - `rules/people.gd` (`_rename_in_town`);
  - `rules/town_words.gd` (`remembers`);
  - `rules/town_stock.gd` (`REMEMBERS`);
  - `view/town/town_folk.gd` (`hello_for`).
- Create: `tests/test_keepers.gd`.
- Test: `tests/test_rename.gd`, `tests/test_town_view.gd`.

**Interfaces:**
- Consumes: `Town.shop_for` (Task 4), `TownTrade.buy` (Task 5).
- Produces:
  - `state.town.remembers: {shop: {"by": String, "item": String, "day": int}}`, for `"rays"`, `"cols"` and `"dots"`
    only. `fill_in` adds `{}` when it's missing or isn't a Dictionary.
  - `const TownStock.REMEMBERS := 7`, in days.
  - `func TownTrade.remember(shop: String, name: String, item: String) -> void`: sets `remembers[shop]` to `{by: name,
    item, day: state.day}` through a `"town"` change.
  - `static func TownTrade.main_item(business: String, goods: Dictionary) -> String`: the item that cost most in the
    order (count × the business's price). A tie goes to the first in that business's `sells` order.
  - **Where it's written:**
    - `Orders.unload`: a phone order from `radio`, `camping` or `seeds` calls
      `remember(Town.shop_for(order.from), order.by, main_item(order.from, order.goods))`.
    - `TownTrade.buy`: a buy at those three shops calls `remember(shop, name, item)`.
  - `static func TownWords.remembers(in_state: Dictionary, shop: String, me: String) -> String`:
    - "" with nothing remembered, when `by` isn't in `in_state.people`, or when `in_state.day - day >
      TownStock.REMEMBERS`;
    - `by == me`: "You got %s off me. All good with it?", with `TownStock.the(item)`;
    - anyone else: "Your mate %s got %s off me.".
  - `static func TownFolk.hello_for(in_state: Dictionary, shop: String, me: String, pick: int) -> String`:
    `TownWords.remembers(...)` if it isn't "", else `Town.SHOPS[shop].hellos[pick % size]`. `step()` uses it with
    `randi()`.

- [ ] **Step 1: Write the failing tests** (`test_keepers.gd`, from `tests/helper.gd`, with SAM and JO on their land)

```gdscript
func test_a_delivered_phone_order_is_remembered(t):
	# JO orders a wireless from "radio" on the phone (Orders.order). Before it's unloaded, remembers is {}. After
	# land.orders.unload(id, x) on day 3: remembers.rays == {"by": JO, "item": "wireless", "day": 3}.
	t.eq(TownWords.remembers(land.state, "rays", SAM), "Your mate Jo got the radio off me.")
	t.eq(TownWords.remembers(land.state, "rays", JO), "You got the radio off me. All good with it?")
	t.eq(TownWords.remembers(land.state, "cols", SAM), "")

func test_the_dearest_thing_is_named(t):
	t.eq(TownTrade.main_item("seeds", {"radish_seeds": 10, "tomato_seeds": 2}), "radish_seeds")  # $10 against $8
	t.eq(TownTrade.main_item("seeds", {"tomato_seeds": 1, "pineapple_tops": 1}), "tomato_seeds")  # $4 each: sells order
	t.eq(TownTrade.main_item("camping", {"day_pack": 1, "hiking_pack": 1}), "hiking_pack")

func test_a_cancelled_order_is_forgotten(t):
	# JO orders and then cancels: remembers stays {}.
	...

func test_buying_in_person_is_remembered(t):
	# SAM buys a valve_radio at Ray's: remembers.rays.by == SAM, item valve_radio. JO's line: "Your mate Sam got the valve
	# radio off me." Buying at Lorna's or Bert's leaves remembers without "lornas" or "berts".
	...

func test_keeper_names_the_new_name(t):  # Review Focus 4
	# JO's radio remembered; People.rename(land.state, JO, "Joanne"):
	t.eq(land.state.town.remembers.rays.by, "Joanne")
	t.eq(TownWords.remembers(land.state, "rays", SAM), "Your mate Joanne got the radio off me.")

func test_keeper_forgets(t):  # Review Focus 4
	# by "Zed", who isn't in state.people: "". By JO on day 1: still said on day 8 (7 days), "" on day 9.
	# TownFolk.hello_for then gives Town.SHOPS.rays.hellos[pick % 3].
	...

func test_the_line_fits_a_bubble(t):
	# "Your mate <16 letters> got the strawberry runners off me." is at most three lines at Overlay.SAYS_WIDTH.
	...

func test_an_old_town_gets_an_empty_memory(t):
	# A state.town without remembers, through TownTrade.fill_in: remembers == {}, shown/found/since unchanged.
	...
```

- `test_rename.gd`: the sweep fixture's `"town"` gains `"remembers": {"rays": {"by": ZED, "item": "wireless", "day":
  1}}`, and the sweep must pass.
- `test_town_view.gd`, `test_keepers_say_hello`: with JO's radio remembered, walking into Ray's shows the bubble "Your
  mate Jo got the radio off me." over Ray.

- [ ] **Step 2: Run them to see them fail.** Run `test_keepers.gd`, `test_rename.gd` and `test_town_view.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** the memory, its two writers, the rename, the words and `hello_for`.
- [ ] **Step 4: Run** `test_keepers.gd`, `test_rename.gd`, `test_town_view.gd`, `test_orders.gd` and
  `test_town_trade.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script:
  - Jo's radio order is delivered. Then Sam rides to town and walks into Ray's: "Your mate Jo got the radio off me."
  - Take a picture.
- [ ] **Step 6: Commit** "Town: Ray, Col and Dot remember who ordered what".

---

### Task 7: The buy card for phone stock, and step 1's leftovers on it

**Files:**
- Modify:
  - `view/town/buy_card.gd` (phone-stock lines, a count, NO_ROOM, the answer timeout);
  - `view/main.gd` (`look_closer` sends `many`, `_heard_buy`'s float, `price_tags` leaves out hidden ones);
  - `view/town/town_folk.gd` (`tags_in` gives each tag's display middle).
- Test: `tests/test_buy_card.gd`.

**Interfaces:**
- Consumes: `TownTrade.NO_ROOM` and `buy`'s `many` (Task 5); `TownStock.price` and `is_phone_stock` (Task 1).
- Produces:
  - **The phone-stock line:** `BuyCard.PHONE_STOCK := "Carry it home, no delivery fee"`.
  - **The card's lines:** `static func BuyCard.lines_for(thing)`. For phone stock it gives `[name, price, PHONE_STOCK]`.
    - The price is "$%d each" when `Bag.stack_of(thing) > 1`, else "$%d".
    - Town things keep step 1's lines.
  - **The count:** for stacking phone stock, the card holds a `KeepBox`.
    - It starts at `many = 1`, with `most = clampi(Carry.room_for(me, thing), 1, Things.STACK)`.
    - `is_shared` is false, and its tips are hidden, as `DeliveryApp._row` has it.
    - The card's `many: int` is 1 for everything else.
  - **The Buy button:** `static func BuyCard.buy_words(thing: String, many: int) -> String`. It's "Buy %d for $%d" for
    stacking phone stock, else `BUY`.
  - **No room:** after a `NO_ROOM` answer, Buy stays Buy. It never turns into "Put it on the pallet", and the red line
    shows the words.
  - **No answer:** `BuyCard.ANSWER_WAIT := 5.0` seconds and `BuyCard.NO_ANSWER := "No answer yet. Try again?"`. If
    `ANSWER_WAIT` passes after Buy with no answer, Buy works again and the red line says `NO_ANSWER`. An answer that
    comes later is still heard.
  - **The money line:** red (`is_short`) for `price × many`.
  - **The spend:** `Main._heard_buy` floats "-$%d" of `price × many`.
  - **Price tags:**
    - `TownFolk.tags_in` gives `{at, words, is_sold, cell: Vector2}`, with `cell` the display's middle.
    - `static func Main.seen_tags(tags: Array, can_see: Callable) -> Array` keeps only the tags whose `cell` can be
      seen.
    - `price_tags()` uses it with `can_see`.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_card_reads_right_for_phone_stock(t):
	t.eq(BuyCard.lines_for("tomato_seeds"), ["Tomato seeds", "$4 each", "Carry it home, no delivery fee"])
	t.eq(BuyCard.lines_for("wireless"), ["Radio", "$40", "Carry it home, no delivery fee"])
	t.eq(BuyCard.lines_for("valve_radio"), ["Valve radio", "Plays the stations on the dial. From Ray's.", "$70", "Fits in your bag"])
	t.eq(BuyCard.lines_for("canvas_awning")[-1], "Comes on tomorrow's town pallet, free")

func test_buy_words(t):
	t.eq(BuyCard.buy_words("tomato_seeds", 5), "Buy 5 for $20")
	t.eq(BuyCard.buy_words("tomato_seeds", 1), "Buy 1 for $4")
	t.eq(BuyCard.buy_words("wireless", 1), "Buy")
	t.eq(BuyCard.buy_words("valve_radio", 1), "Buy")

func test_a_count_only_for_stacking_phone_stock(t):
	# In town at Dot's tomato display with an empty bar: the card has a KeepBox, many 1, most 20. With room for 3, most 3.
	# At Ray's radio, and at Lorna's star, there's no KeepBox and many is 1.
	...

func test_no_room_never_offers_the_pallet(t):
	# card.hear(TownTrade.NO_ROOM % "Dot's"): deliver stays false, the button's words stay buy_words(item, many), Buy works,
	# and says() is "No room in your bag. Ring Dot's to have it delivered."
	...

func test_buy_wakes_up_with_no_answer(t):
	# In town at Dot's radish display, as the other card tests set up.
	var card := BuyCard.new(radish)
	card._ask()
	card._process(BuyCard.ANSWER_WAIT - 0.1)
	t.ok(card.buy_button.disabled, "still waiting")
	card._process(0.2)
	t.eq([card.buy_button.disabled, card.is_asking, card.says()], [false, false, "No answer yet. Try again?"])
	card.hear("")  # a late yes still closes it
	...

func test_buying_five_from_the_card(t):
	# open_main, in town at Dot's tomato display: look_closer, set the count to 5, press Buy. Sent args have "many": 5;
	# money 480, five in the bar, the float says "-$20".
	...

func test_hidden_tags_are_left_out(t):
	var tags := [{"at": Vector3.ZERO, "words": "$4", "is_sold": false, "cell": Vector2(51.0, 8.5)},
		{"at": Vector3.ZERO, "words": "$40", "is_sold": false, "cell": Vector2(41.0, 8.5)}]
	t.eq(Main.seen_tags(tags, func(cell): return cell.x > 50.0).map(func(tag): return tag.words), ["$4"])

# test_card_fits_the_smallest_window: also the longest phone-stock name ("Strawberry runners") with its count and the
# NO_ROOM red line, at UI steps -4 and 8.
```

- [ ] **Step 2: Run it to see it fail.** Run `test_buy_card.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** the card's phone-stock lines, the count, the Buy words, the timeout and the tag filter.
- [ ] **Step 4: Run** `test_buy_card.gd` and `test_town_view.gd`. Expected: PASS.
- [ ] **Step 5: In a game window:**
  - At Dot's, buy five tomato seeds from the card, then fill the bag and try again: the red line says why.
  - Drop the host's answer once in the try-out (`Session.answered` disconnected for one ask): after 5 seconds Buy works
    again.
  - Stand on the footpath outside Col's, where its roof hides the displays: no tags show through it.
  - Take pictures.
- [ ] **Step 6: Commit** "Town: the buy card counts seeds, never offers the pallet for phone stock, and wakes up if the
  host's answer is lost".

---

### Task 8: Ten friends, old saves, and the record

**Files:**
- Test: `tests/test_town_together.gd` (sessions via `playing_together.gd`).
- Modify:
  - `CHANGELOG.md` (under `## Next version`);
  - `docs/superpowers/specs/2026-12-16-town-design.md` (a new section, "Calls made for town step 2 (20 December
    2026)", copying this plan's "Calls made for the owner" with each undo);
  - `docs/game-plan.md` (the town playtest checklist gains a question).

**Interfaces:**
- Consumes: everything above.

- [ ] **Step 1: Write the tests**

```gdscript
func test_step_one_save_loads(t):  # Review Focus 5
	# A state as step 1 saved it: state.town = {shown: ["find_bowser", "find_kero_lamp", "find_cream_can", "find_road_map",
	# "old_milk_crate", "old_enamel_jug"], since: [1,1,1,1,1,1], found: {"find_mile_post": {by: SAM, day: 1}},
	# changes_on: 4, trips: {}, told: true}, with no remembers. It loads as the host's save:
	# - remembers is {}, shown and found are unchanged, and the bowser is still in slot 0 (a shelf);
	# - on the change day, every slot that changed to a big find is 3, 4 or 5;
	# - a player sent to town can walk to every display in Ray's, Col's and Dot's.
	...

func test_joiner_gets_the_shops_memory(t):
	# Host SAM; JO's radio order is delivered and remembered. KIM joins: KIM's state.town.remembers equals the host's,
	# and TownWords.remembers(KIM's state, "rays", KIM) == "Your mate Jo got the radio off me."
	...

func test_ten_in_dots(t):  # Review Focus 3, across PCs
	# Ten sessions (names as test_ten_in_town). All ride to town and stand in Dot's at 10 am with $500. Each asks for 5
	# radish seeds in the same frame: on the host, money 450, each player carries 5, and every client's state agrees.
	# (Hellos need no test here: TownFolk.step greets only Session.me, on each PC, so each friend hears their own once.)
	...
```

- [ ] **Step 2: Run them.** Run `test_town_together.gd`. Expected: PASS. If any fails, find out why, fix the owning
  task's code, and run that task's tests again.
- [ ] **Step 3: Write the record.**
  - **CHANGELOG** (the owner's voice, Australian English):
    - "Ray's Radio & Repairs, Col's Camping & Disposals and Dot's Seeds & Sprouts have opened in Tallowwood. Ray, Col
      and Dot are behind the counter."
    - "Buy their phone stock over the counter at phone prices, with no delivery fee, if it fits in your bag."
    - "Ray's valve radio, Col's camp chairs, bunting and awnings, and Dot's potted plants are only sold in town."
    - "Bert has eight more finds, and big ones stand on his floor."
    - "The keepers remember who ordered what."
  - **game-plan.md**, under the town playtest line: "Does anyone still ring Ray's, Col's or Dot's, or does everyone go
    to town for phone stock?"
  - **The spec's new section:** the ten calls, the town-against-phone table, and "The town goes out with step 3."
- [ ] **Step 4: In two game windows** (the host, plus a joiner at `--position 4640,90`):
  - The host rides to town while the joiner is at the stop.
  - The joiner orders a radio on the phone, and it's delivered. Then the joiner rides to town and hears Ray name them,
    as the host will next visit.
  - Both buy seeds in Dot's at once.
  - Take pictures.
- [ ] **Step 5: Ask the owner before running the whole suite.** On their yes, run
  `timeout 3000 godot_console --headless --path . -s tests/run.gd -- res://tests 2700`. Expected: PASS. Report anything
  else that fails with its output.
- [ ] **Step 6: Commit** "Town step 2: tested with ten friends and old saves, and written down".

---

## Self-review notes

- **Spec coverage:**
  - Phone shops with interiors and keepers: Task 4. Their own voices: the hellos come from the phone's `about` and
    `righto` lines.
  - Same prices: Tasks 1 and 5. Town-only examples: Tasks 1 and 3.
  - What town things do: Task 1's counts; Task 2's finds add none.
  - The shopkeepers remember: Task 6. Bringing it home: Task 5 (the bag only).
  - Finds that keep growing: Task 2. Big finds on the floor: Tasks 2 and 3.
  - Ten friends, joining and saves: Tasks 5, 6 and 8.
- **Left to step 3, as the spec orders:**
  - townsfolk who walk;
  - things on show around the street (bunting across it, a local in one of Col's chairs);
  - the finds pool reaching 30;
  - the stress test's "five at the stop, five in town".
- **Not built:** the spec's held-back ideas (a town list on the phone, keepers passing on what drivers said).
- **Drop first if over time:** the keepers' looks could reuse step 1's locals' looks; then Dot's frangipani (the fern
  alone covers "potted plants").
