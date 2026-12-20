# Tallowwood, the town, step 3: townsfolk and a lived-in street. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tallowwood's main street comes to life. Eight townsfolk walk it, each in their own way and at their own speed.
They window-shop, pop into the open shops, stop and turn back, chat in pairs, sit on the benches, go off up the side lanes,
and head home as the shops shut. Things are on show around the street: bunting strung across it, a local in one of Col's
camp chairs, and a neon star on a barber's front. Two closed shopfronts come back as street dressing. Bert's finds grow
from 20 to 30, and his ordinary pieces from 3 to 8, so his shelves keep changing once the finds are gone. The whole town
then goes out to players.

**Architecture:**
- **Townsfolk run on the clock, on each PC.** Nothing about them is sent or saved, and the host does no work for them.
  - `Townsfolk` (rules) turns a person and a day into a list of legs: walk, stand, sit or away. It's seeded by the
    person and the day.
  - `Townsfolk.pose` gives where each one is at any hour.
  - Each PC in town draws them from the shared clock (`CabLook.view_now`), so every PC sees the same street.
  - A joiner, a late arrival and an old save need nothing new.
- **They walk a fixed street plan, not a path search.**
  - There are walk lines along both footpaths, two crossings at the street's ends, and the four side lanes between the
    shops.
  - Windows, browse spots inside each shop, the benches and Col's chair are places to stop.
  - Making a day's plan costs a few hundred legs of arithmetic. Drawing one is a binary search and a lerp.
- **Their looks and walks are the drivers'.** `Kinds.look_of`, `WalkStyle.of`, `Moving.speed_of` and `Moving.drift`
  work from an id, so every PC agrees on them.
- **The street stays fixed data.**
  - `Town.FACADES` gets two narrow closed fronts at the street's ends.
  - `Town.ON_SHOW` puts a camp chair on the south footpath.
  - `Town.BUNTING_ACROSS` strings two lines of flags over the road.
- **Bert's is still `state.town`, with no new fields.**
  - The ten new finds join the pool by being in `TownStock.FINDS`.
  - On a change day, ordinary pieces swap for ones not on show whenever fewer than `CHANGES` finds go up.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-16-town-design.md`. Read all of it, especially:
- "In town" (things on show), "The second-hand shop" and "Townsfolk";
- "Ten friends, one world" and "Known limits";
- the dated sections at the end: step 1's calls, "Calls made for town step 2 (20 December 2026)" and its "Step 3's
  outline gains".

Step 1's plan (`docs/superpowers/plans/2026-12-19-town-step-1-taxi-and-finds.md`, "Later steps") outlines this step.
Step 2's plan (`docs/superpowers/plans/2026-12-20-town-step-2-shops-in-person.md`) sets the conventions this plan follows.

**Builds on:** town step 2, merged into local main at 15bfe4a.

**Where to work:**
- The worktree `D:\Projects\Plan Ahead\.claude\worktrees\steam-store-9b3aac`, branch `claude/blissful-matsumoto-bb58d1`,
  brought up to local main first. Never push. Never use bare `git stash`.
- Paths below are relative to the worktree's `game/` folder.
- `game/override.cfg` is already there and git-excluded. It holds its own user folder, no file log, `no_focus`, and the
  Dummy audio driver, so test runs and windows are silent. Keep it, and never commit it.
- Tests run from `game/`, always under `timeout`:
  `timeout 900 godot_console --headless --path . -s tests/run.gd -- res://tests/<file>.gd`. After adding a `class_name`,
  first run `timeout 300 godot_console --headless --path . --import`.
- Game windows go on the side monitor, under a bounded timeout:
  `timeout 500 godot --path . --position 4640,90 -s <try-out script>`. Try-out scripts and pictures go in the scratchpad,
  never in git. Reference photos never go in git.
- Commit the `.gd.uid` file Godot makes beside each new script.

## Calls made for the owner

The owner said "go with your calls". These come from the spec's open points and from this plan. Task 6 copies them into
the spec as "Calls made for town step 3 (20 December 2026)". Each one says why, and how to undo it.

1. **Eight townsfolk, the same eight people every day.**
   - Their roles:
     - **A couple and two mates** (`PAIRS`): each pair walks together, stops to chat and has a bench.
     - **Three singles:** they window-shop and browse.
     - **One sitter:** an older local who spends most of the day in a camp chair outside Col's.
   - Their looks come from the drivers' own generator, `Kinds.look_of`. That means today's wardrobe, strangers' softer
     colours, and Male or Female only. Four are Male and four Female, and at least two are older.
   - Each walks as a driver of their kind does (`WalkStyle.of`, `Moving.speed_of`).
   - *Why:* the spec asks for "about eight", and the same faces make it a country town. The drivers' generator already
     gives everyone their own walk, speed, age and build.
   - *Undo:* `Townsfolk.HOW_MANY`, `ID_FROM`, `KINDS`, `PAIRS`, `SINGLES` and `SITTER`.
2. **They run on the clock, on each PC, and are never sent.**
   - Where each one is comes from the day and the shared clock alone.
   - The spec's "only PCs in town hear about them" becomes "nobody hears about them, and only PCs in town draw them".
   - *Why:* no network cost at all. It works the same for 1 to 10 players, for a friend joining midway, and for every old
     save. PCs agree to within a fraction of a cell.
   - *Undo:* the host sends packed positions, as `Highway` does for drivers. That's far more traffic, for no gain the
     players would see.
3. **What they do.**
   - **Stroll.** One in five turns back halfway, and about one in three stops for a look.
   - **Window-shop**, at a window of their own.
   - **Browse** inside an open shop of their own. Nobody goes into a shop before 9 or after 5.
   - **Chat** (the pairs), and **sit on their bench** (the pairs).
   - **Go up a side lane** for a while.
   - **From 5 pm they head off up the lanes,** and the street is empty by about 5:10. That's before the last cab
     reaches the stop (5:15).
   - *Undo:* `Townsfolk.LIKES` and `STAYS`.
4. **They keep out of everyone's way, but never block anyone.**
   - None of them ever stops in a doorway, on a display's front, on an arrival spot or by the cab.
   - Walking, they step to their left for each other and for us.
   - We walk through them, as we do strangers at the stop. They're "for life and look only".
   - *Undo:* `Townsfolk.PASSES` (0 turns stepping aside off) and `is_clear_to_stand`.
5. **Step 1's three still locals go.** The eight replace them, as step 1's review ruled. *Undo:* `TownFolk.LOCALS`, from
   git.
6. **Things on show** (the spec's three examples):
   - two strings of bunting across the street, one by Col's and one by Dot's;
   - a local in one of Col's camp chairs, on the south footpath;
   - a neon star on the barber's false front. It's lit the way the kookaburra is.
   - None of them can be bought or used, and nothing in town is scored.
   - Dot's pots out front were left out: on the north footpath they'd sit where pairs walk.
   - *Undo:* `Town.BUNTING_ACROSS`, `Town.ON_SHOW` and the facade's `"neon"`.
7. **Two closed fronts come back as street dressing, one at each end:**
   - a **BARBER** at `Rect2i(0, 8, 4, 8)`;
   - a **DRAPER** at `Rect2i(60, 8, 4, 8)`.
   - *Why:* the five shops leave only 2-tile gaps (the side lanes) and the two 4-tile ends. A building on the south side
     would stand between the camera and the street. Six letters is the most that fits 4 tiles at `TownGround.WORDS_LEAST`.
   - *Undo:* `Town.FACADES` back to `[]`.
8. **Bert's finds grow from 20 to 30** (Task 1's table).
   - None of the ten counts near a seat or seats anyone, so they add looks, not numbers.
   - Five are big and five small, which makes 14 big and 16 small in all. Three shelves and three floor spots stay fed.
   - *Recomputed:* 6 on show, plus 2 new every 3 days. All 30 are seen after 12 change days, about 36 game days or five
     evenings. That matches the spec's "Known limits".
   - *Undo:* `TownStock.FINDS`. Bought items stay in saves under their ids, so add rather than remove.
9. **Bert's ordinary pieces grow from 3 to 8, and they change on change days.**
   - When fewer than `CHANGES` finds go up, the oldest ordinary pieces swap for ones not on show, until `CHANGES` slots
     have changed.
   - A swap never counts as a new thing on the morning card.
   - *Why:* the outline gain "so his shelves vary once the finds are found". Today nothing changes at all once the finds
     are gone.
   - *Undo:* the ordinary swap in `TownTrade.morning`.
10. **Speed.**
    - Townsfolk add no host work and no network, and nothing at all while nobody's in town.
    - Headless speed tests bar a day's plans (Task 4) and a frame of eight on screen (Task 5).
    - A bench in a window times "five at the stop, five in town, host in town", and ten friends in town (Task 6). Five
      keepers, eight townsfolk and ten friends make 23 people, under `bench_people`'s 50.
    - The real stress test across PCs stays with the stress-test step.
    - The owner can raise `HOW_MANY` after the bench runs on the slowest PC, as the spec says.
11. **The town goes out to players with this step** (step 2's call 8).
    - Task 6 writes the changelog.
    - Publishing the release is asked of the owner, as every release is.
12. **Shopkeepers who remember orders were built in step 2.** Nothing in the spec is left over, so there's no task.
13. **Smaller calls:**
    - Townsfolk say nothing. Getting to know them is a non-goal.
    - They can walk through the cab for the second it drives off east past the east crossing.
    - A single's look-about and a pair's chat can rarely meet on the same spot of footpath.
    - *Undo:* each is local to Task 4.

## Global Constraints

Everything below applies to every task.

**Townsfolk** (spec, "Townsfolk"):
- "people walking, window shopping, going in and out of shops, chatting in pairs and sitting on benches. Each walks in
  their own way and at their own speed, pausing, turning back and wandering."
- "the town starts with about eight townsfolk and goes up as far as testing allows."
- "They're for life and look only. They don't buy out stock, block doors or need anything from you."
- "Where townsfolk are walking is not saved." Nothing about them is ever in `Session.state` or a change.
- They're figures as everyone is: `Person`, Male or Female only, from today's looks.

**Things on show and the street** (spec, "In town"):
- "Town things are on show around the street: a neon sign in the window of a shopfront you can't go into, bunting across
  the street, a local sitting in one of Col's camp chairs."
- Step 1 found windows can't be seen from the street under the verandahs, so neon goes on the false front, as the
  kookaburra does.
- Things on show are layout or street dressing only. F never picks them (`TownHands.pick` is unchanged), they're never
  for sale, and they count for nothing.

**Bert's** (spec, "The second-hand shop"):
- "Every find is road heritage from this stretch of Queensland, with one line about where it came from."
- "There's one of each for the whole crew. Once bought, it's gone for good." "It never runs dry."
- No real brands, and no words on finds.

**The same on every PC.** Every random draw comes from a `RandomNumberGenerator` seeded with `hash([...])` of ids and
the day, as `Moving` and `Kinds` do. Never `randf()` or `randi()` for anything that sets where a townsperson is.

**Saves.**
- `SAVE_FORMAT` stays 4. `state.town` keeps exactly its step-2 keys.
- A step-1 or step-2 save loads unchanged, and the new finds join its pool on the next change day.

**Words.**
- Every in-game word is pixel text, in Australian English. The exact copy is in each task.
- Nothing overflows at `UiSize.LEAST_ROOM` with names of `Looks.NAME_LETTERS` (16) letters.

**Looks.**
- Keep the One Dusk look: low-poly `Blocks` shapes in flat colours, drawn at low resolution and dithered by the renderer,
  as `TownThingsLook` draws steps 1 and 2.

**A stop nobody leaves plays exactly as before.**
- Existing tests are edited only where a task names the lines.
- New items have no looks or icons until Task 2. Until then `test_town_looks.gd`, `test_fryer_icons.gd` and
  `test_piles.gd` fail for their ids, so run them from Task 2.

**Speed.**
- Townsfolk cost nothing at the stop and nothing on the host's sim.
- In town, the speed tests in Tasks 4 and 5 hold.

**Tests.**
- Each task runs only the test files it touches.
- The whole suite (`timeout 3000 godot_console --headless --path . -s tests/run.gd -- res://tests 2700`) runs once, at
  the end of the step, after asking the owner.
- Each task ends by seeing it working in a game window at `--position 4640,90`, with pictures.

## Review Focus

1. **A friend who arrives mid-afternoon, joins midway, or whose clock is a little behind the host's.**
   - Expected: the same townsfolk in the same places. At the same clock they're exactly the same. Clocks a tenth of a
     second apart, as friends' usually are, put them at most about 0.25 cells apart.
   - A clock that jumps (joining, a pause, a late clock change) puts them down where they are at once, never gliding
     across the street.
   - Pinned in Task 4 (`test_the_same_on_every_pc`), Task 5 (`test_a_clock_jump_puts_them_down`) and Task 6
     (`test_two_pcs_see_the_same_townsfolk`).
2. **Doors, display fronts, the arrival spots and the cab.**
   - Expected, over 40 days of plans: no townsperson ever stops there.
   - None ever walks through a wall, post, gum, bench, chair or bunting pole.
   - Pinned in Task 4: `test_nobody_stands_in_anyones_way` and `test_nobody_walks_through_anything`.
3. **Ten friends in town.**
   - Expected: townsfolk step aside, nothing is sent for them, and a frame stays under the speed bar.
   - Pinned in Task 4 (`test_they_step_aside`), Task 5 (`test_townsfolk_step_quickly`) and Task 6
     (`test_nothing_is_sent_for_townsfolk`, and the bench).
4. **A step-1 or step-2 save.**
   - Expected: it loads with `state.town`'s keys unchanged.
   - The ten new finds join the pool on the next change day.
   - Once every find is found, ordinary pieces still change on change days.
   - Pinned in Task 1 (`test_ordinary_pieces_change_once_the_finds_are_gone`) and Task 6
     (`test_step_two_save_gets_the_new_finds`).
5. **Long words.**
   - BARBER and DRAPER fit 4 tiles at `TownGround.WORDS_LEAST`.
   - The longest new name ("Old crossing sign" or "Old traffic light") fits the buy card at the smallest window, with
     "Found by" and a 16-letter name.
   - The longest joined driver bubble still fits.
   - Pinned in Task 3 (`test_painted_names_fit`) and Task 2 (`test_card_fits_the_smallest_window` and
     `test_the_longest_joined_bubble_fits` both loop over `TownStock.ABOUT` and the finds, so they cover the new ones).

---

### Task 1: Bert's thirty finds, eight ordinary pieces, and shelves that keep changing

**Files:**
- Modify:
  - `rules/town_stock.gd` (`FINDS`, `ORDINARY`, `ABOUT`);
  - `rules/things.gd` (`ITEMS`, `BUILDS`, `FROM_TOWN`);
  - `rules/tops.gd` (`RIDERS`);
  - `sim/town_trade.gd` (`morning`).
- Test: `tests/test_town_stock.gd`, `tests/test_berts.gd`, `tests/test_town_trade.gd`.
- Edit existing:
  - `test_town_stock.gd:93`: `all.size()` is 52.
  - `test_twenty_finds_and_three_ordinary` is renamed and rewritten as `test_thirty_finds_and_eight_ordinary` (below).
  - `test_town_trade.gd`'s `test_fresh_shelves_leave_out_what_was_found`: its two expected lists become:
    - `["find_cream_can", "old_milk_crate", "old_enamel_jug", "old_kero_tin", "old_teapot", "old_hubcap"]`;
    - `["old_milk_crate", "old_enamel_jug", "old_kero_tin", "find_bowser", "old_teapot", "old_hubcap"]`.
  - Any `test_berts.gd` message that counts the big finds left says 14.

**Interfaces:**
- Consumes: step 2's `TownStock`, `TownTrade.fresh_shelves`, `_pick`, `ordinary_for`.
- Produces:
  - `TownStock.FINDS` grows to 30. The ten below are appended, in this order.
  - `TownStock.ORDINARY` grows to 8, appended in this order: `old_teapot`, `old_hubcap`, `old_cordial_bottle`,
    `old_fishing_reel`, `old_picture_frame`.
  - `TownStock.ALL` and `Things.FROM_TOWN` are 52 long, in the same order.
  - In `TownTrade.morning()` on a change day, after the finds:
    - if fewer than `TownStock.CHANGES` slots took a find, the slots holding an ordinary piece whose `since` isn't
      tomorrow, oldest `since` first, then lowest slot,
    - each take `ordinary_for(town.shown)`, with `since` set to tomorrow,
    - until `CHANGES` slots have changed in all.
    - The return value is still the finds put up, so the morning card never names a swap.

| Item id | Name | Price | Big | Size, foot | Line |
|---|---|---|---|---|---|
| `find_roo_sign` | Old roo sign | 55 | yes | 1×1, 0.7×0.12 | Stood on the range road till a log truck clipped it. |
| `find_hand_pump` | Hand pump | 65 | yes | 1×1, 0.5×0.5 | Pumped bore water for a farmhouse up the range. |
| `find_traffic_light` | Old traffic light | 90 | yes | 1×1, 0.4×0.4 | Hung over the only crossroads in town till '91. |
| `find_post_box` | Old post box | 75 | yes | 1×1, 0.5×0.5 | Stood at the crossroads, emptied every Tuesday. |
| `find_crossing_sign` | Old crossing sign | 60 | yes | 1×1, 0.8×0.12 | Warned the road of the cane train till the mill shut. |
| `find_lunch_tin` | Old lunch tin | 25 | no | 1×1, 0.3×0.2 | Went to the cane fields every day for forty years. |
| `find_fruit_crate` | Old fruit crate | 25 | no | 1×1, 0.5×0.34 | Carried pineapples down to the rail siding. |
| `find_suitcase` | Old suitcase | 35 | no | 1×1, 0.6×0.2 | Left on the platform at the old station. Nobody came back for it. |
| `find_tin_truck` | Tin toy truck | 30 | no | 1×1, 0.4×0.18 | Somebody's Christmas present in '62. Still has its tray. |
| `find_typewriter` | Old typewriter | 45 | no | 1×1, 0.44×0.36 | Typed the shire's letters for thirty years. |

| Item id | Name | Price | Foot | Line |
|---|---|---|---|---|
| `old_teapot` | Old teapot | 10 | 0.3×0.24 | Pours a bit sideways. |
| `old_hubcap` | Old hubcap | 15 | 0.4×0.12 | Rolled off something on the range road. |
| `old_cordial_bottle` | Cordial bottle | 10 | 0.14×0.14 | Green glass. Empty a long time. |
| `old_fishing_reel` | Old fishing reel | 15 | 0.2×0.12 | Caught a few in the creek, apparently. |
| `old_picture_frame` | Picture frame | 10 | 0.4×0.12 | The picture's long gone. |

- Every new item:
  - has `"stack": 1` and `"tags": ["Town"]` in `Things.ITEMS`;
  - has a build of the same id with `"in": "Town"`, `"cost": {}`, `"hits": 1`, `"size": Vector2i(1, 1)`, its foot, and
    `"item"`;
  - has its line as its build's `about`, as step 1's finds have.
- None has `counts_as`, `seats` or `lit`.
- The five small finds and the five ordinary pieces join `Tops.RIDERS`. The big ones set down freely at any angle, as
  step 2's do.
- **Why these:** each is road or district heritage from the hinterland between Brisbane and the Sunshine Coast. Cane
  trains crossed roads near Nambour until the mill shut.

- [ ] **Step 1: Write the failing tests**

```gdscript
# test_town_stock.gd
func test_thirty_finds_and_eight_ordinary(t):
	t.eq(TownStock.FINDS.size(), 30)
	t.eq(TownStock.FINDS.slice(20), ["find_roo_sign", "find_hand_pump", "find_traffic_light", "find_post_box",
		"find_crossing_sign", "find_lunch_tin", "find_fruit_crate", "find_suitcase", "find_tin_truck", "find_typewriter"])
	t.eq(TownStock.ORDINARY, ["old_milk_crate", "old_enamel_jug", "old_kero_tin", "old_teapot", "old_hubcap",
		"old_cordial_bottle", "old_fishing_reel", "old_picture_frame"])
	t.eq(TownStock.FINDS.filter(func(item): return TownStock.is_big(item)).size(), 14)
	for item in TownStock.FINDS.slice(20) + TownStock.ORDINARY.slice(3):
		t.ok(TownStock.ABOUT[item].line != "" and Things.BUILDS[item].about == TownStock.ABOUT[item].line, item)
		for field in ["counts_as", "seats", "lit"]:
			t.ok(not Things.BUILDS[item].has(field), "%s has no %s" % [item, field])
	t.eq(TownStock.a("find_hand_pump"), "a hand pump")
	t.eq(TownStock.a("old_hubcap"), "an old hubcap")
	t.eq(TownStock.price("find_traffic_light"), 90)
	t.eq(Things.FROM_TOWN, TownStock.ALL)

# test_berts.gd
func test_ordinary_pieces_change_once_the_finds_are_gone(t):  # Review Focus 4
	# Every find found. shown is ["old_milk_crate", "old_enamel_jug", "old_kero_tin", "old_teapot", "old_hubcap",
	# "old_cordial_bottle"], since [1, 1, 2, 2, 3, 3], and tomorrow is changes_on.
	# morning() gives [], and slots 0 and 1 now hold old_fishing_reel and old_picture_frame (in either order), with since
	# tomorrow. Slots 2 to 5 are unchanged. No two slots hold the same piece. The morning card has no "Bert's got" line.
	# On the next change day, slots 2 and 3 change.
	...

func test_a_change_day_with_one_find_left(t):
	# Every find found but find_lunch_tin, which isn't on show. shown is six ordinary pieces, with slot 0 the oldest and
	# slot 4 next.
	# morning() gives ["find_lunch_tin"]. It's on slot 0, and slot 4 has swapped to an ordinary piece not on show before.
	# TownWords.at_berts(those) is "Bert's got a new thing in.".
	...

func test_a_day_off_changes_nothing(t):
	# The same six ordinary pieces, and tomorrow isn't changes_on: shown and since are unchanged.
	...
```

- [ ] **Step 2: Run them to see them fail.** Run `test_town_stock.gd`, `test_berts.gd` and `test_town_trade.gd`.
  Expected: FAIL (20 finds, 3 ordinary, no swap).
- [ ] **Step 3: Implement** the fifteen items and builds, the riders, and the ordinary swap in `morning()`.
- [ ] **Step 4: Run** `test_town_stock.gd`, `test_berts.gd`, `test_town_trade.gd`, `test_town_words.gd`,
  `test_morning_card.gd` and `test_storing.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script that marks every find found and ends a day on a change day:
  - The morning card has no Bert's line.
  - In town, two of Bert's price tags show different prices from the day before. The new pieces aren't drawn until
    Task 2.
  - Take pictures.
- [ ] **Step 6: Commit** "Town: Bert gets ten more finds and five more ordinary pieces, and his shelves keep changing".

---

### Task 2: How the ten finds and five ordinary pieces look

**Files:**
- Modify:
  - `view/town/town_things_look.gd`;
  - `view/screen/icon_pictures.gd` (fifteen icons).
- Test: `tests/test_town_looks.gd`, `tests/test_fryer_icons.gd`, `tests/test_piles.gd`, `tests/test_buy_card.gd`,
  `tests/test_town_words.gd`.

**Interfaces:**
- Consumes: Task 1's items and builds.
- Produces: `TownThingsLook.make(item)` and `mesh(item)` draw all 52 town things. Every new one sits inside its foot, as
  `test_town_looks` checks for every town thing.

**The looks** (One Dusk: `Blocks` boxes, tubes, lumps and lofts in flat colours, front to −z, the middle of its cells at
0, 0). Colours are new constants in `TownThingsLook` unless they're from `Paint` or steps 1 and 2.
- **Old roo sign** (1.9 high):
  - a `Paint.STEEL` post, with a yellow diamond board `ROO_YELLOW := Color("e8b830")` 0.66 across on top, edged in
    `Color("2a2438")`;
  - a black roo leaping on it, painted in pixel rows as the kookaburra is;
  - the board tilted 6°, where the truck clipped it.
- **Hand pump** (1.0 high):
  - on a squat `Paint.TIMBER` stand, a cast-iron body (a tube) in `PUMP_GREEN := Color("3f6b4a")`;
  - a spout curving out front, and a long `Paint.IRON` handle angled up behind.
- **Old traffic light** (2.2 high):
  - a `Paint.STEEL` pole, with a dark housing `Color("2e2a2c")` 0.3×0.8×0.25 at the top;
  - three round lenses under little hoods: dull red `Color("8a3a32")`, amber `Color("a8862e")` and green
    `Color("3f7a4a")`;
  - never lit: `lit_mesh` and `light_of` give nothing for it.
- **Old post box** (1.15 high):
  - a pillar (a tube 0.4 across) in `PHONE_RED` with a domed loft cap;
  - a dark slot near the top, and a small cream `Paint.CHINA` plate below it with no words.
- **Old crossing sign** (1.8 high):
  - two white boards `Color("f4ecd8")` crossed in an X, each edged in `Color("c8402f")`, on a `Paint.STEEL` post;
  - no words.
- **Old lunch tin** (0.18 high): a `TIN` box with a domed lid, a wire handle on top and a dent on one side.
- **Old fruit crate** (0.3 high):
  - a crate of `Paint.TIMBER` slats with dark gaps;
  - a faded orange label `Color("e0a040")` on the end, with no words;
  - a pineapple top's spiky green tuft peeking out.
- **Old suitcase** (0.42 high): standing on end, in brown leather `Color("7a4a2e")`, with two pale straps
  `Color("d8c39a")`, a handle on top, and brass corners `Color("c99a3a")`.
- **Tin toy truck** (0.2 high): a red cab `Color("c8402f")` and a blue tray `CRATE`, on four black wheels.
- **Old typewriter** (0.22 high):
  - a black body `Color("2a2830")` with three sloping rows of tiny cream keys;
  - a roller across the top holding a white sheet.
- **Old teapot** (0.26 high): a round brown body `Color("6e4526")` (a lump), with a rod spout, a loop handle and a lid
  knob.
- **Old hubcap** (0.4 across): a `Paint.STEEL` disc with a raised middle, standing on its edge, leaning back 15° on a
  small block.
- **Cordial bottle** (0.32 high): green glass `Color("4f8a5a")`, a tube body with a narrow neck and a cork.
- **Old fishing reel** (0.16 high): a `Paint.STEEL` spool side-on, on a short foot, with a little crank handle.
- **Picture frame** (0.5 high): a gilt `Color("c99a3a")` frame 0.4 wide around a dark `Color("5c3524")` back, propped
  on a strut.
- **Icons** (11×11, only `IconPictures.COLORS` letters):
  - roo sign: a `y` diamond with a `k` roo;
  - hand pump: a `G` body with an `S` handle;
  - traffic light: a `k` box with `r`, `Y` and `g` dots on an `S` pole;
  - post box: an `r` pillar with a `k` slot;
  - crossing sign: a `w` X edged in `r`;
  - lunch tin: an `s` box with an `S` handle;
  - fruit crate: `b` slats with an `o` label and `g` leaves;
  - suitcase: `b` with `t` straps;
  - tin truck: an `r` cab, a `U` tray and `k` wheels;
  - typewriter: `k` with `w` keys;
  - teapot: `B` with a spout;
  - hubcap: an `s` disc with an `S` middle;
  - cordial bottle: `G` with a `b` cork;
  - fishing reel: an `S` spool with an `s` rim;
  - picture frame: a `Y` frame around `B`.

- [ ] **Step 1: Write the failing tests**

```gdscript
# test_town_looks.gd: its loops already go over TownStock.ALL, so the fifteen new ids fail until drawn.
func test_the_traffic_light_never_shines(t):
	t.eq([TownThingsLook.lit_mesh("find_traffic_light"), TownThingsLook.light_of("find_traffic_light")], [null, {}])
```

- `test_fryer_icons.gd`, `test_piles.gd` and `test_buy_card.gd`'s `test_card_fits_the_smallest_window` cover the
  fifteen through `Things.ITEMS` and `TownStock.ABOUT`. `test_town_words.gd`'s `test_the_longest_joined_bubble_fits`
  covers the ten new finds' "Who found …?" lines.

- [ ] **Step 2: Run them to see them fail.** Run `test_town_looks.gd`. Expected: FAIL for the fifteen new ids.
- [ ] **Step 3: Implement** the fifteen looks and icons.
- [ ] **Step 4: Run** `test_town_looks.gd`, `test_fryer_icons.gd`, `test_piles.gd`, `test_job_sheet.gd`,
  `test_buy_card.gd` and `test_town_words.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script:
  - Set each of the fifteen down at the stop, by day and at dusk.
  - In town, put the traffic light, the post box and the crossing sign on Bert's floor spots, and the typewriter and the
    suitcase on his shelves.
  - Open the buy card on the crossing sign with a 16-letter finder's name.
  - **Show the owner the pictures before the task counts as done.**
- [ ] **Step 6: Commit** "Town: ten more finds and five ordinary pieces, drawn in the One Dusk look".

---

### Task 3: The street dressed: two closed fronts, bunting across the road, and a camp chair on show

**Files:**
- Modify:
  - `rules/town.gd` (`FACADES`, `ON_SHOW`, `on_show`, `BUNTING_ACROSS`, `BUNTING_POLE_Y`, `BUNTING_POLE`,
    `bunting_poles`, `blocked`, `_make`);
  - `view/town/town_ground.gd` (`FRONTS[0]` and `FRONTS[60]`, the barber's neon, `across`, `ACROSS_SAG`,
    `ACROSS_FLAGS`);
  - `view/town/town_things_look.gd` (`flags` factored out of `_bunting`).
- Test: `tests/test_town_layout.gd`, `tests/test_town_looks.gd`, `tests/test_town_view.gd`.
- Edit existing:
  - `test_town_layout.gd`'s `test_the_street`: `street.facades` is `Town.FACADES`, with two fronts.
  - `test_five_shops_and_no_closed_fronts` is renamed `test_five_shops_and_two_closed_fronts`, and asserts the two
    facades below.
  - `test_painted_names_fit` also goes over each facade's `words`.

**Interfaces:**
- Consumes: `TownThingsLook` (`make`, `_bunting`'s `BUNTING`, `BUNTING_SAG`), `TownGround._front`, step 2's layout.
- Produces:
  - `Town.FACADES := [{"rect": Rect2i(0, 8, 4, 8), "words": "BARBER", "neon": "neon_star"}, {"rect": Rect2i(60, 8, 4, 8),
    "words": "DRAPER"}]`.
    - `street().facades` copies them, `_make` builds them with no door (as step 1 did), and `posts()` gives their
      verandahs' posts.
  - `Town.ON_SHOW := [{"what": "camp_chair", "cell": Vector2i(11, 25), "turn": 0}]`.
    - `_make` adds it after Dot's counter, with `"on_show": true`, so every earlier build keeps its id.
    - `static func Town.on_show(what: String) -> int` gives its build id, or -1.
  - **The bunting across the street:**
    - `Town.BUNTING_ACROSS: Array[float] := [12.5, 52.5]`, the x of each string. They're over Col's and Dot's verandahs,
      clear of the rank (x 31) and the benches (x 14 to 16, and 44 to 46).
    - `Town.BUNTING_POLE_Y := 25.85` (the back of the south footpath) and `Town.BUNTING_POLE := Vector2(0.08, 0.08)`.
    - `static func Town.bunting_poles() -> Array[Vector2]`.
    - `blocked()` adds each pole as a box, as it adds the sign's posts.
  - `static func TownThingsLook.flags(blocks: Blocks, from: Vector3, to: Vector3, sag: float, many: int) -> void`.
    - It draws a sagging line of `_rod` pieces, with `many` pennants in `BUNTING`'s colours in turn, both sides.
    - `_bunting` uses it, and `bunting`'s mesh keeps exactly the AABB it has before this task. Record it in the test
      first.
  - **The string itself:** `TownGround.ACROSS_SAG := 0.35`, `ACROSS_FLAGS := 24`, and `static func TownGround.across(x:
    float) -> Mesh`.
    - One string runs from the top front of the verandah's sign, at `(x, SIGN_TO - 0.05, Town.POST_Y + 0.08)`, to the
      top of a pole 2.95 high at `(x, Town.BUNTING_POLE_Y)`.
    - `across` gives the line and its pennants only. `show_street` adds one for each x, plus its pole: a `Paint.TIMBER`
      box of `Town.BUNTING_POLE`'s size.
  - **The barber's neon:**
    - `TownThingsLook.make(facade.neon)` stands on the middle of the facade's raised false front, facing the street.
    - Its `"Lit"` child shows only when `lamps > 0.1`, as `_glow` does. It has no light of its own.
  - `TownGround.FRONTS[0] := {"board": Color("f4ecd8"), "trim": Color("2c3f5a"), "words": Color("b8352c"), "iron":
    RED_IRON}` (the barber's).
  - `TownGround.FRONTS[60] := {"board": Color("d8c39a"), "trim": Color("6e4526"), "words": Color("4a3020"), "iron":
    IRON}` (the draper's).

- [ ] **Step 1: Write the failing tests**

```gdscript
# test_town_layout.gd
func test_five_shops_and_two_closed_fronts(t):
	t.eq(Town.SHOPS.keys(), ["lornas", "berts", "rays", "cols", "dots"])
	t.eq(Town.FACADES.map(func(one): return [one.rect, one.words]), [[Rect2i(0, 8, 4, 8), "BARBER"], [Rect2i(60, 8, 4, 8), "DRAPER"]])
	for facade in Town.FACADES:
		for key in Town.SHOPS:
			t.ok(not facade.rect.intersects(Town.SHOPS[key].rect), "%s clear of %s" % [facade.words, key])
		t.eq(Town.shop_at(Vector2(facade.rect.get_center())), "", "nobody goes in")
	t.eq(Town.street().facades.size(), 2)

func test_things_on_show_stand_clear(t):
	var chair := Town.on_show("camp_chair")
	t.ok(chair >= Town.FIRST_ID and Town.layout().builds[chair].get("on_show", false))
	t.eq(Town.on_show("pot_fern"), -1)
	# The chair and both bunting poles are on the south footpath, off the bitumen, and none is within 1.0 of a bench, a gum,
	# the TALLOWWOOD sign's posts or another of them. A player can't walk through a pole (as the sign's posts test does).
	...

func test_every_display_and_counter_can_be_walked_to(t):
	# Unchanged. It now runs with the facades, the chair and the poles in Town.blocked().
	...

func test_painted_names_fit(t):
	# As before for the five shops. Then for each facade: TownGround.sign_lines(words, 4.0) puts it all on the verandah
	# (["", words]), and words_dot is at least WORDS_LEAST.
	...

# test_town_looks.gd
func test_bunting_keeps_its_look(t):
	t.eq(TownThingsLook.mesh("bunting").get_aabb(), BUNTING_AABB)  # BUNTING_AABB: recorded from the mesh before the refactor

func test_bunting_across_clears_the_cab(t):
	for x in Town.BUNTING_ACROSS:
		var box := TownGround.across(x).get_aabb()
		t.ok(box.position.y > CabLook.HIGH + 0.5, "the lowest pennant over the road at %s: %s" % [x, box.position.y])
		t.ok(box.position.z <= Town.POST_Y + 0.1 and box.end.z >= Town.BUNTING_POLE_Y, "it spans the road")

# test_town_view.gd
func test_the_street_is_dressed(t):
	# In town at noon: TownGround has a front node for each facade rect, two `across` strings, and the barber's neon
	# star, with its Lit hidden. With lamps 1.0, Lit shows. Builds draws the camp chair at Town.on_show("camp_chair").
	...
```

- [ ] **Step 2: Run them to see them fail.** Run `test_town_layout.gd`, `test_town_looks.gd` and `test_town_view.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** the facades, the chair, the poles, `flags`, `across` and the barber's neon.
- [ ] **Step 4: Run** `test_town_layout.gd`, `test_town_looks.gd`, `test_town_view.gd`, `test_taxi_view.gd` (the cab
  still pulls in and drives off) and `test_buy_card.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script that sends me to town at 10 am:
  - Walk from one end of the street to the other.
  - Take pictures of the barber and the draper, both strings of bunting with the cab pulling in under one, and the
    empty camp chair (its sitter comes in Task 5).
  - Take the same pictures at dusk light: the barber's star glows.
  - **Show the owner the pictures before the task counts as done.**
- [ ] **Step 6: Commit** "Town: a barber and a draper at the ends of the street, bunting across it, and a camp chair out
  front".

---

### Task 4: The townsfolk's day

**Files:**
- Create: `rules/townsfolk.gd` (`class_name Townsfolk`), `tests/test_townsfolk.gd` (from `tests/helper.gd`).

**Interfaces:**
- Consumes:
  - `Town` (layout, `DOORS`, `SHOPS`, `FACADES`, `BENCHES`, `ARRIVES`, `blocked`, `on_show`, `front_cells`,
    `keeper_spot`, `is_open`, `shop_at`, `SHUTS`);
  - `Taxi.rank_box`, `Plot.seat`, `Plot.off_seat`, `Rest.SITS`;
  - `Kinds.look_of`, `Kinds.is_old`, `Kinds.weighted`, `Moving.speed_of`, `Moving.drift`, `Day.SECONDS_AN_HOUR`.
- Produces (all `static`, and pure: nothing reads `Session` or the state):
  - **Who they are:**
    - `const HOW_MANY := 8`.
    - `const ID_FROM: int`. Search up from 7_000_000 for the first base whose eight looks pass
      `test_eight_townsfolk_and_their_looks`, and record it with a comment saying so.
    - `const KINDS: Array[String] := ["local", "local", "local", "local", "local", "farmer", "farmer", "local"]`.
    - `const PAIRS := {0: 1, 2: 3}` (leader: follower), `const SINGLES: Array[int] := [4, 5, 6]`, `const SITTER := 7`.
    - `id_of(who: int) -> int` (`ID_FROM + who`), `kind_of(who: int) -> String`, `look_of(who: int) -> Dictionary`
      (`Kinds.look_of(id_of(who), kind_of(who))`).
    - `lead_of(who: int) -> int`: the pair's leader for a follower, else `who`.
    - `role_of(who: int) -> String`: `"pair"`, `"single"` or `"sitter"`.
  - **Where they walk** (the town's own cells):
    - `const NORTH_WALK := 17.25`, `const SOUTH_WALK := 24.4`.
    - `lane_of(who: int) -> float`: `-0.1 + 0.2 * who / 7.0`, added to a walk line so no two share one.
    - `const CROSSINGS: Array[float] := [2.5, 61.5]`: west of where the cab comes into sight (x 10), and by the draper.
    - `const SIDE_LANES: Array[float] := [17.0, 27.0, 39.0, 49.0]`: the middles of the 2-tile gaps between the shops.
    - `const LANE_TOP := 7.0`, `const AWAY_Y := 6.5`, `const BEHIND := 3.0`.
    - `away_spot(lane: int) -> Vector2`: `Vector2(SIDE_LANES[lane] - BEHIND, AWAY_Y)`, behind the building west of the
      lane.
    - `const WINDOW_Y := 16.5`.
    - `windows() -> Array[Vector2]`: one spot at `(x + 0.5, WINDOW_Y)` for every window cell along the fronts of
      `Town.SHOPS` and `Town.FACADES`. Window cells are the front's cells other than its two end cells and its door
      cell. Only spots where `is_clear_to_stand` holds are kept, in x order.
    - `windows_of(who: int) -> Array[Vector2]`: for single `k` (its index in `SINGLES`), every `windows()[i]` with
      `i % 3 == k`. Empty for anyone else.
    - `shops_of(who: int) -> Array[String]`: for single `k`, the keys of `Town.SHOPS` at indexes `i % 3 == k`.
    - `const BROWSE := {shop: {"at": Vector2, "facing": float}}`, one for each of the five shops. The builder picks
      each spot to pass `test_browse_spots_are_clear`, facing a display.
  - **Stopping:**
    - `const SIDE_BY := 0.45`, `CHAT_APART := 0.8`, `IN_FRONT := 0.72`, `PASSES := 0.6`, `CLEAR := 0.25`,
      `TURNS_BACK := 0.2`, `STOPS_TO_LOOK := 0.3`.
    - `is_clear_to_stand(at: Vector2) -> bool`. It's true unless any of these:
      - its cell is a door's cell outside, `(door, 16)` or `(door, 17)`, or inside, `(door, 15)`;
      - its cell is in any display's `Town.front_cells`;
      - it's within 0.8 of an `ARRIVES` spot;
      - it's within 1.0 of the rank box (`Taxi.rank_box().far_from(Town.to_sim(at))`), or of a keeper's spot.
    - `bench(i: int) -> int`: the bench build at `Town.BENCHES[i]`.
    - `seat_spot(build: int, place: int) -> Dictionary`: `{at, facing, high}`, as step 1's bench locals sat
      (`Plot.seat`, then `Rest.SITS[what]`).
  - **Durations and choices:**
    - `const LIKES := {"single": {"window": 4.0, "browse": 3.0, "stroll": 3.0, "away": 1.0}, "pair": {"stroll": 3.0,
      "chat": 3.0, "bench": 2.0, "away": 1.0}, "sitter": {"chair": 5.0, "stroll": 1.0}}`.
    - `const STAYS := {"window": Vector2(4, 12), "browse": Vector2(8, 20), "look": Vector2(1.5, 4), "turn_back":
      Vector2(1, 2.5), "chat": Vector2(8, 25), "bench": Vector2(20, 60), "chair": Vector2(60, 180), "away":
      Vector2(20, 90)}`, in real seconds. Legs are in hours, so seconds / `Day.SECONDS_AN_HOUR`.
    - `const FROM := 8.0`.
    - `speed_of(who: int, walked: float) -> float`: `Moving.speed_of(id, kind) * Moving.drift(id, walked)`, with walked
      the seconds since `FROM`.
  - **The plan:**
    - `line_y(who: int, at: Vector2) -> float`: `NORTH_WALK` for a spot with y under 21, else `SOUTH_WALK`, plus
      `lane_of(who)`.
    - `to_line(who: int, at: Vector2) -> Array[Vector2]`: from a stopping place out to its walk line, in order.
      - Inside a shop: `[at, (door + 0.5, 15.5), (door + 0.5, 16.5), (door + 0.5, line)]`.
      - Behind the shops (y under 8): `[at, (lane_x, LANE_TOP), (lane_x, line)]`, with lane_x `at.x + BEHIND`.
      - A seat (y over 25): `[at, its stand spot, (stand.x, line)]`. The stand spot is `Plot.off_seat(build, seat,
        IN_FRONT)`.
      - A window (y under 17): `[at, (at.x, line)]`.
      - Otherwise it's on the line already: `[at]`.
    - `way(who: int, from: Vector2, to: Vector2) -> Array[Vector2]`.
      - It's `to_line(from)`.
      - If the two are on different sides, it goes on along the line to the crossing x with the least
        `abs(from.x - c) + abs(c - to.x)`, and over the road.
      - Then `to_line(to)` reversed.
      - The same point twice in a row is dropped.
    - `day_of(who: int, day: int) -> Array[Dictionary]`: the legs of the day. A follower gets its leader's legs.
      - Each leg is `{"doing": "walk" | "stand" | "sit" | "away", "way": Array[Vector2], "starts": float, "ends":
        float, "facing": float, "high": float, "with": Dictionary}`.
      - Times are hours of the day.
      - `way` is `[at]` for anything but a walk.
      - `high` is -1.0 unless sitting.
      - `with` is the follower's `{at, facing, high}` on a pair's stand or sit leg, and `{}` otherwise.
    - `pose(who: int, legs: Array, hour: float) -> Dictionary`: `{"at": Vector2, "facing": float, "high": float,
      "is_away": bool, "is_walking": bool}`.
      - It finds the leg by binary search on `starts`.
      - On a walk, it's the point that fraction of the way along `way`, facing along that piece of it.
      - A follower walks `SIDE_BY` beside the leader, away from the road's middle (y 21). Going along the street that's
        `(0, ±SIDE_BY)`, and going across it or up a lane `(SIDE_BY, 0)`. Standing or sitting, it's at the leg's
        `with`.
    - `make_room(poses: Array, others: Array) -> Array[Vector2]`: each pose's `at`, moved aside.
      - Only a walking one moves.
      - For each other non-away pose, and each spot in `others`, within `PASSES`, it moves to its own left
        (`Vector2.from_angle(facing).rotated(-PI / 2.0)`) by `(PASSES - distance) / 2`. The moves add up, to at most
        `PASSES`.
      - A move is left out if it would put them in a cell `Town.blocked().is_taken`, or within `CLEAR` of one of its
        boxes.

**How `day_of` makes a day** (the tests don't fix the order of draws, so this is it):
```
luck seeded hash([id_of(lead), day, "day"]); role = role_of(lead)
at = away_spot(luck.randi() % 4); legs = [away from 0.0 until FROM + luck.randf_range(0.0, 0.5)]
loop while the last leg ends before 24.0:
    t = last leg's ends
    if t >= Town.SHUTS: walk to the away spot of the side lane nearest at.x (no walk if at is an away spot already),
        then away until 24.0; stop
    pick = Kinds.weighted(LIKES[role], luck.randf())
    if pick == "browse" and not Town.is_open(t): pick = "window"
    one walk leg along way(lead, at, place), at speed_of(lead, (t - FROM) * Day.SECONDS_AN_HOUR); a pair goes at the
        slower of its two speeds; a walk with no length is left out
    then:
    window: stand at a random spot of windows_of(lead), facing -PI / 2
    browse: stand at BROWSE[a random one of shops_of(lead)], then the walk back out to the door's line point
    stroll: to a random x from 4.0 to 60.0 on its side's line
        with TURNS_BACK: walk halfway, stand STAYS.turn_back facing back the way it came, walk back to where it began
        else with STOPS_TO_LOOK: stand STAYS.look at the end, facing towards y 21, turned by up to 60 degrees either way
    chat (pairs): stand where it is on the line, facing +x, with the follower CHAT_APART along x, facing -x. If either
        spot isn't is_clear_to_stand, move along x by 0.5 at a time, the way it was going, until both are.
    bench (pairs): pair 0 on bench(0), pair 2 on bench(1): leader at seat 0, follower at seat 1, sitting STAYS.bench
    chair (sitter): sit in Town.on_show("camp_chair") for STAYS.chair
    away: to a random side lane's away spot, away for STAYS.away
    every stay is luck.randf_range(STAYS[x].x, STAYS[x].y) seconds
```
Every stop that isn't a seat or away must pass `is_clear_to_stand`. A stroll's random x is moved along by 0.5 until its
stop is.

- [ ] **Step 1: Write the failing tests** (`test_townsfolk.gd`)

```gdscript
func test_eight_townsfolk_and_their_looks(t):
	t.eq(Townsfolk.HOW_MANY, 8)
	var looks := range(8).map(func(who): return Townsfolk.look_of(who))
	t.eq(looks.filter(func(look): return look.gender == "male").size(), 4)
	t.ok(range(8).filter(func(who): return Kinds.is_old(Townsfolk.id_of(who), Townsfolk.kind_of(who))).size() >= 2, "two or more older")
	for i in 8:
		t.ok(not looks[i] in looks.slice(i + 1), "nobody's twin")
		t.ok(not TownFolk.LOOKS.values().has(looks[i]), "nobody looks like a keeper")
	t.ok(Kinds.is_old(Townsfolk.id_of(Townsfolk.SITTER), Townsfolk.kind_of(Townsfolk.SITTER)), "the sitter's an older local")

func test_a_day_covers_the_clock(t):
	for day in range(1, 11):
		for who in 8:
			var legs := Townsfolk.day_of(who, day)
			t.eq([legs[0].doing, legs[0].starts, legs[-1].doing], ["away", 0.0, "away"], "day %d who %d" % [day, who])
			t.ok(legs[-1].ends >= 24.0)
			for i in legs.size() - 1:
				t.ok(legs[i].ends > legs[i].starts and is_equal_approx(legs[i].ends, legs[i + 1].starts), "%d %d leg %d" % [day, who, i])

func test_the_same_on_every_pc(t):  # Review Focus 1
	t.eq(Townsfolk.day_of(3, 5), Townsfolk.day_of(3, 5))
	t.ok(Townsfolk.day_of(3, 5) != Townsfolk.day_of(3, 6), "another day, another walk")
	# A clock one real second behind (1.0 / Day.SECONDS_AN_HOUR of an hour): for every who, at 10.0, 12.5 and 15.75, where
	# neither pose is away, the two ats are at most Moving.QUICKEST + 0.01 cells apart. Nobody jumps.
	...

func test_pairs_go_together(t):
	# Over days 1..5, every 5 real seconds from 9.0 to 17.0: when pose(0) is walking, pose(1) is within SIDE_BY + 0.01 of it.
	# When it's sitting, they're on seats 0 and 1 of bench(0). When it's chatting, they face each other CHAT_APART apart.
	# Away together.
	...

func test_everyone_does_everything(t):
	# Over days 1..10: each single stands at a window and in a shop; each pair chats and sits on its bench; the sitter sits
	# in Col's chair; at least one stroll turns back; everyone goes away up a lane at least once before 17.0.
	...

func test_shops_only_while_open(t):
	# Over days 1..20: every stand leg inside a shop (Town.shop_at != "") starts at or after Town.OPENS and before
	# Town.SHUTS.
	...

func test_the_street_empties_after_five(t):
	for day in range(1, 21):
		for who in 8:
			t.ok(Townsfolk.pose(who, Townsfolk.day_of(who, day), 17.25).is_away, "day %d who %d" % [day, who])

func test_nobody_stands_in_anyones_way(t):  # Review Focus 2
	# Over days 1..40, for every stand leg (and every with on a pair's): Townsfolk.is_clear_to_stand(at), checked here
	# against the doors, display fronts, ARRIVES and the rank box directly, not through is_clear_to_stand. No two singles'
	# windows_of and shops_of overlap.
	...

func test_nobody_walks_through_anything(t):  # Review Focus 2
	# Over days 1..40, for every who: along every walk leg's way, and the follower's side-by line, every 0.05 cells while
	# inside Rect2(Vector2.ZERO, Town.SIZE): the cell isn't Town.blocked().is_taken, each step to a new cell is is_open_any
	# from the last, and every box in Town.blocked().boxes is at least CLEAR away.
	...

func test_browse_spots_are_clear(t):
	for shop in Town.SHOPS:
		var spot: Vector2 = Townsfolk.BROWSE[shop].at
		t.eq(Town.shop_at(spot), shop)
		t.ok(Townsfolk.is_clear_to_stand(spot), shop)
		# and the straight line from (door + 0.5, 15.5) to it is clear, as test_nobody_walks_through_anything checks.

func test_away_is_out_of_sight(t):
	for lane in 4:
		var spot := Townsfolk.away_spot(lane)
		t.ok(spot.y < 8.0 and Town.shop_at(spot) == "", "behind the shops")
		# The building whose back it's behind is between it and the street: some shop or facade rect has
		# rect.position.x <= spot.x < rect.end.x.
		...

func test_they_step_aside(t):  # Review Focus 3
	var east := {"at": Vector2(10.0, 17.25), "facing": 0.0, "is_walking": true, "is_away": false, "high": -1.0}
	var west := {"at": Vector2(10.4, 17.25), "facing": PI, "is_walking": true, "is_away": false, "high": -1.0}
	var still := {"at": Vector2(20.0, 17.25), "facing": 0.0, "is_walking": false, "is_away": false, "high": -1.0}
	var moved := Townsfolk.make_room([east, west, still], [Vector2(20.3, 17.25)])
	t.ok(moved[0].y < 17.25 and moved[1].y > 17.25, "each keeps left")
	t.ok(moved[0].distance_to(moved[1]) > 0.4)
	t.eq(moved[2], still.at, "someone standing stays put")
	# Walking east at (40.5, 16.7), right by a wall, a move north would cross into Ray's: it's left out.
	...

func test_a_days_plans_are_quick(t):
	var began := Time.get_ticks_usec()
	for who in 8:
		Townsfolk.day_of(who, 9)
	var took := Time.get_ticks_usec() - began
	print("  eight days' plans took %d us" % took)
	t.ok(took < 40000, "under 40 ms for all eight, made one a frame on screen: %d us" % took)
	# And 200 frames of eight poses plus make_room with ten others: the fastest under 300 us.
	...
```

- [ ] **Step 2: Run them to see them fail.** Run `test_townsfolk.gd`. Expected: FAIL (no `Townsfolk`).
- [ ] **Step 3: Implement** `rules/townsfolk.gd`. Pick `ID_FROM` and the five `BROWSE` spots to pass the tests. Run
  `--import` once.
- [ ] **Step 4: Run** `test_townsfolk.gd` and `test_town_layout.gd`. Expected: PASS.
- [ ] **Step 5: In a game window,** with a try-out script that draws the town at 10 am:
  - Draw a dot for each townsperson's `pose`, moved on by the try-out's own clock at 1 game minute a second. Take
    pictures 5 seconds apart.
  - Draw every `way` of day 4 as lines on the town, and take a picture.
  - They aren't dressed until Task 5.
- [ ] **Step 6: Commit** "Town: what Tallowwood's eight townsfolk do all day, the same on every PC".

---

### Task 5: Townsfolk on the street

**Files:**
- Modify:
  - `view/town/town_folk.gd` (townsfolk replace the locals);
  - `view/main.gd` (`_step_town` passes the shared clock and my friends' spots).
- Test: `tests/test_town_view.gd`.
- Edit existing:
  - `test_town_view.gd:35`, the `town_folk_dressed` helper: wait until `keepers().size() == 5` and every townsperson
    whose pose isn't away is drawn.
  - `test_town_view.gd:283`: the locals line becomes `townsfolk().size() == Townsfolk.HOW_MANY - away`, where `away`
    counts those whose pose is away at that hour.

**Interfaces:**
- Consumes: `Townsfolk` (Task 4), `Town.on_show` (Task 3), `CabLook.view_now`, `WalkStyle.of`, `Folks.TURN_SPEED`.
- Produces:
  - `TownFolk.LOCALS` and the three `"town:local …"` looks are gone, and `locals()` with them.
  - `func TownFolk.townsfolk() -> Array`: the Persons drawn now.
  - `func TownFolk.drawn_at(who: int) -> Variant`: a Vector2, or null while they aren't drawn.
  - `const TownFolk.SMOOTH := 10.0`: how fast a drawn townsperson catches up with their pose, as
    `1 - exp(-SMOOTH * seconds)`.
  - `const TownFolk.SNAP := 2.0`: further than this from their pose, or just come into view, they're put there at once.
  - `func TownFolk.step(seconds: float, me: Vector2, now: float, may_make := true, others: Array = []) -> Array`.
    - `now` is `Pages.now`'s kind: `day * 24 + hour`. The hour is `fposmod(now, 24.0)` and the day `floori(now / 24.0)`.
    - `others` are my friends' drawn spots in town.
    - It still gives the keepers' hellos, as before.
  - **Every frame, while in town:**
    - **Plans:** one townsperson's `day_of` a frame, until all eight have today's. On a new day they're made again.
    - **Dressing:** each is dressed as a keeper is, sharing the one shape a frame, with
      `person.walk_style = WalkStyle.of(Townsfolk.id_of(who), Townsfolk.kind_of(who))`.
    - **Away:** someone whose pose is away is hidden.
    - **Placing:** the rest go through `make_room` with `others + [me]`, then each moves towards its spot by `SMOOTH`.
      - `SNAP` puts them there at once.
      - Facing turns towards the pose's at `Folks.TURN_SPEED`.
      - `person.sit(pose.high)` when that changes.
      - Then `person.stand_at(drawn, facing, seconds)`, so their walk comes from how far they moved, as everyone's does.
    - Someone with no plan or no shape yet isn't drawn.
  - In `Main._step_town`: `_town_folk.step(delta, folks.spot, CabLook.view_now(Session.state, _since_clock),
    may_make, others)`. `others` is the values of `folks.places()` for everyone but `Session.me`, whose spot goes in as
    `me`. The open-hours checks still read `Session.state.hour`.

- [ ] **Step 1: Write the failing tests** (`test_town_view.gd`)

```gdscript
func test_townsfolk_walk_the_street(t):
	await open_main()
	land.state.hour = 10.0
	await to_town()
	await town_folk_dressed()
	var legs := range(8).map(func(who): return Townsfolk.day_of(who, land.state.day))
	for who in 8:
		var pose := Townsfolk.pose(who, legs[who], land.state.hour)
		t.eq(main._town_folk.drawn_at(who) == null, pose.is_away, "who %d" % who)
		if not pose.is_away:
			t.ok(main._town_folk.drawn_at(who).distance_to(pose.at) < Townsfolk.PASSES + 0.1, "who %d where they should be" % who)
	# Ten real seconds on (land.state.hour += 10 / 60, a frame at a time): someone who was walking has moved, and their
	# Person's walking (its steps() went up).
	...

func test_the_sitter_sits_in_cols_chair(t):
	# A day and hour where pose(SITTER) is sitting: the sitter's Person is seated, at Townsfolk.seat_spot(chair, 0).at.
	...

func test_a_clock_jump_puts_them_down(t):  # Review Focus 1
	# In town and dressed at 10.0, then hour 10.5 in one go: next frame, every drawn townsperson is within 0.05 of
	# make_room's spot for them, not part way there.
	...

func test_no_townsfolk_at_the_stop(t):
	# Back home: townsfolk() is empty, and TownFolk.step does nothing while hidden (no plans are made).
	...

func test_townsfolk_step_quickly(t):  # Review Focus 3
	# In town at 11.0, all eight dressed and planned, with ten friends' spots on the north footpath. Over 60 frames after
	# 10 to warm up, TownFolk.step's time is measured alone.
	print("  townsfolk step took %d us at its quickest, %d us at its slowest" % [quickest, slowest])
	t.ok(quickest < 1500, "under 1.5 ms: %d us" % quickest)
```

- [ ] **Step 2: Run them to see them fail.** Run `test_town_view.gd`. Expected: FAIL.
- [ ] **Step 3: Implement** the townsfolk in `TownFolk`, and the clock and spots from `Main`.
- [ ] **Step 4: Run** `test_town_view.gd`, `test_townsfolk.gd`, `test_taxi_view.gd` and `test_buy_card.gd`. Expected:
  PASS.
- [ ] **Step 5: In a game window,** with a try-out script that sends me to town at 9:30:
  - Stand still for two minutes and watch. Someone window-shops, someone goes into a shop and comes out, the couple chat
    and sit, the sitter sits in Col's chair, and someone goes up a lane and is out of sight before they vanish.
  - Walk into a shop where a single is browsing.
  - Walk into the path of a walker: they step to their left.
  - At 4:55 pm, watch the street empty.
  - Take pictures, and a short run of frames, of each.
  - **Show the owner the pictures before the task counts as done.**
- [ ] **Step 6: Commit** "Town: eight townsfolk walk Tallowwood's street, window-shop, chat and sit, and head home at five".

---

### Task 6: Ten friends, old saves, the speed bench, and the record

**Files:**
- Test: `tests/test_town_together.gd` (sessions via `playing_together.gd`).
- Create: `tests/bench_town.gd` and `tests/bench_town_body.gd`, after `bench_people.gd` and `bench_people_body.gd`.
  They're not in the suite, as `bench_people` isn't.
- Modify:
  - `CHANGELOG.md` (under `## Next version`);
  - `docs/superpowers/specs/2026-12-16-town-design.md` (a new section, "Calls made for town step 3 (20 December
    2026)");
  - `docs/game-plan.md` (the playtest checklist gains a line).

**Interfaces:**
- Consumes: everything above.

- [ ] **Step 1: Write the tests**

```gdscript
func test_two_pcs_see_the_same_townsfolk(t):  # Review Focus 1, across PCs
	# Host SAM in town at 15.0 (as test_two_pcs_see_the_same_town gets there). JO joins at the stop, then rides in.
	# When a clock change reaches JO, take its hour. For every who, Townsfolk.pose(who, day_of(who, jo.state.day), hour)
	# equals the host's pose from its own state.day at that same hour, exactly. Task 4's test bounds what a second of
	# clock skew adds to that.
	...

func test_nothing_is_sent_for_townsfolk(t):  # Review Focus 3
	# The same two in town for 30 game seconds. var_to_str of every change and message the host sends has no
	# Townsfolk.id_of(i) and no "townsfolk", and each state.town still has exactly the keys shown, since, found,
	# changes_on, trips, told and remembers.
	...

func test_step_two_save_gets_the_new_finds(t):  # Review Focus 4
	# A state.town as step 2 saved it: every one of the first 20 finds found, shown six ordinary pieces from the first
	# three, since [1, 1, 1, 1, 1, 1], changes_on 4. It loads as the host's save:
	# - state.town's keys are unchanged, and shown is unchanged;
	# - on the change day, two of the ten new finds go up, one big one on a floor spot if any floor slot changes;
	# - the morning card says "Bert's got 2 new things in.".
	...

# test_step_one_save_loads and test_ten_in_town are unchanged, and run here as they are.
```

- [ ] **Step 2: Run them.** Run `test_town_together.gd`. Expected: PASS. If any fails, find out why, fix the owning
  task's code, and run that task's tests again.
- [ ] **Step 3: Write the bench.**
  - `bench_town` hosts one land, with five players at the stop and 20 strangers stepped by the host, as `bench_people`
    steps them.
  - It draws the town as the host's screen does: `TownGround.show_street`, `Houses` and `Builds` showing
    `Town.layout()`, and `TownFolk` with five friends' Persons walking the footpaths.
  - Each frame it steps both. For 60 seconds it prints:
    - the slowest 1 in 100 frames, and the slowest;
    - `TownFolk.step`'s average and slowest;
    - the host's stepping;
    - draw calls.
  - It does that once more with ten friends in town and none at the stop.
  - Run it: `timeout 500 godot --path . -s tests/bench_town.gd --position 4640,90`.
  - Expected on this PC: the slowest 1 in 100 frames is under 16.7 ms, and `TownFolk.step` averages under 1 ms. Report
    the numbers to the owner. The stress test proper checks them on the weakest PC.
- [ ] **Step 4: Write the record.**
  - **CHANGELOG** (the owner's voice, Australian English):
    - "Tallowwood's main street has its own people now. They stroll, window-shop, pop into the shops, stop for a chat,
      sit on the benches, and head home as the shops shut."
    - "There's bunting across the street, a local in one of Col's camp chairs, and a barber's and a draper's at either
      end."
    - "Bert has ten more finds, thirty in all, and more ordinary pieces that keep changing once the finds are gone."
  - **game-plan.md**, under the town playtest lines: "Town step 3 (20 December 2026): does the street feel lived in,
    or do the townsfolk look like they're on a loop?"
  - **The spec's new section:**
    - this plan's thirteen calls for the owner, each with its undo;
    - that "only PCs in town hear about them" became "nobody hears, only PCs in town draw them";
    - that Dot's pots out front were left out, and why;
    - the bench's numbers;
    - for the owner: whether to raise `HOW_MANY` after the bench runs on the slowest PC;
    - for the owner: the Queensland place-names register check for "Tallowwood" is still open, and the spec puts it
      before any release.
- [ ] **Step 5: In two game windows** (the host, plus a joiner, both at `--position 4640,90`, one after the other):
  - The host is in town at 2 pm. The joiner joins at the stop and rides in.
  - Take pictures from both screens at the same moment: the townsfolk stand in the same places.
- [ ] **Step 6: Ask the owner before running the whole suite.** On their yes, run
  `timeout 3000 godot_console --headless --path . -s tests/run.gd -- res://tests 2700`. Expected: PASS. Report anything
  else that fails with its output.
- [ ] **Step 7: Commit** "Town step 3: tested with friends and old saves, timed, and written down".
- [ ] **Step 8: The release.** The whole town goes out with this step. After the merge into local main, ask the owner
  whether to publish the release and push. Do neither without their yes.

---

## Self-review notes

- **Spec coverage:**
  - Townsfolk: about eight, walking, window-shopping, in and out of shops, chatting in pairs, on benches, each with
    their own walk and speed, pausing, turning back and wandering (Tasks 4 and 5).
  - Only there while someone's in town, never saved (Tasks 4 to 6).
  - "Goes up as far as testing allows": `HOW_MANY` and the bench (Task 6).
  - Things on show: the neon on a front you can't go into, bunting across the street, and a local in Col's camp chair
    (Tasks 3 and 5).
  - Bert's to 30 (Tasks 1 and 2).
  - Step 3's outline gains: closed fronts as street dressing (Task 3), more ordinary pieces that vary (Tasks 1 and 2).
  - Step 1's outline: "five at the stop, five in town" (Task 6's bench). Keepers who remember: built in step 2 (call 12).
  - Release with step 3 (call 11, Task 6).
- **Not built:** the spec's held-back ideas. Townsfolk who talk or know you are a non-goal. Dot's pots out front were
  left out (call 6).
- **Drop first if over time:** the barber's neon; then the draper (one closed front meets "one or two"); then turning
  back on strolls.

### The project's six checks, applied to this plan

- **Out of scope:**
  - Everything here is in the spec's step 3 or its outline gains.
  - The biggest part is the fifteen looks (Task 2), the same kind of work as step 2's Tasks 3 and 4.
  - The townsfolk are one pure rules file and a view change. There's no new network path, save field or host system.
- **Unbalanced** (recomputed):
  - The ten new finds and five ordinary pieces count for nothing near a seat, seat nobody, and are never lit, so
    `Rest` sees no change.
  - Prices run from $25 to $90, inside step 1 and 2's range ($25 to $150).
  - The pool's 14 big and 16 small keep both kinds of slot fed: three floor spots need big finds, and three shelves
    small ones.
  - All 30 are seen after 36 game days, against the spec's "roughly 36". The ordinary swap only adds looks.
  - Things on show and townsfolk change no numbers.
- **A bad idea?**
  - Townsfolk are for looking at. They never block, buy, or need anything, so nobody's held up.
  - A friend left at the stop loses nothing.
  - The street empties at five, so it never tempts anyone to stay past the last cab.
  - The risk is that eight people on a nine-minute loop read as a loop. The plan for each day is new, the playtest line
    asks, and `HOW_MANY` can grow.
- **Too close to another game:**
  - Stardew Valley's villagers keep daily schedules and talk to you.
  - Animal Crossing's villagers wander their town and know you.
  - Ours are nameless, silent locals in a Queensland country street. They're there for the feel of the place, while
    the people who know you are the keepers and the truckers. Shared genre idea only.
- **Costly in multiplayer:**
  - Nothing is sent, so it's the same for 1 to 10 players, whoever's on.
  - Joining midway and old saves need nothing: the day and the clock are already shared.
  - Ten friends in town make 23 figures on screen, which Task 6's bench times.
  - At the same clock, PCs agree exactly, tested across two sessions. A second of clock skew moves nobody further than
    their walking speed.
- **Broken?** Every task has tests, a game-window check with pictures, and the owner shown pictures where it's about
  looks. The full suite runs once at the end, on the owner's yes.
