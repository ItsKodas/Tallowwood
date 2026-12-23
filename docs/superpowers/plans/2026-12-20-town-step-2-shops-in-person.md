# Tallowwood, the town, step 2: Ray's, Col's and Dot's in person. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The three closed shopfronts on Tallowwood's main street open as Ray's Radio & Repairs, Col's Camping &
Disposals and Dot's Seeds & Sprouts. Ray, Col and Dot stand behind their counters, giving faces to the phone's voices.
They sell their phone stock at phone prices, carried home in your bag, plus town-only things: Ray's valve radio, Col's
camp chair, bunting and canvas awning, and Dot's potted plants. Each keeper remembers the last order from their shop and
tells you once who placed it. Bert gets eight more one-off finds, and big ones stand full size on his floor.

**Architecture:**
- **The street is still fixed data.**
  - `Town.SHOPS` gains `"rays"`, `"cols"` and `"dots"` in the three closed-facade rects, so `Town.FACADES` empties.
  - Each new shop is laid out as Lorna's is: displays with `"shows"`, a counter, and a keeper behind it.
- **Phone stock on a display is an ordinary item.**
  - `TownStock` says what it costs, taken from `Pages.BUSINESSES[...].sells`, so the price can never drift from the
    phone's.
  - `TownTrade.buy` gains a count for phone stock.
  - Phone stock only ever goes into the buyer's bag, never on the town pallet.
- **Each buy carries an ask id.** The host remembers each player's last answer in memory, so a Buy retried after a lost
  answer never charges twice.
- **Town-only things are town builds,** as in step 1: `"in": "Town"`, made only by setting them down, counted by
  `Rest._town_best`, and never sold.
  - The valve radio is a radio. Every check of a build's `what` against `"wireless"` becomes `RadioDial.is_radio(what)`.
- **A new display kind, `town_floor`,** is a low plinth where a ware stands at full size.
  - Bert's three tables become floor spots.
  - A big find only ever goes up on a floor spot, and floor spots take big finds first.
- **Memory is one small field:** `state.town.remembers = {shop: {by, item, day}}`.
  - It's written when a phone order from that business is delivered, or when someone buys at that shop in person.
  - It travels with `state.town`, through the existing `{"do": "town"}` change.
  - Each PC turns it into its own keeper's hello, said once for each memory.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-16-town-design.md`. Read all of it, especially:
- "In town", "What town things do", "The shopkeepers", "Bringing it home" and "Ten friends, one world";
- the dated sections at the end, where "Calls made after the whole step was reviewed (20 December 2026)" and its "Left
  for the owner to decide" set up this step.

Step 1's plan (`docs/superpowers/plans/2026-12-19-town-step-1-taxi-and-finds.md`) sets the conventions this plan follows,
and its "Later steps" outline is this step's starting scope. The review of this plan, with the controller's rulings, is
`.superpowers/sdd/town-step-2-plan-review.md`.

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

These come from the controller's brief, from "Left for the owner to decide" (N1 to N5), from this plan, and from the
plan's review. Task 9 copies them into the spec as "Calls made for town step 2 (20 December 2026)". Each one says how to
undo it.

1. **All three closed facades open.**
   - Col's takes the bank's rect `Rect2i(4, 8, 12, 8)`, Ray's the newsagency's `Rect2i(40, 8, 8, 8)` and Dot's the
     haberdashery's `Rect2i(50, 8, 10, 8)`. The street has no closed shopfront left. Step 3 adds one or two back as
     street dressing (see "Step 3's outline gains").
   - The neon kookaburra stays on the raised middle of the same false front, which is now Ray's. It's still a town
     thing on show, in use, on someone else's shop. It hides with Ray's front when you're inside.
   - Ray's verandah reads RAY'S RADIO. "RADIO & REPAIRS" doesn't fit 8 tiles at `TownGround.WORDS_LEAST` (it measured
     0.101), and a first word on the false front would sit on the kookaburra.
   - *Undo:* `Town.SHOPS`, `Town.FACADES`, `Town.NEON_ON` and the `"painted"` field.
2. **Phone stock at the same prices, with no markup, carried home in your bag only.**
   - It never goes on the town pallet. If it doesn't fit: "No room in your bag. Ring Ray's to have it delivered."
   - *Why:* the spec says "at the same prices". The numbers are below, and Task 9 adds a playtest question.
   - *Undo:* a markup in `TownStock.price` for phone stock.
3. **What Ray, Col and Dot sell of their own,** in Task 1's table.
   - **The potted fern is $50.** At $40, a fern with a wild gum's shade made a good spot with nothing a friend made or
     planted.
   - **Bunting counts as string lights by day only:** 0.1 by day, nothing at night.
     - This changes the spec's "bunting and neon both count as string lights". Task 9's spec record says so.
     - *Why:* unlit flags counting at night silenced "Bit dark out here" and beat every neon.
   - **An awning within 1 tile of a seat stops "Sun's a bit fierce on this seat."** It still adds no worth.
   - *Undo:* `TownStock.RAYS`, `COLS` and `DOTS` and their prices; bunting's `"lit": "day"`; `Rest.AWNING_SHADES`.
     Bought items stay in saves under their ids, so add rather than remove.
4. **Bert's finds grow from 12 to 20 (N4).** Exactly eight new one-off road-heritage finds (Task 2's table). A keen crew
   sees them all in about three evenings, so later updates keep adding a few.
   - The school bell's card says "For show. It doesn't ring for service.", so nobody takes it for the counter bell.
   - *Undo:* `TownStock.FINDS`.
5. **Keepers remember the last order from their shop,** said as the keeper's hello when you walk in.
   - Only the last order per shop is kept: a phone order once it's delivered, or a buy in person. Cancelled orders are
     never remembered.
   - It's forgotten after `TownStock.REMEMBERS := 7` days, or once its friend isn't in the crew.
   - **Each player hears a memory once.** Each PC keeps its own list of what its player has heard. Later visits get
     the ordinary hellos until there's a newer memory. Nothing is saved or sent for it.
   - With ten friends, each PC greets its own player. A renamed friend is named by their new name.
   - *Undo:* `TownFolk.hello_for` goes back to `hellos` only.
6. **Big finds stand at full size on Bert's floor (N5).**
   - Bert's three tables (slots 3 to 5) become floor spots (`town_floor`).
   - A big find only ever goes up on a floor spot, and floor spots take a big find first while any are left. Small
     things can stand on either.
   - Lorna's boards stay on her shelves and tables, shrunk, as now.
   - *Undo:* `TownTrade.fits_slot` returns true, and Bert's floor spots go back to `town_table`.
7. **The morning card says "Bert's got 2 new things in."** (or "Bert's got a new thing in."), not what they are (N2).
   The "Found by" moments stay as they are. *Undo:* `TownWords.at_berts`.
8. **The town goes out to players when step 3 is done, not with step 2 alone (N1).**
   - *Why:* step 2 adds shops, not people. The street's three locals still stand still.
   - **A question for the owner, not a block:** should friends playtest steps 1 and 2 together before step 3 is played
     out? Step 3 is still planned and built after step 2, as the owner asked for all three.
   - *Undo:* release anyway; nothing breaks.
9. **The town is still first mentioned on the morning of day 2 (N3).** No task.
10. **Plan calls:**
    - **Buying several at once:** up to a stack (`Bag.stack_of`) of stacking phone stock, set by a count on the card.
      Otherwise 20 radish seeds would take 20 presses.
    - **The awning's size:** 2×1, so every display stays 2×1.
    - **Lost answers:** Buy wakes up after 5 seconds with no answer from the host. Pressing it again resends the same
      ask, so it's never charged twice.
    - **Price tags:** a tag is left out where its display can't be seen.
    - **Trips:** they keep counts (`{item: count}`) instead of a list with one entry per item.
    - **Plurals:** only listed kinds are plural (`TownStock.PLURAL`): "some tomato seeds", "Some bunting flags are
      coming tomorrow."
    - *Undo:* each is local to its task.

### The town against the phone (the reviewers' check, recomputed)

The fees are verified in `rules/pages.gd`:
- Ray's (`radio`) and Col's (`camping`): standard $15 (tomorrow 10 am), express $35 (about 3 hours).
- Dot's (`seeds`): standard $8 (tomorrow 8 am), express $20 (about 3 hours).

The cab is `Taxi.FARE` $10 each way, one cab however many ride: $20 there and back.

**A one-item errand takes about a minute of real time.** Ring at 9:00, and the cab comes about 9:05 (`Taxi.COMES`) and
rides 10 minutes (`Taxi.RIDE`) each way: you're home by about 9:45 to 10:00 game time.

| What | Phone, standard | Phone, express | Town trip |
|---|---|---|---|
| Ray's radio ($40) | $55 | $75 | $60 |
| Col's day pack ($40) | $55 | $75 | $60 |
| Six of Col's day packs ($240) | $255 | $275 | $260 |
| Dot's 20 tomato seeds ($80) | $88 | $100 | $100 |
| A radio and a day pack | $110 | $150 | $100 |
| A radio, a day pack and 20 tomato seeds | $198 | $250 | $180 |

- **While cabs run, express loses at all three shops.**
  - At Ray's and Col's the town is $15 cheaper and about two hours sooner.
  - At Dot's it's the same money, but sooner, in hand, and it doesn't use one of the six phone orders.
  - Express keeps after 4 pm, and the days nobody can leave the stop.
- **Standard still wins for anything planned:** $5 cheaper at Ray's or Col's, $12 at Dot's, and $5 for several things
  from one shop (six day packs).
- **For two or three shops, the town beats both.**
- **Anyone going anyway for finds pays no fee at all.** That's the spec's "reward for going, and it's small".
- **No markup,** because the spec says "same prices". Task 9 adds a playtest question: "Does anyone still ring Ray's,
  Col's or Dot's?"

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

**What town things do** (spec, "What town things do"; call 3 changes bunting):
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
- There's no new change kind. `state.town` keeps changing through `{"do": "town", "town": Dictionary}`, one per buy.

**Money is never lost or doubled.**
- A refused buy changes neither money nor bags.
- A buy pays exactly price × count once.
- A repeated ask id gets the first answer back and does nothing more.
- Two different asks in one tick are two buys, each checked against the money left.

**Saves.**
- `SAVE_FORMAT` stays 4.
- `TownTrade.fill_in` fills `state.town.remembers` and checks it entry by entry. It also turns a step-1 trip's lists
  into counts. Everything else in a step-1 town is kept as it is.
- Joiners midway get `state.town` with the rest of the state. The shops are layout, never saved.
- `TownTrade._answered` and each PC's heard memories are in memory only, never saved.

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
- Existing tests are edited only where a task names the lines.
- New items have no looks or icons until Tasks 3 and 4. Until then, `test_town_looks.gd`, `test_fryer_icons.gd` (every
  item has an icon) and `test_piles.gd` (every item in hand) fail for their ids, so run them from Task 3.

**Tests.**
- Each task runs only the test files it touches.
- The whole suite (`timeout 3000 godot_console --headless --path . -s tests/run.gd -- res://tests 2700`) runs once, at
  the end of the step, after asking the owner.
- Each task ends by seeing it working in a game window, with pictures.

## Review Focus

1. **A full bag at Ray's, Col's or Dot's, or a client asking for phone stock on the pallet.**
   - Expected: refused with "No room in your bag. Ring Dot's to have it delivered.", or `NONSENSE` for `deliver: true`.
   - No money moves and nothing goes in any bag or on any pallet.
   - Pinned in Task 6: `test_phone_stock_never_goes_on_the_pallet`.
2. **A bad count or ask from a client:** a count of 0, −3, more than a stack, 2.5 or "5"; more than 1 of a radio or a
   town thing; an ask that isn't an int.
   - Expected: `NONSENSE`, with the money and bag unchanged.
   - Pinned in Task 6: `test_the_count_is_checked`.
3. **Ten friends buying in one shop in the same tick.**
   - Each buy is "" and paid once. The money falls by exactly the sum, and each bag holds its own.
   - With money for only some of them, the rest hear `Orders.TOO_DEAR` and pay nothing.
   - Pinned in Task 6 (`test_ten_buy_seeds_in_one_tick`) and across PCs in Task 9 (`test_ten_in_dots`).
4. **A keeper remembering a friend who's been renamed, has left, or ordered long ago.**
   - Renamed: the new name. Unknown, or more than `REMEMBERS` days ago: an ordinary hello, never a stale or empty name.
   - Pinned in Task 7: `test_keeper_names_the_new_name` and `test_keeper_forgets`.
5. **A step-1 save.** Its town has a big find on one of Bert's shelf slots, trips as lists, and no `remembers`.
   - It loads with `remembers: {}` and trips as counts.
   - The shelf keeps its find, drawn shrunk as before.
   - The next change only puts big finds on floor spots.
   - Pinned in Task 9: `test_step_one_save_loads`.

---

### Task 1: What Ray, Col and Dot sell, and the valve radio that plays

**Files:**
- Modify:
  - `rules/town_stock.gd`;
  - `rules/things.gd` (`ITEMS`, `BUILDS`, `FROM_TOWN`);
  - `rules/tops.gd` (`RIDERS`);
  - `rules/rest.gd` (`SITS`, `HINTS`, `AWNING_SHADES`);
  - `rules/radio.gd` (`RadioDial.KINDS`, `is_radio`).
- Modify the wireless checks:
  - Find them with `grep -rn '"wireless"' --include=*.gd sim view rules`, not by line number.
  - Every check of a build's `what` becomes `RadioDial.is_radio(...)`.
  - On 20 December these were in `sim/homestead.gd` (four), `view/builds.gd`, `view/main.gd` (two), `view/hands.gd` and
    `view/radio/radios.gd`.
  - Item names stay as they are: in `Pages`, `Things.ITEMS`, the phone's Delivery app, `ConsoleCommands.CALLED`, and
    the in-hand and storage looks (Task 3).
- Test: `tests/test_town_stock.gd`, `tests/test_radio.gd`, `tests/test_rest.gd`.
- Edit existing:
  - `test_town_stock.gd:76`: `shop_of` for all five shops.
  - `test_town_stock.gd:85`: the 2×1 list gains `bunting` and `canvas_awning` here, and Task 2's two.
  - `test_town_stock.gd:198`: the loop goes over `TownStock.ALL`, with enough rows that every item is within
    `Rest.WITHIN`; the test's own reach check proves it.
  - The step-1 loops over `LORNAS + FINDS + ORDINARY` become `TownStock.ALL`.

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
  - **Plurals:**
    - `TownStock.PLURAL := Things.SEEDS + ["bunting"]`, and `static func TownStock.is_plural(item: String) -> bool`.
    - `a(item)` gives a plural as "some " plus its lowered name. `the(item)` is as before ("the bunting flags").
  - **Lit by day:** `TownStock.LIT_DAY := "day"`. `is_lit` gives `not Rest.is_night(hour)` for it.
  - **The radio kinds:** `const RadioDial.KINDS := ["wireless", "valve_radio"]` and
    `static func RadioDial.is_radio(what: String) -> bool`.
  - **Hints:** `Rest.HINTS: Dictionary`, the five hint lines from `remark`, keyed `"dark"`, `"fire"`, `"colour"`,
    `"sun"` and `"water"`. `remark` reads them from there, with the same words and choices as now.
  - **The awning:** `const Rest.AWNING_SHADES := 1.0`. `remark` leaves out `HINTS.sun` when a finished
    `canvas_awning` is within that many tiles of the seat (`Plot.far_from(at, Plot.area(build))`), walking the builds
    as `around()` does.

| Item id | Name | Shop | Price | Big | Size | Counts as | Build's `about` |
|---|---|---|---|---|---|---|---|
| `valve_radio` | Valve radio | Ray's | 70 | no | 1×1, foot 0.5×0.3 | – (a radio) | Plays the stations on the dial. From Ray's. |
| `camp_chair` | Camp chair | Col's | 25 | no | 1×1, foot 0.5×0.5 | – (`"seats": [0.0]`, `has_back`) | Folds up and seats one. From Col's. |
| `bunting` | Bunting flags | Col's | 45 | yes | 2×1, foot 1.9×0.12 | string_lights, `"lit": "day"` | Flags on a line between two poles. From Col's. |
| `canvas_awning` | Canvas awning | Col's | 60 | yes | 2×1, foot 1.9×0.9 | – | Canvas on four poles, for the look of it. From Col's. |
| `pot_fern` | Potted fern | Dot's | 50 | no | 1×1, foot 0.4×0.4 | planter | A fern in a glazed pot. From Dot's. |
| `pot_frangipani` | Potted frangipani | Dot's | 55 | yes | 1×1, foot 0.6×0.6 | planter | A frangipani in a half-barrel. From Dot's. |

- `ABOUT[item].line` is "" for these six, as for Lorna's. The card shows the build's `about` instead.
- Each has `"stack": 1` and `"tags": ["Town"]` in `Things.ITEMS`, and a build of the same id with `"in": "Town"`,
  `"cost": {}` and `"item"`.
- `valve_radio` and `pot_fern` join `Tops.RIDERS`. The rule stays: small and not a seat rides; big or a seat stays on the
  ground.
- `Rest.SITS["camp_chair"] := [0.32, 0.04]`.
- A valve radio set down gets `RadioDial.fields({})`, and can be tuned, opened and heard as any radio. It counts for
  nothing near a seat.

- [ ] **Step 1: Write the failing tests** (in `test_town_stock.gd`, unless marked)

```gdscript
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
	t.eq([Things.BUILDS.bunting.counts_as, Things.BUILDS.bunting.lit], ["string_lights", "day"])
	t.eq(Things.BUILDS.pot_fern.counts_as, "planter")
	t.eq(Things.BUILDS.pot_frangipani.counts_as, "planter")
	for item in ["valve_radio", "canvas_awning", "camp_chair"]:
		t.ok(not Things.BUILDS[item].has("counts_as"), item)
	t.eq(Things.BUILDS.camp_chair.seats, [0.0])
	t.eq(Rest.SITS.camp_chair, [0.32, 0.04])
	t.eq([TownStock.price("pot_fern"), TownStock.price("bunting")], [50, 45])

func test_plurals_are_listed(t):
	t.eq(TownStock.a("bunting"), "some bunting flags")
	t.eq(TownStock.a("radish_seeds"), "some radish seeds")
	t.eq(TownStock.a("valve_radio"), "a valve radio")
	t.eq(TownStock.the("bunting"), "the bunting flags")
	t.eq(TownStock.the("wireless"), "the radio")
	t.ok(TownStock.is_plural("seed_potatoes") and not TownStock.is_plural("neon_star"))

func test_bunting_counts_only_by_day(t):
	# A bench with only bunting beside it: town_counts is {kind: string_lights, worth: 0.1} at 12.0, and {} at 21.0.
	...

func test_an_awning_counts_for_nothing(t):
	# Only a canvas awning and a valve radio near a bench, day and night: town_counts is {}.
	...

# test_rest.gd
func test_an_awning_quiets_the_sun(t):
	# A bench on bare ground at noon, with no tree: over 200 lucks, remark gives Rest.HINTS.sun at least once.
	# With a canvas_awning 1 tile from the seat: never HINTS.sun, and Rest.score is unchanged.
	# With it 3 tiles away: HINTS.sun comes again.
	...

# test_radio.gd
func test_the_valve_radio_plays(t):
	# SAM sets a valve_radio down from the hotbar: the build has RadioDial.fields({}) and by "".
	t.eq(land.request(SAM, "tune", {"id": radio, "is_on": true, "station": "jazz", "volume": 4}), "")
	t.eq([land.state.builds[radio].is_on, land.state.builds[radio].station], [true, "jazz"])
	t.ok(RadioDial.is_radio("valve_radio") and RadioDial.is_radio("wireless") and not RadioDial.is_radio("bell"))
```

- [ ] **Step 2: Run them to see them fail.**
  `timeout 900 godot_console --headless --path . -s tests/run.gd -- res://tests/test_town_stock.gd`, and the same for
  `test_rest.gd` and `test_radio.gd`. Expected: FAIL (`RAYS`, `valve_radio`, `HINTS` and `is_radio` don't exist yet).
- [ ] **Step 3: Implement:**
  - the lists, the six items and builds, the phone-stock helpers, plurals and `LIT_DAY`;
  - `HINTS` and the awning;
  - `RadioDial.is_radio`, then sweep the `wireless` checks.
- [ ] **Step 4: Run** `test_town_stock.gd`, `test_rest.gd`, `test_radio.gd`, `test_radios.gd`, `test_radio_panel.gd`,
  `test_radio_tops.gd`, `test_storing.gd` and `test_tills.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script that hosts alone and puts a valve radio in the bar:
  - Set it down on a table and press F: the radio panel opens. Tune it, and hear it.
  - It isn't drawn until Task 3, so the picture shows the panel.
  - Take a picture.
- [ ] **Step 6: Commit** "Town: what Ray, Col and Dot sell, at phone prices, and a valve radio that plays".

---

### Task 2: Bert's twenty finds, his floor spots, and a quieter morning card

**Files:**
- Modify:
  - `rules/town_stock.gd` (eight finds);
  - `rules/things.gd`: their items and builds, `Things.FROM_TOWN` growing to 37, and the `town_floor` display kind;
  - `rules/tops.gd`;
  - `rules/town.gd` (Bert's slots 3 to 5 become `town_floor`);
  - `sim/town_trade.gd` (`fits_slot`, `fresh_shelves`, `morning`);
  - `rules/town_words.gd` (`at_berts`);
  - `view/town/town_things_look.gd` (`TOPS["town_floor"]` and the plinth's look, so Bert's shop draws from this task
    on).
- Test: `tests/test_town_stock.gd`, `tests/test_berts.gd`, `tests/test_town_words.gd`, `tests/test_town_looks.gd`.
- Edit existing:
  - `test_town_trade.gd:336-344` (`test_fresh_shelves_leave_out_what_was_found`) is rewritten for 20 finds and the
    floor rule (below).
  - `test_town_stock.gd`'s check that a find's build `about` equals its line skips `find_school_bell`.
  - `test_morning_card.gd:25`: the second note becomes "Bert's got a new thing in.".
  - `test_town_words.gd:54-55`: the `at_berts` lines become "Bert's got a new thing in." and "Bert's got 2 new things
    in.".
  - `test_town_looks.gd:18`: the display-kind loop gains `"town_floor"`.
  - Some `test_berts.gd` tests may set up pools where only big finds are left for a shelf slot. Set `found` in those
    tests so each one still tests what its name says.

**Interfaces:**
- Consumes: `TownStock.ALL` and `Rest.HINTS` (Task 1).
- Produces:
  - `TownStock.FINDS` grows to 20. The eight below are appended, in this order.
  - `Things.BUILDS["town_floor"] := {"name": "Shop floor spot", "in": "Town", "cost": {}, "hits": 2, "size":
    Vector2i(2, 1), "about": "What's for sale, standing where you can walk round it."}`.
  - `TownThingsLook.TOPS["town_floor"] := 0.18`. The plinth is a low 2×1 block 0.18 high (`test_town_looks` wants
    anything seen to be over 0.15), four boards along x in
    `Paint.SLATS` and `Paint.SLATS_SHADE` in turn, with dark gaps.
  - `static func TownTrade.fits_slot(item: String, slot: int) -> bool`: true unless `item` is big and Bert's display for
    `slot` isn't a `town_floor`.
  - `TownWords.AT_BERTS := "Bert's got %s in."`, and `at_berts(items)` gives "a new thing" or "%d new things".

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
- Each build's `about` is its line, as step 1's finds have, apart from the school bell's: "For show. It doesn't ring
  for service."

**The shelf rule:**
- **`fresh_shelves`:** shuffle the unfound finds as now. Fill slots 0 to 5 in order.
  - A shelf slot takes the first remaining small find.
  - A floor slot takes the first remaining big find, or the first remaining find if no big one is left.
  - Any slot left over gets an ordinary piece in turn.
- **`morning()` on a change day:** walk the slots in step 1's order (sold, then oldest ordinary, then oldest finds).
  - Skip any slot that no remaining pool find fits.
  - A floor slot that changes takes the last big find in the pool, or the last find if no big one is left. A shelf slot
    takes the last small find.
  - Stop once `CHANGES` slots have changed, or the order runs out.
- Ordinary pieces, being small, go on any slot.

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
	t.eq(TownStock.a("find_thermos"), "an old thermos", "a name ending in s isn't plural unless it's listed")
	t.eq(Things.BUILDS.find_school_bell.about, "For show. It doesn't ring for service.")
	t.eq(TownStock.price("find_phone_box"), 120)

# test_berts.gd
func test_berts_floor_spots(t):
	var kinds: Array = Town.displays("berts").map(func(id): return Town.layout().builds[id].what)
	t.eq(kinds, ["town_shelf", "town_shelf", "town_shelf", "town_floor", "town_floor", "town_floor"])
	t.ok(TownTrade.fits_slot("find_bowser", 3) and not TownTrade.fits_slot("find_bowser", 0))
	t.ok(TownTrade.fits_slot("find_thermos", 0) and TownTrade.fits_slot("old_milk_crate", 5))

func test_big_finds_go_up_only_on_the_floor_and_first(t):
	for seed in 200:
		var luck := RandomNumberGenerator.new()
		luck.seed = seed
		var shown: Array = TownTrade.fresh_shelves({}, 1, luck).shown
		for slot in 3:
			t.ok(not TownStock.is_big(shown[slot]), "seed %d shelf %d: %s" % [seed, slot, shown[slot]])
		for slot in [3, 4, 5]:
			t.ok(TownStock.is_big(shown[slot]), "seed %d floor %d: %s, with nine big finds unfound" % [seed, slot, shown[slot]])

func test_a_change_day_puts_big_finds_on_the_floor(t):
	# Every small find found; six ordinary pieces on show; since is [2, 2, 2, 1, 1, 2], so slots 3 and 4 are the oldest and
	# change first; tomorrow is changes_on.
	# After morning(): slots 0..2 and 5 still ordinary, slots 3 and 4 hold big finds, and at_berts names two.
	# Again with since [1, 2, 2, 1, 2, 2] and both big and small finds unfound: slot 0 gets a small find and slot 3 a big
	# one.
	...

# test_town_trade.gd:336, rewritten
func test_fresh_shelves_leave_out_what_was_found(t):
	# Everything found but find_cream_can (small): shown is ["find_cream_can", "old_milk_crate", "old_enamel_jug",
	# "old_kero_tin", "old_milk_crate", "old_enamel_jug"]. Everything found but find_bowser (big): shown is
	# ["old_milk_crate", "old_enamel_jug", "old_kero_tin", "find_bowser", "old_milk_crate", "old_enamel_jug"].
	# since is [4, 4, 4, 4, 4, 4]; two fresh shelves from the same luck differ (as before).
	...

# test_town_looks.gd
func test_the_floor_spot_is_low(t):
	t.eq(TownThingsLook.TOPS.town_floor, 0.18)
	t.ok(is_equal_approx(TownThingsLook.mesh("town_floor").get_aabb().end.y, 0.18))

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

- [ ] **Step 2: Run them to see them fail.** Run `test_town_stock.gd`, `test_berts.gd`, `test_town_trade.gd`,
  `test_town_looks.gd` and `test_town_words.gd`. Expected: FAIL (12 finds, no `town_floor`, the old words).
- [ ] **Step 3: Implement:**
  - the eight finds, `town_floor`, its plinth, and Bert's floor spots;
  - `fits_slot`, the two filling rules, and the new words.
  - If the bubble test fails, cap the find line, not the remark: a joined find line uses `FIND_LINES[0]` ("Who found
    {the}?"), the shortest.
- [ ] **Step 4: Run** `test_town_stock.gd`, `test_berts.gd`, `test_town_words.gd`, `test_morning_card.gd`,
  `test_town_trade.gd` and `test_town_layout.gd`. Expected: PASS. Run `test_town_looks.gd` too: only the eight new finds'
  looks fail, until Task 4. `town_floor` passes.
- [ ] **Step 5: In a game window,** with a try-out script:
  - End a day on a change day, and see the morning card read "Bert's got 2 new things in.".
  - In town, Bert's floor spots show as plinths. The new finds' own looks come in Task 4.
  - Take pictures.
- [ ] **Step 6: Commit** "Town: Bert gets eight more finds and floor spots for the big ones, and the morning card keeps
  the surprise".

---

### Task 3: How Ray's, Col's and Dot's things look

**Files:**
- Modify:
  - `view/town/town_things_look.gd`;
  - `view/screen/icon_pictures.gd` (six icons);
  - `view/build_look.gd` (`dial_light` takes where, and caches by it);
  - `view/builds.gd` (the valve radio's dial light);
  - `view/person_look.gd` (the valve radio in hand);
  - `view/goods_look.gd` (the valve radio in a storage slot).
- Test: `tests/test_town_looks.gd`, `tests/test_fryer_icons.gd`, `tests/test_piles.gd`, `tests/test_radio_look.gd`.

**Interfaces:**
- Consumes: Task 1's items and builds.
- Produces:
  - `TownThingsLook.make(item)` and `mesh(item)` draw the six new town things.
  - They also draw phone stock as it stands on a display in town: `wireless`, `day_pack`, `hiking_pack` and the seven
    things Dot's sells.
  - `TownThingsLook.SEAT_TOPS["camp_chair"] := 0.32`.
  - `TownThingsLook.VALVE_SIZE := Vector3(0.46, 0.56, 0.26)` and `VALVE_DIAL := Vector3(0.0, 0.2, -0.135)` (the middle of
    its dial window).
  - `static func TownThingsLook.valve_radio(blocks: Blocks, foot: Vector3, by := 1.0, turn := Basis.IDENTITY) ->
    void`, as `GoodsLook.radio` is, used by its build, its hand and its storage slot.
  - `static func BuildLook.dial_light(at := GoodsLook.DIAL) -> Mesh`, kept under `"dial light %s" % at`.
  - **In hand:** a `valve_radio` case in `PersonLook._make_handful`, held out front as the wireless is:
    `piece = TownThingsLook.VALVE_SIZE * HELD_RADIO`, `most = 1`, `many = 1`, drawn by `TownThingsLook.valve_radio`.
  - **In storage:** a `valve_radio` case in `GoodsLook.pile`: one to a slot, as big as fits but no bigger than itself, as
    the wireless is.

**The looks** (One Dusk: `Blocks` boxes, tubes, lumps and lofts in flat colours, front to −z, the middle of its cells at
0, 0). Colours are new constants in `TownThingsLook` unless they're from `Paint` or step 1.
- **Valve radio** (`VALVE_SIZE`): a cathedral-top case, its arched top a loft.
  - The case is honey timber `VALVE_WOOD := Color("b07a45")`, with darker edging `VALVE_EDGE := Color("6e4526")`.
  - A cloth grille `VALVE_CLOTH := Color("d8c39a")` fills the arch, crossed by three timber fret bars.
  - Under it is an amber dial window `Color("e8c05a")`, 0.3×0.07, with a dark needle, at `VALVE_DIAL`.
  - Two round knobs below it, and four little feet.
  - Its dial light shows at `VALVE_DIAL` as the wireless's does.
- **Camp chair:** a folding chair.
  - Green canvas `CANVAS_GREEN := Color("5f7f4a")` is slung for the seat and back, on a `Paint.STEEL` frame.
  - Crossed legs show on each side, with arm rests, and a cup ring on the right arm.
  - Its seat top is at 0.32.
- **Bunting flags:** two thin timber poles, 1.5 high, at the ends of the two tiles.
  - Between them, a line sags 0.15 at the middle, drawn as `_rod` pieces along the curve.
  - Nine pennants hang from it, each a triangle drawn both sides. They run through
    `BUNTING := [Color("d94a3d"), Color("ffd45c"), Color("5f9fe0"), Color("4fa75a"), Color("fff3d6")]` in turn.
  - It never shines: `lit_mesh` and `light_of` give nothing for `LIT_DAY`.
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
- **Phone stock on a display.** At the stop these keep their own looks.
  - `wireless` is `GoodsLook.radio(blocks, Vector3.ZERO)`, unfolded.
  - The packs stand upright, front to −z:
    - each has a canvas body lump, a top flap, a front pocket, and two dark shoulder straps at the back;
    - `day_pack` is 0.34×0.42×0.2 in `Color("4f7fa0")`;
    - `hiking_pack` is 0.4×0.62×0.26 in `Color("b8452f")`, with a rolled mat `Color("e0c060")` strapped under its flap.
  - Dot's seven are `GoodsLook.pile(blocks, item, Things.STACK / 2, AABB(Vector3(-0.8, 0.0, -0.35), Vector3(1.6, 0.3,
    0.7)))`: the piles a storage shelf shows.
- **Icons** (11×11, using only `IconPictures.COLORS` letters):
  - valve radio: a `b`/`B` arched case with a `c` grille and a `y` dial;
  - camp chair: `G` canvas on an `S` frame;
  - bunting: `r y u g w` flags on a `k` line between `B` poles;
  - awning: `w`/`r` striped canvas on `B` poles;
  - fern: `G`/`g` fronds out of a `u` pot;
  - frangipani: `w`/`y` flowers on `G` leaves over a `b` barrel.

- [ ] **Step 1: Write the failing tests**

```gdscript
# test_town_looks.gd: step 1's loops over every town item (look, icon, cells, riders' feet, seat heights, lit parts) now
# go over TownStock.LORNAS + RAYS + COLS + DOTS + ORDINARY and the twelve step-1 finds; Task 4 widens them to ALL.
func test_phone_stock_has_a_look_on_display(t):
	for shop in TownStock.BUSINESSES:
		for item in Pages.BUSINESSES[TownStock.BUSINESSES[shop]].sells:
			var node := TownThingsLook.make(item)
			t.ok(node.get_child_count() > 0 and TownThingsLook.mesh(item).get_aabb().size.y > 0.0, item)
			node.free()

func test_bunting_never_shines(t):
	t.eq([TownThingsLook.lit_mesh("bunting"), TownThingsLook.light_of("bunting")], [null, {}])

func test_the_valve_radio_shows_its_dial(t):
	# A valve_radio build drawn by Builds has a dial node whose mesh is BuildLook.dial_light(TownThingsLook.VALVE_DIAL),
	# shown while it's on. BuildLook.dial_light() and dial_light(VALVE_DIAL) are different meshes.
	...
```

- `test_fryer_icons.gd` and `test_piles.gd` cover the six through `Things.ITEMS`. Their failures for Task 2's finds wait
  for Task 4.

- [ ] **Step 2: Run them to see them fail.** Run `test_town_looks.gd` and `test_radio_look.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** the looks, the six icons, the dial, and the valve radio in hand and in storage.
- [ ] **Step 4: Run** `test_town_looks.gd`, `test_radio_look.gd`, `test_fryer_icons.gd` and `test_piles.gd`. Expected:
  PASS apart from Task 2's eight finds in the last two.
- [ ] **Step 5: In a game window,** with a try-out script:
  - Set each of the six down at the stop, by day and at night. The valve radio goes on a table and its dial glows; the
    fern goes on a ledge.
  - Hold the valve radio, and put one in a crate.
  - **Show the owner the pictures before the task counts as done.**
- [ ] **Step 6: Commit** "Town: Ray's valve radio and Col's and Dot's things, drawn in the One Dusk look".

---

### Task 4: How the eight finds look, standing full size on Bert's floor

**Files:**
- Modify:
  - `view/town/town_things_look.gd`;
  - `view/screen/icon_pictures.gd` (eight icons);
  - `view/town/town_folk.gd` (no shrinking on a floor spot).
- Test: `tests/test_town_looks.gd`, `tests/test_buy_card.gd`, `tests/test_fryer_icons.gd`, `tests/test_piles.gd`.

**Interfaces:**
- Consumes: Task 2's finds and `town_floor`.
- Produces:
  - `TownThingsLook.make(item)` draws all 37 town things.
  - In `TownFolk._ware`, a ware on a `town_floor` is never shrunk. Anywhere else, `WARE_MOST` shrinks it, as now.

**The looks** (as Task 3's):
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
- **Icons:**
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
# test_town_looks.gd: the loops now go over TownStock.ALL.

# test_buy_card.gd
func test_big_finds_stand_full_size_on_the_floor(t):
	# In town: find_bowser on Bert's slot 3 has scale Vector3.ONE; put on slot 0 (as a step-1 save may have it), it's shrunk.
	t.eq(main._town_folk._wares[Town.displays("berts")[3]].node.scale, Vector3.ONE)
	t.ok(main._town_folk._wares[Town.displays("berts")[0]].node.scale.x < 1.0)
```

- [ ] **Step 2: Run them to see them fail.** Run `test_town_looks.gd` and `test_buy_card.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** the eight looks, their icons and the floor rule.
- [ ] **Step 4: Run** `test_town_looks.gd`, `test_buy_card.gd`, `test_fryer_icons.gd`, `test_piles.gd` and
  `test_job_sheet.gd` (every item's name in a job line). Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script:
  - Set each of the eight down at the stop.
  - In town, put the bowser, the phone box and the delivery bike on Bert's floor spots.
  - Make a driver say the longest joined bubble (Task 2's test names it), and take a picture of it over their head.
  - **Show the owner the pictures before the task counts as done.**
- [ ] **Step 6: Commit** "Town: eight new finds, standing full size on Bert's floor".

---

### Task 5: Three shops open on the main street, with Ray, Col and Dot behind the counters

**Files:**
- Modify:
  - `rules/town.gd` (`SHOPS`, `DOORS`, `FACADES`, `SHOWS`, `NEON_ON`, `painted`, `shop_for`, `street`, `_make`);
  - `view/town/town_ground.gd` (painted words, the kookaburra from `street.neon` hiding with Ray's front, Dot's front);
  - `view/town/town_folk.gd` (three keepers).
- Test: `tests/test_town_layout.gd`, `tests/test_town_view.gd`.
- Edit existing:
  - `test_town_view.gd:35` and `:282`, where the keepers count five.
  - `test_town_layout.gd:86`: `street.facades` is `[]`.

**Interfaces:**
- Consumes: `TownStock.BUSINESSES`, `TownStock.RAYS`, `COLS` and `DOTS` (Task 1); `town_floor` (Task 2); the looks
  (Tasks 3 and 4).
- Produces:
  - `Town.SHOPS` in this order: `lornas`, `berts`, `rays`, `cols`, `dots`.
    - Each new one has `name`, `short`, `rect`, `keeper` and `hellos`, as step 1's do.
    - Ray's also has `"painted": "RAY'S RADIO"`.
    - The phone business behind each is `TownStock.BUSINESSES`, never repeated here.
  - `Town.DOORS` gains `"rays": 45`, `"cols": 9` and `"dots": 54`.
  - `Town.FACADES := []`.
  - `const Town.NEON_ON := "rays"`. `Town.street()` gains `"neon": SHOPS[NEON_ON].rect`, and its `facades` is empty.
  - **The kookaburra** and its glow are children of Ray's front node in `TownGround`.
    - So `step()` hides them with the front when I'm inside Ray's.
    - `lights()` leaves the neon out unless `_glow.is_visible_in_tree()`, and places its light at
      `_glow.global_position`, the same spot in the world as before.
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
- **Ray's Radio & Repairs** (keeper "Ray").
  - Hellos: "G'day. Every set in here's been off and on again.", "They all come tuned and ready to go.", "Mind the
    valves. They get hot."
  - Look: male, skin "ivory", build "regular", height "short", hair "thinning", hair colour "grey", glasses "plain",
    top "cardigan", colour "stone", pants "jeans" in "charcoal".
- **Col's Camping & Disposals** (keeper "Col").
  - Hellos: "Good on ya for coming in.", "Tested every one of these on a long walk to nowhere.", "Packs, swags and
    billies. Take your time."
  - Look: male, skin "bronze", build "larger", height "tall", hair "short", hair colour "black", beard "mustache", hat
    "cap", top "button", colour "sage", pants "shorts" in "khaki".
- **Dot's Seeds & Sprouts** (keeper "Dot").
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
	# Ray's, Col's and Dot's only. Lorna's boards stay on her shelves and tables, shrunk, as before.
	for shop in ["rays", "cols", "dots"]:
		for id in Town.displays(shop):
			var build: Dictionary = Town.layout().builds[id]
			if TownStock.is_big(build.shows):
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

func test_the_kookaburra_hides_inside_rays(t):
	# In town at night: from the footpath the kookaburra's _glow.is_visible_in_tree() is true and TownGround.lights() has
	# its light. Standing inside Ray's, is_visible_in_tree() is false (hidden with the front) and lights() leaves it out.
	# Out again, both come back.
	...
```

- [ ] **Step 2: Run them to see them fail.** Run `test_town_layout.gd` and `test_town_view.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** the shops, their layouts, the painted words, the moved kookaburra and the three keepers.
- [ ] **Step 4: Run** `test_town_layout.gd`, `test_town_view.gd`, `test_buy_card.gd` (F picks displays in the new
  shops) and `test_town_trade.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script that sends me to town at 10 am:
  - Walk the street. Take pictures of the three new fronts, with the kookaburra on Ray's, at midday and at dusk light.
  - Go into each shop: its inside shows, the wares stand on their displays with price tags, and its keeper says hello.
    Inside Ray's at dusk, no kookaburra hangs in the air.
  - Take pictures.
- [ ] **Step 6: Commit** "Town: Ray's, Col's and Dot's open, with Ray, Col and Dot behind their counters".

---

### Task 6: Buying phone stock in person

**Files:**
- Modify:
  - `sim/town_trade.gd`: `buy` with a count and an ask, `NO_ROOM`, `_answered`, trips as counts, and `fill_in`
    converting old trips;
  - `sim/homestead.gd` (the `"buy"` request's `many` and `ask`);
  - `sim/taxi.gd` (`_arrive_in_town` starts a trip as `{"carried": {}, "coming": {}}`);
  - `rules/town_words.gd` (`things`, `back` and `home_lines` take counts, and plurals);
  - `view/main.gd` (`_trip_from`, `this_trip` and `_trip_of` read counts).
- Test: `tests/test_town_trade.gd`, `tests/test_town_words.gd`, `tests/test_taxi_view.gd`.
- Edit existing (lists become counts):
  - `test_town_trade.gd:69`, `:71` (`town_bought` has `"many": 1`), `:87`, and `:197` (it sums the counts);
  - `test_town_words.gd`'s back, home-lines and fit tests, and its `things([...])` assertion;
  - `test_berts.gd:150` and the `test_rename.gd` fixture's trips;
  - `test_taxi.gd:94`, `:398` (`coming["neon_star"] = 1`) and `:404`;
  - `test_taxi_view.gd:505`, `:517-519` and `:691`, where `_trip_from` holds a trip, not two sizes.

**Interfaces:**
- Consumes: `TownStock.price`, `is_phone_stock`, `is_plural` and `shop_of` (Task 1); `Town.SHOWS` and the new displays
  (Task 5).
- Produces:
  - `TownTrade.buy(name: String, display: int, deliver: bool, many := 1, ask := -1) -> String`.
  - **The `"buy"` request:** `{"display": int, "deliver": bool}`, plus an optional `"many": int` and `"ask": int`.
    Either one, if it's there and isn't `TYPE_INT`, gets `NONSENSE`.
  - **Repeated asks:** `var TownTrade._answered := {}` holds `{name: {"ask": int, "why": String}}`, in memory only.
    - An ask of 0 or more that equals `_answered[name].ask` returns `_answered[name].why` and does nothing else.
    - Otherwise the buy runs, and an ask of 0 or more is stored with its answer.
  - `const TownTrade.NO_ROOM := "No room in your bag. Ring %s to have it delivered."`, with the shop's short name.
  - `town_bought` news gains `"many": int`.
  - **Trips are counts:** `state.town.trips[name] = {"carried": {item: count}, "coming": {item: count}}`.
    - `fill_in` turns a trip's Array (from a step-1 save) into counts.
    - `TownWords.things(counts: Dictionary) -> String`. `back(name, trip)` and `home_lines(riders, trips)` take trips
      with counts.
  - **A friend's trip on my PC** (`Main`, which slices lists by size today):
    - On `"in_town"`, `_trip_from[name] = {"carried": copy, "coming": copy}` of their trip so far.
    - `this_trip(name)` takes `from`'s count off each item's count, and drops any of 0 or less.
    - If any count in `from` is above the trip's count now (the trips were reset overnight), it gives the whole trip.
    - `_trip_of(name)` gives `{"carried": {}, "coming": {}}` when there's no trip, and `_trip_from.get(name, …)`
      defaults to the same empty counts.
  - **Plurals in words:**
    - A plural kind is "some tomato seeds", whatever its count.
    - In "N more things", a plural kind counts once.
    - If what's left past `MOST_THINGS` is one kind alone, it's named with `_some`, plural or not: "…and some tomato
      seeds", "…and 2 neon stars".
    - `back()` says "are coming" when more than one thing is coming, or the one kind coming is plural.

The repeated-ask check comes first in `buy`, before `NOT_IN_TOWN`, `SHUT` and `SOLD`, so a retried buy of a find
that's now gone still gets "". Then `buy` keeps step 1's order. These checks go in after "the item is on the display"
and before the money:
1. `many` is from 1 to `Bag.stack_of(item)`. Otherwise `NONSENSE`. That makes 1 for a radio, a pack and every town thing.
2. Phone stock with `deliver` true is `NONSENSE`. Phone stock never goes on the pallet.

Then:
- The money check is against `price × many` (`Orders.TOO_DEAR`).
- Phone stock: if `Carry.fits(carried, {item: many})` fails, the answer is `NO_ROOM % short`, and nothing is paid or put.
  Otherwise `Carry.put`, then `pay_town(price × many)`.
- `trips[name].carried[item]` goes up by `many`.

- [ ] **Step 1: Write the failing tests.** Step 1's `open_up` gives $500 at 10 am. Add these helpers:
  - `shown_at(shop, item) -> int`: the first display in `shop` showing `item`;
  - `buy(name, display, deliver := false, many := 1, ask := -1)`, asking with `"many"`, and `"ask"` when it's 0 or more;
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
	t.eq(land.state.town.trips[SAM].carried, {"wireless": 1})
	t.eq(town_orders(), [], "nothing on the pallet")

func test_many_seeds_at_once(t):
	open_up()
	var tomato := shown_at("dots", "tomato_seeds")
	at(SAM, tomato)
	t.eq(buy(SAM, tomato, false, 5), "")
	t.eq([land.state.money, count_of(SAM, "tomato_seeds"), land.state.town.trips[SAM].carried], [480, 5, {"tomato_seeds": 5}])

func test_phone_stock_never_goes_on_the_pallet(t):  # Review Focus 1
	open_up()
	var tomato := shown_at("dots", "tomato_seeds")
	at(SAM, tomato)
	fill_bag(SAM)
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
	t.eq(land.request(SAM, "buy", {"display": tomato, "deliver": false, "ask": "1"}), Homestead.NONSENSE)
	var radio := shown_at("rays", "wireless")
	at(SAM, radio)
	t.eq(buy(SAM, radio, false, 2), Homestead.NONSENSE, "one radio at a time: a stack of one")
	var valve := shown_at("rays", "valve_radio")
	t.eq(buy(SAM, valve, false, 2), Homestead.NONSENSE, "one town thing at a time")
	t.eq([land.state.money, count_of(SAM, "tomato_seeds"), count_of(SAM, "wireless")], [500, 0, 0])

func test_a_repeated_ask_buys_once(t):
	open_up()
	var radio := shown_at("rays", "wireless")
	at(SAM, radio)
	t.eq(buy(SAM, radio, false, 1, 7), "")
	t.eq(buy(SAM, radio, false, 1, 7), "", "the same answer again")
	t.eq([land.state.money, count_of(SAM, "wireless")], [460, 1], "charged once")
	t.eq(buy(SAM, radio, false, 1, 8), "", "a new ask is a new buy")
	t.eq([land.state.money, count_of(SAM, "wireless")], [420, 2])
	# A stored refusal, not a recomputed one: fill SAM's bag and ask 9 (NO_ROOM), empty the bag, ask 9 again: still
	# NO_ROOM, money 420, no radio added.
	# A find: buy find_bowser with ask 10 (""), then ask 10 again: "", not SOLD, and money falls once.
	...

func test_too_dear_for_that_many(t):
	# Money 10: five tomato seeds ($20) are TOO_DEAR, and nothing changes; two ($8) are bought, leaving $2.
	...

func test_ten_buy_seeds_in_one_tick(t):  # Review Focus 3
	# Ten players in Dot's in front of radish_seeds at 10 am with $500: all ten ask for 5 in one tick, each with their own
	# ask. Every answer is "", money is 450, each bar holds 5 radish seeds. Again with $32: the first six asks are "", the
	# rest TOO_DEAR; money 2.
	...

func test_rays_cols_and_dots_own_things(t):
	# valve_radio goes in the bag ($70); camp_chair in the bag ($25); canvas_awning on tomorrow's town pallet ($60).
	...

func test_dots_shut_before_nine(t):
	# 8.5: buying at Dot's is "Dot's is shut. Opens at 9."
	...

func test_a_step_one_trip_becomes_counts(t):
	# fill_in on a town whose trips[SAM] is {"carried": ["neon_star", "neon_star"], "coming": ["find_bowser"]}:
	# it becomes {"carried": {"neon_star": 2}, "coming": {"find_bowser": 1}}.
	...

# test_town_words.gd
func test_back_from_town_with_phone_stock(t):
	t.eq(TownWords.things({"radish_seeds": 2, "wireless": 1}), "some radish seeds and a radio")
	t.eq(TownWords.back("Koda", {"carried": {"tomato_seeds": 5, "wireless": 1}, "coming": {"canvas_awning": 1}}),
		"Koda's back from town with some tomato seeds and a radio. A canvas awning's coming tomorrow.")
	t.eq(TownWords.back("Koda", {"carried": {}, "coming": {"bunting": 1}}),
		"Koda's back from town. Some bunting flags are coming tomorrow.")
	t.eq(TownWords.things({"wireless": 1, "day_pack": 1, "tomato_seeds": 5}), "a radio, a day pack and some tomato seeds")
	t.eq(TownWords.things({"wireless": 1, "day_pack": 1, "tomato_seeds": 5, "radish_seeds": 3}), "a radio, a day pack and 2 more things")
	t.eq(TownWords.things({"wireless": 1, "day_pack": 1, "neon_star": 2}), "a radio, a day pack and 2 neon stars")

# test_taxi_view.gd
func test_a_friends_trip_with_counts(t):
	# On my PC, JO's trip is {carried: {"radish_seeds": 3}, coming: {}} when JO's "in_town" change comes. JO buys 5 more
	# radish seeds and a radio, so the trip holds 8 and a radio: this_trip(JO) is
	# {carried: {"radish_seeds": 5, "wireless": 1}, coming: {}}, and JO's "home" change puts "Jo's back from town with
	# some radish seeds and a radio." in my news.
	# After the overnight reset, with _trip_from still holding 3 radish seeds, JO buys 2: fewer than 3, so this_trip(JO)
	# is the whole trip, {carried: {"radish_seeds": 2}, coming: {}}.
	# With no _trip_from for JO at all, this_trip(JO) is the whole trip too.
	...
```

- [ ] **Step 2: Run them to see them fail.** Run `test_town_trade.gd` and `test_town_words.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** `buy`'s count, ask and phone-stock rules, the request's `many` and `ask`, trips as counts,
  and the plural words.
- [ ] **Step 4: Run** `test_town_trade.gd`, `test_town_words.gd`, `test_berts.gd`, `test_rename.gd`,
  `test_town_together.gd`, `test_taxi.gd` and `test_taxi_view.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script that asks `buy` directly in Dot's and Ray's:
  - Five tomato seeds and a radio come into the bar, and the money goes down by $60.
  - Fill the bag, then try again: the refusal's words show in the news.
  - Ride home: "…'s back from town with some tomato seeds and a radio."
  - Take pictures.
  - A friend's back-from-town line only runs on another PC, so `test_a_friends_trip_with_counts` covers it here, and
    Task 9's two windows see it.
- [ ] **Step 6: Commit** "Town: buy Ray's, Col's and Dot's phone stock over the counter, carried home in your bag".

---

### Task 7: Keepers who remember

**Files:**
- Modify:
  - `sim/town_trade.gd`: `buy` writes `remembers` into its own town copy, plus `remember`, `main_item` and `fill_in`;
  - `sim/orders.gd` (`unload` remembers);
  - `rules/people.gd` (`_rename_in_town`);
  - `rules/town_words.gd` (`remembers`);
  - `rules/town_stock.gd` (`REMEMBERS`);
  - `view/town/town_folk.gd` (`hello_for`, `_heard`).
- Create: `tests/test_keepers.gd`.
- Test: `tests/test_rename.gd`, `tests/test_town_view.gd`.

**Interfaces:**
- Consumes: `Town.shop_for` (Task 5), `TownTrade.buy` (Task 6).
- Produces:
  - **The memory:** `state.town.remembers: {shop: {"by": String, "item": String, "day": int}}`, for `"rays"`, `"cols"`
    and `"dots"` only.
    - `fill_in` adds `{}` when it's missing or isn't a Dictionary.
    - It drops any entry whose key isn't one of the three, or that isn't `{by: String, item: String in Things.ITEMS,
      day: int}`.
  - `const TownStock.REMEMBERS := 7`, in days.
  - **Where it's written:**
    - `TownTrade.buy`: a buy at those three shops sets `remembers[shop] = {by: name, item, day: state.day}` in the same
      town copy it already changes. That's still one `"town"` change per buy.
    - `Orders.unload`: a phone order from `radio`, `camping` or `seeds` calls
      `_home().town_trade.remember(Town.shop_for(order.from), order.by, TownTrade.main_item(order.from, order.goods))`.
  - `func TownTrade.remember(shop: String, name: String, item: String) -> void`: sets it through its own `"town"`
    change. Only `unload` uses it.
  - `static func TownTrade.main_item(business: String, goods: Dictionary) -> String`: the item that cost most in the
    order (count × the business's price). A tie goes to the first in that business's `sells` order.
  - `static func TownWords.remembers(in_state: Dictionary, shop: String, me: String) -> String`:
    - "" with nothing remembered, when `by` isn't in `in_state.people`, or when `in_state.day - day >
      TownStock.REMEMBERS`;
    - `by == me`: "You got %s off me. All good with it?", with `TownStock.the(item)`;
    - anyone else: "Your mate %s got %s off me.".
  - **The hello:** `static func TownFolk.hello_for(in_state: Dictionary, shop: String, me: String, pick: int, heard:
    Array) -> String`.
    - `me` is a player's name, not a position.
    - If `TownWords.remembers(...)` isn't "" and `[shop, by, item, day]` isn't in `heard`, it appends that and gives the
      memory line.
    - Otherwise it gives `Town.SHOPS[shop].hellos[pick % size]`.
  - `TownFolk._heard: Array` lives on each PC, for the session, and is never saved or sent.
    - `step()` gets my name from `Session.me`, as well as its position argument.
    - It calls `hello_for(Session.state, shop, Session.me, randi(), _heard)`.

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

func test_buying_in_person_is_remembered_in_one_change(t):
	# SAM buys a valve_radio at Ray's: exactly one "town" change is sent, and in it remembers.rays is {by: SAM, item:
	# "valve_radio", day}. JO's line: "Your mate Sam got the valve radio off me." Buying at Lorna's or Bert's leaves
	# remembers without "lornas" or "berts".
	...

func test_keeper_names_the_new_name(t):  # Review Focus 4
	# JO's radio remembered; People.rename(land.state, JO, "Joanne"):
	t.eq(land.state.town.remembers.rays.by, "Joanne")
	t.eq(TownWords.remembers(land.state, "rays", SAM), "Your mate Joanne got the radio off me.")

func test_keeper_forgets(t):  # Review Focus 4
	# by "Zed", who isn't in state.people: "". By JO on day 1: still said on day 8 (7 days), "" on day 9.
	# TownFolk.hello_for then gives Town.SHOPS.rays.hellos[pick % 3].
	...

func test_a_memory_is_said_once(t):
	var heard := []
	# JO's radio remembered:
	t.eq(TownFolk.hello_for(land.state, "rays", SAM, 0, heard), "Your mate Jo got the radio off me.")
	t.eq(TownFolk.hello_for(land.state, "rays", SAM, 0, heard), Town.SHOPS.rays.hellos[0], "said once")
	# KIM buys a valve radio: a newer memory, said once again.
	...

func test_the_line_fits_a_bubble(t):
	# "Your mate <16 letters> got the strawberry runners off me." is at most three lines at Overlay.SAYS_WIDTH.
	...

func test_an_old_town_gets_an_empty_memory(t):
	# A state.town without remembers, through TownTrade.fill_in: remembers == {}, shown/found/since unchanged.
	# remembers {"rays": {by: JO, item: "wireless", day: 2}, "lornas": {by: JO, item: "neon_star", day: 2},
	#   "cols": {by: 5, item: "day_pack", day: 2}, "dots": {by: JO, item: "nonsense", day: 1}}
	# through fill_in keeps only "rays".
	...
```

- `test_rename.gd`: the sweep fixture's `"town"` gains `"remembers": {"rays": {"by": ZED, "item": "wireless", "day":
  1}}`, and the sweep must pass.
- `test_town_view.gd`, `test_keepers_say_hello`: with JO's radio remembered, walking into Ray's shows the bubble "Your
  mate Jo got the radio off me." over Ray. Walking out and in again gives one of Ray's ordinary hellos.

- [ ] **Step 2: Run them to see them fail.** Run `test_keepers.gd`, `test_rename.gd` and `test_town_view.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** the memory, its two writers, its check in `fill_in`, the rename, the words and `hello_for`.
- [ ] **Step 4: Run** `test_keepers.gd`, `test_rename.gd`, `test_town_view.gd`, `test_orders.gd` and
  `test_town_trade.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script:
  - Jo's radio order is delivered. Then Sam rides to town and walks into Ray's: "Your mate Jo got the radio off me."
  - Walk out and back in: an ordinary hello.
  - Take pictures.
- [ ] **Step 6: Commit** "Town: Ray, Col and Dot remember who ordered what, and say so once".

---

### Task 8: The buy card for phone stock, and step 1's leftovers on it

**Files:**
- Modify:
  - `view/town/buy_card.gd` (phone-stock lines, a count, `NO_ROOM`, ask ids, the answer timeout);
  - `view/panels/keep_box.gd` (`is_locked`, `least`);
  - `view/main.gd`: `look_closer` sends `many` and `ask`, `buy_tag` takes the ask, `_heard_buy`'s float, and
    `price_tags` leaves out hidden ones;
  - `view/town/town_folk.gd` (`tags_in` gives each tag's display middle).
- Test: `tests/test_buy_card.gd`.
- Edit existing: `test_buy_card.gd:158` and `:161` (`test_a_late_answer_goes_nowhere`) use `buy_tag(display, card.ask)`.
  Its other assertions stay.

**Interfaces:**
- Consumes: `TownTrade.NO_ROOM` and `buy`'s `many` and `ask` (Task 6); `TownStock.price` and `is_phone_stock` (Task 1).
- Produces:
  - **The phone-stock line:** `BuyCard.PHONE_STOCK := "Carry it home, no delivery fee"`.
  - **The card's lines:** `static func BuyCard.lines_for(thing)`. For phone stock it gives `[name, price, PHONE_STOCK]`.
    - The price is "$%d each" when `Bag.stack_of(thing) > 1`, else "$%d".
    - Town things keep step 1's lines.
  - **The card's head:**
    - `story_of(thing)` reads `TownStock.ABOUT.get(thing, {}).get("line", "")`, then the build's `about`.
    - The head's price is the "$…" line from `lines_for`, so "$4 each" shows once.
  - **The count:** for stacking phone stock, the card holds `BuyCard.count_box: KeepBox` (null for anything else).
    - It starts at `many = 1`, with `most = clampi(Carry.room_for(me, thing), 1, Bag.stack_of(thing))`.
    - `KeepBox.least: int` (0 by default) is the lowest it goes. The card sets it to 1.
    - `is_shared` is false, and its tips are hidden, as `DeliveryApp._row` has it.
    - `BuyCard.many` reads `count_box.many` directly, never waiting for `changed` (`SETTLE_SECONDS`). It's 1 with no
      count box.
    - On each click of the count, the card redraws the Buy words, the money line and the `TOO_DEAR` check from
      `count_box.many` straight away.
  - **Locking:** `KeepBox.is_locked: bool`. While it's true, its buttons change nothing.
  - **The Buy button:** `static func BuyCard.buy_words(thing: String, many: int) -> String`. It's "Buy %d for $%d" for
    stacking phone stock, else `BUY`.
  - **Ask ids:**
    - `BuyCard.ask: int` is made as the card opens (`randi() & 0x3fffffff`).
    - `BuyCard.waiting: bool` is set by the first Buy.
    - `func BuyCard.stop_waiting() -> void` clears `waiting`, renews the ask and unlocks the count. Only `hear()` and
      `look_closer` (when `Session.ask` returns false) call it.
    - While `waiting`, the count is locked, `deliver` can't change, and Buy resends the same ask.
    - `is_asking` only keeps Buy from being pressed twice. It wakes after `ANSWER_WAIT`, but `waiting` stays.
    - The `wants(display, deliver)` signal keeps its two arguments, and `Main.look_closer` reads `card.many` and
      `card.ask`.
    - `static func Main.buy_tag(display: int, ask: int) -> String` gives `"buy:%d:%d"`, and the answered handler matches
      the open card's display and ask.
  - **No room:** after a `NO_ROOM` answer, Buy stays Buy. It never turns into "Put it on the pallet", and the red line
    shows the words.
  - **No answer:** `BuyCard.ANSWER_WAIT := 5.0` seconds and `BuyCard.NO_ANSWER := "No answer yet. Try again?"`.
    - If `ANSWER_WAIT` passes after Buy with no answer, Buy works again and the red line says `NO_ANSWER`.
    - Pressing Buy again sends the same ask, so the host answers it once.
    - An answer that comes later is still heard.
  - **The money line:** red (`is_short`) for `price × many`. `refresh()` clears `TOO_DEAR` once the money is at least
    `price × many`.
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
	t.eq(BuyCard.story_of("tomato_seeds"), "")
	t.eq(BuyCard.lines_for("valve_radio"), ["Valve radio", "Plays the stations on the dial. From Ray's.", "$70", "Fits in your bag"])
	t.eq(BuyCard.lines_for("canvas_awning")[-1], "Comes on tomorrow's town pallet, free")

func test_buy_words(t):
	t.eq(BuyCard.buy_words("tomato_seeds", 5), "Buy 5 for $20")
	t.eq(BuyCard.buy_words("tomato_seeds", 1), "Buy 1 for $4")
	t.eq(BuyCard.buy_words("wireless", 1), "Buy")
	t.eq(BuyCard.buy_words("valve_radio", 1), "Buy")

func test_a_count_only_for_stacking_phone_stock(t):
	# In town at Dot's tomato display with an empty bar: count_box is a KeepBox with many 1, least 1 and most 20; pressing
	# down leaves it at 1; pressing up once makes card.many 2, and buy_button.parts reads "Buy 2 for $8", in the same frame,
	# before SETTLE_SECONDS. With room for 3, most 3. With no room, most 1.
	# At Ray's radio, and at Lorna's star, count_box is null and many is 1.
	...

func test_no_room_never_offers_the_pallet(t):
	# card.hear(TownTrade.NO_ROOM % "Dot's"): deliver stays false, the button's words stay buy_words(item, many), Buy works,
	# and says() is "No room in your bag. Ring Dot's to have it delivered."
	...

func test_buy_wakes_up_with_no_answer_and_retries_the_same_ask(t):
	# In town at Dot's radish display, as the other card tests set up.
	var card := BuyCard.new(radish)
	var first := card.ask
	card._ask()
	t.ok(card.count_box.is_locked, "the count can't change while asking")
	card._process(BuyCard.ANSWER_WAIT - 0.1)
	t.ok(card.buy_button.disabled, "still waiting")
	card._process(0.2)
	t.eq([card.buy_button.disabled, card.is_asking, card.says()], [false, false, "No answer yet. Try again?"])
	t.ok(card.waiting and card.count_box.is_locked, "the count stays locked after the wake-up")
	card._ask()
	t.eq(card.ask, first, "a retry is the same ask")
	card.hear(TownTrade.NO_ROOM % "Dot's")
	t.ok(card.ask != first and not card.waiting and not card.count_box.is_locked, "an answer starts a new ask")
	var late := BuyCard.new(radish)
	var is_closed := [false]
	late.closed.connect(func(): is_closed[0] = true)
	late._ask()
	late._process(BuyCard.ANSWER_WAIT + 0.1)
	late.hear("")
	t.ok(is_closed[0], "a late answer still closes the card")
	var refused := BuyCard.new(radish)
	var asked := refused.ask
	refused._ask()
	refused.stop_waiting()
	t.ok(not refused.waiting and not refused.count_box.is_locked and refused.ask != asked, "what look_closer does when Session.ask fails")

func test_a_failed_ask_stops_waiting(t):
	# open_main, at Dot's radish display, look_closer opens the card. Then Session.me = "" so Session.is_in() is false and
	# Session.ask returns false (restore it after). Pressing Buy leaves card.waiting false and count_box.is_locked false.
	...

func test_buying_five_from_the_card(t):
	# open_main, in town at Dot's tomato display: look_closer, set the count to 5, press Buy. Sent args have "many": 5 and
	# "ask": card.ask; money 480, five in the bar, the float says "-$20".
	...

func test_hidden_tags_are_left_out(t):
	var tags := [{"at": Vector3.ZERO, "words": "$4", "is_sold": false, "cell": Vector2(51.0, 8.5)},
		{"at": Vector3.ZERO, "words": "$40", "is_sold": false, "cell": Vector2(41.0, 8.5)}]
	t.eq(Main.seen_tags(tags, func(cell): return cell.x > 50.0).map(func(tag): return tag.words), ["$4"])

# test_card_fits_the_smallest_window: also the longest phone-stock name ("Strawberry runners") with its count and the
# NO_ROOM red line, at UI steps -4 and 8.
```

- [ ] **Step 2: Run it to see it fail.** Run `test_buy_card.gd`. Expected: FAIL.
- [ ] **Step 3: Implement:**
  - the card's phone-stock lines and head, the count and its lock, and the Buy words;
  - ask ids and the timeout;
  - the tag filter.
- [ ] **Step 4: Run** `test_buy_card.gd` and `test_town_view.gd`. Expected: PASS.
- [ ] **Step 5: In a game window:**
  - At Dot's, buy five tomato seeds from the card, then fill the bag and try again: the red line says why.
  - Drop the host's answer once in the try-out (`Session.answered` disconnected for one ask). After 5 seconds Buy works
    again. Press it: the money went down once.
  - Stand in Col's door cell before its roof opens, and walk in: no tag shows over a display under the roof, and the
    tags appear as it opens.
  - Take pictures.
- [ ] **Step 6: Commit** "Town: the buy card counts seeds, never offers the pallet for phone stock, and a lost answer
  never charges twice".

---

### Task 9: Ten friends, old saves, and the record

**Files:**
- Test: `tests/test_town_together.gd` (sessions via `playing_together.gd`).
- Modify:
  - `CHANGELOG.md` (under `## Next version`);
  - `docs/superpowers/specs/2026-12-16-town-design.md` (a new section, "Calls made for town step 2 (20 December
    2026)");
  - `docs/game-plan.md` (the town playtest checklist gains a question).

**Interfaces:**
- Consumes: everything above.

- [ ] **Step 1: Write the tests**

```gdscript
func test_step_one_save_loads(t):  # Review Focus 5
	# A state as step 1 saved it: state.town = {shown: ["find_bowser", "find_kero_lamp", "find_cream_can", "find_road_map",
	# "old_milk_crate", "old_enamel_jug"], since: [1,1,1,1,1,1], found: {"find_mile_post": {by: SAM, day: 1}},
	# changes_on: 4, trips: {SAM: {carried: ["neon_star"], coming: []}}, told: true}, with no remembers. It loads as the
	# host's save:
	# - remembers is {}, trips[SAM] is {carried: {"neon_star": 1}, coming: {}}, shown and found are unchanged, and the
	#   bowser is still in slot 0 (a shelf);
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
  - **The spec's new section:**
    - this plan's ten calls for the owner, each with its undo;
    - the town-against-phone numbers and reasoning, as corrected in this plan;
    - that bunting now counts as string lights by day only, which changes the spec's "bunting and neon both count as
      string lights";
    - that the fern is $50, because at $40 a fern and a wild gum made a good spot with nothing a friend made;
    - the owner's question from call 8: a friends playtest of steps 1 and 2 before step 3 is played out;
    - the town goes out with step 3;
    - step 3's outline gains one or two closed shopfronts as street dressing, and more ordinary pieces for Bert's.
- [ ] **Step 4: In two game windows** (the host, plus a joiner at `--position 4640,90`):
  - The host rides to town while the joiner is at the stop.
  - The joiner orders a radio on the phone, and it's delivered. Then the joiner rides to town and hears Ray name them,
    as the host will on their next visit.
  - Both buy seeds in Dot's at once.
  - Take pictures.
- [ ] **Step 5: Ask the owner before running the whole suite.** On their yes, run
  `timeout 3000 godot_console --headless --path . -s tests/run.gd -- res://tests 2700`. Expected: PASS. Report anything
  else that fails with its output.
- [ ] **Step 6: Commit** "Town step 2: tested with ten friends and old saves, and written down".

---

## Step 3's outline gains

Step 1's plan outlines step 3: townsfolk who walk, things on show around the street, the finds pool reaching 30, and the
stress test. From this step's review it also gains:
- one or two closed shopfronts again, as street dressing, so not every front is a shop;
- more ordinary pieces for Bert's, so the shelves vary once the finds are found.

## Self-review notes

- **Spec coverage:**
  - Phone shops with interiors and keepers: Task 5. Their own voices: the hellos come from the phone's `about` and
    `righto` lines.
  - Same prices: Tasks 1 and 6. Town-only examples: Tasks 1 and 3.
  - What town things do: Task 1's counts, the bunting and awning calls; Task 2's finds add none.
  - The shopkeepers remember: Task 7. Bringing it home: Task 6 (the bag only).
  - Finds that keep growing: Task 2. Big finds on the floor: Tasks 2 and 4.
  - Ten friends, joining and saves: Tasks 6, 7 and 9.
- **The review's items** are all in: C1 (Tasks 6 and 8), I1 to I6, the minors, and the ten design rulings (calls 3, 5,
  6 and 8, Task 3's in-hand look, the split of the looks into Tasks 3 and 4, and "Step 3's outline gains").
- **Left to step 3, as the spec orders:**
  - townsfolk who walk;
  - things on show around the street (bunting across it, a local in one of Col's chairs);
  - the finds pool reaching 30;
  - the stress test's "five at the stop, five in town".
- **Not built:** the spec's held-back ideas (a town list on the phone, keepers passing on what drivers said).
- **Drop first if over time:** the keepers' looks could reuse step 1's locals' looks; then Dot's frangipani (the fern
  alone covers "potted plants").
