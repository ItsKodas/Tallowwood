# Deeper cooking, step 2: food that keeps (part two) — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Food goes where it keeps best, and rotten food leaves without anyone being told to clear it:
- fridges take any food;
- a small mark and the hover words say where a food should be kept;
- rotten food has its own Waste chip;
- the Stocker carries rotten food to a bin, shop shelves first;
- counter and prep staff do the same in quiet moments;
- staff plates never vanish;
- the Storage app warns about food that goes off before tomorrow.

**Architecture:**
- Step 1 left every food slot stamped (`day`, `off`, `at`), and `rotten_food` tagged `"Waste"` with no chip.
- This step widens the fridge's `only` list and lets a set-up back-store fridge be a source.
- It teaches `Stocking` and `Trips` one new kind of trip, the bin run. A bin run picks rotten stacks up from storage, piles
  and pallets, and ends with one drop at a bin. There it throws them out through one shared `Homestead` function.
- Rotten food leaves the ordinary stocking rules altogether: it is never a survey source, a stray or a tidy load. Only bin
  runs move it.
- The mark is drawn in the shared `SlotRow` from one new rule, `Ages.best_place`, so it looks the same everywhere food is
  shown.

**Tech Stack:** Godot 4.8, GDScript, the project's own test runner (`game/tests/run.gd`).

**Spec:** `docs/superpowers/specs/2026-12-19-deeper-cooking-design.md`: "Food that keeps" (Throwing out, Where food can go,
What you see on a food), "Staff", and "Building it in steps", step 2.

## Calls made for the owner (this plan)

Each is recorded in the spec's step list as well. To undo any of them, follow the note given.

- **The freezer and the Frozen tag move to step 3.** In step 2 nothing yet goes in a freezer: wings come in step 3, steak,
  ham and cheese in step 4, frozen food in step 5. Step 3 adds the freezer with its first food. To undo: add it here as an
  empty build.
- **Where food "should be kept"** is the place where it lasts longest. If places tie, food is fine on a shelf and gets no
  mark:
  - lettuces, radishes, strawberries, tomatoes, loaves, wraps and the cold dishes keep best in a fridge;
  - pumpkins, pineapples and rotten food get no mark.
- **The mark is a tiny fridge in the slot's top-right corner.** The other corners are taken: the key number is top-left,
  the count bottom-right and the water bar along the bottom edge, and quality may use the bottom-left later.
  - The mark is bright in a storage slot that isn't the food's best place.
  - It is faint everywhere else: in the right place, in the hotbar, the backpack and hands, and on the Storage app's
    summed row.
- **The hover words name the place** when food isn't where it keeps best. "Keep it in a fridge." comes before the time
  words.
- **The Stocker never puts anything into a fridge in this step.** Fridges are filled by hand. A set-up fridge (`takes` not
  null) in the back store is a *source*, like a crate. The plan reviewer found that letting fills into a fridge set for
  "Meal, Produce" crams it full and stops prep (`NO_FRIDGE`). To undo: let menu needs, capped at `BATCHES` lots, drop into
  a set-up kitchen fridge.
- **A bin run needs a bin.** With no bin, rotten food stays where it is, and the Storage app says so.
- **Rotten food carried by staff is never put into a shop's storage.** A bin run that can't reach its bin tries:
  1. another bin;
  2. back where the food came from;
  3. a back-store storage that will take it;
  4. a pile.
- **A plate staff can't put back** (its fridge gone, full, or no longer set for that dish) tries:
  1. the counter's other fridges;
  2. then any fridge on the land that wants that dish and has room;
  3. else it becomes rotten food, through the same `put_down_rotten` used at bedtime, and counts in "went rotten".

  Today it vanishes.
- **The prep strip gets its marks in step 3**, when the strip grows stations. It draws no stages today.
- **Nothing clears a sign's rotten stock by itself** unless there is a Stocker, or counter or prep staff within 20 tiles. A
  solo player with no staff clears it by hand, or with "Throw out the rotten" at a bin within 4 tiles.

## Global Constraints

- **Running tests.**
  - Run tests from `game/`, always under `timeout`, using this worktree's `game/override.cfg` (it exists and is
    git-excluded). For one file: `timeout 300 godot_console --headless --path . -s tests/run.gd -- res://tests/test_x.gd`.
  - The controller runs the full suite; implementers don't.
  - After adding a new `class_name` or a new test file, run `timeout 300 godot_console --headless --path . --import` first.
  - If a run prints the same error over and over, stop it at once by its pid.
- **Working rules.**
  - TDD: write the failing test, see it fail, then write the code.
  - Commit after each task with "Food that keeps: ...", ending with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
  - Never use `git stash`. Never push.
- **Host-authoritative.** Trips, binning and rotting run on the host. PCs read stamps, marks and warnings, and work them out
  themselves. Nothing new is sent.
- **Game text.** All in-game words are pixel text (`Brush`, `Chunky`, `ChunkyButton`, `Brush.tip`). No he/she/they.
- **Lives** are unchanged from step 1 (`Ages.LIVES`). Use them; don't copy the numbers.
- **Stay clear of** counters' queues and tickets, the menu board and the Y screen; the business-management session owns
  them. Counter and prep staff's quiet-moment help (`Staff._help`) is ours to extend.
- **Exact words**, verbatim:
  - Hover, for food out of its best place, before the time words: "Keep it in a fridge."
  - Storage app lines: "1 goes off before tomorrow." or "%d go off before tomorrow.", then "%d rotten. Throw it in a
    bin.". With no bin on the land, the second line is "%d rotten. Build a bin to throw it out.".
  - The fridge's `about`: "Keeps food cold, so it lasts longer, and what's made till tomorrow night." Its key hint on hover
    (main.gd ~1430) reads the same as a crate's when the slot isn't a dish.
- **Test files that exist** for the areas touched: test_stocker, test_stocker_trips, test_stocker_lost, test_stocking,
  test_staff, test_staff_helping, test_storing, test_storing_land, test_homestead, test_kitchen, test_zones_kitchen,
  test_bin, test_bin_panel, test_food_looks, test_food_final_fixes, test_storage_app, test_storage_map,
  test_settings_storage, test_backpack_screen.
- **Things to know before starting:**
  - `Things.BUILDS` is a `const`, so lists in it must be constant expressions.
  - The bin's entry has no `slots`. Never pass a bin to `Trips._room`, `Stocking._room` or `put_held`.
  - `Stocking._tidy_kind` caches by kind name, so any rule that depends on a build's own setup must be checked per build.
  - The trip shape puts `kind` on drops, not pick-ups (`Trips._kind_of`).

## Review Focus

1. **A bin run that goes wrong halfway.** The bin is pulled down, someone else bins the food first, or the bin can't be
   reached. Expected: the trip ends cleanly, nothing is lost, rotten food never lands in a shop-zone storage it didn't come
   from, and an unreachable bin isn't tried again and again (`held.skip`). Pinned in Task 4.
2. **Fridges filling up and starving the kitchen.** A kitchen fridge set to "Meal, Produce", with a shop short of tomatoes.
   Expected: the Stocker never drops into it. Pinned in Task 2.
3. **Rotten food moving the wrong way.** With no bin, tidy must not carry rotten food to the back store. A shop crate set to
   Waste must not be "filled" with back-store rot. Strays never list rotten food. Pinned in Tasks 1 and 2.
4. **A plate counted twice.** At bedtime, a plate staff can't put back rots once, not twice. Pinned in Task 5.
5. **Two staff, one stack.** Two Stockers, or a helper and a Stocker, plan the same rotten stack. Expected: `held` stops the
   second plan. One who arrives to an empty slot takes nothing, and the trip moves on. Pinned in Task 4.

---

### Task 1: The Waste chip, and rotten food out of the ordinary rules

**Files:**
- Modify: `game/rules/storing.gd` (TAGS, `strays`)
- Modify: `game/rules/stocking.gd` (`survey` sources, `tidy` sources)
- Modify: `game/view/panels/phone/storage_app.gd` (chip row, only if needed)
- Modify: `game/tests/test_storing.gd`, `game/tests/test_food_final_fixes.gd`
- Test: `game/tests/test_waste.gd`

**Interfaces:**
- Produces:
  - `"Waste"` is the last entry in `Storing.TAGS`.
  - `Storing.strays` never lists `Ages.ROTTEN`.
  - `Stocking.survey` never counts rotten food as a source.
  - `Stocking.tidy` never picks it up.

- [ ] Step 1: Write the failing tests in `test_waste.gd`:
  - `test_waste_is_a_tag`.
  - `test_a_crate_can_be_set_for_waste`: a crate set to Waste wants rotten_food and not tomatoes.
  - `test_a_food_crate_still_turns_rotten_away`.
  - `test_waste_chip_shows_for_a_crate`: find it the way `test_storage_app.gd` finds the "Wood" chip.
  - `test_rotten_is_never_a_stray`: a crate set to Food holding rotten food has no strays.
  - `test_tidy_leaves_rotten_alone`: there is no bin, a crate set to Food holds rotten food, and there is an Anything crate
    in the back store. `Stocking.tidy` gives `{}`.
  - `test_no_fills_of_rot`: a shop crate is set to Waste and rotten food sits in the back store. `Stocking.plan` gives no
    trip carrying rotten food.
- [ ] Step 2: Implement. Fix `test_food_final_fixes.gd` (`not "Waste" in TAGS` is now wrong) and `test_storing.gd`'s
  known-tag check.
- [ ] Step 3: Check that 10 tags plus "Anything" wrap inside the Storage app panel. Fix the layout only if a test or an
  overflow shows it doesn't.
- [ ] Step 4: Run test_waste, test_storing, test_storage_app, test_food_final_fixes, test_settings_storage,
  test_storage_map, test_stocking and test_stocker. All pass.
- [ ] Step 5: Commit "Food that keeps: a Waste chip".

### Task 2: Fridges take any food

**Files:**
- Modify: `game/rules/things.gd` (fridge `only` and `about`)
- Modify: `game/rules/stocking.gd` (back-store fridges as sources, about line 107; `_tidy_kind` per build, about line 1011)
- Modify: `game/view/main.gd` (~1430, the fridge key hint for non-dishes)
- Modify: `game/tests/test_storing.gd:27` and the `test_storage_app.gd` fridge chip tests (they pin `["Meal"]`)
- Test: `game/tests/test_fridge_food.gd`

**Interfaces:**
- Consumes: `Ages.is_food`, `Dishes.ALL`, `Things.PRODUCE` (or whatever constant lists the produce).
- Produces:
  - The fridge's `only` is a constant list: `Dishes.ALL` + produce + `["loaves", "wraps"]`. A test checks it equals
    `Dishes.ALL` + every `Things.STORABLE` item where `Ages.is_food` is true, as sets. `rotten_food` is not in it: rotten
    food that rots in a fridge stays there, but none can be put in.
  - A fridge is never a Stocker destination: no fills, no menu needs, no tidy drops.
  - A fridge in the back store whose `takes` isn't null is a survey and tidy *source*, like a crate.

- [ ] Step 1: Write the failing tests in `test_fridge_food.gd`:
  - `test_a_fridge_takes_produce`: storing tomatoes into a fridge by the player's store request (as
    `test_storing_land.gd` does for a crate) works. After an Ageing pass the slot is `at: "fridge"`.
  - `test_a_fridge_turns_tools_and_rotten_away`: planks, a hoe and rotten food answer `WONT_TAKE`.
  - `test_fridge_only_is_all_food_and_dishes`: compare it as sets with the computed list.
  - `test_fridge_chips`: `Storing.tags_for("fridge")` equals the TAGS carried by the `only` items, in TAGS order. Compute
    the expected value; don't write a literal.
  - `test_a_set_fridge_by_the_kitchen_is_never_filled`: in the kitchen zone, in reach of the prep table, a fridge set to
    "Meal, Produce" has 6 free slots. A shop is short of tomatoes, and the back store has 40. No Stocker plan drops into the
    fridge.
  - `test_stocker_fetches_from_a_back_store_fridge`: a back-store fridge set to Produce holds lettuces, and a shop crate is
    short of lettuces. The plan picks up from the fridge.
  - `test_an_unset_fridge_is_left_alone`: a back-store fridge with no setup holding lettuces is not a source.
  - `test_plates_still_fit`: a fridge holds 6 stacks of produce and has 2 free slots. `Kitchen.fridge_room` counts room for a
    dish, and `plate_in` uses a free slot.
  - `test_prep_cooks_from_a_fridge`: this already passes, because `cooks_from` takes in zone fridges. It is a guard, so
    don't change code for it.
- [ ] Step 2: Implement. Change the `about` text, and the key hint for a non-dish fridge slot.
- [ ] Step 3: Run test_fridge_food, test_storing, test_storing_land, test_storage_app, test_kitchen, test_zones_kitchen,
  test_stocking, test_stocker, test_moving_ages and test_ageing. All pass.
- [ ] Step 4: Commit "Food that keeps: fridges take any food".

### Task 3: The corner mark and the place words

**Files:**
- Modify: `game/rules/ages.gd` (`best_place`; `words` takes a place)
- Modify: `game/view/screen/slot_row.gd` (`place`, `mark_of`, `_draw_mark`, `in_fridge` getter and setter)
- Modify: `game/view/panels/storage_panel.gd` (sets the row's place for any storage)
- Test: `game/tests/test_food_marks.gd`

**Interfaces:**
- Produces:
  - `static func best_place(item: String) -> String` in `Ages`:
    - a `LIVES` item gives the place with the longest life, or `""` on a tie;
    - a dish gives `"fridge"`;
    - anything else gives `""`.
  - `static func words(slot: Dictionary, place := "") -> String` in `Ages`. The second parameter used to be
    `in_fridge: bool`; update every caller. When `place != ""` and `place != best_place(item)` and `best_place != ""`, the
    words start with "Keep it in a fridge." and a space. The time words follow, as now.
  - `SlotRow.place: String`:
    - `""` for hands, the hotbar, the backpack and the Storage app;
    - `Ages.place_of(build.what)` for a storage panel.

    `in_fridge` stays as a property whose getter is `place == "fridge"` and whose setter sets `place` to `"fridge"` or
    `""`. test_food_looks writes it.
  - `static func mark_of(slot, place: String) -> int` in `SlotRow`: 0 for none, 1 for faint, 2 for bright. It is 0 when
    `best_place(item) == ""`. It is 2 when `place != ""` and `place != best_place`. Otherwise it is 1.

- [ ] Step 1: Write the failing tests in `test_food_marks.gd`:
  - `test_best_place`: lettuces gives "fridge"; pumpkins ""; garden_salad "fridge"; rotten_food ""; planks "".
  - `test_mark_is_bright_out_of_place`.
  - `test_mark_is_faint_in_place_and_in_hands`.
  - `test_no_mark_without_a_best_place`.
  - `test_words_name_the_place`: lettuces on a shelf start "Keep it in a fridge."; in a fridge or in hands they don't.
  - `test_storage_panel_sets_the_place`: a crate's row gives "shelf", a fridge's "fridge", the hotbar's "".
  - `test_draw_draws_the_mark`: draw the row in a SubViewport, or spy on `_draw_mark`. It is drawn for a lettuce slot and
    not for a pumpkin slot. Don't grep the source.
- [ ] Step 2: Implement the mark. It is a tiny pixel fridge, about 3×4 `each`, drawn after the picture and the count, and
  inset 1 pixel from the border in the top-right.
  - Bright is the stray colour, `StorageMap.STRAY`.
  - Faint is the slot border colour at low alpha.
  - No text.
- [ ] Step 3: Run test_food_marks, test_food_looks, test_ages, test_backpack_screen, test_storage_app, test_bin_panel and
  test_food_final_fixes. All pass.
- [ ] Step 4: Commit "Food that keeps: a mark for where food keeps".

### Task 4: The Stocker takes rotten food to the bin

**Files:**
- Modify: `game/rules/stocking.gd` (`bin_run`, new)
- Modify: `game/sim/trips.gd`:
  - the "bin" drop in `_drop`, before `_is_for`;
  - `_pick_up` for a trip whose drop is "bin";
  - the rotten fallback in `_fall_back`, `put_away_now` and `_next_back`.
- Modify: `game/sim/staff.gd` (`_stock` order with fall-through)
- Modify: `game/sim/homestead.gd` (one shared `throw_away(many: int) -> void` that adds to `today.thrown_out`, used by the
  "bin" and "throw_out" requests and by trips)
- Test: `game/tests/test_bin_runs.gd`

**Interfaces:**
- Consumes: `Homestead.BIN_REACH`, `trips.held` (`from`, `skip`), the trip shape that `Stocking.plan` returns, and
  `Stocking.STACKS`/`THINGS`/`STOPS`/`HELPER_STACKS`/`HELPS_WITHIN`.
- Produces:
  ```
  static func bin_run(state: Dictionary, from: Vector2, held: Dictionary, only: Variant = null,
      limits := [STACKS, THINGS, STOPS], post := Vector2.INF, within := 0.0) -> Dictionary
  ```
  - It returns a trip in `plan`'s shape, with `zone: 0`, or `{}`.
  - Sources are rotten stacks in any storage (fridges and stockpiles included), rotten piles and pallets, less what
    `held.from` already holds.
  - With `only` (a `{id: true}` set, like `survey`'s), only those sources count.
  - With `within > 0`, both the sources and the bin must be within `within` tiles of `post`.
  - It ends with one drop of kind `"bin"` at the reachable bin nearest the last pick-up. Bins in `held.skip` are left out.
  - There is no bin means `{}`.
- Trips: a load from a bin run that can't be dropped at its bin tries, in order:
  1. another bin;
  2. back where it came from;
  3. a back-store storage that takes it;
  4. a pile.

  It never goes to a shop-zone storage it didn't come from. The same order applies in `put_away_now` and `_next_back`, for
  any carried rotten food.

- [ ] Step 1: Write the failing tests in `test_bin_runs.gd`:
  - `test_no_bin_no_run`.
  - `test_a_run_bins_rotten_from_storage`: a crate holds 3 rotten food and 5 tomatoes, with a bin 10 tiles away. A Stocker
    works it through. The crate keeps its 5 tomatoes, and `today.thrown_out == 3`.
  - `test_shop_shelves_first`: a shop crate holds rotten food, a shop needs tomatoes, and the back store has some. The
    Stocker's first trip is the bin run for the shop crate. A back-store rotten stack waits until stocking is done.
  - `test_the_bin_goes_away_midway`: a second bin exists, so the load goes there. Then with no second bin, the load goes
    back to the crate it came from. The rotten count is the same before and after, and no shop crate it didn't come from
    holds rotten food.
  - `test_an_unreachable_bin_is_skipped`: the bin is walled in. After one failed try it is in `held.skip`, and `bin_run`
    gives `{}` until the skip ends.
  - `test_two_stockers_one_stack`.
  - `test_an_emptied_stack_ends_the_trip`: empty the slot by hand before the Stocker arrives. Nothing is lost and there is
    no error.
  - `test_rotten_pile_and_pallet_are_binned`.
  - `test_old_save_food_crate`: a crate set to Food holds rotten food. It goes to the bin, not the back store.
- [ ] Step 2: Implement `bin_run`, the trip kind and the fallback. At the bin, the drop calls `throw_away`.
- [ ] Step 3: In `staff.gd` `_stock`, go down this list. If one gives no trip, or `trips.start` refuses it, try the next:
  1. a bin run with `only` = shop-zone storage, using `Stocking._zones_stocked` and `_places` to tell which;
  2. `Stocking.plan`;
  3. a bin run anywhere;
  4. `tidy`.
- [ ] Step 4: Run test_bin_runs, test_bin, test_stocker, test_stocker_trips, test_stocker_lost, test_stocking,
  test_staff_helping, test_moving_ages and test_food_final_fixes. All pass, apart from the known timing tests under load.
- [ ] Step 5: Commit "Food that keeps: the Stocker bins rotten food".

### Task 5: Counter and prep staff bin in quiet moments; plates never vanish

**Files:**
- Modify: `game/sim/staff.gd` (`_help`, `_put_back`, `put_plates_back`, the job-change path ~215 and the mismatch path ~401)
- Test: `game/tests/test_staff_binning.gd`

**Interfaces:**
- Consumes:
  - `Stocking.bin_run(state, from, held, null, [HELPER_STACKS, 1, 1], post, HELPS_WITHIN)` from Task 4;
  - `Kitchen.fridges_for_counter`, `Storing.wants`, `Bag.room_for`;
  - `Homestead.put_down_rotten(many, near) -> int` (it stores rotten food anywhere that takes it, else in a pile near
    `near`, and returns how many found nowhere).
- Produces: `_put_back(walker) -> bool` returns true when the plate went into a fridge. It tries:
  1. the plate's own fridge;
  2. the counter's other fridges (`fridges_for_counter`);
  3. any fridge on the land that `wants` the dish and has room.

  It never makes rotten food itself. Every caller handles a false return in one place: `put_down_rotten(1, walker.at)` and
  `today.rotted += 1`. `put_plates_back` (bedtime) keeps returning its count to `end_day` as now, so nothing is counted
  twice.

- [ ] Step 1: Write the failing tests in `test_staff_binning.gd`:
  - `test_counter_staff_bin_when_quiet`: no customers, rotten food in a crate within 20 tiles of the counter, and a bin
    within 20 tiles. The counter's staff bins it, and `thrown_out` goes up.
  - `test_a_far_bin_is_not_used_by_helpers`: the bin is 40 tiles from the counter. No helper bin run.
  - `test_they_come_back_for_a_customer`: a driver queues mid-run. `_call_back` brings them back. The rotten food ends in a
    bin, or back where it came from, never in another shop crate.
  - `test_a_plate_with_no_fridge_goes_to_another`.
  - `test_a_plate_with_no_fridge_at_all_rots`: 1 rotten food appears (stored or piled), and `today.rotted` goes up by
    exactly 1.
  - `test_bedtime_counts_a_lost_plate_once`: at end_day, with no fridge left, `today.rotted` goes up by 1 and 1 rotten food
    appears.
  - `test_job_change_keeps_the_plate`.
- [ ] Step 2: Implement. In `_help`, the stock help goes first, as today. With no trip, try the helper bin run.
- [ ] Step 3: Run test_staff_binning, test_staff_helping, test_staff, test_kitchen, test_bin_runs and test_zones_kitchen. All
  pass, apart from the known timing tests.
- [ ] Step 4: Commit "Food that keeps: staff bin when it's quiet".

### Task 6: The Storage app warns

**Files:**
- Modify: `game/rules/ages.gd` (`goes_off_soon`, `rotten_in`)
- Modify: `game/view/panels/phone/storage_app.gd` (`_fill` and the strays line)
- Modify: `game/view/panels/phone/storage_map.gd` (a mark on storage that holds rot or food going off)
- Test: `game/tests/test_storage_warning.gd`

**Interfaces:**
- Produces:
  - `static func goes_off_soon(slots: Array, place: String) -> int` in `Ages`. It counts food that won't last until 6:00
    tomorrow:
    - for produce, `hours_left` is less than the hours from `now` until the next 6:00;
    - a dish counts unless it is in a fridge (`place == "fridge"`) and was made today.
  - `static func rotten_in(slots: Array) -> int` in `Ages`.
  - The app's summed stacks carry `Bag.oldest` of what they sum.
  - The map's mark is on for a storage when `goes_off_soon` for non-dishes, plus `rotten_in`, is over 0. Yesterday's
    plates in a fridge alone don't turn it on, so it isn't on every morning.

- [ ] Step 1: Write the failing tests:
  - `test_goes_off_soon_counts`: at 14:00, 3 lettuces with off at now+10 and 2 tomatoes with off at now+50 give 3.
  - `test_dish_rule`: a dish in a fridge made today gives 0, made yesterday 1, and on a shelf 1.
  - `test_app_shows_the_lines`: the app shows "3 go off before tomorrow." With 1 lettuce, it shows "1 goes off before
    tomorrow.". With 2 rotten food and a bin, it shows "2 rotten. Throw it in a bin.". With no bin, it shows "2 rotten.
    Build a bin to throw it out.".
  - `test_sums_carry_the_oldest`.
  - `test_map_marks_the_crate`: the mark is on for the crate and off for planks. It is off for a fridge with only yesterday's
    plates. Read it the way `test_storage_map.gd` reads the stray mark.
- [ ] Step 2: Implement.
  - The lines go with the strays line, in the same colour.
  - The map mark matches the stray mark's style, in its own spot. Draw both if both apply.
- [ ] Step 3: Run test_storage_warning, test_storage_app, test_storage_map, test_settings_storage and test_ages. All pass.
- [ ] Step 4: Commit "Food that keeps: the Storage app warns".

### Task 7: See it working, and the final review

The controller does this task, not a subagent.

- [ ] Run the full suite: `timeout 3300 godot_console --headless --path . -s tests/run.gd -- res://tests 3000`.
- [ ] Open a game window at `--position 4640,90` with this worktree's `override.cfg`, using a git-excluded try-out script.
  Set up:
  - a fridge with produce and plates;
  - a shop crate with rotten food, plus a bin;
  - a Stocker.

  Take screenshots of:
  - the marks, bright in a crate and faint in the fridge;
  - the hover words;
  - the Waste chip;
  - the Stocker on a bin run;
  - the Storage app's lines.

  Save them to the notes folder under `food-keeps-two-shots/`. Close only the Godot instance you started, by its pid.
- [ ] Run the final whole-branch review on the most capable model, then one fix wave and a scoped re-review.
