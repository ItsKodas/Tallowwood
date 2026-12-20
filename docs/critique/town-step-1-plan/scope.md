# Town step 1 plan: scope and producer review

*Reviewer: scope and producer. 19 December 2026. Reviewed: `docs/superpowers/plans/2026-12-19-town-step-1-taxi-and-finds.md`
against the town spec (including "Settled on 19 December 2026"), game plan Parts 1 and 4, the Business Management draft
(`business-management` worktree), the car parks step 3 plan, and the code on this branch (263f704). This is advice only.
The owner decides.*

## In short

The slice is the right one. Lorna's and Bert's first, using today's people, tests the point of the trip ("finding things
you can't order"), and it stands on its own. The plan is careful about multiplayer, saves and edge cases. But it is the
longest plan in the repo (1,131 lines, 11 tasks, about 66 tests), and three tasks are much bigger than they look:

- **Task 9** puts a second place on screen.
- **Task 4** handles the taxi's integration with traffic.
- **Task 10** holds 23 models and icons in one task.

The riskiest unknown (Task 9) comes ninth, after eight tasks built on top of it. The dependency on Business Management is
real, but it's about code churn more than gameplay. It's also stated loosely now that BM step 1 has split into 1a and 1b.
Car parks step 3, an unnamed dependency, changes the traffic code the taxi leans on.

## True size

| | Count |
|---|---|
| New scripts | 15 (3 rules, 2 sim, 10 view) |
| Modified files | About 22, including the four biggest: `hands.gd` (3,000 lines), `homestead.gd` (2,519), `main.gd` (2,202), `traffic.gd` (1,902) |
| New test files / tests | 12 / about 66 |
| New systems | 6: three places (`where`); the taxi (two cabs, 9 timing constants); town buying plus the hidden pallet business; Bert's rotation; a second place on screen; town hands and buying |
| New UI panels | 5: TaxiApp, TaxiPrompt, CabPanel, RideCard, BuyCard. Plus F hints, selection-card lines, a morning-card line and an Around line |
| Models | About 36: 23 town items; town table and shelf; footpath, bitumen and verandah post; the taxi; the TALLOWWOOD sign; 2 shop shells with insides; 3 closed facades with painted words; unspecified south-side buildings and lanes; ride-card art |
| Icons | 24 |

For comparison, build mode was 21 tasks in 933 lines, and zones step 3 was 13 tasks in 915 lines. Game plan Part 4 calls
the whole town (all three steps) "Large, about the size of the Café". Step 1 alone is at least build-mode sized, so the
Part 4 label understates the whole project. A small project can finish step 1, but only with the cuts below. Plan for it
to overrun in Tasks 9, 10 and 4, in that order.

## Findings, most serious first

### 1. Task 9 (the town on screen) is undersized, and the plan's approach has a built-in conflict (critical for schedule)

**Where it fails:**
- `Main._process` (main.gd:360-410) wires the whole render pipeline to the stop's objects:
  - `screen.show_through(_houses.seen_through, _houses.gone)` and `screen.keep_rain_out(_houses.inside_picture, ...)`;
  - `_hiding.step`, `_builds.step(...)`, and `LampList`/`StringList` from `lights_shown()`;
  - `_land_sounds`.
- `Houses.change()` writes the global shader parameter `roofed` (houses.gd:140). `_on_changed` calls `_houses.change()`
  for stop changes (main.gd:333, 763, 770, 793).
- The plan keeps applying every change to the hidden stop "so coming home needs no rejoin", and gives TownView its own
  `Houses`. So when a friend builds a wall or roof at the stop while I'm in Bert's, the stop's roof map overwrites the
  town's. Lorna's roof or walls then draw wrong on my PC.
- The same applies to lamp and string lists, and to rain inside shops (`keep_rain_out` reads the stop's
  `inside_picture`).
- Task 9 lists none of these hand-offs. It is "make Main render a second world" sized as one task.

**Fix (the builder should confirm):** use one renderer with two states. Don't keep a second `Houses`/`Builds`/`Hiding` in
TownView:
- **Going to town:**
  - `empty()`, then `_houses.show_all(Town.layout())` and `_builds.show_all(Town.layout().builds)`.
  - `_wild`, `_fields` and the highway show empty or hidden.
  - Main's existing pipeline then runs unchanged on the town.
- **While in town:** Main skips the stop's view updates in `_on_changed`. Session still applies them to the state.
- **Coming home:** re-run the `_on_joined` rebuild (main.gd:653-675, minus `folks.enter`/`around.arrive`), hidden under
  the ride card. That path is proven on every join.
- **What TownView keeps:** the ground, the rank cab, the sign, price tags and keepers.
- **Test to add:** a stop `build` change heard while in town leaves the town's roof map alone.
- **If the builder keeps two renderers:** gate every writer of a global shader parameter on `Main.place`, and make that a
  named Review Focus item.

**Also split Task 9:**
- **9a, bare town:** ground, street floors and walls, walking, and switching both ways.
- **9b:** shop insides with hiding, lights and the ride card.

### 2. The riskiest unknown is proved last (high)

The first look in a game window comes at Task 8 step 5, and the town itself only appears at Task 9. By then:
- Task 3 has fixed the frame (`Town.OFFSET`, drawing inside `Plot.SIZE`);
- Tasks 4-7 have been built on it.

If rendering forces a change of frame, those tasks are reworked.

**Fix:** reorder to 1 → 3 → 9a (a try-out script or debug request that sends me to town and draws the bare layout) → 2,
4, 5, 6, 7, 8 → 9b → 10 → 11. The render approach is then settled before the taxi and buying are built on it.

### 3. The task 3 call-site list will be stale after Business Management, so new "who's here" checks will count shoppers in town (high)

**Where it fails:**
- Task 3 lists the `people_here()` call sites by line number, all from the code before BM (homestead.gd:2296, :2503, :659;
  traffic.gd:404-408, :526).
- BM 1a is about 25 files. It adds new checks such as "someone could serve: a player in the zone, or staff free to come",
  queue routing between counter and honesty box, and "Anything else?".
- Any new site that uses `people_here()` silently counts friends in town. For example, drivers queue at a counter
  because "a player could serve" when every player is in Tallowwood.

**Fix:**
- Invert the default. Make `people_here()` mean "at the stop", and add `connected()` (or similar) for the few places that
  must count everyone: the clock gate, sleep and fast-forward. New code is then safe by default.
- Add a Task 3 step 0: re-check every `people_here`/`spot_of`/`_spots` use against `main` after BM 1a and car parks
  step 3 land.
- Add a test: with the only player in town, a zone with a counter and an honesty box routes drivers to the box.

### 4. The taxi is the most rule-heavy part, and it leans on traffic code that car parks step 3 has just rewritten (high)

**Where it fails:**
- **The cab's rules:**
  - two cabs, each with coming, waiting and going;
  - `COMES`, `WAITS`, `HOLDS`, `HOLDS_AT_MOST`, `WARNS`, `RIDE`, `LEAVES_BY` and `DROPS_OFF`;
  - Coming!, Let's go, hop out, passing `by` on, and the last cab.
- **Its traffic hooks:**
  - The cab is a real `Traffic` vehicle that pulls in "the ambulance's way (rescue.gd:89-151)".
  - Its `LENGTHS` and `AT_WORK` keys break key-list tests.
  - It needs force-parking, plus a second drop-off vehicle at home.
- Car parks step 3, built in `car-parks-step-3-fixes`, changes this code:
  - It adds tile claims and booking, and cars waiting in the near lane.
  - It changes where the ambulance stops ("clear of driveway mouths").
  - The plan's line references and its "ambulance's way" will no longer match.
  - The plan doesn't name it as a dependency.

**Fix (pick what the owner accepts):**
- **(a)** Make the cab at the stop a view-only prop at the stand. The stand is off the plot (x 87.5-90.5, past the last
  roadside spot at 84), so no diner, bay or claim can involve it. Each PC tweens it in at `at` and out at `going`, as the
  town rank cab is already a prop. This removes the `LENGTHS`/`AT_WORK` churn, force-parking, the drop-off vehicle and any
  interaction with booking. The builder should confirm nothing drives the layby past x 87.5.
- **(b)** Merge `TaxiPrompt` and `CabPanel` into one strip with buttons by role (Hop in hint / Coming! / Let's go / Hop
  out). That makes one panel and one set of countdown code.
- **(c)** Fold `LEAVES_BY` into the hold cap (`until` never past `min(at + HOLDS_AT_MOST, LEAVES_BY)` is already one
  `min`). Skip the 10-second warning when nobody else is at the stop or rank, so a solo player isn't kept 20 s for a
  warning nobody can hear.
- **(d)** Name car parks step 3 under "Depends on", and re-read `rescue.gd` and `traffic.gd` after it merges.

### 5. Task 10 carries 23 models and 24 icons, behind the owner's picture check (high, schedule)

**Where it fails:**
- Task 10 holds the BuyCard, TownHands, neon glow and lamp lights, and every town item's model and icon.
- Its last step, which is right, is that the owner sees pictures before it counts as done.
- Art iteration with the owner is the slowest loop in this project: One Dusk look approval, and Glass House accuracy. So
  everything waits on 23 models being approved together.
- Task 9 has no model list for the street at all: facades, "a few closed buildings" on the south side and "two side
  lanes" are open-ended.

**Fix:**
- **Move the models into their own task, started early and in parallel.** They depend only on Task 2's item list. Build
  them in families:
  - neon ×5: one tube-on-backing maker, with the shape as a parameter;
  - boards ×3: one model, with the words as a texture;
  - finds ×12: individual models;
  - the taxi and sign.
- **Cut the ordinary pieces from 3 to 1** (the milk crate). Ordinary pieces only show once 7 or more of the 12 finds are
  sold (6 on show, 6 in the pool). A first playtest of one or two evenings, with 2 swaps every 3 game days, won't get
  there. One piece still proves "never runs dry".
- **Bound the street:**
  - North side: the two shops plus three plain timber facades with pixel-text words. Keep these, because step 2 opens
    them.
  - South side: footpath, a bench and a few trees, with no buildings or lanes.
  - Buildings and lanes come with step 3's "lived-in street".
- **Verandahs:** draw them as a TownView prop from the start; don't try `Roofs` first. A roofed footpath tile reads as
  "indoors" to `Houses`, so its roof would vanish and walls would hide as people walk under it. That's a fight with the
  indoor view for no gain.

### 6. The BM dependency is real, but it's about churn more than gameplay, and "step 1" is ambiguous (medium)

**What the town actually needs from BM:**
- **"Can't be sold":** Task 2 step 5's till-list guard. This only exists once BM 1a is in. Before that, staying out of
  `Things.GOODS` is enough.
- **"Who's in town" on the phone:** the Taxi app covers this whether or not the Business app goes. That is worth
  protecting.
- **Cover while away:**
  - The spec says it "comes from staff and honesty boxes". That needs BM 1a for honesty boxes, and BM 1b for 4 staff and
    Whatever's needed.
  - Before BM, goods sell from shelves with nobody there, which is better cover, not worse.
- **So the real reason to wait** is that BM 1a rewrites `homestead.gd`, `traffic.gd` and the phone, and building Task 3
  before it would mean rebasing a cross-cutting change across about 25 files. That is a good reason.

**Where the plan is loose:**
- It says "after Business Management step 1", but its checks include `Staff.MOST` = 4, which is BM **1b**.
- BM itself was never approved by the owner in person ("calls made for the owner").

**Fix:**
- State "needs BM 1a on `main`; 1b wanted for cover, not blocking".
- Add car parks step 3 (finding 4).
- Keep the plan's "stop and ask the owner if it isn't in".

### 7. Things in step 1 that the spec puts later or the first playtest doesn't need (medium)

| In the plan | Spec / playtest | Suggest |
|---|---|---|
| Neon kookaburra in the newsagent's window | "Things on show around the street" is step 3 in the Settled section | Keep only if it's the same model as Lorna's. It's cheap, but note it's a step-3 item brought forward |
| Keepers who face whoever is nearest, plus F "Say g'day" | Not needed to find things | Static figures behind the counter, with the hello said once on walking in. Drop the keeper as an F target in TownHands |
| RideCard: two parallax layers of gums, and the sign passing near the end | Spec wants a 10 s shared ride; critique 11 already suggested a still picture if short of time | A still dithered picture with pixel text and music in step 1; parallax later |
| Drivers noticing finds (`find_remark`, `NOTICES_FIND`, a `_get_up` change) | The game's one-line difference, but not needed to test *finding* | Keep, as the last part of Task 7. It's the first thing to drop if over time |
| 3 ordinary pieces | Unseen in a first playtest | 1 piece (finding 5) |
| Two flags, `town_only` (street pieces) and `town` (items) | – | One flag, so `Things.BUILDS` checks have one rule to skip |

### 8. Missing things the first playtest needs (medium)

- **Telling an existing crew the town exists.** The owner's friends will play old saves, where "the town simply
  appears". Nothing tells them, apart from a new phone icon. Add a once-only morning-card line for saves that had no
  `state.town`: "Wal's Cabs runs to Tallowwood now. Ring them on your phone." It's one line plus one test.
- **The new-game guide.** BM rewrites it. Check that the town doesn't need a step there (it shouldn't, since the town is
  optional), and say so in Task 11.
- **Rain in shops.** If finding 1's single-renderer route isn't taken, add "no rain inside Lorna's" to Task 9's window
  check.

### 9. The 3-step split is natural, but one item sits in the wrong step (low)

- **Step 1 stands alone:** you can ride, buy, bring things home and see who found them.
- **Step 2** reuses step 1's facades, keepers and buying.
- **"Shopkeepers remember orders and name who placed them"** is in step 3. It belongs to Ray's, Col's and Dot's, who
  arrive in step 2 and are the only keepers with phone orders to remember. Move it to step 2.
- **Step 3 is then only the lived-in street:** townsfolk, things on show, the south side's buildings and lanes, and the
  stress case. That puts the performance risk and the stress test together.

## Worth protecting

- **The slice:** Lorna's and Bert's first, with today's people. It tests the point of the trip, and it doesn't wait for
  Ray's, Col's or Dot's.
- **The far-off town** (`Town.OFFSET`). It makes every reach, serving, pallet and blocking check on the host correct for
  free.
- **The town as fixed data**, with only lasting facts in `state.town`. Nobody is ever saved in town, and `SAVE_FORMAT` is
  unchanged.
- **The hidden "town" business.** It reuses pallets and orders, and never counts towards the six phone orders.
- **The Review Focus list, with a test pinned to each risk:** a stale place after the cab, end of day with people away,
  money too short to get home, two buyers for one find, and joining midway.
- **`TownWords` as static functions**, with the every-line-fits test at 1090×617.
- **The Taxi app's "In town" line,** which works whether or not BM's Business app removal stands.
- **The owner's picture check** before Task 10 counts as done.
- **Facade rects reserved for step 2.**
