# Deeper cooking, step 3: the fryer and the hotbox — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The first hot food:
- potatoes grow, and the prep table cuts them into chips;
- a deep fryer, ordered from Hillcrest, fries hot chips and wings (from Hollis's);
- food in the oil goes raw, cooked, overcooked, burnt, and the smoke alarm warns before it burns;
- a hotbox keeps the batch hot for 10 game hours, and plates in your hands stay hot for about a minute;
- each hungry driver is happy with half the dishes, weighted by the hour;
- `Dishes` says where each dish's plates are found and where it's made, for the Orders list.

**Architecture:**
- Rules stay pure and every PC reads them: `Frying` (stages, cues, the next click, the alarm), `Hot` (the hot clocks),
  `Wanting` (who wants what).
- Two clocks. Ages and the hotbox run on game hours (`Ages.now`). The fryer, the alarm and hot plates in hands run on the
  **cook clock**: real seconds while the game runs (`state.cook_clock`, read as `Ages.cook_now`). It pauses with the game
  and never hurries with the night. It rides the existing `clock` change and creeps by frame time on every PC between
  changes.
- A fryer's food lives on the build (`basket`, `hanging`), stamped with the cook clock. Nothing ticks: every PC works out
  the stage, cue, smoke and alarm from the stamp and `Ages.cook_now`. The host sends a change only when someone clicks.
- `Fryers` (sim, on the host) answers one request, `fry`, and settles what's left at the end of the day.
- The hotbox is storage. Hot food in it carries one more stamp, `hot`, the game hour it dries out. Plates in hands carry
  `{dish, cold_at, dries}` in a new person field, `warm`.

**Tech Stack:** Godot 4.8, GDScript, the project's own test runner (`game/tests/run.gd`), `sounds/make-sounds.py`.

**Spec:** `docs/superpowers/specs/2026-12-19-deeper-cooking-design.md`: "The new things", "Cooking at a station", "Each
station's moment" (the fryer and the hotbox only), "Cooked to order, and kept warm", "Who wants what", "Food that keeps"
(Staying hot, Stacks, Where food can go, What you see on a food), "Staff", "Playing together", "What's recorded for quality
later", "For the Orders list" and "Building it in steps", step 3.

## For the owner

- Step 3's hot food fills the menu and buffers stock; it isn't a money upgrade. A crew already selling all four cold
  dishes gains little cash from it. The money comes as steps 4 and 5 add dishes.
- Who cut the chips and who grew the potatoes aren't recorded for quality yet (only the fryer's batch is).
- The kitchen hotbox rots its food overnight, like any dish out of a fridge. This is not the servo's overnight hotbox.
- "Hollis Butchery & Deli" and "Hillcrest Catering" are made-up names.
- The freezer moved to step 4 (call 17), so the spec's step list needs updating to match.

## Calls made for the owner (this plan)

The first six came from the coordinator. The rest are this plan's, with the reviewers' rulings folded in. Each says why,
and how to undo it.

1. **Hollis's sells only chicken wings in step 3** ($26 for 4). Steak, ham and cheese come with step 4, where they're
   first used. Why: a shop full of things you can't cook yet would only confuse. Undo: add them to Hollis's `sells`.
2. **Hillcrest sells the deep fryer ($60) and the hotbox ($80), alone or together.** "As a pair" is one order of both:
   $140 and one fee, the spec's sum, so there is no bundle price. The microwave comes with step 5. Delivery is Gully Road
   Timber's: 2 days standard, 1 day express. Undo: add a bundle line to the page.
3. **The fryer's close-up strip waits for step 4,** where the shared station machinery is drawn out of the fryer. In step
   3 every moment is a click or F in the world, which the spec says is always enough. Hold-click on a fryer does nothing
   new. Undo: none needed; step 4 adds it.
4. **Who wants what, and the hotbox for counter staff, come last** (Tasks 13 and 14), because they touch traffic and
   counter code that `claude/business-management` is rewriting. The rule itself is its own pure file, early (Task 4).
5. **Recorded for quality later.** A fried batch records who put food in, lowered, shook and lifted it, and `well`, 0 to
   1. These go on the fryer while it cooks, in a `fried` news change, and in the day's record (`today.fried`). Nothing
   shows them. Names aren't stored on slots, so stacks need no new merge rule. Undo: put the record on the hotbox stack.
6. **Staff never burn food.** In step 3 no staff work a fryer (the Cook is step 4). Prep staff only cut chips.
7. **Who wants what counts the dishes there are now.** Step 3 has six, so each driver is happy with 3. Today's four cold
   dishes still catch every driver at every hour, as they do today. One dish catches 50% between meals, and two catch
   80%. The spec's five-of-eleven numbers arrive as steps 4 and 5 add dishes. The hour's favourites are written now with
   the later dishes' names (`toastie`, `meat_pie`, `ham_sandwich`, `steak_and_chips`, `lasagne`), so later steps only add
   dishes. Undo: draw from a fixed list of eleven names.
8. **Burnt food is its own item** ("Burnt food", Waste tag), with a black picture. One slot holds one item, so the spec's
   "rotten and burnt stack with any rotten or burnt food" is read as "never split by day". Everything that treats rotten
   food as waste treats burnt food the same: bins, "Throw out the rotten", bin runs, strays, and the Storage app's
   rotten count. Undo: make burnt food turn into rotten food when it leaves the fryer.
9. **At the end of the day only food down in the oil burns,** counted once as burnt. Cooked food hanging in the basket and
   raw food in a raised basket rot instead, counted in `rotted`, and wait in the fryer as rotten food to be binned. Why:
   ruling M6; a basket left up hasn't cooked all night. Undo: burn everything in the fryer.
10. **The alarm beeps from 10 s before food burns until 5 s after.** Smoke rises from overcooked until 20 s after it
    burns. Burnt food left overnight sits quietly; it doesn't beep all morning. Undo: change `ALARM_AFTER` and
    `SMOKES_AFTER`.
11. **The hot clocks.**
    - A plate in your hands is hot for 60 s on the cook clock (`Hot.HANDS_SECONDS`), the spec's "about a minute".
    - A plate out of a hotbox also carries `dries`, the game hour its stack would have dried out. It's hot only while
      both hold, so it's never hotter than it would have been.
    - It can go back into any hotbox until `dries`, even after going cold in hand, and goes in at `dries`.
    - A plate that's never been in a hotbox (from a hanging batch) goes in only while hot, keeping its share:
      `Ages.now + left / 60 × 10` hours.
    - A cold plate is never served. Once it can't go back, a bin is the only place for it.

    Why: ruling I3; the spec's "plenty to plate it and carry it out", without a loop that keeps chips hot forever.
    Undo: refuse cold plates at the hotbox.
12. **Hot stacks** in the hotbox merge when they'd dry out within the same game hour. That is the spec's "went in within
    the same game hour" without another field. Undo: add a `went_in` stamp.
13. **What one serve is called:** "bag of hot chips" and "box of chicken wings", so "Wants a bag of hot chips" reads right.
    The raw item is "Raw chicken wings", and one is a "serve of raw wings".
14. **The fryer's one click:**
    - With food hanging, a click takes it.
    - With the basket in the oil, a click does the moment that's due, or says what to wait for. Raw food can't be lifted
      in step 3.
    - With the basket up and empty, a click puts in one of what you carry (hand, hotbar or bag).
    - With the basket up and part full, a click adds one more if you carry that food anywhere. It lowers the basket when
      the basket is full or you carry no more.
    - Shift fills the basket to 4. F lowers a basket with food in it at any time, so a half basket can go in while you
      carry more.

    Why: ruling I2. Undo: add only from the hand slot.
15. **The batch tips into a finished hotbox within 2.5 tiles,** middle to middle, trying each one nearest first until the
    batch is in. Whatever doesn't fit hangs in the basket. The drain is only a look. Undo: change `HOTBOX_WITHIN`.
16. **The fryer's times,** in real seconds from lowering, tuned later by playing:
    - Chips: shake at 20 s, cooked 45 s, overcooked 65 s, burnt 85 s.
    - Wings: no shake, cooked 75 s, overcooked 95 s, burnt 115 s.

    Cooked to burnt is 40 s, as the spec says. They run on the cook clock: real seconds that stop while the game's paused
    or waiting for the day, and don't hurry with the night or fast-forward. Why: ruling I1; a friend's bedtime mustn't
    burn your chips. Undo: read `Ages.now` instead.
17. **The freezer and the Frozen tag move to step 4,** with steak, ham and cheese. This reverses the 20 Dec call. Why: in
    step 3 the freezer would hold only wings, which keep 3 days in a fridge, and it's the riskiest task outside the
    fryer. Wings keep best in a fridge in step 3, and their freezer life is added with the freezer, so no word points to
    a freezer nobody can build. Undo: put the freezer task back (Task 5 of this plan's first draft).
18. **The fryer and hotbox show greyed in the Kitchen tray** with "Order it from Hillcrest" (`is_ordered`), because
    they're bought, not built. They can't be placed or planned. The hotbox has no Storage-app setup and doesn't ride a
    counter. The microwave, in step 5, is the counter rider. Undo: leave them out of the tray.
19. **The prep strip's marks move to step 4.** Step 2's plan put them in step 3, "when the strip grows stations". The
    stations' strips are step 4 (call 3).
20. **Cut chips count nights like a dish** (the spec's table) but are carried like produce, in bags. The Stocker never
    moves them: they're kitchen-made, like dishes. It stocks the potatoes they're cut from.

## Global Constraints

- **Running tests.**
  - Run tests from `game/`, always under `timeout`, using this worktree's git-excluded `game/override.cfg`. For one file:
    `timeout 300 godot_console --headless --path . -s tests/run.gd -- res://tests/test_x.gd`.
  - After adding a new `class_name` or a new test file, run `timeout 300 godot_console --headless --path . --import`
    first.
  - The controller runs the full suite; implementers don't. If a run prints the same error over and over, stop it at
    once by its pid.
- **Working rules.**
  - TDD: write the failing test, see it fail, then write the code.
  - Commit after each task with "Fryer and hotbox: ...", ending with
    `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
  - Never use `git stash`. Never push.
- **Merge first, every task.** Every task starts with `git merge main` in this worktree (the latest local main), settling
  any conflict, before writing a test. The one exception is the parallel group (below): the controller merges once
  before the group starts, and nobody merges while it runs.
- **Files business-management also changes** (`claude/business-management`): `sim/homestead.gd`, `rules/stocking.gd`,
  `sim/trips.gd`, `rules/things.gd`, `rules/zones.gd`, `view/main.gd`, `view/builds.gd`, `view/land_sounds.gd`,
  `view/screen/icon_pictures.gd`, `view/build_look.gd`, `sim/traffic.gd`, `sim/kitchen.gd`, `rules/dishes.gd` and
  `sim/staff.gd`. Keep changes to them small and local: add functions and branches rather than move code.
- **When business-management step 1a has landed in main** (its `Tills` replace menu boards, `Dishes.menu_at`,
  `counter_for` and `why_closed`):
  - wire against its code, and set up menus in tests with tills, the way its own tests do;
  - **"Every dish"** counts only dishes whose `Dishes.plates_in` storage is in the till's zone. A counter with no hotbox
    in its zone never takes hot orders.
- **Host-authoritative, nothing ticks.**
  - The host changes a fryer only on a click and at the end of the day.
  - Stages, cues, smoke, steam and the alarm are worked out on every PC from `basket.down_at`, `cold_at` and `hot` stamps,
    `Ages.cook_now` and `Ages.now`.
  - The host judges a click at `clampf(clicker_now, host_now - 1.5, host_now)` on the cook clock, so a click made on
    time isn't spoiled by the trip to the host.
- **Multiplayer.**
  - Anyone in reach can click any moment.
  - A `fry` request names the step the clicker saw (`does`) and the fryer's action count they saw (`seen`). If the fryer
    has had an action since (`acts > seen`) and `does` no longer fits, nothing happens and the clicker hears
    "%s got there first." (`Dishes.BEATEN`), unless they did it themselves.
  - Joining midway, the snapshot carries `basket`, `hanging`, `warm` and `cook_clock`, so a joiner sees and hears the
    same.
- **Old saves load.** No fryers or hotboxes exist yet. A person with no `warm` has `[]`. A state with no `cook_clock`
  starts it at 0. On load, `today` gets `"burnt": 0` and `"fried": []` with `get_or_add`, as `_blank_day` gives a new
  day. A report with no `burnt` shows no burnt line.
- **Game text.** All in-game words are pixel text (`Brush`, `Chunky`, `ChunkyButton`, `Brush.tip`). No he/she/they.
- **Exact values from the spec:**

| What | Value |
|---|---|
| Potatoes | Seed potatoes $2 at Dot's; 5 days; 4 a plant; $3 each at the sign; $6 at Kerr's |
| Chicken wings (raw) | Hollis's, $26 for 4; one is a serve |
| Hot chips | $6 a serve; fryer, 1 to 4 portions of cut chips; kept in the hotbox |
| Chicken wings (dish) | $8 a serve; fryer, 1 to 4 serves; kept in the hotbox |
| Cut chips | Prep table: 4 potatoes make 4 portions; not sold |
| Deep fryer | $60 from Hillcrest; set down from your hands; 1 tile; one basket of 1 to 4 |
| Hotbox | $80 from Hillcrest; set down from your hands; 1 tile; 8 stacks of hot snacks |
| Lives (`Ages.LIVES`, game hours) | potatoes shelf 240, fridge 240; wings shelf 24, fridge 72; cut chips 1 night shelf, 2 nights fridge (by nights, like a cold dish) |
| Hot | In hands 60 s on the cook clock; in the hotbox 10 game hours; hot food never goes in a fridge |
| Cooked to burnt | 40 s on the fryer |
| Plates | Two at most in hands, as now |
| Who wants what | Half the dishes there are, rounded down; favourites three times as likely: breakfast (7–9) toastie, meat_pie, hot_chips; lunch (12–14) the four cold dishes, ham_sandwich, toastie; tea (17–19) steak_and_chips, lasagne, chicken_wings, hot_chips; other times all even. Meal hours are `Traffic.MEALS`. |
| `plates_in` / `made_at` | The cold four: `["fridge"]`, `"prep_table"`. Hot chips and wings: `["hotbox"]`, `"fryer"` |

- **Exact words** (verbatim; `%s`/`%d` as shown):
  - Fryer hints, by `Frying.next`:
    - put in: "Click to put in %s. Shift fills the basket" with `Things.some(food, 1)`;
    - lower, shake, lift: "Click to lower the basket", "Click to shake the basket", "Click to lift the basket";
    - take a dish: "Click to take %s" with `Things.some(item, n)`, n being how many fit in your hands; with full hands,
      `Dishes.HANDS_FULL`; burnt or rotten food: "Click to take the burnt food" / "Click to take the rotten food".
  - Fryer waiting words, shown on hover and said on a click:
    - chips not yet shaken: "Cooking. Shake it when the oil goes quiet";
    - otherwise: "Cooking. Lift it when the bubbling calms";
    - empty basket, nothing to put in: "Put cut chips or raw wings in the basket".
  - Hot words: in the hotbox, "Keeps hot here for about %d more hours." above 1 hour, else "Dries out within the
    hour."; a plate in hand, hot, "Hot for a little while yet."; cold but a hotbox would take it back, "Gone cold. A
    hotbox will take it back."; cold for good, "Gone cold. It can't be served. Throw it in a bin."
  - Serving a cold plate: "It's gone cold, so it can't be served." (`Kitchen.COLD_PLATE`). Putting back a plate that
    can't go back: "It's dried out. Throw it in a bin." (`Kitchen.DRIED`).
  - The counter's hint for a ticket names `Dishes.plates_in(dish)[0]`: "Wants a %s. It's in the %s".
  - Burnt food's words: "Burnt. Throw it in a bin."
  - Bin hint: "Click to throw out rotten, burnt or cold food you carry"; nothing to throw: "Nothing rotten, burnt or cold
    on you."
  - Morning card: "%d %s burnt." with "thing" or "things".
  - Build tray, a greyed fryer or hotbox: "Order it from Hillcrest".
  - Hillcrest's page note: "A fryer and a hotbox go together. Without a hotbox, fried food comes out two at a time and
    goes cold in about a minute."
  - Hollis's wings row: "$26 for 4".
  - `about`s: fryer "One basket of hot chips or wings, 1 to 4 at a time. Click it to put food in, lower, shake and
    lift."; hotbox "Keeps hot chips and wings hot for about 10 hours. A fryer beside it tips its batch straight in."
  - Phone `about(item)`: fryer "Fries 1 to 4 at a time. Set it down anywhere"; hotbox "Keeps fried food hot. Set it down
    anywhere"; wings "Fry 1 to 4 at a time. Drivers pay $8 a serve".
- **Things to know before starting:**
  - `Things.BUILDS` is a `const`, so its lists must be constant expressions (`Dishes.COLD + PRODUCE + [...]`).
  - `Dishes.is_dish` today means "in RECIPES". After Task 1 it means "sold, on a plate" (`ALL`), and `RECIPES` means
    "a prep-table lot", which includes cut chips. Code that reads `Dishes.RECIPES[dish]` for a menu dish reads
    `Dishes.takes(dish)` instead.
  - Traffic packs dishes by their index in `Dishes.ALL`, so new dishes are appended, never inserted.
  - Plates in hands are dish names (`plates`, with `old_plates`). Hot plates add `warm`: one `{dish, cold_at, dries?}`
    for each hot dish in `plates`.
  - To check what a view asked the host, do it the way `tests/build_main.gd` and `tests/test_bin.gd` do.

## Review Focus

1. **Two players click the same moment at once,** or the fryer changed under a click. Expected: one thing happens; the
   other hears "%s got there first." No batch is lifted or recorded twice, and nothing is lost. A late but fair click
   still counts. Pinned in Task 11 (`test_two_lift_at_once`, `test_a_late_click_still_counts`).
2. **The batch has nowhere to go.** The hotbox is full, has room for only part, or was taken down mid-cook. Expected: the
   rest goes to the next hotbox in reach, then hangs; counts in equal counts out. Pinned in Task 11
   (`test_full_hotbox_the_rest_hangs`, `test_hotbox_taken_down_mid_cook`).
3. **The day ends with food everywhere:** in the oil, hanging, raw in a raised basket, in the hotbox, and as hot plates in
   hands. Expected: only the oil's food burns, counted once as burnt; the rest rots once. A second `end_day` counts
   nothing. Pinned in Task 11 (`test_end_of_day`) and Task 10 (`test_hot_plates_rot_overnight_once`).
4. **Hot food made hotter by moving it.** A plate taken out and put back, or carried to another hotbox, is never hot for
   longer than it would have been. Pinned in Task 10 (`test_put_back_is_never_hotter`).
5. **A client, a joiner, or a sleepy crew sees something else.** A copy built from the host's changes gives the same
   stage, cue, smoke and alarm at the same cook clock; no fryer change is sent while food cooks; hurrying the night
   doesn't hurry the oil. Pinned in Task 2 (`test_hurrying_leaves_the_cook_clock`) and Task 11
   (`test_a_client_sees_the_same`, `test_nothing_is_sent_while_it_cooks`).

## Order, and what runs side by side

- Tasks 1 and 2 go first, in order.
- **The parallel group: Tasks 3, 4, 5, 6 and 7** share no files with each other. The controller merges main once before
  the group starts; nobody merges during it. They share one worktree, so implementers run one at a time (a task's review
  may overlap the next task's build); each runs `--import` after adding a class_name.
- Then in order: 8, 9, 10, 11, 12, 13, 14, 15.

---

### Task 1: Foods and dishes as data

**Files:**
- Modify:
  - `game/rules/dishes.gd`, `game/rules/things.gd`, `game/rules/ages.gd`, `game/sim/ageing.gd`;
  - `game/rules/zones.gd` (`is_kitchen` includes "fryer" and "hotbox");
  - `game/sim/kitchen.gd` (`prep`'s check: `RECIPES.has`);
  - `game/rules/stocking.gd` (~232 `needs`, ~296 `uses`, ~337 `survey` and ~1160 `_cooks_with` read
    `Dishes.takes(dish)`; `recipes`/`dishes` at ~353 and ~964 become `Dishes.MADE`);
  - `game/sim/trips.gd` (`_pick_up`'s guard, ~494: `Dishes.MADE.has(stop.item)`);
  - `game/sim/staff.gd` (~630: `wanted_dish` skips a menu dish with no recipe);
  - `game/sim/homestead.gd` (`_place` and `place_these` give `NONSENSE` for an `is_ordered` build);
  - `game/sim/carpentry.gd` (`want` gives `NONSENSE` for an `is_ordered` build);
  - `game/view/screen/build_tray.gd` (an `is_ordered` build is drawn dim, can't be picked, and hovers
    "Order it from Hillcrest");
  - `game/view/panels/prep_strip.gd` (lists `Dishes.RECIPES.keys()`, not `ALL`; a lot with no price shows none; its
    `_count` loop covers every RECIPES key) and `game/view/panels/prep_steps.gd` (`NEEDS.cut_chips = ["potatoes"]`, so the
    strip never lists a lot without steps);
  - `game/tests/test_fridge_food.gd` (its fridge list is now `Dishes.COLD` plus every food in `STORABLE`).
- Test: `game/tests/test_fryer_foods.gd`

**Interfaces:**
- Produces:
  - `Things.ITEMS`:
    - `potatoes` ("Potatoes", one "potato", on_sign "Potatoes", price 3, ["Produce", "Food"]);
    - `seed_potatoes` ("Seed potatoes", one "seed potato", ["Farming"]);
    - `cut_chips` ("Cut chips", one "portion of cut chips", many "portions of cut chips", ["Food"]);
    - `wings` ("Raw chicken wings", one "serve of raw wings", many "serves of raw wings", ["Food"]);
    - `hot_chips` ("Hot chips", one "bag of hot chips", many "bags of hot chips", price 6, ["Meal"]);
    - `chicken_wings` ("Chicken wings", one "box of chicken wings", many "boxes of chicken wings", price 8, ["Meal"]);
    - `burnt_food` ("Burnt food", ["Waste"]);
    - `fryer` ("Deep fryer", stack 1, ["Gear"]) and `hotbox` ("Hotbox", stack 1, ["Gear"]).
  - Lists:
    - `PRODUCE` gets `potatoes` and `SEEDS` gets `seed_potatoes`, both appended.
    - `STORABLE` gets `cut_chips`, `wings`, `burnt_food`, `fryer` and `hotbox`.
    - `CROPS.potatoes = {"seed": "seed_potatoes", "days": 5, "gives": 4}`.
  - `Things.BUILDS`:
    - `fryer`: Kitchen, cost `{}`, hits 1, size 1×1, foot (0.7, 0.6), item "fryer", `is_ordered`.
    - `hotbox`: Kitchen, cost `{}`, hits 1, size 1×1, foot (0.8, 0.6), slots 8, only `Dishes.HOT`, item "hotbox",
      `is_ordered`.
    - The `about`s are as in Global Constraints. `FACES` gets both.
    - The fridge's `only` becomes `Dishes.COLD + PRODUCE + ["loaves", "wraps", "cut_chips", "wings"]`.
    - `static func is_ordered(what: String) -> bool`. `builds_in` still lists them; the tray greys them.
  - `Dishes`:
    - `COLD` (the four), `HOT := ["hot_chips", "chicken_wings"]`, `ALL := COLD + HOT`.
    - `RECIPES.cut_chips = {"takes": {"potatoes": 4}, "gives": 4}`.
    - `MADE`: a const `{name: true}` for every `ALL` dish and every `RECIPES` key.
    - `static func is_dish(item) -> bool` (in `ALL`) and `static func is_hot(item) -> bool`.
    - One const `ORDERS := {dish: {"plates_in": [...], "made_at": "...", "fried_from": "..."}}` (`fried_from` only for
      hot dishes: cut_chips and wings), read by `static func plates_in(dish) -> Array`, `made_at(dish) -> String` and
      `fried_from(dish) -> String` ("" for none).
    - `static func takes(dish: String) -> Dictionary`: what a batch of the dish takes from storage, for the Stocker. A
      recipe dish gives its recipe's `takes`. A fried dish follows `fried_from`: through its recipe if it has one
      (hot_chips → cut_chips → `{"potatoes": 4}`), else `{fried_from: 4}` (chicken_wings → `{"wings": 4}`).
  - `Ages`:
    - `LIVES` gets potatoes `{shelf 240, fridge 240}` and wings `{shelf 24, fridge 72}`; `const NIGHTS := ["cut_chips"]`.
    - `static func by_nights(item) -> bool` (a dish or in `NIGHTS`).
    - `is_food` is true for `LIVES` and `by_nights` items.
    - Every dish branch in `stamp`, `moved`, `stage`, `words`, `goes_off_soon` and `Ageing._aged` reads `by_nights`.
    - `best_place`: `"hotbox"` for a hot dish, `"fridge"` for any other `by_nights` item, and the longest life for `LIVES`.
    - `place_of("hotbox")` is `"hotbox"`; `life` and `goes_off_soon` accept it.
    - `words`' place prefix is "Keep it in a %s. " with the best place's name. A hot dish gets no prefix.

- [ ] Step 1: Merge main. Write the failing tests in `test_fryer_foods.gd`:
  - `test_new_items_are_whole`: every new item is in `ITEMS` with the tags above.
  - `test_dish_lists`:
    - `Dishes.ALL == Dishes.COLD + Dishes.HOT`, with the cold four first, as today;
    - `is_dish("cut_chips")` is false; `is_hot("hot_chips")` is true;
    - `Dishes.MADE`'s keys, as a set, equal `Dishes.ALL` plus `Dishes.RECIPES`' keys.
  - `test_plates_in_and_made_at`: the table in Global Constraints, for all six dishes.
  - `test_takes`: hot_chips `{"potatoes": 4}`, chicken_wings `{"wings": 4}`, garden_salad its recipe's `takes`.
  - `test_prices_and_crop`: hot_chips 6, chicken_wings 8, potatoes 3; `CROPS.potatoes` as above.
  - `test_lives_and_best_places`:
    - wings `best_place` is "fridge", hot_chips "hotbox", cut_chips "fridge", potatoes "";
    - wings on a shelf start "Keep it in a fridge.";
    - `Ages.stamp("cut_chips", "shelf")` is `{"day": today}`; `Ages.place_of("hotbox")` is "hotbox".
  - `test_fridge_takes_cold_food_only`:
    - fridge `only` equals, as sets, `Dishes.COLD` plus every `STORABLE` item with `Ages.is_food`;
    - storing hot_chips gives `WONT_TAKE`.
  - `test_ordered_builds`:
    - a `place` request for a fryer gives `NONSENSE`, and so does `Carpentry.want`;
    - `Zones.is_kitchen` is true for a fryer and a hotbox.
  - `test_tray_greys_ordered`: the Kitchen tray shows fryer and hotbox dim, a click on them picks nothing, and the hover
    says "Order it from Hillcrest".
  - `test_hot_dishes_on_a_menu`: a menu with hot_chips and garden_salad.
    - `Stocking.needs` and `uses` name potatoes; `Stocking.plan` and `Staff.wanted_dish` run without error;
    - no plan carries hot_chips or cut_chips, and `wanted_dish` never gives hot_chips.
  - `test_prep_strip_lists_lots`: the strip lists the four cold dishes and cut chips, with no price on cut chips.
- [ ] Step 2: Implement.
- [ ] Step 3: Run test_fryer_foods, test_fridge_food, test_ages, test_ageing, test_storing, test_stocking, test_stocker,
  test_stocker_trips, test_staff, test_kitchen, test_zones_kitchen, test_prep_strip, test_prep_steps, test_build_tray (if
  it exists) and test_storage_app. All pass.
- [ ] Step 4: Commit "Fryer and hotbox: foods and dishes".

### Task 2: The cook clock

**Files:**
- Modify:
  - `game/rules/ages.gd` (`static var cook_now`, `set_clock`, `creep`);
  - `game/sim/homestead.gd` (`tick` advances `state.cook_clock`; the `clock` change carries it; `apply` reads it; a new
    world starts it at 0);
  - `game/view/main.gd` (`_process` calls `Ages.creep(delta)`).
- Test: `game/tests/test_cook_clock.gd`

**Interfaces:**
- Produces:
  - `state.cook_clock: float`, real seconds of play. In `Homestead.tick`, after the existing guard (nobody here, or
    `awaits_start`): `state.cook_clock = state.get("cook_clock", 0.0) + seconds`, with no hurry or fast-forward factor.
  - The clock change becomes `{"do": "clock", "hour": state.hour, "cook": state.cook_clock}`. `apply` sets
    `to.cook_clock = change.get("cook", to.get("cook_clock", 0.0))`, then `Ages.set_clock(to)`.
  - `static var cook_now := 0.0` in `Ages`. `set_clock` sets it from `state.get("cook_clock", 0.0)`.
  - `static func creep(seconds: float) -> void`: `cook_now += seconds`. `Main._process` calls it on every PC, host
    included, unless `Session.is_paused()` or the state `awaits_start`. Each clock change snaps it back to the host's
    value, so the drift is at most a second.
  - On the host, `Fryers` reads `state.cook_clock`, not `cook_now`.

- [ ] Step 1: Merge main. Write the failing tests:
  - `test_cook_clock_counts_real_seconds`: with Sam here, 10 calls of `land.tick(1.0)` add 10 to `cook_clock`, and the
    last clock change carries it.
  - `test_hurrying_leaves_the_cook_clock`: four people, two asleep, hour 21.0, so `is_hurrying` is true. 10 ticks of 1 s
    move the hour by 1.0 but `cook_clock` by only 10.
  - `test_fast_forward_leaves_it_too`: the same while `is_fast_forward`.
  - `test_waits_with_the_day`: while `awaits_start`, ticks don't move it.
  - `test_a_client_follows`: a copy built with `Homestead.apply` from the host's changes has the host's `cook_clock`, and
    `Ages.cook_now` equals it after the apply.
  - `test_creep`: `Ages.creep(0.25)` four times moves `cook_now` by 1.0; the next clock change sets it to the host's
    value.
  - `test_old_save`: a state with no `cook_clock` loads, ticks, and starts from 0.
- [ ] Step 2: Implement.
- [ ] Step 3: Run test_cook_clock, test_ages, test_ageing, test_sleeping (or whichever tests cover hurrying), test_save
  and test_session. All pass.
- [ ] Step 4: Commit "Fryer and hotbox: the cook clock".

### Task 3: The pictures (parallel group)

**Files:**
- Modify: `game/view/screen/icon_pictures.gd` (11×11 pictures for every new item, in `IconPictures.COLORS`).
- Test: `game/tests/test_fryer_icons.gd`

- [ ] Step 1: Write the failing test `test_every_new_thing_has_a_picture`: each new `STORABLE` item and each
  `Dishes.ALL` dish has a picture (`IconPictures.PICTURES.has`), and each draws without errors.
- [ ] Step 2: Draw them. Potatoes: two lumpy brown ovals with dark eyes. Seed potatoes: one with green sprouts. Cut
  chips: pale sticks on a board. Raw wings: pink. Hot chips: gold sticks in a red and white paper bag. Chicken wings:
  brown in a box. Burnt food: black lumps with one grey wisp. Fryer: a steel box with a basket handle. Hotbox: a glass
  box with an orange glow.
- [ ] Step 3: Run test_fryer_icons and test_icon_pictures (if it exists). Both pass.
- [ ] Step 4: Commit "Fryer and hotbox: their pictures".

### Task 4: Who wants what, the rule (parallel group)

**Files:**
- Create: `game/rules/wanting.gd`
- Test: `game/tests/test_wanting.gd`

**Interfaces:**
- Consumes: `Traffic.MEALS` (read only).
- Produces: `class_name Wanting`:
  - `const FAVOURED := {"breakfast": [...], "lunch": [...], "tea": [...]}`, as in Global Constraints;
    `const FAVOURED_BY := 3.0`;
  - `static func meal_at(hour: float) -> String`: "breakfast", "lunch", "tea" or "", on `fposmod(hour, 24.0)`;
  - `static func how_many(dishes: int) -> int`: `maxi(dishes / 2, 1)`;
  - `static func weight(dish: String, hour: float) -> float`;
  - `static func draw(dishes: Array, hour: float, luck: RandomNumberGenerator) -> Array`: picks `how_many` dishes one at
    a time, weighted, without repeats;
  - `static func catches(menu: Array, dishes: Array, hour: float) -> float`: the exact chance that a driver's draw holds
    a dish on the menu, worked out over every draw, for tests and tuning only.

- [ ] Step 1: Write the failing tests, with
  `ELEVEN := Dishes.ALL + ["ham_sandwich", "toastie", "steak_and_chips", "lasagne", "meat_pie"]` and
  `COLD := Dishes.COLD`:
  - `test_how_many`: 6 gives 3; 11 gives 5; 1 gives 1.
  - `test_meals`: 8.0 is "breakfast", 13.0 "lunch", 18.0 "tea", 10.0 "", and 25.0 is the same as 1.0.
  - `test_spec_numbers` (within 0.005): at 10.0, `catches(COLD.slice(0, 1), ELEVEN, 10.0)` 0.455, two dishes 0.727, four
    0.955; four cold at tea (18.0) 0.849, at breakfast (8.0) 0.886.
  - `test_step_three_numbers`: `catches(COLD, Dishes.ALL, h)` is 1.0 at 8, 10, 13 and 18; at 10.0 one cold dish is 0.5
    and two are 0.8.
  - `test_draw_is_a_set`: 200 seeded draws. Each has `how_many` distinct dishes, all from the list.
  - `test_tea_leans_hot`: 4000 seeded draws of `Dishes.ALL` at 18.0. hot_chips appears at least 1.5 times as often as
    garden_salad.
- [ ] Step 2: Implement.
- [ ] Step 3: Run test_wanting. It passes.
- [ ] Step 4: Commit "Fryer and hotbox: who wants what, as a rule".

### Task 5: Potatoes and cut chips (parallel group)

**Files:**
- Modify:
  - `game/sim/kitchen.gd` (`spoil` reads `Ages.by_nights`, and rots by-nights items in people's bars and packs as well
    as in storage);
  - `game/view/fields.gd` (the potato plant);
  - `game/view/goods_look.gd` (heaps of potatoes and cut chips);
  - `game/view/screen/prep_pictures.gd` (a potato to chop, and the tray of cut chips).
- Test: `game/tests/test_potatoes.gd`

**Interfaces:**
- Consumes: Task 1's `CROPS.potatoes`, `RECIPES.cut_chips`, `PrepSteps.NEEDS.cut_chips` and `Ages.by_nights`.
- Produces: cut chips made at the prep table go into the table's fridges, stamped `{"day"}`, like a cold dish. Any
  by-nights food out of a fridge rots at the end of its day, and in a fridge at the end of its second, wherever it is.
  Each counts in `today.rotted`.

- [ ] Step 1: Write the failing tests:
  - `test_potatoes_grow`: plant seed potatoes, water them each day, and after 5 days pick 4 potatoes.
  - `test_potatoes_sell_for_3`: a sign sells potatoes; a sale pays $3 each.
  - `test_prep_cuts_chips`: 4 potatoes in a crate, a fridge and a prep table. `prep` then `prep_done` for cut_chips puts
    4 cut chips in the fridge, stamped `{"day": today}`.
  - `test_cut_chips_count_nights`: in a crate, and in Sam's pack, they rot at the first `end_day`; in a fridge they last
    one night (day kept) and rot at the second. `today.rotted` goes up by each count.
  - `test_cut_chips_go_in_bags`: give Sam 6 cut chips; they land in the bar or pack, not in `plates`.
  - `test_stocker_leaves_cut_chips`: a back-store fridge holds cut chips and a shop fridge has room. `Stocking.plan`
    gives no trip with cut chips.
  - `test_prep_steps_cut_chips`: `PrepSteps.new("cut_chips", 4)` has foods `["potatoes"]`. Chopping and stacking all 4
    servings reaches `DONE`.
  - `test_pictures_exist`: the prep pictures draw "potatoes" and "cut_chips", and the fields draw a potato plant at each
    stage, without errors.
- [ ] Step 2: Implement.
  - The plant is a low, bushy dark-green clump. It grows taller in stages, and white flowers show when it's ripe.
  - Use `fields.gd`'s spot layout, like pumpkins.
- [ ] Step 3: Run test_potatoes, test_farming, test_kitchen, test_dish_nights, test_prep_steps, test_prep_strip,
  test_prep_pictures and test_ageing. All pass.
- [ ] Step 4: Commit "Fryer and hotbox: potatoes and cut chips".

### Task 6: The phone book: Hollis's, Hillcrest, and potatoes at Dot's and Kerr's (parallel group)

**Files:**
- Modify:
  - `game/rules/pages.gd` (two businesses, `PACKS`, `pack_of`, `price`);
  - `game/sim/orders.gd` (wings only in whole packs);
  - `game/view/panels/phone/delivery_app.gd` (rows by the pack, Hillcrest's note, `about`);
  - `game/sim/homestead.gd` (`_set_down` gives a set-down build with `slots` its empty slots, as `_place` does).
- Test: `game/tests/test_catering.gd`

**Interfaces:**
- Produces:
  - `Pages.BUSINESSES.butcher`: name "Hollis Butchery & Deli", short "Hollis's", phone "5550 0157", icon "wings";
    about "Good meat, cut to order. Ask about the snags.", righto "Righto. Wrapped and on the truck."; sells
    `{"wings": 26}`; standard `{"days": 1, "hour": 8.0, "fee": 10}`, express `{"hours": 3.0, "fee": 25}`.
  - `Pages.BUSINESSES.catering`: name "Hillcrest Catering", short "Hillcrest", phone "5550 0195", icon "fryer";
    about "Kitchen gear for cafés and servos. If it fries, we sell it.", righto "Good choice. It'll come on a pallet.";
    sells `{"fryer": 60, "hotbox": 80}`; standard `{"days": 2, "hour": 10.0, "fee": 15}`, express
    `{"days": 1, "hour": 7.0, "fee": 35}`.
  - `seeds.sells` gets `seed_potatoes: 2` and `veg.sells` gets `potatoes: 6`.
  - `const PACKS := {"wings": 4}` and `static func pack_of(item: String) -> int` (1 when not listed).
  - `price` charges `goods[item] / pack_of(item) * sells[item]`.
  - `Orders.order` refuses `NONSENSE` when a count isn't whole packs.

- [ ] Step 1: Write the failing tests:
  - `test_hollis_sells_wings_in_fours`: `price("butcher", {"wings": 8}) == 52`; ordering 6 wings is `NONSENSE`; 8
    arrive the next morning at 8:00.
  - `test_hillcrest`: one order of both costs 140 + 15, and is due in 2 days at 10:00.
  - `test_potatoes_on_the_phone`: Dot's sells seed potatoes at 2 and Kerr's potatoes at 6. `about("seed_potatoes")` is
    "Ready in 5 days. Gives 4 potatoes. Drivers pay $3 each".
  - `test_set_down_fryer_and_hotbox`: from a hotbar slot. The hotbox gets 8 empty slots. Taking each down gives its item
    back. A hotbox with a plate in it is `NOT_EMPTY`.
  - `test_delivery_rows`: the wings row says "$26 for 4", and 2 in its box make `goods() == {"wings": 8}`; Hillcrest's
    page shows the pair note; the `about` words are as in Global Constraints.
- [ ] Step 2: Implement.
- [ ] Step 3: Run test_catering, test_orders, test_phone_screens, test_radio, test_bell and test_farming. All pass.
- [ ] Step 4: Commit "Fryer and hotbox: Hollis's and Hillcrest on the phone".

### Task 7: The fryer's rules (parallel group)

**Files:**
- Create: `game/rules/frying.gd`
- Test: `game/tests/test_frying.gd`

**Interfaces:**
- Consumes: `Zones.zone_at`, `Zones.cell_of`, `Plot.middle_of`, `Dishes.PLATES`, `Ages.ROTTEN`.
- Produces: `class_name Frying`. A fryer build carries (both `{}` when empty, never null):
  ```
  basket: {"food": String, "count": int, "in_by": Array, "down_at": float, "down_by": String, "shaken_by": String}
      # down_at (cook clock), down_by and shaken_by only once they've happened; no down_at means it's up
  hanging: {"item": String, "count": int, "cold_at": float}   # lifted and waiting: a dish, burnt or rotten food
  acts: int                                                    # how many actions it has had
  last_by: String
  ```
  - `const FOODS := {"cut_chips": {"makes": "hot_chips", "shake": 20.0, "cooked": 45.0, "over": 65.0, "burnt": 85.0},
    "wings": {"makes": "chicken_wings", "shake": -1.0, "cooked": 75.0, "over": 95.0, "burnt": 115.0}}`, in seconds on
    the cook clock;
  - `const BASKET := 4`, `ALARM_BEFORE := 10.0`, `ALARM_AFTER := 5.0`, `SMOKES_AFTER := 20.0`,
    `HOTBOX_WITHIN := 2.5`;
  - `const RAW := 0`, `COOKED := 1`, `OVERCOOKED := 2`, `BURNT := 3`;
  - `static func seconds_in(basket: Dictionary, now: float) -> float`: `now - down_at`, or 0 while up;
  - `static func stage(basket: Dictionary, now: float) -> int`;
  - `static func cue(basket: Dictionary, now: float) -> String`: "" (up or empty), "busy" (raw), "thick" (shake due, not
    shaken), "calm" (cooked) or "smoking" (overcooked, or burnt until `SMOKES_AFTER` has passed);
  - `static func food_to_put(held: String, carries: Dictionary, basket: Dictionary) -> String`: the basket's food if it
    has one; else the hand slot's item if it's cut chips or wings; else cut_chips if carried; else wings if carried;
    else "";
  - `static func next(fryer: Dictionary, held: String, carries: Dictionary, now: float) -> String`: "take", "lift",
    "shake", "wait", "put_in", "lower" or "nothing", as call 14 says. `carries` is `{item: count}` over the hand, bar and
    bag;
  - `static func waiting_words(fryer: Dictionary, now: float) -> String`: the waiting words;
  - `static func how_well(basket: Dictionary, now: float) -> float`: starts at 1.0, takes off 0.3 when chips weren't
    shaken and 0.4 when it's overcooked, clamped to 0–1, and 0 once burnt;
  - `static func is_alarming(basket: Dictionary, now: float) -> bool`: from `burnt - ALARM_BEFORE` to
    `burnt + ALARM_AFTER`;
  - `static func smokes(basket: Dictionary, now: float) -> bool`;
  - `static func alarms(state: Dictionary, fryers: Array, now: float) -> Array`: `[{"id", "at": Vector2, "zone"}]`, from
    the given fryer ids (the view keeps that list, so nothing scans every build each frame). One for each zone that has
    an alarming fryer (the lowest id's), and one for each alarming fryer outside every zone;
  - `static func hotboxes_for(state: Dictionary, fryer: Dictionary) -> Array`: every finished hotbox within
    `HOTBOX_WITHIN`, nearest first.

- [ ] Step 1: Write the failing tests (a helper makes a basket lowered a given number of seconds ago):
  - `test_chip_stages`: RAW at 10 and 44, COOKED at 45 and 64, OVERCOOKED at 65 and 84, BURNT at 85.
  - `test_wing_stages`: RAW at 74, COOKED at 75, BURNT at 115.
  - `test_cues`:
    - chips: "busy" at 10, "thick" at 20, "busy" at 30 once shaken, "calm" at 50, "smoking" at 70 and 100, "" at 106;
    - wings never give "thick".
  - `test_food_to_put`: chips in hand and wings in the bag give cut_chips; wings in hand and chips in the bag give wings;
    the axe in hand with both in the bag gives cut_chips; a basket of wings gives wings.
  - `test_next`, one case for each branch of call 14: food hanging, "take"; shake due, "shake"; before it, "wait";
    cooked or burnt, "lift"; an empty basket and only wings in the bag, "put_in"; 2 chips in the basket with the axe in
    hand and chips in the bag, "put_in"; 2 chips and none carried, "lower"; 4 chips with chips in hand, "lower";
    nothing carried and an empty basket, "nothing".
  - `test_waiting_words`: the two waiting lines, exactly.
  - `test_how_well`: shaken and lifted at 50 gives 1.0; unshaken 0.7; shaken at 70 gives 0.6; unshaken at 70 gives 0.3;
    wings at 80 give 1.0; burnt gives 0.
  - `test_alarm_window`: chips are alarming at 75 and 89, and not at 74 or 90.
  - `test_one_alarm_per_zone`: two alarming fryers in one zone and one outside every zone give 2 alarms. The zone's
    alarm carries the lower id. A fryer not in the given list is ignored.
  - `test_hotboxes_for`: hotboxes 2.0, 1.0 and 3.0 tiles away give the 1.0 then the 2.0 one; an unfinished one is
    skipped.
- [ ] Step 2: Implement.
- [ ] Step 3: Run test_frying. It passes.
- [ ] Step 4: Commit "Fryer and hotbox: the fryer's rules".

### Task 8: Burnt food, and the morning card

**Files:**
- Modify:
  - `game/rules/ages.gd` (`BURNT`, `is_waste`, words);
  - `game/rules/storing.gd` (`strays`);
  - `game/rules/stocking.gd` (survey, tidy, `bin_run` sources);
  - `game/sim/trips.gd` (bin-run pick-up and the rotten fallbacks);
  - `game/sim/homestead.gd` (`throw_in_bin`, `throw_out`, `_blank_day`, and `get_or_add` on load);
  - `game/sim/staff.gd`, only if its one `ROTTEN` check asks "is this waste?";
  - `game/view/panels/morning_card.gd`, `game/view/goods_look.gd` (a black heap);
  - `game/view/screen/slot_row.gd` (burnt food takes no stage tint).
- Test: `game/tests/test_burnt_food.gd`

**Interfaces:**
- Produces:
  - `Ages.BURNT := "burnt_food"` and `static func is_waste(item: String) -> bool`, true for `ROTTEN` and `BURNT`.
  - Every check that asks "is this waste?" uses `is_waste`. Every place that *makes* rotten food keeps `ROTTEN`.
  - `Ages.rotten_in` counts both.
  - `Homestead.today.burnt` (an int) is shown on the morning card.

- [ ] Step 1: Merge main. Write the failing tests:
  - `test_burnt_is_waste`: a crate set to Waste wants burnt food; a crate set to Food doesn't.
  - `test_burnt_stacks_whatever_the_day`: putting burnt food into a row with burnt food of another day tops it up. It
    never goes onto rotten food.
  - `test_the_bin_takes_burnt`: carrying 2 burnt and 1 rotten, a bin click gives `thrown_out == 3`.
  - `test_throw_out_takes_burnt`: a crate with burnt food and a bin within 4 tiles.
  - `test_stocker_bins_burnt`: a bin run picks burnt food up from a shop crate and ends at a bin. Tidy and strays leave it
    alone.
  - `test_words`: "Burnt. Throw it in a bin."
  - `test_morning_card_counts_burnt`: a report with `burnt` 3 shows "3 things burnt."; with 1, "1 thing burnt."; an old
    report has no line.
  - `test_old_today_gets_burnt`: loading a save whose `today` has no `burnt` or `fried` gives 0 and `[]`.
- [ ] Step 2: Implement.
- [ ] Step 3: Run test_burnt_food, test_bin, test_bin_runs, test_bin_panel, test_waste, test_staff_binning,
  test_morning_card, test_storage_warning and test_food_marks. All pass.
- [ ] Step 4: Commit "Fryer and hotbox: burnt food".

### Task 9: The hotbox and hot stacks

**Files:**
- Create: `game/rules/hot.gd`
- Modify:
  - `game/rules/bag.gd` (`stamp_of` keeps `hot`; `same_stack` for hot dishes; `take` takes the still-hot stack that dries
    soonest first);
  - `game/rules/ages.gd` (`older` takes the earlier `hot`; `stage` and `words` for hot dishes);
  - `game/sim/ageing.gd` (a hot dish in a hotbox past its `hot` turns rotten);
  - `game/view/screen/slot_row.gd` (`_draw_mark` takes `best`: a fridge or a flame; a wisp over a hot slot);
  - `game/tests/test_food_marks.gd` (its `_draw_mark` spy takes the new `best` argument);
  - `game/view/build_look.gd` (the hotbox and its tray `spaces`); `game/view/builds.gd` (steam over a hotbox holding
    hot food); `game/view/sparks.gd` (`steam`); `game/view/goods_look.gd` (hot chips and wings on trays).
- Test: `game/tests/test_hotbox.gd`

**Interfaces:**
- Produces: `class_name Hot`:
  - `const HANDS_SECONDS := 60.0` (cook clock) and `const HOTBOX_HOURS := 10.0` (game hours);
  - `static func in_hotbox() -> float`: `Ages.now + HOTBOX_HOURS`;
  - `static func in_hands() -> float`: `Ages.cook_now + HANDS_SECONDS`;
  - `static func slot_is_hot(slot: Dictionary) -> bool`: `slot.get("hot", 0.0) > Ages.now`;
  - `static func slot_words(slot: Dictionary) -> String`: the hotbox's hot words, or the cold-for-good words.
- Also produced:
  - A hot slot is `{item, count, day, hot}`.
  - `Bag.same_stack` for hot dishes also needs `floori(slot.hot) == floori(like.hot)`.
  - `Bag.take` of a hot dish takes from the still-hot stack with the lowest `hot` first, and never from a stack that
    isn't `slot_is_hot`.
  - `Ages.stage` for a hot dish is 0 while `slot_is_hot`, else 1. `Ages.words` for a hot dish gives `Hot.slot_words`.
  - `static func steam(width: float) -> CPUParticles3D` in `Sparks`: a few pale, see-through cubes that rise slowly.
  - `SlotRow._draw_mark(rect, each, level, best: String)` draws a tiny fridge as now, or for "hotbox" a flame (3×4,
    orange with a yellow core), in the same corner at step 2's brightness levels.
  - `func _draw_wisp(rect: Rect2, each: float) -> void` in `SlotRow`, called for a hot dish while it's hot. Task 10's
    HUD plates box uses the same drawing.

- [ ] Step 1: Merge main. Write the failing tests:
  - `test_hotbox_holds_hot_snacks_only`: 8 slots; `only == Dishes.HOT`; `Storing.can_set("hotbox")` is false.
  - `test_hot_stacks_by_hour`:
    - hot_chips with hot 130.2, then 130.9, make one stack whose hot is 130.2;
    - one with hot 131.1 makes a second stack.
  - `test_take_skips_cold_stacks`: a hotbox with one dried stack (hot < now) and one hot stack. `Bag.take` of one takes
    from the hot stack; with two hot stacks, from the one that dries sooner.
  - `test_dries_out_to_rotten`: past its `hot`, an Ageing pass turns the slot into rotten food, and `today.rotted` goes
    up.
  - `test_hot_words_and_stage`: with 6.4 hours left, "Keeps hot here for about 6 more hours." and stage 0; with 0.5,
    "Dries out within the hour."; dried, "Gone cold. It can't be served. Throw it in a bin." and stage 1.
  - `test_storage_row_reads_the_hotbox`: a slot row built the way `StoragePanel` builds it (`Ages.place_of(build.what)`)
    for a hotbox shows the hotbox's words, not a shelf's.
  - `test_hotbox_goes_off_overnight`: `end_day` turns its hot dishes rotten (the rule for dishes out of a fridge), counted
    once.
  - `test_stocker_never_touches_hot_food`: a back-store hotbox with hot chips. No plan or tidy picks them up or drops
    into the hotbox.
  - `test_flame_and_wisp`: a hot slot gets a faint flame and a wisp; a cold one gets the flame and no wisp. Spy on
    `_draw_mark`'s `best` and on `_draw_wisp`.
- [ ] Step 2: Implement.
  - The hotbox is a steel frame with glass sides (`Sparks._see_through`-style material, or the window glass paint) and
    an orange heat strip on top.
  - It has two shelves of four trays, and food on a tray shows through the glass.
  - The wisp is two pale pixels above the icon, swapping sides each game hour so it reads as rising.
- [ ] Step 3: Run test_hotbox, test_bag_ages, test_ages, test_ageing, test_food_marks, test_food_looks, test_stocking,
  test_storage_app and test_storing. All pass.
- [ ] Step 4: Commit "Fryer and hotbox: the hotbox keeps food hot".

### Task 10: Hot plates in your hands

**Files:**
- Modify:
  - `game/rules/hot.gd` (the plate functions below);
  - `game/sim/kitchen.gd`:
    - `take_plate` and `plate_out` from a hotbox take only from hot stacks (`Bag.take`);
    - `put_plates` into a hotbox, by `Hot.into_hotbox`;
    - `serve` hot only, the one going cold first;
    - `spoil` clears `warm`;
    - `COLD_PLATE`, `DRIED`;
    - the off-hand flashlight move in `take_plate` becomes `func free_off_hand(name: String) -> void`, for Task 11 too;
  - `game/sim/homestead.gd` (`_fetch` sends a hotbox's dish to `take_plate`; `throw_in_bin` takes cold plates and burnt
    food; `NOTHING_ROTTEN`'s words);
  - `game/view/main.gd` (the hotbox's click and F, like the fridge's; hints; the bin's hint; the counter's hint reads
    `Dishes.plates_in`, ~1456);
  - `game/view/screen/hud.gd` (the plates box carries the soonest-cold plate and draws the wisp while it's hot; its
    words are `Hot.plate_words`);
  - `game/view/screen/slot_row.gd` (`var warm := {}`, the shown plate's `{cold_at, dries}`, set by the HUD: when set,
    the stage, the wisp and the hover words use `Hot.plate_is_hot` / `Hot.plate_words`, and the row redraws each cook
    second; a hot dish with no `hot` and no `warm` shows no words rather than "Gone cold");
  - `game/view/person_look.gd` (the plates: a paper bag of chips, a box of wings);
  - `game/view/person.gd` or `game/view/folks.gd` (steam over someone holding a hot plate).
- Test: `game/tests/test_hot_plates.gd`

**Interfaces:**
- Consumes: Task 9's `Hot`, Task 2's `Ages.cook_now`. Every count of a hot dish in a hotbox uses `Hot.hot_count(slots, dish)` (Task 9), never `Bag.count`, which
  still counts dried stacks until Ageing rots them.
- Produces:
  - The person field `warm: Array` of `{"dish": String, "cold_at": float, "dries": float}` (`cold_at` on the cook clock;
    `dries` in game hours, only for plates from a hotbox). One entry for each hot dish in `plates`; missing means `[]`.
  - In `Hot`:
    - `static func out_of_hotbox(slot_hot: float, now: float) -> Dictionary`: `{"cold_at": now + HANDS_SECONDS, "dries": slot_hot}`.
      `now` is passed in: on the host it's `state.cook_clock`, never `Ages.cook_now`, which may lag a tick;
    - `static func plate_is_hot(plate: Dictionary) -> bool`: `cold_at > Ages.cook_now` and `dries` (if any) `> Ages.now`;
    - `static func can_go_back(plate: Dictionary) -> bool`: before `dries` if it has one, else while hot;
    - `static func into_hotbox(plate: Dictionary) -> float`: `dries` if it has one, else
      `Ages.now + clampf((cold_at - Ages.cook_now) / HANDS_SECONDS, 0, 1) * HOTBOX_HOURS`;
    - `static func plate_words(plate: Dictionary) -> String`: the three in-hand hot words.
  - `static func soonest_cold(warm: Array, dish: String) -> int` in `Kitchen`: the index of the still-hot entry for the
    dish that goes cold soonest, or -1.
  - `const COLD_PLATE := "It's gone cold, so it can't be served."` and `const DRIED := "It's dried out. Throw it in a
    bin."` in `Kitchen`.

- [ ] Step 1: Merge main. Write the failing tests:
  - `test_take_from_hotbox`: a slot hot at now+8 gives `warm` `{cold_at: cook_now+60, dries: now+8}`; the plate goes in
    the off hand, and a flashlight there goes in the bag.
  - `test_near_dry_is_cold_at_dries`: a slot hot at now+0.5. After 0.5 game hours, though only 30 s have passed on the
    cook clock, the plate isn't hot.
  - `test_put_back_is_never_hotter`:
    - take a plate from a slot hot at T+8, let 90 s and 0.5 game hours pass (so it's cold in hand), and put it back: its
      stack's hot is T+8;
    - the same into a second hotbox: still T+8;
    - after T+8, putting it back gives `DRIED`.
  - `test_a_plate_never_in_a_hotbox_scales`: `{cold_at: cook_now+30}` with no `dries` goes in at now+5; once cold it
    gives `DRIED`.
  - `test_serve_hot_only`: with a hot_chips ticket, a cold plate is refused with `COLD_PLATE`, a hot one sells for $6,
    and of two, the one going cold soonest is served.
  - `test_fridge_refuses_hot_plates`: `put_plates` at a fridge gives `WONT_TAKE`.
  - `test_the_bin_takes_cold_plates`: with one cold plate and one hot plate in hand, a bin click takes only the cold one,
    and `thrown_out` goes up by 1.
  - `test_hot_plates_rot_overnight_once`: with two hot plates, `end_day` puts 2 rotten food in the bag. `rotted` goes up
    by 2, and `warm` is `[]`.
  - `test_old_person_without_warm`: a person with plates `["garden_salad"]` and no `warm` serves as before.
  - `test_hud_words`: the plates box shows "Hot for a little while yet.", then "Gone cold. A hotbox will take it back.",
    then "Gone cold. It can't be served. Throw it in a bin.", for the soonest-cold plate.
  - `test_hints`: at a hotbox, "Click to take a plate", and with hot plates in hand, F "Put the plates back"; at a
    counter with a hot_chips ticket and no plate, "Wants a bag of hot chips. It's in the hotbox"; at a bin, the bin hint.
- [ ] Step 2: Implement.
- [ ] Step 3: Run test_hot_plates, test_hotbox, test_kitchen, test_dish_nights, test_bin, test_staff, test_off_hand (if
  it exists) and test_backpack_screen. All pass.
- [ ] Step 4: Commit "Fryer and hotbox: hot plates in your hands".

### Task 11: The fryer on the host

**Files:**
- Create: `game/sim/fryers.gd`
- Modify: `game/sim/homestead.gd`:
  - `var fryers: Fryers`, made in `_init` like `kitchen`;
  - the `"fry"` request;
  - `_take_down` gives `NOT_EMPTY` for a fryer with a basket or hanging food;
  - `end_day` runs `fryers.end_of_day()` before `ageing.run()`;
- Test: `game/tests/test_fryer.gd`

**Interfaces:**
- Consumes: `Frying` (Task 7), `Hot` (Tasks 9 and 10), `home.kitchen.light_fits` and `home.kitchen.free_off_hand`, `Carry`, `Bag.put`,
  `Dishes.HANDS_FULL`, `Dishes.BEATEN`.
- Produces:
  - The request `"fry"`, checked with `_are(args, {"id": TYPE_INT, "does": TYPE_STRING, "all": TYPE_BOOL, "slot":
    TYPE_INT, "seen": TYPE_INT, "now": TYPE_FLOAT})`.
  - `func fry(name: String, id: int, does: String, all: bool, slot: int, seen: int, now: float) -> String` in `Fryers`.
    - It gives `NONSENSE` for a fryer that isn't there or isn't finished, then `why_not_reach`.
    - It judges at `at := clampf(now, cook_clock - 1.5, cook_clock)` and works out `Frying.next` there, with the item in
      `slot` and everything carried.
    - When that isn't `does`: if `acts > seen` and `last_by != name`, it gives `BEATEN % last_by`; otherwise "". Nothing
      changes. One exception (call 14): `does: "lower"` is accepted whenever the basket is up and holds raw food, even
      when `next` says "put_in" because more is carried. That's F lowering a part-full basket.
    - put_in: the food is `Frying.food_to_put`. It takes one (or, with `all`, as many as fit up to 4) from the hand slot
      first if it holds that food, then the oldest carried first. `in_by` gets the name once.
    - lower: `down_at = at`, `down_by = name`.
    - shake: `shaken_by = name`.
    - lift, judged at `at`:
      - burnt: `hanging {burnt_food, count, cold_at: 0}`, `today.burnt += count`, and `today.fried` gets the record with
        `well` 0. No `fried` news.
      - a dish: it goes into each of `Frying.hotboxes_for` in turn with `{"day": today, "hot": Hot.in_hotbox()}` as far
        as it fits. The rest goes to `hanging {dish, rest, cold_at: at + Hot.HANDS_SECONDS}`. `today.fried` gets `{dish, many,
        in_by, down_by, shaken_by, lifted_by, well}`, and the news `{"do": "fried", ...}` goes out with the same record
        and `"to_hotbox": n`.
      - `basket` becomes `{}`.
    - take: `home.kitchen.light_fits(name)` first (else `Dishes.NO_ROOM_FOR_LIGHT`, nothing changed), then `home.kitchen.free_off_hand`. A dish goes into `plates` (and `warm` gets `{dish, cold_at}`, the hanging batch's own `cold_at`) up to
      `Dishes.PLATES`, else `HANDS_FULL`. Burnt or rotten food goes into the carry as far as it fits, else `no_room()`.
      `hanging` becomes `{}` once it's empty.
    - Every action adds 1 to `acts`, sets `last_by` and sends the news `{"do": "fryer", "id", "did", "by", "at", "many"}`.
  - `func end_of_day() -> Dictionary`: `{"burnt": n, "rotted": n}`, newly counted. Food down in the oil becomes
    `hanging {burnt_food, n}`; a dish hanging or raw food in a raised basket becomes `hanging {rotten_food, n}`. Burnt or
    rotten food already hanging isn't counted again. `end_day` adds them to `today.burnt` and `today.rotted`.

- [ ] Step 1: Merge main. Write the failing tests (set the fryer down from Sam's bar; move the cook clock by ticking or
  with `land.state.cook_clock` and `Ages.set_clock`):
  - `test_put_in_one_and_shift_fills`: Sam carries 6 cut chips in the bag and holds the axe. put_in leaves 1 in the
    basket; again, 2; with `all`, 4. `in_by` is `["Sam"]`. Then `next` says "lower".
  - `test_put_in_order`: chips in hand and older chips in the bag: the hand's go in first. Day-4 and day-5 chips in the
    bag only: day 4 goes in first.
  - `test_chips_and_wings_dont_mix`: with chips in the basket and only wings carried, `next` is "lower".
  - `test_nothing_is_sent_while_it_cooks` (RF5): Sam lowers, then 80 calls of `land.tick(1.0)` with Sam present.
    `take_changes` holds no `build` change naming the fryer.
  - `test_shake_is_recorded`: at 21 s, shake sets `shaken_by`.
  - `test_lift_into_the_hotbox`: with a hotbox 2 tiles away, lift at 50 s. The hotbox holds 4 hot_chips with `day`
    today and `hot ≈ now + 10`; `basket` is `{}`; `today.fried[0]` names Sam in all four roles, with `well` 1.0.
  - `test_no_hotbox_it_hangs`: lift leaves `hanging` with 4 hot chips, `cold_at = cook_clock + 60`. Sam takes 2 (with
    that `cold_at` in `warm`), Jo takes 2, and `hanging` is `{}`. A fifth take is "nothing".
  - `test_full_hotbox_the_rest_hangs` (RF2): the nearest hotbox has room for 2 of this hour, a second one in reach takes
    1, and 1 hangs. With both full, 4 hang. Counts in equal counts out.
  - `test_hotbox_taken_down_mid_cook` (RF2): it all hangs.
  - `test_burnt_lift`: at 90 s, `hanging` is 4 burnt_food, `today.burnt == 4`, `today.fried[0].well == 0`, and no `fried`
    news was sent. Take puts 4 burnt food in Sam's carry.
  - `test_two_lift_at_once` (RF1): Sam and Jo both send `does: "lift"` with the same `seen`. Sam's lifts. Jo's gives
    "Sam got there first.", and `today.fried` has one record.
  - `test_a_late_click_still_counts`: Sam saw cooked at 64.5 s and sends lift with `now` 64.5 when the host is at 65.8.
    It lifts, judged at 64.5, with `well` 1.0 (not overcooked). A `now` ahead of the host is judged at the host's time.
  - `test_take_with_full_hands`: two plates in hand gives `HANDS_FULL`.
  - `test_out_of_reach`: Jo is 10 tiles away and gets `why_not_reach`'s words.
  - `test_leaving_keeps_it_cooking`: Sam lowers the basket and leaves (`go_away`). It keeps cooking, and Jo lifts it at
    50 s.
  - `test_end_of_day` (RF3): four fryers: raw and up, cooking in the oil, hot chips hanging, burnt food hanging from
    earlier. `end_day` gives the oil's food as burnt, the raw and hanging food as rotten. `report.burnt` is the oil's
    count, `report.rotted` includes the raw and hanging counts, and another `end_day` adds 0 to both.
  - `test_take_down_needs_it_empty`: `NOT_EMPTY` while there's food; once it's empty, the fryer comes back.
  - `test_a_client_sees_the_same` (RF5): a copy is built from the host's changes with `Homestead.apply`. At the same cook
    clock, the copy's `Frying.stage`, `cue`, `smokes` and `alarms` equal the host's, at 30, 70 and 80 s.
  - `test_a_joiner_hears_the_alarm`: from a deep copy of `state` at 78 s, `Frying.alarms` isn't empty; and a person
    holding a hot plate in the copy still has its `warm` entry, so a joiner sees the steam.
  - `test_f_lowers_a_part_basket`: 1 portion in, 3 more carried; `fry` with `does: "lower"` lowers it with 1 in.
  - `test_old_save_loads`: a save made before this step (no `burnt` or `fried` in today, no `warm`, no `cook_clock`)
    loads, and `end_day` runs.
- [ ] Step 2: Implement.
- [ ] Step 3: Run test_fryer, test_frying, test_cook_clock, test_hot_plates, test_hotbox, test_morning_card, test_radio,
  test_bell and test_building. All pass.
- [ ] Step 4: Commit "Fryer and hotbox: the fryer on the host".

### Task 12: The fryer in the world: clicks, words, sounds, the alarm, and its look

**Files:**
- Modify:
  - `game/view/main.gd`: a click at a fryer calls `_use_fryer(id, all, false)`, F calls it with `lower` true; the key
    hints.
  - `game/view/build_look.gd`: the fryer.
  - `game/view/builds.gd`: the fryer's basket, food, smoke and steam, read each frame from `Frying`. It keeps the list
    of fryer ids, updated on build changes.
  - `game/view/land_sounds.gd`: the fry loop by cue, one-shots on `fryer` news, and the alarm.
  - `game/view/sounds.gd`: `TAKES` and `LOOPS`.
  - `sounds/make-sounds.py`; `game/sounds/*.ogg`, generated.
- Create: `game/view/fryer_look.gd` (`class_name FryerLook`: the basket and food meshes, and the colours).
- Test: `game/tests/test_fryer_view.gd`

**Interfaces:**
- Consumes: `Frying.next`, `waiting_words`, `cue`, `stage`, `smokes`, `alarms`, `Sparks.steam`, `Ages.cook_now`, and
  the `fry` request.
- Produces:
  - `func _use_fryer(id: int, all: bool, lower: bool) -> void` in `Main`. It works out `Frying.next(build, held item,
    carried counts, Ages.cook_now)`; with `lower` and food in a raised basket, it's "lower". "wait" and "nothing" only
    say their words (`around.news.say`). Anything else asks `Session.ask("fry", {"id", "does", "all", "slot":
    hands.slot, "seen": build.get("acts", 0), "now": Ages.cook_now})`. `all` is true for a Shift-click.
  - `static func food_colour(food: String, stage: int) -> Color` in `FryerLook`:
    - chips: raw `f2e3b0`, cooked `e0a83a`, overcooked `9a5a24`, burnt `2a2420`;
    - wings: raw `e9a3a0`, cooked `b8642c`, overcooked `7a3a1c`, burnt `2a2420`.
  - `static func basket(fryer: Dictionary, now: float) -> Mesh` in `FryerLook`, kept by key so it's built once a state:
    the basket up, down or hanging, with 1 to 4 portions; on "thick" the pieces bunch to the middle.
  - `LandSounds.FRY_CUES := {"busy": Vector2(1.0, 1.0), "thick": Vector2(0.45, 0.8), "calm": Vector2(0.35, 1.15),
    "smoking": Vector2(0.55, 0.9)}`, as (loudness, pitch).
  - The alarm: one `smoke_alarm` loop per `Frying.alarms` entry, on the effects volume like the other land sounds. Inside
    its zone it's full; outside, it fades to nothing over 4 tiles past the zone's edge. An alarm outside every zone
    fades by distance from the fryer over the same 4 tiles.
  - Sounds: `TAKES` gets `basket` (3) and `plunge` (3); `LOOPS` gets `fry` and `smoke_alarm`.

- [ ] Step 1: Merge main. Write the failing tests:
  - `test_hints_follow_next`: for each `next`, the hover words are exactly as in Global Constraints. The take hints read
    "Click to take 2 bags of hot chips", "Click to take the burnt food" and, with full hands, `Dishes.HANDS_FULL`.
  - `test_a_click_asks_fry`: with chips in hand and an empty basket, a click asks `fry` with `does: "put_in"`, `all:
    false`, the hand slot, `seen` and `now`. A Shift-click sends `all: true`. F with 2 chips in the basket and more
    carried asks `does: "lower"`. Check what was asked the way `build_main.gd` and `test_bin.gd` do.
  - `test_a_wait_click_asks_nothing`: it says "Cooking. Shake it when the oil goes quiet" and asks nothing.
  - `test_fry_loop_follows_the_cue`: the loop plays at `FRY_CUES[cue]` for each cue, each pair is distinct, and cue ""
    stops it.
  - `test_one_alarm_loop_per_zone`: two alarming fryers in one zone and one outside every zone keep exactly 2
    `smoke_alarm` loops. They stop when nothing is alarming.
  - `test_alarm_fades_at_the_zone_edge`: standing in the zone it's full; 2 tiles outside, about half; 5 tiles outside,
    silent.
  - `test_news_sounds`: a lower plays `plunge`, a shake `basket`, a lift `lifted` and a tip `put_leafy`.
  - `test_smoke_and_steam`: smoke only while `Frying.smokes`; steam over a hanging hot dish, over "busy" oil, and over a
    hotbox with a hot slot, but not one with only cold or no food.
  - `test_basket_colours`: the eight colours are distinct per food, and "thick" bunches the pieces (smaller spread).
  - `test_sound_files`: `res://sounds/fry.ogg`, `smoke_alarm.ogg`, `basket-1.ogg` to `-3` and `plunge-1.ogg` to `-3`
    exist.
- [ ] Step 2: Make the sounds in `make-sounds.py`:
  - `fry` (loop): a new `fry()`, written fresh: a bed of soft filtered noise with many small, quick bubble pops at random
    times, so its pitch and loudness can be bent by cue;
  - `plunge` (3 takes): a burst of hiss as the basket goes in, noise with a fast attack and a slower fall;
  - `basket` (3 takes): a wire rattle, from `tin` with short repeats;
  - `smoke_alarm` (loop): a rounder, lower beep than a piezo: a sine near 1.2 kHz with a little second harmonic and soft
    edges. Three beeps of 0.15 s with growing gaps (0.15, 0.3, then 0.6 s before the loop repeats).

  Run the script from the repo root, then `--import`.
- [ ] Step 3: Build the look in `build_look.gd`'s style:
  - The fryer is a steel cabinet (`Paint.STEEL`, `Paint.IRON` legs) with a dark gold oil well and a wire basket with a
    black handle.
  - In the oil, the basket sits low with only its handle up. Hanging, it's above the oil, tipped back.
  - The food is 2 to 3 pixel blocks at normal zoom, coloured by `food_colour`.
  - Smoke is `Sparks.smoke(0.2)` at the oil, and steam is `Sparks.steam(0.25)`.
- [ ] Step 4: Implement the clicks and hints, then run test_fryer_view, test_fryer, test_build_clicks, test_bell_view,
  test_radio_look and test_sounds. All pass.
- [ ] Step 5: Commit "Fryer and hotbox: the fryer in the world".

### Task 13: Staff: prep staff cut chips, and counter staff fetch from the hotbox

**Files:**
- Modify:
  - `game/sim/staff.gd`: `wanted_dish`; `_fridge_with` becomes `_plates_with`; `_take_plate`, `_put_back`,
    `plate_order`, `_plate_into`, and the statics `plate_in`, `put_plates_in` and `put_plates_back`, for hot plates.
  - `game/sim/kitchen.gd`: `plates_for_counter` replaces `fridges_for_counter`, with the same zone rule; keep the old
    name as a wrapper if business-management calls it.
  - `game/sim/traffic.gd`: `_has_nearby` reads `plates_for_counter`, and a hotbox counts only with a hot stack.
- Test: `game/tests/test_staff_fryer.gd`

**Interfaces:**
- Consumes: `Dishes.plates_in`, `Hot` (counts of hot dishes in hotboxes use `Hot.hot_count`, never `Bag.count`), `Kitchen.plate_out`.
- Produces:
  - `static func plates_for_counter(state: Dictionary, counter: Dictionary, dish: String) -> Array` in `Kitchen`:
    storage of the kinds `Dishes.plates_in(dish)` names, by `fridges_for_counter`'s zone and distance rule. A hotbox
    counts only with a still-hot stack of the dish.
  - A walker carrying a hot plate has `walker.warm = {cold_at, dries}`. `_counter` hands it over only while it's hot.
    A cold one goes back through `_put_back` while `Hot.can_go_back`. `plate_order` for a hot dish tries its own hotbox,
    then the counter's other hotboxes. A plate with nowhere to go becomes rotten food by step 2's false path, counted
    once.
  - `wanted_dish` may give "cut_chips" when all of these hold:
    - hot_chips is on a menu the table serves;
    - a finished fryer is within `LOOKS_WITHIN` of the table;
    - the table's fridges hold fewer than 4 cut chips;
    - there's fridge room and there are enough potatoes.

    Cut chips are ranked with the menu dishes by how few there are.
  - With business-management 1a in: a till on "Every dish" offers a hot dish only with a hotbox in its zone (Global
    Constraints).

- [ ] Step 1: Merge main. If business-management 1a has landed, set menus with tills in these tests. Write the failing
  tests:
  - `test_prep_staff_cut_chips_for_a_fryer`: hot_chips is on the menu, a fryer is 6 tiles away, the fridge holds 1 cut
    chips and 4 potatoes are in reach. `wanted_dish` gives "cut_chips".
  - `test_no_fryer_no_chips`, and `test_four_cut_chips_is_enough`.
  - `test_counter_staff_sell_hot_chips`: a ticket for hot_chips and a hotbox in the zone with hot chips. The walker
    fetches from the hotbox and hands over, and the sale is $6.
  - `test_staff_skip_dried_food`: the hotbox's only stack is past its `hot`, so they don't fetch, and `_has_nearby` is
    false.
  - `test_staff_put_a_hot_plate_back`: on a job change, the plate goes back to its hotbox at its `dries`. After `dries`,
    1 rotten food appears and `rotted` goes up by 1.
  - `test_staff_never_work_a_fryer`: `Staff.POSTS` has no "fryer", and `is_post_for(state, "prep", fryer)` is false.
  - (only with 1a in) `test_every_dish_needs_a_hotbox`: a till on "Every dish" in a zone with a fridge and no hotbox
    never takes a hot order.
- [ ] Step 2: Implement.
- [ ] Step 3: Run test_staff_fryer, test_staff, test_staff_helping, test_staff_binning, test_kitchen, test_zones_kitchen,
  test_traffic and test_hot_plates. All pass, apart from the known timing tests under load.
- [ ] Step 4: Commit "Fryer and hotbox: staff cut chips and sell from the hotbox".

### Task 14: Who wants what, wired into traffic

**Files:**
- Modify:
  - `game/sim/traffic.gd`: `add_hungry` draws with `Wanting.draw(Dishes.ALL, home.state.hour, _luck)` unless it's given
    wants.
  - `game/rules/dishes.gd`: remove `WANTS` if nothing else reads it.
- Test: `game/tests/test_hungry_wants.gd`

**Interfaces:**
- Consumes: `Wanting.draw` and `how_many` (Task 4).
- Produces: a hungry driver's `hungry` holds `Wanting.how_many(Dishes.ALL.size())` distinct dishes. Given wants are kept
  as they are.

- [ ] Step 1: Merge main. Write the failing tests:
  - `test_hungry_drivers_want_half`: 50 drivers each want 3 distinct dishes from `Dishes.ALL`.
  - `test_tea_leans_hot`: with seeded luck, 600 drivers at 18:00. The share wanting hot_chips is between 0.68 and 0.84
    (`Wanting.catches(["hot_chips"], Dishes.ALL, 18.0)` is 0.764).
  - `test_four_cold_catch_everyone`: every driver at 8, 13 and 18 wants a cold dish.
  - `test_given_wants_are_kept`: `add_hungry(["fruit_cup"])`.
- [ ] Step 2: Implement.
- [ ] Step 3: Run test_hungry_wants, test_traffic, test_kitchen, test_wanting and the counter and queue tests that exist
  after the merge. Expect seeded traffic tests to change, because the draw uses the luck differently. Update an expected
  value only when the new draw is the cause, and list each one in the report.
- [ ] Step 4: Commit "Fryer and hotbox: drivers want half the dishes, by the hour".

### Task 15: See it working, and the final review

The controller does this task, not a subagent.

- [ ] Merge main, then run the full suite: `timeout 3300 godot_console --headless --path . -s tests/run.gd -- res://tests
  3000`.
- [ ] Write the git-excluded `game/tests_one/fryer_body.gd` in the style of `food_keeps_two_body.gd`, and point
  `game/tools/try_out.gd` (also git-excluded) at it.
  - Set `Session.folder` to a try-out folder, so nothing touches the owner's saves.
  - Set up:
    - a fridge of cut chips and raw wings;
    - a fryer with a hotbox 2 tiles away;
    - a second fryer outside every zone.
  - Walk through, with a screenshot of each: (1) put in and lower; (2) "thick", bunched chips; (3) shaken; (4) gold;
    (5) overcooked, with smoke; (6) the alarm going, with the count from `Frying.alarms`; (7) burnt, black; (8) a lift
    tipping into the hotbox, steam through the glass; (9) a hot plate in hand, with the HUD wisp and steam; (10) the
    hotbox panel's flame marks and hover words; (11) the second fryer hanging its batch; (12) the tray's greyed fryer
    and hotbox, and the morning card's "burnt" line.
- [ ] Run it under a timeout with the worktree's `override.cfg`:
  `timeout 600 godot --path . --position 4640,90 -s tools/try_out.gd`. Start it in the background and note its pid.
  Never take keyboard focus. Close only that pid when it's done. Copy the pictures to the notes folder under
  `fryer-hotbox-shots/`.
- [ ] Run the final whole-branch review on the most capable model, then one fix wave and a scoped re-review.
