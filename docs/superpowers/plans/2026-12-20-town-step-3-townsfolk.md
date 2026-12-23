# Tallowwood, the town, step 3: townsfolk and a lived-in street. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tallowwood's main street comes to life. Eight townsfolk walk it, each in their own way and at their own speed.
They window-shop, pop into the open shops, stop for a look, chat in pairs, sit on the benches, go off up the side lanes,
and are all home by the time the shops shut. Things are on show around the street: bunting strung across it, a local in
one of Col's camp chairs, and a neon star on a barber's front. Two closed shopfronts come back as street dressing. Bert's
finds grow from 20 to 30, and his ordinary pieces from 3 to 8, so his shelves keep changing once the finds are gone.

**Refreshed on 23 December 2026** against local main bf06daf. What changed since the plan was written, and what it means here:

| Since the plan | What it changes |
|---|---|
| Steps 1 and 2 have been in every release since v0.7.0. | The town is already out. The "release gates" are open questions for the owner, and block neither the merge nor this step (call 11). |
| Wal's cab was rewritten (`cab_drive.gd`). In town it now drives the whole street: it comes into sight with its middle at x -3.7 and its tail at x -5.2 (measured), and leaves past the east end. | The one crossing at x 2.5 was right in its path. It moves out of town, to x -7.0 (call 13). |
| The cab home waits at any hour, and being out at 3 am is a scene (`sim/finding.gd`). | People can be in town after five now, so the barber's star is seen glowing (call 6). Nobody but the keepers is on the street then. Bert's walk to whoever's found goes by `Town.blocked()`, so the chair and the poles are allowed for. |
| `TownFolk.step` takes `Session.state.hour`; `Main` keeps `_since_clock` for the cabs. | Task 6 is as written. On a friend's PC that clock can step back a fraction when the host's change arrives, so the townsfolk's holds still until it catches up (Task 6). |
| Clothes, shoes and hair were added. | `Kinds.look_of` hands them out already. `ID_FROM` is searched for against today's wardrobe. |
| Strangers and staff have last names, and a list at the bottom left says who's here. | Neither covers townsfolk: they're nameless and silent, and the list is of players and staff. No change. |
| Only discovered goods can be sold, and builds open in Research. | Town things are never sold at the stop and are in no node, as steps 1 and 2 left them. No change. |
| The owner said "no testing" (21 December), and no full suite runs (20 December). | See "Checks" under Global Constraints: throwaway check scripts, not test files. |

**Architecture:**
- **Townsfolk run on the clock, on each PC.** Nothing about them is sent or saved, and the host does no work for them.
  `Townsfolk` (rules) turns a person and a day into legs (walk, stand, sit or away), seeded by the person and the day.
  `Townsfolk.pose` gives where each one is at any hour, and the view draws them exactly there from the shared clock
  (`CabLook.view_now`), so at the same clock every PC draws the same street. Joiners and old saves need nothing new.
- **They walk a fixed street plan, not a path search:** walk lines along both footpaths, one crossing just out of town to
  the west, where no cab is ever in sight, and the four side lanes. Windows, browse spots in each shop, the benches and Col's chair are
  places to stop. A day's plan is a few hundred legs of arithmetic; drawing one is a binary search and a lerp.
- **Their looks and walks are the drivers'.** `Kinds.look_of`, `WalkStyle.of`, `Moving.speed_of` and `Moving.drift`
  work from an id, so every PC agrees on them.
- **The street stays fixed data:** `Town.FACADES` (two closed fronts at the ends), `Town.ON_SHOW` (a camp chair) and
  `Town.BUNTING_ACROSS` (two strings of flags over the road).
- **Bert's is still `state.town`, with no new fields.** The ten new finds join the pool by being in `TownStock.FINDS`.
  On a change day, ordinary pieces swap for ones not on show whenever fewer than `CHANGES` finds go up, and one on a shelf
  swaps whenever no shelf has changed.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Checked with throwaway scripts (see Checks).

**Spec:** `docs/superpowers/specs/2026-12-16-town-design.md`. Read all of it, especially:
- "In town" (things on show), "The second-hand shop" and "Townsfolk";
- "Ten friends, one world" and "Known limits";
- the dated sections at the end: step 1's calls, "Calls made for town step 2 (20 December 2026)" and its "Step 3's
  outline gains".

Step 1's plan (`docs/superpowers/plans/2026-12-19-town-step-1-taxi-and-finds.md`, "Later steps") outlines this step.
Step 2's plan (`docs/superpowers/plans/2026-12-20-town-step-2-shops-in-person.md`) sets the conventions this plan follows.

**Builds on:** local main at bf06daf (23 December 2026), which has town steps 1 and 2.

**Where to work:**
- The worktree `D:\Projects\Plan Ahead\.claude\worktrees\mine-music-274128`, branch `claude/town-step-3-b54fe2`. Never
  push. Never use bare `git stash`.
- Paths below are relative to the worktree's `game/` folder, but for `docs/` and `website/`, which are at its root.
- `game/override.cfg` is already there and git-excluded: its own user folder, no file log, `no_focus`, and the Dummy audio
  driver, so every run is silent. Keep it, and never commit it.
- Every Godot run goes under `timeout`. After adding a `class_name`, and to check that everything parses, run
  `timeout 300 godot_console --headless --path . --import`.
- Game windows go on the side monitor, under a bounded timeout:
  `timeout 500 godot --path . --position 4640,90 -s <try-out script>`. Try-out and check scripts and pictures go in the
  scratchpad, never in git. Reference photos never go in git. Stop only the Godot processes you started, by their id.
- Commit the `.gd.uid` file Godot makes beside each new script.

## Calls made for the owner

The owner said "go with your calls". These come from the spec's open points, this plan and the review rulings. Task 7
copies them into the spec as "Calls made for town step 3 (23 December 2026)". Each one says why, and how to undo it.

1. **Eight townsfolk, the same eight people every day.**
   - **A couple and two mates** (`PAIRS`) walk together, chat and sit on a bench; which pair has which bench changes by
     day. **Three singles** window-shop and browse, at windows and shops dealt out afresh each day. **One sitter**, an
     older local, spends most of every dry day in a camp chair outside Col's.
   - Looks come from the drivers' generator, `Kinds.look_of`: today's wardrobe, strangers' softer colours, Male or
     Female only. Four are Male and four Female, and at least two are older. Each walks as a driver of their kind does.
   - Their ids are negative, so they can never be a driver's or a crew's (those all count up from 1).
   - *Why:* the spec asks for "about eight", and the same faces make it a country town. Dealing the stops out by day
     keeps them from reading as a loop.
   - *Undo:* `Townsfolk.HOW_MANY`, `ID_FROM`, `KINDS`, `PAIRS`, `SINGLES`, `SITTER`, and the day in `windows_of`,
     `shops_of` and `bench_of`.
2. **They run on the clock, on each PC, and are never sent.**
   - Where each one is comes from the day, its weather and the shared clock alone, and the view draws them exactly at their pose.
     The spec's "only PCs in town hear about them" becomes "nobody hears about them, and only PCs in town draw them".
   - *Why:* no network cost, the same for 1 to 10 players, joiners and old saves. At the same clock PCs agree exactly;
     a clock a tenth of a second behind puts someone at most about 0.26 cells back.
   - *Undo:* the host sends packed positions, as `Highway` does for drivers: far more traffic, for no gain anyone sees.
3. **What they do.**
   - **Stroll**, about one stroll in three ending with a stop for a look. Nobody turns back halfway (the review dropped
     it). **Window-shop** and **browse** at the windows and open shops dealt them that day; nobody goes into a shop
     before 9 or after 5. **Chat** and **sit on a bench** (the pairs). **Go up a side lane** and stand about out the back of a
     shop for a while. They're really there: from the street the shop hides them, and whoever walks round or turns the view
     finds them.
   - **When it rains, they come in out of it** (Task 8).
   - **They're all home by 5.** Nobody starts a stop they can't finish and still walk home by 5 at their own slowest pace,
     and a stop that would run past that is cut short. The longest walk home, from the east end of the south footpath round
     by the crossing, is about 112 cells: about 1.0 to 1.3 game hours, by who's walking. So the street thins from about
     four, the south side first (nobody's on it most days by half past), and it's empty at 5. Singles are never on the south
     side, as none of their stops is there. From 3, a pair on the north side who'd pick the bench have a chat instead: the
     long way round mostly wouldn't fit, and that would end their day early.
   - *Why:* the spec's "head home as the shops shut", kept honest at 60 real seconds a game hour.
   - *Undo:* `Townsfolk.LIKES`, `STAYS` and `least_speed_of`.
4. **They keep to their own paths, and we walk through them.**
   - None ever stops in a doorway, on a display's front, on an arrival spot or by the cab. They never step aside: we
     walk through them, as we do drivers at the stop. They're "for life and look only".
   - *Why* (the review's ruling): stepping aside was only for looks, made two PCs draw them in different places, and
     could push someone into a shop wall or a gum.
   - *Undo:* add stepping aside back in the view later, with its own wall checks. `is_clear_to_stand` stays.
5. **Step 1's three still locals go.** The eight replace them, as step 1's review ruled. *Undo:* `TownFolk.LOCALS`, from
   git.
6. **Things on show** (the spec's three examples): two strings of bunting across the street, by Col's and by Dot's; a
   local in one of Col's camp chairs on the south footpath; a neon star on the barber's false front, lit the way the
   kookaburra is.
   - None can be bought or used, and nothing in town is scored. Dot's pots out front were left out: on the north
     footpath they'd sit where pairs walk.
   - The lamps pass 0.1 at about 5:02 pm, after the townsfolk are home. Since Wal's cab waits at any hour, whoever stays on
     in town sees the star glow over an empty street; in a storm it glows with townsfolk about. Shop hours stay as they are.
   - *Undo:* `Town.BUNTING_ACROSS`, `Town.ON_SHOW` and the facade's `"neon"`.
7. **Two closed fronts come back as street dressing:** a **BARBER** at `Rect2i(0, 8, 4, 8)` and a **DRAPER** at
   `Rect2i(60, 8, 4, 8)`.
   - *Why:* the five shops leave only 2-tile gaps (the side lanes) and the two 4-tile ends. A building on the south side
     would stand between the camera and the street. Six letters is the most that fits 4 tiles at `TownGround.WORDS_LEAST`.
   - *Undo:* `Town.FACADES` back to `[]`.
8. **Bert's finds grow from 20 to 30** (Task 1's table).
   - None of the ten counts near a seat or seats anyone, so they add looks, not numbers. Five are big and five small:
     14 big and 16 small in all, so three shelves and three floor spots stay fed.
   - *Recomputed:* 6 on show, plus 2 new every 3 days. All 30 are seen after 12 change days, about 36 game days,
     matching the spec's "Known limits". That's for a crew who buy most of
     what they see. A find taken down unbought goes back in the pool, so a crew who only look see them all in 50 to 120 days
     (worked out over 400 games at each rate). About seven game days are an evening. All thirty cost $1,695.
   - *Undo:* `TownStock.FINDS`. Bought items stay in saves under their ids, so add rather than remove.
9. **Bert's ordinary pieces grow from 3 to 8, and they change on change days.**
   - Counting only the finds put up that morning: when fewer than `CHANGES` go up, the oldest ordinary pieces swap for
     ones not on show, until `CHANGES` slots have changed. If no shelf has changed by then, the oldest ordinary piece on a
     shelf swaps too, even if it's the third change. A swap never counts as a new thing on the morning card.
   - *Why:* the outline gain "so his shelves vary once the finds are found". Today nothing changes once they're gone. The
     shelf's own swap is for a crew who've bought every small find while big ones are left: two big finds a change day go
     up on the floor spots, and the three shelves would sit still.
   - *Undo:* the ordinary swap in `TownTrade.morning`.
10. **Speed.**
    - No host work, no network, and nothing at all while nobody's in town.
    - The check scripts bar each person's day under 2 ms (Task 5), and `TownFolk.step`'s mean and worst frame with eight on
      screen (Task 6). `windows()` is worked out once and kept.
    - Task 7 times ten friends in town on this PC and reports the numbers. Five keepers, eight townsfolk and ten friends make
      23 people, under `bench_people`'s 50. The owner can raise `HOW_MANY` after a look on the slowest PC, as the spec says.
      *(Changed on 23 December: the plan's own bench files were cut, to keep to "no testing".)*
11. **This step goes out with the next release the owner asks for,** like anything else on main. The town itself has been out
    since v0.7.0. Still open for the owner, and holding nothing up here: the Queensland place-names check for "Tallowwood"; a
    speed check on the slowest PC; and a playtest with friends, one joining midway, to answer Task 7's game-plan question.
12. **Shopkeepers who remember orders were built in step 2.** Nothing in the spec is left over, so there's no task.
13. **Smaller calls:**
    - Townsfolk say nothing. Getting to know them is a non-goal.
    - **One crossing, just out of town to the west** (x -7.0). Wal's cab drives the whole street now, so anyone crossing
      between the ends could be drawn walking through it. It comes into sight with its tail at x -5.2, so they walk out past the end of the footpath, over, and back. No tree or bush grows
      beside the road there. Players still can't leave town: the edge only stops them. The cost is long walks to and from the
      south side (call 3). *Undo:* `CROSSINGS`, with a wait at the kerb while a cab is near.
    - A pair's follower walks a fixed `FOLLOWS` off the leader: west of them and a little north, wherever they're going. From
      the town's first view that's to the left, so neither hides the other, and under a verandah both heads show. A quarter
      turn round, one partly hides the other. Stopped, they're beside each other, the follower to the west.
    - On the north footpath, chats and looks stand at the kerb, y 17.8 (`NORTH_STOPS`), between the verandahs' posts. Heads
      show in full, and walkers go by behind. Someone still goes through a person who's stopped about 0.9 times a day (5.1
      when they stopped on the walking line). *Undo:* `line_y` for both.
    - A single's look-about and a pair's chat can now and then meet on the same spot of footpath: about once in two or three days.
    - *Undo:* each is local to Tasks 4 and 5.

## Global Constraints

Everything below applies to every task.

**Townsfolk** (spec, "Townsfolk"):
- "people walking, window shopping, going in and out of shops, chatting in pairs and sitting on benches. Each walks in
  their own way and at their own speed, pausing, turning back and wandering." Turning back is left out (call 3).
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
the day, as `Moving` and `Kinds` do. Never `randf()` or `randi()` for anything that sets where a townsperson is. The view
draws each townsperson at their pose, never nudged by anything local.

**Saves, words and looks.**
- `SAVE_FORMAT` stays 4. `state.town` keeps exactly its step-2 keys. A step-1 or step-2 save loads unchanged, and the
  new finds join its pool on the next change day.
- Every in-game word is pixel text, in Australian English, with the exact copy in each task. Nothing overflows at
  `UiSize.LEAST_ROOM` with names of `Looks.NAME_LETTERS` (16) letters.
- Keep the One Dusk look: low-poly `Blocks` shapes in flat colours, drawn at low resolution and dithered by the renderer,
  as `TownThingsLook` draws steps 1 and 2.

**A stop nobody leaves plays exactly as before.**
- New items have no looks or icons until Task 2, so Tasks 1 and 2 are built and reviewed together.

**Speed.** Townsfolk cost nothing at the stop and nothing on the host's sim. In town, Tasks 5 and 6's speed checks hold.

**Checks** (this replaces every test step below).
- The owner said "no testing" for now. Write no new test files, and run neither the suite nor any test file.
- **Where a task shows test code, read it as what must be true.** Tasks 4 to 7's facts are proved by one throwaway check
  script in the scratchpad's `town3` folder (`check_<task>.gd`, `extends SceneTree`), which prints each fact with PASS or FAIL
  and its numbers. The rest are proved by the import check and by looking.
- An existing test whose expectation a task makes wrong has that expectation corrected, unrun, so it's right when tests are
  run again. The tasks name them; correct only those and any other you know your change breaks. Say in the report that they
  weren't run.
- Each task ends with a clean `--import` (no script errors), its check script passing, and pictures from a game window at
  `--position 4640,90`, which the builder looks at themselves.
- Tasks 1 and 2 are built and reviewed together, and so are 4 and 5.

## Review Focus

1. **A friend who arrives mid-afternoon, joins midway, or whose clock is a little behind the host's.** Expected: at the
   same clock, the same townsfolk in exactly the same places, whatever else each PC drew at random; a second behind,
   nobody further back than one second's walk. No pose jumps more than 0.25 cells in 0.05 real seconds, sitting down
   and getting up included. A clock jump, or coming back to town after a while, puts them down at once with no walk
   counted. Checked in Task 5 (`test_the_same_on_every_pc`, `test_a_second_behind`, `test_nobody_jumps`), Task 6
   (`test_a_clock_jump_puts_them_down`, `test_arriving_again_puts_them_down`) and Task 7
   (`test_two_pcs_see_the_same_townsfolk`).
2. **Doors, display fronts, the arrival spots and the cab.** Expected over 40 days: nobody stops there, nobody walks
   through a wall, post, gum, bench, chair or bunting pole, and nobody crosses where a cab drives. Checked in Task 4
   (`test_no_crossing_where_the_cab_drives`, `test_ways_keep_clear`) and Task 5 (`test_nobody_stands_in_anyones_way`,
   `test_nobody_walks_through_anything`).
3. **Five o'clock.** Expected: nobody's on the street one real second after 5 pm on any of 40 days, and a stop that
   would have run past five was cut short. Checked in Task 5 (`test_the_street_empties_by_five`,
   `test_a_stay_is_cut_short_for_five`).
4. **Ten friends in town.** Expected: we walk through townsfolk, nothing is sent for them, and a frame stays under the
   speed bar. Checked in Task 6 (`test_townsfolk_step_quickly`) and Task 7 (`test_nothing_is_sent_for_townsfolk`, and
   the numbers for the owner).
5. **A step-1 or step-2 save.** Expected: `state.town`'s keys unchanged, the ten new finds in the pool on the next change
   day, and ordinary pieces still changing once every find is found. Checked in Task 1
   (`test_ordinary_pieces_change_once_the_finds_are_gone`) and Task 7 (`test_step_two_save_gets_the_new_finds`).
6. **Long words.** Expected: BARBER and DRAPER fit 4 tiles at `TownGround.WORDS_LEAST`; "Old crossing sign" and "Old
   traffic light" fit the buy card at the smallest window with "Found by" and a 16-letter name; the longest joined
   driver bubble still fits. Checked in Task 3 (`test_painted_names_fit`) and Task 2 (`test_card_fits_the_smallest_window`
   and `test_the_longest_joined_bubble_fits` loop over `TownStock.ABOUT` and the finds).


## Folded in after the last plan check (20 December 2026, still binding)

The revised plan was re-checked and judged ready to build. These six points bind the tasks they name, as if written there:

- **Task 5, late in the day (F2, cut down on 23 December).** After 15:00, strolls keep to the north line, or the south line
  west of x 20, so nobody parades the whole street to the crossing. A pair on the north side who pick the bench then chat
  instead. There are no second tries when a pick doesn't
  fit: worked out over 60 days, they kept nearly everyone out till 4:45 and then emptied the street in a few seconds. Without
  them about 6 of the 8 are out at four, 5 at half past and 3 or 4 at a quarter to, counting anyone out at the crossing
  (over 200 days). Check it: at 16:30, at least 3 are out on most days.
- **Task 5, sitting down (F1).** A leg's `high` stays -1.0 until the settle into a seat is half done, and goes back to -1.0
  at the start of the settle out, so nobody sinks while still sliding to the seat.
- **Task 5, sides and bounds (F3).** Say which side's line each stroll and chat takes. Every "move along by 0.5 until
  clear" loop stops at x 4 and x 60 and falls back to the nearest clear spot already known.
- **Tasks 4–5, speed (F4).** Cache the cells nobody may stand on (fronts, doors, the rank box) in a `static var`, as
  `windows()` is, so `day_of` keeps its 2 ms bar.
- **Task 5, chats (F5).** `way_is_clear` also checks the chat follower's spot and the chat settle against posts and gums.
- **Task 7, the joiner test (F6).** For anyone whose pose isn't away, `drawn_at` is set on both before measuring the distance.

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
  - `test_town_stock.gd:88`: 9 big finds becomes 14, with the message "fourteen big finds".
  - `test_town_stock.gd:93`: `all.size()` is 52.
  - `test_twenty_finds_and_three_ordinary` is renamed and rewritten as `test_thirty_finds_and_eight_ordinary` (below).
  - `test_town_trade.gd`'s `test_fresh_shelves_leave_out_what_was_found`: its two expected lists become:
    - `["find_cream_can", "old_milk_crate", "old_enamel_jug", "old_kero_tin", "old_teapot", "old_hubcap"]`;
    - `["old_milk_crate", "old_enamel_jug", "old_kero_tin", "find_bowser", "old_teapot", "old_hubcap"]`.
  - `test_berts.gd:255`: if its message counts every big find, it says fourteen. Its assertion is unchanged.

**Interfaces:**
- Consumes: step 2's `TownStock`, `TownTrade.fresh_shelves`, `_pick`, `ordinary_for`.
- Produces:
  - `TownStock.FINDS` grows to 30. The ten below are appended, in this order.
  - `TownStock.ORDINARY` grows to 8, appended in this order: `old_teapot`, `old_hubcap`, `old_cordial_bottle`,
    `old_fishing_reel`, `old_picture_frame`.
  - `TownStock.ALL` and `Things.FROM_TOWN` are 52 long, in the same order.
  - In `TownTrade.morning()` on a change day, after the finds:
    - it counts only the finds put up this morning. Sold slots refilled with `ordinary_for` don't count.
    - If that's fewer than `TownStock.CHANGES`, the slots holding an ordinary piece whose `since` isn't tomorrow,
      oldest `since` first, then lowest slot,
    - each take the next piece along in `ORDINARY` that isn't on show (`ordinary_for`), with `since` set to tomorrow,
    - until finds plus swaps make `CHANGES`.
    - Then, if no find went up on a shelf and no ordinary piece swapped on one, the oldest ordinary piece on a shelf whose
      `since` isn't tomorrow swaps too, even if that makes three changes. A sold shelf's refill doesn't count as a change.
      Shelves holding only finds stay as they are.
    - A swap takes a piece that wasn't on show today. When there's none left, it takes one that came down this morning.
    - The return value is still the finds put up, so the morning card never names a swap.

| Item id | Name | Price | Big | Size, foot | Line |
|---|---|---|---|---|---|
| `find_roo_sign` | Old roo sign | 55 | yes | 1×1, 0.7×0.12 | Stood on the range road till a log truck clipped it. |
| `find_hand_pump` | Hand pump | 65 | yes | 1×1, 0.5×0.5 | Pumped bore water for a farmhouse up the range. |
| `find_traffic_light` | Old traffic light | 90 | yes | 1×1, 0.4×0.4 | Stood at the only crossroads in town till '91. |
| `find_post_box` | Old post box | 75 | yes | 1×1, 0.5×0.5 | Emptied every Tuesday, outside the pub. |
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

- [ ] **Step 1: What must be true** (see Checks: facts, not test files)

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
func test_ordinary_pieces_change_once_the_finds_are_gone(t):  # Review Focus 5
	# Every find found. shown is the first six ordinary pieces, since [1, 1, 2, 2, 3, 3], and tomorrow is changes_on.
	var put_up := TownTrade.morning(state)
	t.eq(put_up, [])
	t.eq([state.town.shown[0], state.town.shown[1]].map(func(item): return item in ["old_fishing_reel", "old_picture_frame"]), [true, true])
	t.eq(state.town.shown.slice(2), ["old_kero_tin", "old_teapot", "old_hubcap", "old_cordial_bottle"])
	# And: since is tomorrow on slots 0 and 1; no two slots hold the same piece; no "Bert's got" line; on the next change
	# day, slots 2 and 3 change.

func test_a_change_day_with_one_find_left(t):
	# Every find found but find_lunch_tin, which isn't on show. shown is six ordinary pieces, slot 0 the oldest, slot 4 next.
	var put_up := TownTrade.morning(state)
	t.eq(put_up, ["find_lunch_tin"])
	t.eq(state.town.shown[0], "find_lunch_tin")
	t.eq(TownWords.at_berts(put_up), "Bert's got a new thing in.")
	# And slot 4 has swapped to an ordinary piece that wasn't on show: one find plus one swap make CHANGES.

func test_a_day_off_changes_nothing(t):
	# The same six ordinary pieces, and tomorrow isn't changes_on.
	var before: Dictionary = state.town.duplicate(true)
	TownTrade.morning(state)
	t.eq([state.town.shown, state.town.since], [before.shown, before.since])
```

- [ ] **Step 3: Implement** the fifteen items and builds, the riders, and the ordinary swap in `morning()`.
- [ ] **Step 4: Check:** `--import` is clean, and the check script for this task passes. Correct, unrun, any existing test
  expectation this made wrong.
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
- **Old roo sign** (1.76 high, as anything over 1.77 is cut off on Bert's floor spots): a `Paint.STEEL` post, with a
  yellow diamond board `ROO_YELLOW := Color("e8b830")` 0.66 across on top, edged in `Color("2a2438")`, a black roo
  leaping on it in pixel rows as the kookaburra is, and the board tilted 6° where the truck clipped it.
- **Hand pump** (1.0 high): on a squat `Paint.TIMBER` stand, a cast-iron body (a tube) in `PUMP_GREEN :=
  Color("3f6b4a")`, a spout curving out front, and a long `Paint.IRON` handle angled up behind.
- **Old traffic light** (1.76 high, for the same reason): a `Paint.STEEL` pole, with a dark housing `Color("2e2a2c")`
  0.3×0.8×0.25 at the top and three round lenses under little hoods: dull red `Color("8a3a32")`, amber `Color("a8862e")`
  and green `Color("3f7a4a")`. Never lit: `lit_mesh` and `light_of` give nothing for it.
- **Old post box** (1.15 high): a pillar (a tube 0.4 across) in `PHONE_RED` with a domed loft cap, a dark slot near the
  top, and a small cream `Paint.CHINA` plate below it with no words.
- **Old crossing sign** (1.76 high, for the same reason): two white boards `Color("f4ecd8")` crossed in an X, each edged
  in `Color("c8402f")`, on a `Paint.STEEL` post, with no words.
- **Old lunch tin** (0.18 high): a `TIN` box with a domed lid, a wire handle on top and a dent on one side.
- **Old fruit crate** (0.3 high): `Paint.TIMBER` slats with dark gaps, a faded orange label `Color("e0a040")` on the end
  with no words, and a pineapple top's spiky green tuft peeking out.
- **Old suitcase** (0.42 high): standing on end, in brown leather `Color("7a4a2e")`, with two pale straps
  `Color("d8c39a")`, a handle on top, and brass corners `Color("c99a3a")`.
- **Tin toy truck** (0.2 high): a red cab `Color("c8402f")` and a blue tray `CRATE`, on four black wheels.
- **Old typewriter** (0.22 high): a black body `Color("2a2830")` with three sloping rows of tiny cream keys, and a roller
  across the top holding a white sheet.
- **Old teapot** (0.26 high): a round brown body `Color("6e4526")` (a lump), with a rod spout, a loop handle and a lid
  knob.
- **Old hubcap** (0.4 across): a `Paint.STEEL` disc with a raised middle, standing on its edge, leaning back 15° on a
  small block.
- **Cordial bottle** (0.32 high): green glass `Color("4f8a5a")`, a tube body with a narrow neck and a cork.
- **Old fishing reel** (0.16 high): a `Paint.STEEL` spool side-on, on a short foot, with a little crank handle.
- **Picture frame** (0.5 high): a gilt `Color("c99a3a")` frame 0.4 wide around a dark `Color("5c3524")` back, propped
  on a strut.
- **Icons** (11×11, only `IconPictures.COLORS` letters): roo sign, a `y` diamond with a `k` roo; hand pump, a `G` body
  with an `S` handle; traffic light, a `k` box with `r`, `Y` and `g` dots on an `S` pole; post box, an `r` pillar with a
  `k` slot; crossing sign, a `w` X edged in `r`; lunch tin, an `s` box with an `S` handle; fruit crate, `b` slats with an
  `o` label and `g` leaves; suitcase, `b` with `t` straps; tin truck, an `r` cab, a `U` tray and `k` wheels; typewriter,
  `k` with `w` keys; teapot, `B` with a spout; hubcap, an `s` disc with an `S` middle; cordial bottle, `G` with a `b`
  cork; fishing reel, an `S` spool with an `s` rim; picture frame, a `Y` frame around `B`.

- [ ] **Step 1: What must be true** (see Checks: facts, not test files)

```gdscript
# test_town_looks.gd: its loops already go over TownStock.ALL, so the fifteen new ids fail until drawn.
func test_the_traffic_light_never_shines(t):
	t.eq([TownThingsLook.lit_mesh("find_traffic_light"), TownThingsLook.light_of("find_traffic_light")], [null, {}])
```

- `test_fryer_icons.gd`, `test_piles.gd` and `test_buy_card.gd`'s `test_card_fits_the_smallest_window` cover the
  fifteen through `Things.ITEMS` and `TownStock.ABOUT`. `test_town_words.gd`'s `test_the_longest_joined_bubble_fits`
  covers the ten new finds' "Who found …?" lines.

- [ ] **Step 3: Implement** the fifteen looks and icons.
- [ ] **Step 4: Check:** `--import` is clean, and the check script for this task passes. Correct, unrun, any existing test
  expectation this made wrong.
- [ ] **Step 5: In a game window,** with a try-out script:
  - Set each of the fifteen down at the stop, by day and at dusk.
  - In town, put the traffic light, the post box and the crossing sign on Bert's floor spots, and the typewriter and the
    suitcase on his shelves.
  - Open the buy card on the crossing sign with a 16-letter finder's name.
  - Give the pictures' paths in the report: the main session shows them to the owner.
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
    - `blocked()` adds each pole as a box, as it adds the sign's posts, with ids that come after both the verandah posts' and
      the sign posts'.
  - **The way out of town to the west:** both footpaths carry on as worn gravel from x 0 to about x -8, on `TownGround`'s own
    ground, so townsfolk crossing at x -7 (Task 4) are on a track and not on bare grass. It's there for
    their crossing, and shows at the west end of the street: an arriving rider's view fades in further along, with the cab
    already at about x 15 to 18. Nothing about where players can walk changes.
  - `static func TownThingsLook.flags(blocks: Blocks, from: Vector3, to: Vector3, sag: float, many: int, bare := 0.0, line := BUNTING_LINE) -> void`.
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

- [ ] **Step 1: What must be true** (see Checks: facts, not test files)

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
	var spots: Array = [Vector2(11.5, 25.5)] + Town.bunting_poles()
	for spot: Vector2 in spots:
		t.ok(spot.y > 24.0 and spot.y < 26.0, "on the south footpath: %s" % spot)
		for gum in Town.GUMS:
			t.ok(spot.distance_to(gum) >= 1.0, "clear of the gum at %s" % gum)
	# And none is within 1.0 of a bench, the sign's posts or another of them, and a player can't walk through a pole (as
	# the sign's posts test does).

func test_painted_names_fit(t):
	# As before for the five shops, then:
	for facade in Town.FACADES:
		t.eq(TownGround.sign_lines(facade.words, 4.0), ["", facade.words])
		t.ok(TownGround.words_dot(facade.words, 4.0) >= TownGround.WORDS_LEAST, facade.words)

# test_every_display_and_counter_can_be_walked_to is unchanged, and now runs with the facades, chair and poles blocked.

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
	await open_main()
	land.state.hour = 12.0
	await to_town()
	var ground: TownGround = main._town
	t.eq(ground.find_children("Across*", "", true, false).size(), 2)
	var star: Node3D = ground.find_child("NeonStar", true, false)
	t.ok(star != null and not star.get_node("Lit").visible, "the star's out at noon")
	# And: a front node for each facade rect; with lamps 1.0 the star's Lit shows; Builds draws the camp chair at
	# Town.on_show("camp_chair"). Node names follow TownGround's own; the builder matches them.
```

- [ ] **Step 3: Implement** the facades, the chair, the poles, `flags`, `across` and the barber's neon.
- [ ] **Step 4: Check:** `--import` is clean, and the check script for this task passes. Correct, unrun, any existing test
  expectation this made wrong.
- [ ] **Step 5: In a game window,** with a try-out script that sends me to town at 10 am:
  - Walk from one end of the street to the other.
  - Take pictures of the barber and the draper, both strings of bunting with the cab pulling in under one, and the
    empty camp chair (its sitter comes in Task 6), and the gravel out to the west.
  - Take the same pictures at the moment the lamps first pass 0.1 in town (about 5:02 pm): the barber's star glows.
  - Give the pictures' paths in the report: the main session shows them to the owner.
- [ ] **Step 6: Commit** "Town: a barber and a draper at the ends of the street, bunting across it, and a camp chair out
  front".

---

### Task 4: Who the townsfolk are, and the ways they walk

**Files:**
- Create: `rules/townsfolk.gd` (`class_name Townsfolk`).

**Interfaces:**
- Consumes: `Town` (layout, `DOORS`, `SHOPS`, `FACADES`, `BENCHES`, `ARRIVES`, `RANK`, `blocked`, `on_show`,
  `front_cells`, `keeper_spot`, `shop_at`); `Taxi.rank_box`, `Taxi.SIZE`, `Plot.seat`, `Plot.off_seat`, `Rest.SITS`;
  `Kinds.look_of`, `Kinds.is_old`; `Moving.speed_of`, `Moving.DRIFT`, `Day.SECONDS_AN_HOUR`.
- Produces (all `static`, and pure: nothing reads `Session` or the state):
  - **Who they are:**
    - `const HOW_MANY := 8`. `const ID_FROM: int`, negative. Search down from -1_000_000 for the first base whose eight looks pass
      `test_eight_townsfolk_and_their_looks`, and record it with a comment saying so.
      - *Why negative:* every other person's id is positive. Traffic's count up by one from at most 1,500,000, and
        crews' are `Rescue.CREW_FROM` (2,000,000) plus `car * CREW + i`, which can pass 7,000,000 in a long save. Ids
        only seed looks and walks (`hash`, and `RestTalk.look_of`'s seed), so a negative one works the same.
    - `const KINDS: Array[String] := ["local", "local", "local", "local", "local", "farmer", "farmer", "local"]`.
    - `const PAIRS := {0: 1, 2: 3}` (leader: follower), `const SINGLES: Array[int] := [4, 5, 6]`, `const SITTER := 7`.
    - `id_of(who) -> int` (`ID_FROM - who`), `kind_of(who) -> String`, `look_of(who) -> Dictionary` (`Kinds.look_of(id_of(who),
      kind_of(who))`), `lead_of(who) -> int` (the pair's leader for a follower, else `who`), and `role_of(who) -> String`
      (`"pair"`, `"single"` or `"sitter"`).
  - **Where they walk** (the town's own cells):
    - `const NORTH_WALK := 17.45`, `const SOUTH_WALK := 24.6`. The north one's as near the kerb as the verandah posts allow, as
      the painted signs hide the heads of anyone further in.
    - `lane_of(who: int) -> float`: `-0.1 + 0.2 * who / 7.0`, added to a footpath's walk line and to the crossing, so no two
      walk quite the same one there. Side lanes, `BACK_WALK` and doorways don't get it.
    - `const NORTH_STOPS := 17.8`: where chats and looks stand on the north footpath, at the kerb, `CLEAR` of the verandahs'
      posts. Plain strolls stay on the line, and on the south side so do chats and looks.
    - `const CROSSINGS: Array[float] := [-7.0]`: out past the west end, clear of anywhere a cab is in sight (call 13). It's
      outside `Town.SIZE`, in the bare verge `TownGround._trees` keeps clear, on the ground it draws `AROUND` the town.
    - `const SIDE_LANES: Array[float] := [17.0, 27.0, 39.0, 49.0]`: the middles of the 2-tile gaps between the shops.
    - `const AWAY_Y := 6.5`. Shop backs are at y 7 and 8, so a way at `AWAY_Y` keeps 0.5 off them.
    - `away_spot(who: int, lane: int) -> Vector2`: `Vector2(SIDE_LANES[lane] - 2.2 - CHAT_APART * who, AWAY_Y)`:
      behind the building west of it, each in their own spot so two never stand in one, and a follower just west of their
      leader.
    - `const BACK_WALK := 5.8`: the way along the back, clear of whoever's standing there.
    - `const WINDOW_Y := 16.7`. `windows() -> Array[Vector2]`: one spot at `(x + 0.5, WINDOW_Y)` for every window cell along the fronts of
      `Town.SHOPS` and `Town.FACADES`. Window cells are the front's cells other than its two end cells and its door
      cell. Only spots where `is_clear_to_stand` holds are kept, in x order. Worked out on the first call and kept in a
      `static var`.
    - `windows_of(who: int, day: int) -> Array[Vector2]`: for single `k` (its index in `SINGLES`), every
      `windows()[i]` with `i % 3 == (k + day) % 3`. Empty for anyone else. The three singles' sets never overlap.
    - `shops_of(who: int, day: int) -> Array[String]`: the same deal over the keys of `Town.SHOPS`.
    - `const BROWSE := {shop: {"at": Vector2, "facing": float}}`, one for each of the five shops. The builder picks
      each spot to pass `test_browse_spots_are_clear`, facing a display.
    - `const FOLLOWS := Vector2(-0.42, -0.16)`: where a follower walks, off its leader. One fixed offset, so a corner
      never makes them jump: west of the leader and a little north, everywhere. On the north line that's y 17.19 to 17.25,
      where the signs still leave their heads in sight, and on the south line 24.34 to 24.40, on the footpath.
  - **Stopping:**
    - `const CHAT_APART := 0.8`, `CLEAR := 0.25`.
    - `is_clear_to_stand(at: Vector2) -> bool`: true unless its cell is a door's cell (`(door, 15)`, `(door, 16)` or
      `(door, 17)`) or in any display's `Town.front_cells`, or it's within 0.8 of an `ARRIVES` spot, or within 1.0 of the
      rank box (`Taxi.rank_box().far_from(Town.to_sim(at))`) or a keeper's spot.
    - `bench(i: int) -> int`: the bench build at `Town.BENCHES[i]`. `bench_of(lead: int, day: int) -> int`: pair 0 has
      `bench(day % 2)`, pair 2 the other.
    - `seat_spot(build: int, place: int) -> Dictionary`: `{at, facing, high, stand}`, as `Rest`'s seats are worked out: `seat =
      Plot.seat(the build, place, false)`, then `at` is moved forward by `Rest.SITS[what][1]` the way it faces, `high` is
      `Rest.SITS[what][0]`, and `stand` is `Plot.off_seat(the build, seat, Rest.IN_FRONT)`, where they stand before sitting.
  - **The ways:**
    - `line_y(who: int, at: Vector2) -> float`: `NORTH_WALK` for a spot with y under 21, else `SOUTH_WALK`, plus
      `lane_of(who)`.
    - `to_line(who: int, at: Vector2) -> Array[Vector2]`: from a stopping place out to its walk line, in order.
      - Inside a shop: `[at, (door + 0.5, 15.5), (door + 0.5, 16.5), (door + 0.5, line)]`.
      - Behind the shops (y under 7): `[at, (at.x, BACK_WALK), (lane, BACK_WALK), (lane, line)]`, lane being the nearest of `SIDE_LANES` east of it.
      - On its line already (within 0.01): `[at]`.
      - Anywhere else (a window, a seat's stand spot): `[at, (at.x, line)]`.
    - `way(who: int, from: Vector2, to: Vector2) -> Array[Vector2]`: `to_line(from)`; if the two are on different
      sides, on along the line to `CROSSINGS[0] + lane_of(who)` and over the road; then `to_line(to)` reversed. The same
      point twice in a row is dropped. `length_of(way: Array) -> float`.
    - `home_of(who: int, at: Vector2) -> Vector2`: the away spot with the shortest way from `at`.
    - `least_speed_of(who: int) -> float`: `Moving.speed_of(id, kind) * (1.0 - Moving.DRIFT)`, and for a pair the slower of
      its two. Never under 1.26 cells a second.
    - `home_hours(who: int, at: Vector2) -> float`: `length_of(way(who, at, home_of(who, at))) / least_speed_of(who) /
      Day.SECONDS_AN_HOUR`. The longest, from (60, 24.6), is about 112 cells: 1.48 game hours at the very slowest anyone
      could walk, and nearer 1.1 for most.

- [ ] **Step 1: What must be true** (see Checks: facts, not test files)

```gdscript
func test_eight_townsfolk_and_their_looks(t):
	t.eq(Townsfolk.HOW_MANY, 8)
	var looks := range(8).map(func(who): return Townsfolk.look_of(who))
	t.eq(looks.filter(func(look): return look.gender == "male").size(), 4)
	t.ok(range(8).filter(func(who): return Kinds.is_old(Townsfolk.id_of(who), Townsfolk.kind_of(who))).size() >= 2, "two or more older")
	for i in 8:
		for other in looks.slice(i + 1):
			t.ok(looks[i] != other, "nobody's twin")
		for keeper: Dictionary in TownFolk.LOOKS.values():
			t.ok(keeper.size() >= 4 and keeper.keys().any(func(key): return looks[i].get(key) != keeper[key]), "who %d isn't a keeper's double" % i)
	t.ok(Kinds.is_old(Townsfolk.id_of(Townsfolk.SITTER), Townsfolk.kind_of(Townsfolk.SITTER)), "the sitter's an older local")

func test_no_id_is_anyone_elses(t):
	t.ok(Townsfolk.ID_FROM <= -1000000 and range(8).all(func(who): return Townsfolk.id_of(who) < 0), "negative: no driver or crew is")

func test_stops_are_dealt_out_by_day(t):
	for day in range(1, 4):
		var windows := []
		var shops := []
		for who in Townsfolk.SINGLES:
			windows += Townsfolk.windows_of(who, day)
			shops += Townsfolk.shops_of(who, day)
		t.eq([windows.size(), shops.size()], [Townsfolk.windows().size(), Town.SHOPS.size()], "day %d: all dealt, none twice" % day)
	t.ok(Townsfolk.windows_of(4, 1) != Townsfolk.windows_of(4, 2), "another day, other windows")
	t.ok(Townsfolk.bench_of(0, 1) != Townsfolk.bench_of(0, 2) and Townsfolk.bench_of(0, 1) != Townsfolk.bench_of(2, 1))

func test_browse_spots_are_clear(t):
	for shop in Town.SHOPS:
		var spot: Vector2 = Townsfolk.BROWSE[shop].at
		t.eq(Town.shop_at(spot), shop)
		t.ok(Townsfolk.is_clear_to_stand(spot), shop)

func test_away_is_out_of_sight(t):
	# for each who and lane:
		var spot := Townsfolk.away_spot(who, lane)
		t.ok(spot.y < 7.0 and Town.shop_at(spot) == "", "behind the shops")
		t.ok(Town.SHOPS.values().any(func(shop): return shop.rect.position.x <= spot.x and spot.x < shop.rect.end.x), "a shop hides it")

func test_no_crossing_where_the_cab_drives(t):  # Review Focus 2
	# cab_west: the least x of any cab CabLook.found draws in town (its tail, so less half Taxi.SIZE.x), sampled every 0.05
	# real seconds over a cab coming to a free rank, one coming to a taken rank, one leaving and an empty one: about -5.2.
	for x in Townsfolk.CROSSINGS:
		t.ok(x + 0.1 + maxf(Townsfolk.FOLLOWS.x, 0.0) + 0.25 + 0.75 < cab_west, "the crossing at %s is west of every cab (%s)" % [x, cab_west])

func test_ways_keep_clear(t):  # Review Focus 2
	var way := Townsfolk.way(4, Vector2(44.5, 24.6), Townsfolk.away_spot(4, 3))
	t.ok(way.any(func(at): return is_equal_approx(at.x, Townsfolk.CROSSINGS[0] + Townsfolk.lane_of(4))), "over at the west end")
	t.ok(way_is_clear(way), "south bench to behind Bert's, 0.5 off his back wall")
	t.ok(Townsfolk.home_hours(4, Vector2(60.0, 24.6)) < 1.5, "the longest walk home")
	# And every way from each window, BROWSE spot, stand spot and away spot to every away spot and to (32, line) on each
	# side is clear, for who 4 and for who 0 (whose way + FOLLOWS is too).

# way_is_clear(way, except := -1), the helper Tasks 4 and 5 use: for each segment, sampled every 0.25 cells, no cell is
# Town.blocked().is_taken (but for the ring of tiles round the town's edge, which only keeps players in) and each new cell is is_open_any from the last; and its exact distance to each box within 3
# cells is at least CLEAR (0 if it crosses an edge, else the least of each corner's Geometry2D.get_closest_point_to_segment
# distance and each end's Box.far_from). `except` leaves out a seat's own box while settling into it.
```

- [ ] **Step 3: Implement** the parts of `rules/townsfolk.gd` above. Pick `ID_FROM` and the five `BROWSE` spots to pass
  the tests. Run `--import` once.
- [ ] **Step 4: Check:** `--import` is clean, and the check script for this task passes. Correct, unrun, any existing test
  expectation this made wrong.
- [ ] **Step 5: In a game window,** with a try-out script that draws the town at noon: draw every window, browse spot,
  stand spot and away spot as a dot, and the ways from each to every away spot as lines, with each way + `FOLLOWS` in
  another colour. Take pictures of both ends and the middle.
- [ ] **Step 6: Commit** "Town: who Tallowwood's eight townsfolk are and the ways they walk".

---

### Task 5: The townsfolk's day

**Files:**
- Modify: `rules/townsfolk.gd`.

**Interfaces:**
- Consumes: Task 4; `Town.is_open`, `Town.SHUTS`; `Kinds.weighted`, `Moving.speed_of`, `Moving.drift`,
  `Day.SECONDS_AN_HOUR`.
- Produces:
  - `const STOPS_TO_LOOK := 0.3`.
  - `const LIKES := {"single": {"window": 0.35, "browse": 0.25, "stroll": 0.3, "away": 0.1}, "pair": {"stroll": 0.35,
    "chat": 0.3, "bench": 0.2, "away": 0.15}, "sitter": {"chair": 0.8, "stroll": 0.2}}`. Each row adds up to 1, because
    `Kinds.weighted` walks the weights against a draw from 0 to 1.
  - `const STAYS := {"window": Vector2(4, 12), "browse": Vector2(8, 20), "look": Vector2(1.5, 4), "chat": Vector2(8,
    25), "bench": Vector2(20, 60), "chair": Vector2(60, 180), "away": Vector2(20, 90)}`, in real seconds. Legs are in
    hours, so seconds / `Day.SECONDS_AN_HOUR`.
  - `const FROM := 8.0`. `const SETTLE := 0.5 / Day.SECONDS_AN_HOUR`: half a real second to step into or out of a stop.
  - `speed_of(who: int, walked: float) -> float`: `Moving.speed_of(id, kind) * Moving.drift(id, walked)`, with walked
    the real seconds since `FROM`. Never under `least_speed_of`.
  - `day_of(who: int, day: int) -> Array[Dictionary]`: the legs of the day. A follower gets its leader's legs. *(Task 8 adds the
    save's number and the weather the host set.)*
    - Each leg is `{"doing": "walk" | "stand" | "sit" | "away", "way": Array[Vector2], "starts": float, "ends": float,
      "facing": float, "high": float, "from": Vector2, "with": Dictionary}`.
    - Times are hours of the day. `way` is `[at]` for anything but a walk. `high` is -1.0 unless sitting. `from` is
      where the walk before left them: the seat's stand spot for a sit, else the stop itself. `with` is the follower's
      `{at, facing, high, from}` on a pair's stand or sit leg (its `from` is the leg's + `FOLLOWS`), and `{}` otherwise.
  - `pose(who: int, legs: Array, hour: float) -> Dictionary`: `{"at": Vector2, "facing": float, "high": float,
    "is_away": bool, "is_walking": bool}`.
    - It finds the leg by binary search on `starts`. On a walk, it's the point that fraction of the way along `way`,
      facing along that piece, and a follower is there + `FOLLOWS`.
    - On a stand or sit, over the leg's first `SETTLE` it moves in a straight line from `from` to its spot, and over its
      last `SETTLE` back again; a follower does the same between `with.from` and `with.at`.

**How `day_of` makes a dry day** (Task 8 has the rain; the tests don't fix the order of draws, so this is it):
```
luck seeded hash([id_of(lead), day, "day"]); role = role_of(lead)
at = away_spot(lead, luck.randi() % 4); legs = [away from 0.0 until FROM + luck.randf_range(0.0, 0.5)]
loop:
    t = last leg's ends
    pick = Kinds.weighted(LIKES[role], luck.randf())
    if pick == "browse" and not Town.is_open(t): pick = "window"
    if pick == "bench" and t >= 15.0 and at.y < 21.0: pick = "chat"    # the way round to it mostly wouldn't fit
    choose the stop and its stay as below, minding the time of day (F2); every stay is luck.randf_range(STAYS[x].x, STAYS[x].y) seconds
    the walk: way(lead, at, from), at speed_of(lead, (t - FROM) * Day.SECONDS_AN_HOUR); a pair goes at the slower of
        its two; arrive = t + its length / speed / Day.SECONDS_AN_HOUR
    if arrive + least stay (STAYS[x].x, or 0 for a stroll with no look) + home_hours(lead, from) > Town.SHUTS: stop
        looping (this pick doesn't fit before five)
    stay = min(stay, Town.SHUTS - home_hours(lead, from) - arrive)    # a stay that straddles five is cut short
    add the walk leg (left out if it has no length), then the stop's leg from arrive for stay (none if no stay); at = from.
        If the stop is the very one they're at (the same seat, window, shop, chat or out the back), there's no walk and no new
        leg: the last leg just goes on for longer, so nobody gets up only to sit down again.
after the loop: walk to home_of(lead, at) (none if at is an away spot already), then away until 24.0. Only the first leg and the last are "away": out the back in the day, they're standing there.

the stops:
    window: stand at a random spot of windows_of(lead, day), facing -PI / 2
    browse: stand at BROWSE[a random one of shops_of(lead, day)]
    stroll: to a random x from 4.0 to 60.0 on its side's line, moved along by 0.5 until is_clear_to_stand; with
        STOPS_TO_LOOK, stand STAYS.look there (at NORTH_STOPS on the north side, not on the line), facing towards y 21,
        turned by up to 60 degrees either way; a pair stand CHAT_APART apart along x, the follower to
        the west, each turned their own way
    chat (pairs): stand at the x where to_line(at) meets its line (at NORTH_STOPS on the north side, on the line on the south),
        facing -x, with the follower CHAT_APART west of the leader, facing +x.
        For a stroll, a look or a chat, move along x by 0.5 at a time, the way it was going, until their spot, the one
        beside it and the middle between are all is_clear_to_stand and CLEAR of every post, pole, seat and gum.
    bench (pairs): bench_of(lead, day): leader at seat 1, follower at seat 0, the west one, for STAYS.bench
    chair (sitter): Town.on_show("camp_chair")'s seat 0, from its stand, for STAYS.chair
    away: to a random side lane's away spot, standing there for STAYS.away, facing north, turned by up to 60 degrees either
        way; a pair face each other, as in a chat, the follower at their own spot, CHAT_APART west of the leader
```
- Every stop that isn't a seat or away passes `is_clear_to_stand`.
- Because every stop ends with time to walk home at `least_speed_of`, and nobody walks slower, everyone's away by
  `Town.SHUTS`. The test checks one real second later.

- [ ] **Step 1: What must be true** (see Checks: facts, not test files)

```gdscript
func test_likes_add_up_to_one(t):
	for role in Townsfolk.LIKES:
		var total := 0.0
		for kind in Townsfolk.LIKES[role]:
			total += Townsfolk.LIKES[role][kind]
		t.ok(is_equal_approx(total, 1.0), role)

func test_a_day_covers_the_clock(t):
	for day in range(1, 11):
		for who in 8:
			var legs := Townsfolk.day_of(who, day)
			t.eq([legs[0].doing, legs[0].starts, legs[-1].doing], ["away", 0.0, "away"], "day %d who %d" % [day, who])
			t.ok(legs[-1].ends >= 24.0)
			for i in legs.size() - 1:
				t.ok(legs[i].ends > legs[i].starts and is_equal_approx(legs[i].ends, legs[i + 1].starts), "%d %d leg %d" % [day, who, i])

func test_the_same_on_every_pc(t):  # Review Focus 1
	seed(1)
	var one := Townsfolk.day_of(3, 5)
	seed(2)
	randf()
	t.eq(Townsfolk.day_of(3, 5), one, "whatever else the PC drew at random")
	t.ok(Townsfolk.day_of(3, 5) != Townsfolk.day_of(3, 6), "another day, another walk")
	var legs := Townsfolk.day_of(0, 1)
	t.eq([legs[1].doing, legs[1].way.size(), legs.size()], GOLDEN)  # GOLDEN: recorded on the first passing run, with a comment

func test_a_second_behind(t):  # Review Focus 1
	# For every who on day 5, at 10.0, 12.5 and 15.75, `now` and `then` one real second earlier, neither away:
	t.ok(now.at.distance_to(then.at) <= Moving.QUICKEST * (1.0 + Moving.DRIFT) + 0.01, "who %d at %s" % [who, hour])

func test_nobody_jumps(t):  # Review Focus 1
	# Over days 1..5, for every who, poses 0.05 real seconds apart from FROM to SHUTS, neither away:
	t.ok(now.at.distance_to(was.at) <= 0.25, "day %d who %d at %.4f" % [day, who, hour])

func test_pairs_go_together(t):
	# Over days 1..5, every 5 real seconds from 9.0 to 17.0, with leader = pose(0) and follower = pose(1):
	t.eq(follower.is_away, leader.is_away)
	if leader.is_walking:
		t.ok(follower.at.is_equal_approx(leader.at + Townsfolk.FOLLOWS))
	# And: past the settle, sitting, they're on seats 1 and 0 of bench_of(0, day); chatting, CHAT_APART apart, face to face.

func test_everyone_does_everything(t):
	# done[[role_of(who), what]] over days 1..20, what being window, browse, look, chat, bench, chair or away:
	for role in Townsfolk.LIKES:
		for kind in Townsfolk.LIKES[role]:
			if kind != "stroll":
				t.ok(done.has([role, kind]), "%s does %s" % [role, kind])
	t.ok(done.has(["single", "look"]) and done.has(["pair", "look"]), "a stroll stops for a look")

func test_shops_only_while_open(t):
	# Over days 1..20, every single's stand leg inside a shop (Town.shop_at(leg.way[0]) != ""):
	t.ok(leg.starts >= Town.OPENS and leg.ends <= Town.SHUTS, "day %d who %d" % [day, who])

func test_the_street_empties_by_five(t):  # Review Focus 3
	for day in range(1, 41):
		for who in 8:
			t.ok(Townsfolk.pose(who, Townsfolk.day_of(who, day), Town.SHUTS + 1.0 / Day.SECONDS_AN_HOUR).is_away, "day %d who %d" % [day, who])

func test_a_stay_is_cut_short_for_five(t):  # Review Focus 3
	var cut := 0
	for day in range(1, 21):
		for who in [0, 2, 4, 5, 6, 7]:  # leaders and singles; a follower has its leader's legs
			for leg in Townsfolk.day_of(who, day):
				if leg.doing in ["stand", "sit"]:
					var home := Townsfolk.home_hours(who, leg.from)
					t.ok(leg.ends + home <= Town.SHUTS + 0.000001, "day %d who %d: home by five" % [day, who])
					if is_equal_approx(leg.ends + home, Town.SHUTS):
						cut += 1
	t.ok(cut > 0, "some stay straddled five and was cut short: %d" % cut)

func test_nobody_stands_in_anyones_way(t):  # Review Focus 2
	# Over days 1..40, every stand leg's spot, and its with.at on a pair's, checked against the doors, display fronts,
	# ARRIVES and the rank box directly, not through is_clear_to_stand. front_cells_all: every display's front_cells.
	t.ok(not front_cells_all.has(Vector2i(at.floor())), "day %d who %d at %s" % [day, who, at])

func test_nobody_walks_through_anything(t):  # Review Focus 2
	# Over days 1..12, for leaders and singles (0, 2, 4, 5, 6, 7), every walk leg's way, the follower's way + FOLLOWS, and
	# each settle into or out of a seat (except its own seat's box):
	t.ok(way_is_clear(leg.way), "day %d who %d" % [day, who])
	print("  twelve days of ways checked in %d ms" % took)
	t.ok(took < 30000, "under 30 s: %d ms" % took)

func test_plans_are_quick(t):
	# Each of the eight's day_of(who, 9), timed alone; then 200 frames of eight poses from 10.0.
	print("  the slowest day's plan took %d us; eight poses %d us a frame" % [slowest, mean])
	t.ok(slowest < 2000, "each day under 2 ms, made one a frame on screen: %d us" % slowest)
	t.ok(mean < 150, "eight poses under 150 us a frame: %d us" % mean)
```

- [ ] **Step 3: Implement** `day_of` and `pose`. Record `GOLDEN`.
- [ ] **Step 4: Check:** `--import` is clean, and the check script for this task passes. Correct, unrun, any existing test
  expectation this made wrong.
- [ ] **Step 5: In a game window,** with a try-out script that draws the town from 9 am:
  - Draw a dot for each townsperson's `pose`, moved on by the try-out's own clock at 1 game minute a second. Take
    pictures 5 seconds apart.
  - Draw every `way` of day 4 as lines on the town, and take a picture.
  - Run on from 3:30 pm to 5:01 pm: the dots head up the lanes, and none is left at 5. Take pictures.
  - They aren't dressed until Task 6.
- [ ] **Step 6: Commit** "Town: what Tallowwood's eight townsfolk do all day, the same on every PC, home by five".

---

### Task 6: Townsfolk on the street

**Files:**
- Modify:
  - `view/town/town_folk.gd` (townsfolk replace the locals);
  - `view/main.gd` (`_step_town` passes the shared clock).
- Test: `tests/test_town_view.gd`.
- Edit existing:
  - `test_town_view.gd`, the `town_folk_dressed` helper: wait until `keepers().size() == 5` and every townsperson
    whose pose isn't away is drawn.
  - `test_town_view.gd:283`: the locals line becomes `townsfolk().size() >= Townsfolk.HOW_MANY - away`, where `away`
    counts those whose pose is away at that hour.

**Interfaces:**
- Consumes: `Townsfolk` (Tasks 4 and 5), `Town.on_show` (Task 3), `CabLook.view_now`, `WalkStyle.of`,
  `Folks.TURN_SPEED`.
- Produces:
  - `TownFolk.LOCALS` and the three `"town:local …"` looks are gone, and `locals()` with them.
  - `func TownFolk.townsfolk() -> Array`: the Persons drawn now.
  - `func TownFolk.drawn_at(who: int) -> Variant`: a Vector2, or null while they aren't drawn.
  - `const TownFolk.SNAP := 1.0`: a move further than this in one frame (a clock jump, or coming into view) puts them
    down without counting it as walking.
  - `func TownFolk.step(seconds: float, me: Vector2, now: float, may_make := true) -> Array`.
    - `now` is `Pages.now`'s kind: `day * 24 + hour`. The hour is `fposmod(now, 24.0)` and the day `floori(now / 24.0)`.
    - It still gives the keepers' hellos, as before.
  - `arrive()` also clears every townsperson's last drawn spot and facing (before its early return once `_places` is filled), so after a long absence each is put down
    where they are now, facing their pose.
  - **Every frame, while in town:**
    - **Plans:** one townsperson's `day_of` a frame, until all eight have today's. On a new day they're made again, and
      when the host changes the weather (Task 8).
    - **Dressing:** each is dressed as a keeper is, sharing the one shape a frame, with
      `person.walk_style = WalkStyle.of(Townsfolk.id_of(who), Townsfolk.kind_of(who))`.
    - **Away** is only before their day starts and after they're home. Someone away is hidden once I'm at least `GOES_UNSEEN`
      from them, as the keepers are, and at once on arriving, after a jump or as a scene starts. Until then they stand at
      their pose. Someone whose day has started is always drawn.
    - **Doors:** `func TownFolk.spots() -> Array`, where each townsperson drawn now is, goes to `_houses.step` with
      `folks.spots()` while I'm in town (`view/main.gd`, beside `_highway.spots()`), so doors open for them as they do for us.
      Check how often a door's then heard: if it's more than now and then, only doors within hearing of me should sound, by
      whatever `Houses` does already for drivers' doors.
    - **Placing:** the rest are drawn exactly at their pose's `at`, the same on every PC.
      - Facing turns towards the pose's at `Folks.TURN_SPEED`, or is set at once when they're put down.
      - `person.sit(pose.high)` when that changes.
      - Then `person.stand_at(at, facing, seconds)`, so their walk comes from how far they moved, as everyone's does.
        A move over `SNAP`, or a first frame in view, places them with no walk counted.
    - Someone with no plan or no shape yet isn't drawn.
    - **The clock:** if `now` is behind the last frame's by less than 2 real seconds (a friend's PC, as the host's clock change
      arrives), the last frame's is used until it catches up, so nobody steps backwards. Any bigger step back is a jump.
  - In `Main._step_town`: `_town_folk.step(delta, folks.spot, CabLook.view_now(Session.state, _since_clock), may_make)`.
    The open-hours checks still read `Session.state.hour`, and `_finding_starts` still sends everyone home.

- [ ] **Step 1: What must be true** (see Checks: facts, not test files)

```gdscript
func test_townsfolk_walk_the_street(t):
	await open_main()
	land.state.hour = 10.0
	await to_town()
	await town_folk_dressed()
	var now := CabLook.view_now(land.state, main._since_clock)
	for who in 8:
		var pose := Townsfolk.pose(who, Townsfolk.day_of(who, land.state.day), fposmod(now, 24.0))
		t.ok(pose.is_away or main._town_folk.drawn_at(who) != null, "who %d" % who)
		if not pose.is_away:
			t.ok(main._town_folk.drawn_at(who).distance_to(pose.at) < 0.001, "who %d exactly at their pose" % who)
	# And ten real seconds on, a frame at a time: someone who was walking has moved, and their Person's steps() went up.

func test_the_sitter_sits_in_cols_chair(t):
	# A day and hour where pose(SITTER) is sitting and past its settle (found by search over days 1..10, from 9.0):
	var chair := Townsfolk.seat_spot(Town.on_show("camp_chair"), 0)
	t.ok(main._town_folk.drawn_at(Townsfolk.SITTER).distance_to(chair.at) < 0.001)
	t.eq(sitter_person._sits, chair.high, "seated")  # sitter_person: the sitter's Person, from townsfolk()

func test_a_clock_jump_puts_them_down(t):  # Review Focus 1
	# In town and dressed at 10.0, then hour 10.5 in one go. Next frame, for every drawn townsperson:
	t.ok(main._town_folk.drawn_at(who).distance_to(pose.at) < 0.001)
	t.ok(person.steps() - steps_before <= 1, "the jump isn't walked")

func test_arriving_again_puts_them_down(t):  # Review Focus 1
	# In town at 10.0, home to the stop, the clock on to 14.0, back to town. First frame dressed: every drawn one is at
	# its 14.0 pose and facing it, and no Person's steps() jumped.
	t.ok(main._town_folk.drawn_at(who).distance_to(pose.at) < 0.001)

func test_no_townsfolk_at_the_stop(t):
	# Back home:
	t.eq(main._town_folk.townsfolk().size(), 0)
	# And TownFolk.step does nothing while hidden: no plans are made.

func test_townsfolk_step_quickly(t):  # Review Focus 4
	# In town at 11.0, all eight dressed and planned, with ten friends' Persons on the north footpath. Over 60 frames
	# after 10 to warm up, TownFolk.step's time alone is measured, frame by frame.
	print("  townsfolk step took %d us on average, %d us at its slowest" % [mean, slowest])
	t.ok(mean < 1000, "under 1 ms on average: %d us" % mean)
	t.ok(slowest < 3000, "under 3 ms at its slowest, with room for a day's plan: %d us" % slowest)
```

- [ ] **Step 3: Implement** the townsfolk in `TownFolk`, and the clock from `Main`.
- [ ] **Step 4: Check:** `--import` is clean, and the check script for this task passes. Correct, unrun, any existing test
  expectation this made wrong.
- [ ] **Step 5: In a game window,** with a try-out script that sends me to town at 9:30:
  - Stand still for two minutes and watch. Someone window-shops, someone goes into a shop and comes out, the couple chat
    and sit, the sitter sits in Col's chair, and someone goes up a lane and is behind the shop. Walk round
    the back with the view turned (E four times): they're standing there, and nobody appears or vanishes in sight.
  - Walk into a shop where a single is browsing. Walk through a walker: they don't step aside, and you pass through.
  - From 3:45 pm, watch the street thin out, and see it empty at 5.
  - At the moment the lamps first pass 0.1 in town (about 5:02 pm), picture the street: in fair weather it's empty, and
    the star glows over nobody. Then picture 3 pm in a storm, when the storm lamps light the star with people about.
    Tell the owner which they saw.
  - Take pictures, and a short run of frames, of each.
  - Give the pictures' paths in the report: the main session shows them to the owner.
- [ ] **Step 6: Commit** "Town: eight townsfolk walk Tallowwood's street, window-shop, chat and sit, and are home by
  five".

---

### Task 7: Two PCs, ten friends, an old save, and the record

**Files:**
- Modify:
  - `CHANGELOG.md` (at its end of `## Next version`, made if it isn't there);
  - `docs/superpowers/specs/2026-12-16-town-design.md` (a new section, "Calls made for town step 3 (23 December 2026)");
  - `docs/game-plan.md` (the playtest list gains a line);
  - `website/lib/words.ts` (a line under "Next update", never "Out now": the owner's rule for big changes).

- [ ] **Step 1: Two PCs agree** (Review Focus 1, 4). A throwaway script with two sessions, as `tests/playing_together.gd` makes
  them, or two real game windows: the host in town at 15:00, and a friend who joins at the stop and then rides in. At the
  same moment:
  - the days are the same, and the clocks within a quarter of a real second;
  - each townsperson whose pose isn't away is drawn on both, and no further apart than that much walking;
  - nothing the host sent has a townsperson in it, and `state.town`'s keys are step 2's: `["shown", "since", "found",
    "changes_on", "trips", "told", "remembers"]`.
- [ ] **Step 2: An old save.** A `state.town` as step 2 saved it (every one of the first 20 finds found, six ordinary pieces
  from the first three, `changes_on` 4) loads unchanged, and on the change day two of the ten new finds go up: `"Bert's got 2
  new things in."`
- [ ] **Step 3: Ten friends in town.** In a game window, ten people walking the footpaths with the eight townsfolk and five
  keepers: print the mean, the slowest 1 in 100 and the slowest frame, `TownFolk.step`'s mean and slowest, and the same with
  no townsfolk. Numbers for the owner, not a pass or fail.
- [ ] **Step 4: Pictures from both PCs** at the same moment, at 2 pm: the townsfolk stand in the same places.
- [ ] **Step 5: Write the record.**
  - **CHANGELOG** (the owner's voice, Australian English): "Tallowwood's main street has its own people now. They stroll,
    window-shop, pop into the shops, stop for a chat, sit on the benches, and are all home by the time the shops shut."
    "There's bunting across the street, a local in one of Col's camp chairs, and a barber's and a draper's at either end."
    "Bert has ten more finds, thirty in all, and more ordinary pieces that keep changing once the finds are gone."
  - **game-plan.md**, under the town playtest lines: "Town step 3 (23 December 2026): does the street feel lived in, or do
    the townsfolk look like they're on a loop?"
  - **The spec's new section:** this plan's thirteen calls, each with why and its undo, Task 7's numbers, and what's open for
    the owner (call 11, and whether to raise `HOW_MANY`).
  - **The website's "Next update":** one plain line about the town's own people.
- [ ] **Step 6: Commit** "Town step 3: checked with friends and an old save, timed, and written down".

---

### Task 8: In out of the rain

Added on 23 December 2026, on the owner's word: "Fix the rain first".

**Files:**
- Modify: `rules/weather.gd`, `rules/townsfolk.gd`, `view/town/town_folk.gd`; `CHANGELOG.md` and the spec.

**What must be true:**
- `Weather.rains(number, day, forced)` gives when rain can be seen falling: once it's at least `SEEN` strong. forced is what
  `Weather.forced_in` gives.
- `Townsfolk.day_of(who, day, number, forced = null)`. Each choice goes by the weather at that moment, never by what's coming:
  - A choice made while it rains uses `RAIN_LIKES`: windows, shops, and "shelter" or "shelter_chat" under a verandah at `NORTH_STOPS`.
  - A stop in the open ends as rain starts, with the usual `SETTLE` out of it, and is skipped if it's raining as they get there.
  - A walk is always finished.
- `shelters()` are the places to wait, `SHELTERS_APART`, with room for a pair. `shelters_of` deals them out by day, so nobody shares
  one. Someone coming in from the open goes to the nearest of theirs.
- A day with no rain has exactly the legs it had before. When the host changes the weather, every leg before that hour stays as it
  was, and nobody moves more than `TownFolk.SNAP`. Only the last change of a day is kept, so a second one may put people down afresh.
- The sitter waits out the rain for as long at a time as they'd sit (`wait_out`).
- Everyone's still home by five. Only the sitter may go home a little earlier for rain, from about half past three, as a long wait doesn't fit late in the day.
- The view works the days out again when the number or the set weather changes, one a frame. Nothing is sent or saved.

- [x] Built, checked over 400 wet, showery and stormy days and 300 dry ones, and looked at in a game window.

---

## Self-review notes

- **Spec coverage:** townsfolk, about eight, walking, window-shopping, in and out of shops, chatting in pairs, on
  benches, each with their own walk and speed, pausing and wandering (Tasks 4 to 6; turning back dropped, call 3); never
  saved and only drawn in town (Tasks 4 to 7); "as far as testing allows" (`HOW_MANY`, Task 7's numbers); the three things
  on show (Tasks 3 and 6); Bert's to 30 and ordinary pieces that vary (Tasks 1 and 2); closed fronts (Task 3);
  keepers who remember (step 2, call 12).
- **Review rulings:** R1 (Task 5's `LIKES`, `test_likes_add_up_to_one`, `test_everyone_does_everything`); R2 (call 3,
  Task 5's loop, `test_the_street_empties_by_five`, `test_a_stay_is_cut_short_for_five`); R3 (call 4, Task 6's
  placing); R4 (call 13, `FOLLOWS`, `SOUTH_WALK`); R5 (call 13, `test_no_crossing_where_the_cab_drives`); R6 (`SETTLE`,
  `test_nobody_jumps`); R7 (`test_the_same_on_every_pc`, `test_two_pcs_see_the_same_townsfolk`); R8 (call 10, Tasks 5
  to 7); R9 (`way_is_clear`, 12 days, 30 s); R10 and R12 (Task 1); R11 (Tasks 4 and 5); R13 (Task 4's looks test, and
  every test's key assertion); R14 (`seat_spot`, `arrive()`, `AWAY_Y`); R15 (`ID_FROM`); D1 (call 1); D2 (call 3); D3
  (call 6, Tasks 3 and 6); D4 (call 11, Task 7); D5 (call 8).
- **Not built:** the spec's held-back ideas; townsfolk who talk or know you (a non-goal); Dot's pots out front (call 6);
  stepping aside and turning back (calls 3 and 4).
- **Drop first if over time:** the barber's neon; then the draper (one closed front meets "one or two").

### The project's six checks, applied to this plan

- **Out of scope:** everything is in the spec's step 3 or its outline gains. The biggest part is the fifteen looks
  (Task 2), like step 2's Tasks 3 and 4. The townsfolk are one pure rules file and a view change: no new network path,
  save field or host system.
- **Unbalanced** (recomputed): the fifteen new pieces count for nothing near a seat, seat nobody and are never lit, so
  `Rest` sees no change. Prices run $25 to $90, inside steps 1 and 2's $25 to $150. 14 big and 16 small keep the three
  floor spots and three shelves fed. All 30 are seen after 36 game days, against the spec's "roughly 36", on call 8's
  assumptions. `LIKES` rows add up to 1, so each choice comes up as often as its weight says.
- **A bad idea?** Townsfolk never block, buy or need anything, so nobody's held up, and a friend at the stop loses
  nothing. The street is empty by five, so it never tempts anyone past the last cab. The risk is that eight people on a
  nine-minute day read as a loop: each day's plan is new, the stops are dealt out afresh, the playtest line asks, and
  `HOW_MANY` can grow. The barber's star mostly glows on an empty street; that's the owner's to weigh (call 6).
- **Too close to another game:** Stardew Valley's villagers keep daily schedules and talk to you; Animal Crossing's
  wander their town and know you. Ours are nameless, silent locals in a Queensland country street, there for the feel of
  the place, while the keepers and truckers are the ones who know you. Shared genre idea only.
- **Costly in multiplayer:** nothing is sent, so it's the same for 1 to 10 players, whoever's on, joining midway or from
  an old save. Ten friends in town make 23 figures, which Task 7 times. Each townsperson is drawn exactly at
  their pose, so at the same clock PCs agree exactly, tested across two sessions with the clocks checked within a
  quarter of a second, and no PC's other random draws can change it.
- **Broken?** Every task has a check script or a parse check, a look in a game window with pictures, and a fresh reviewer. No
  tests are written or run, by the owner's word.
