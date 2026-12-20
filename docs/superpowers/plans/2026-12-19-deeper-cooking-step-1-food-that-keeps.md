# Deeper cooking, step 1: food that keeps (part one) — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every food has an age; produce turns into rotten food when its life runs out; dishes keep counting nights by the
day they were made; rotten food goes in a wheelie bin; every food slot shows its stage on its own picture, with words on
hover.

**Architecture:** A food slot keeps `day` (the game day it was made or picked), and once the host has stamped it, `off`
(the game hour it rots at the rate of where it is) and `at` (`"shelf"`, `"fridge"` or `"freezer"`: the place that rate is
for). A food slot with no `day` is "fresh, today": that keeps fresh goods and every existing test's `{item, count}` slots
working. Stacks merge only with the same item and the same day. A host-only pass (`Ageing`) runs once a game hour and at
the end of the day: it stamps unstamped food, re-rates food that changed place, and turns food past `off` into
`rotten_food`. Nothing is sent unless a slot really changed. Dishes don't use `off`: they count nights, by `day`, in the
existing overnight `Kitchen.spoil`. Moving goods never makes food fresher: anything that takes food and puts it somewhere
else carries the oldest stamp it took.

**Tech Stack:** Godot 4.8, GDScript, the project's own test runner (`game/tests/run.gd`).

**Spec:** `docs/superpowers/specs/2026-12-19-deeper-cooking-design.md` ("Food that keeps", "Building it in steps", step 1).

## Global Constraints

- Run tests from `game/`, always under `timeout` and with this worktree's `game/override.cfg` (own user folder, no file
  log; it exists and is git-excluded): `timeout 1200 godot_console --headless --path . -s tests/run.gd` for the suite,
  `timeout 300 ...` for anything shorter. Read `tests/run.gd` for how to run one file. After adding a file with a new
  `class_name` or a new test file, run `timeout 300 godot_console --headless --path . --import` first. A run printing the
  same error over and over is stopped by its pid at once.
- Baseline: run the full suite once before Task 1 and write the passed count in the ledger; every task ends with the suite
  at that count plus its new tests, and no failures.
- TDD: write the failing test, see it fail, then the code. Commit after each task: "Food that keeps: ...", ending with
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Never use bare `git stash`. Never push.
- Host-authoritative: everything that changes an age or makes rotten food runs on the host only. PCs only read stamps.
- All in-game words are pixel text (`Brush`, `Chunky`, `ChunkyButton`, `Brush.tip`). No he/she/they in game text.
- Numbers, exactly (game hours; a game hour is `Day.SECONDS_AN_HOUR` = 60 real seconds; `Pages.now(state)` is
  `day * 24 + hour`):

| Item | `"shelf"` | `"fridge"` |
|---|---|---|
| `lettuces`, `radishes`, `strawberries` | 72 | 144 |
| `tomatoes`, `loaves`, `wraps` | 96 | 192 |
| `pumpkins`, `pineapples` | 240 | 240 |

  Dishes (`Dishes.ALL`): 1 night outside a fridge, 2 nights in one (today's rule). `rotten_food` never changes.
- Stages, from hours left (`off - now`): more than 24 = fresh (0); 24 or less = "use it today" (1); 8 or less = "on the
  turn" (2); `rotten_food` = rotten (3). A dish in a fridge made today is fresh; any other dish is "use it today".
- Step 1's fridge still takes only dishes (`only: Dishes.ALL`), but holds **8** stacks, old fridges included. Fridges
  taking any food, the freezer, corner marks, staff throwing out, the Storage app warning and the sign clearing are
  step 2, not this plan.
- Stay clear of counters, queues, tickets, the menu board and the Y screen (the business-management session owns them).

## Review Focus

1. **An age vanishing without a sound.** Today's code rebuilds slots as `{"item": .., "count": ..}` in `Bag.put`,
   `Bag.take_from`, `Bag.shift`, `Carry._put_in_rows`, `Homestead._spill` (about line 1113), `Homestead` slot moves
   (about line 1808) and `Trips` pile-making (lines ~233, ~389, ~585). Any one left as it is quietly makes old food fresh.
   Pinned in Tasks 2 and 3.
2. **Room that isn't there.** Code that works out free room as "a slot of the same item" (`Bag.room_for`,
   `stocking.gd` ~657-667, `homestead.gd` ~1095 and ~1804, `trips.gd` ~374-392) now overcounts, because yesterday's stack
   won't take today's goods. The Stocker would plan loads that don't fit. Pinned in Task 3 (`test_stocker_room_counts_days`).
3. **Old saves.** A save from today's build has unstamped food and fridges with `yesterdays`. It must open with nothing
   lost, the fridge's yesterday's plates still going off tonight, and food stamped once, never "fresh forever". Task 5.
4. **The night jump.** Sleeping jumps the clock from bedtime to 6:00. Food must age through it (it does, if `off` is an
   absolute game hour), and the morning card must count what rotted overnight. Task 4 and Task 5.
5. **Clients drawing stages.** A client only has the slots the host sent. Stages and words must come from `day`/`off`/`at`
   and the synced clock alone, and an unstamped slot must read as fresh. Task 7.

---

## Ledger

Keep `C:\Users\koda\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc\side-session-notes\local_3bab81c8-f754-476f-81bf-a2c0cd53ca7f\deeper-cooking-step-1-ledger.md`:
baseline count, each task's commit and test count, reviewer findings and what was done about them.

### Task 1: The rules of age (`Ages`)

**Files:**
- Create: `game/rules/ages.gd` (`class_name Ages`)
- Modify: `game/rules/things.gd` (add `rotten_food` to `ITEMS`)
- Test: `game/tests/test_ages.gd`

**Interfaces:**
- Produces:
  - `const LIVES := {item: {"shelf": hours, "fridge": hours}}` with the table's numbers.
  - `const ROTTEN := "rotten_food"`; `Things.ITEMS.rotten_food = {"name": "Rotten food", "tags": ["Waste"]}` (stacks 20,
    no price, not in `GOODS`, in `STORABLE`).
  - `static var today := 0` and `static var now := 0.0` — the clock every PC reads; `static func set_clock(state: Dictionary) -> void`
    sets both from `state.day` and `Pages.now(state)`.
  - `static func is_food(item: String) -> bool` — has a `LIVES` entry or is a dish (`Dishes.is_dish`).
  - `static func place_of(what: String) -> String` — `"fridge"` for `"fridge"`, `"freezer"` for `"freezer"` (no such build
    yet; keep the branch), else `"shelf"`.
  - `static func day_of(slot: Dictionary) -> int` — `slot.get("day", today)`.
  - `static func stamp(item: String, at: String, day := -1) -> Dictionary` — `{day, off, at}` for food just made or picked
    now (`day` defaults to `today`; `off = now + LIVES[item][at]`); `{"day": day}` only, for a dish; `{}` for anything else.
  - `static func moved(slot: Dictionary, to: String) -> Dictionary` — the slot's `{day, off, at}` re-rated for a new place:
    `share_left = (off - now) / LIVES[item][at]`, `off = now + share_left * LIVES[item][to]`. Unstamped slots: stamp as of now.
  - `static func older(a: Dictionary, b: Dictionary) -> Dictionary` — of two stamps, the earlier `day`, the earlier `off`.
  - `static func hours_left(slot: Dictionary) -> float`; `static func stage(slot: Dictionary, in_fridge := false) -> int`
    (0 to 3, per Global Constraints); `static func words(slot: Dictionary, in_fridge := false) -> String`.
  - Words, exactly: more than 48 hours left: `"Good for about %d more days."` (hours / 24, rounded down); 24 to 48:
    `"Good for about a day."`; 8 to 24: `"Use it today."`; 8 or less: `"On the turn. Use it soon."`; rotten:
    `"Rotten. Throw it in a bin."`; a dish in a fridge made today: `"Keep it in a fridge. Good till tomorrow night."`; any
    other dish: `"Goes off tonight unless it's in a fridge."`.

- [ ] **Step 1: Write the failing tests** in `game/tests/test_ages.gd`, one `func test_...(t)` each, setting
  `Ages.today`/`Ages.now` directly:
  - `test_lives_match_the_spec`: `Ages.LIVES.tomatoes == {"shelf": 96.0, "fridge": 192.0}`, and lettuces, pumpkins rows.
  - `test_stamp_now`: with `now = 30.0`, `today = 1`: `stamp("tomatoes", "shelf") == {"day": 1, "off": 126.0, "at": "shelf"}`;
    `stamp("garden_salad", "fridge") == {"day": 1}`; `stamp("planks", "shelf") == {}`.
  - `test_fridge_halves_the_rate`: a tomato stamped at hour 30 on a shelf, then `moved(.., "fridge")` at hour 54 (a quarter
    gone) has `off == 54 + 0.75 * 192`.
  - `test_older_keeps_the_worse`: `older({day 2, off 100}, {day 1, off 140}) == {day 1, off 100}` (and `at` from the first).
  - `test_stages_and_words`: hours left 50 → stage 0, `"Good for about 2 more days."`; 30 → 0, `"Good for about a day."`;
    20 → 1, `"Use it today."`; 5 → 2, `"On the turn. Use it soon."`; `{"item": "rotten_food"}` → 3.
  - `test_unstamped_is_fresh_today`: `day_of({"item": "tomatoes", "count": 2}) == Ages.today`, stage 0.
  - `test_dish_stages`: dish made today in a fridge → stage 0 and the fridge words; made yesterday in a fridge → stage 1;
    out of a fridge → stage 1 and `"Goes off tonight unless it's in a fridge."`.
- [ ] **Step 2: Import, run `test_ages.gd`, see it fail** (Ages not defined).
- [ ] **Step 3: Write `ages.gd`** with the interfaces above, and add `rotten_food` to `Things.ITEMS` and `STORABLE`.
- [ ] **Step 4: Run `test_ages.gd`: all pass. Run the full suite: baseline + new, no failures.**
- [ ] **Step 5: Commit** ("Food that keeps: the rules of age").

### Task 2: Slots keep their ages (`Bag`, `Carry`)

**Files:**
- Modify: `game/rules/bag.gd`, `game/rules/carry.gd`
- Test: `game/tests/test_bag_ages.gd`

**Interfaces:**
- Consumes: `Ages.day_of`, `Ages.older`, `Ages.is_food`.
- Produces (every existing caller keeps working unchanged; the new parameters are optional):
  - `Bag.same_stack(slot: Dictionary, item: String, like: Dictionary) -> bool` — same item, and for food the same
    `Ages.day_of`. `like` is a stamp (`{}` = fresh today).
  - `Bag.put(slots, item, many, like := {}) -> int` — onto `same_stack` stacks first. A stack that takes some keeps
    `Ages.older(itself, like)`; a new stack gets `like`'s fields (none when `like` is empty: unstamped = fresh today).
    Slots are changed by **merging** values into a copy, never rebuilt from item and count.
  - `Bag.room_for(slots, item, like := {}) -> int` — counts only `same_stack` stacks and empty slots.
  - `Bag.take(slots, item, many, took: Array = []) -> int` — **oldest first** for food (lowest `day_of`, then lowest `off`;
    unstamped counts as today), last slots first among equals and for non-food (today's order). Appends to `took` one
    `{"count": n, ...stamp}` record per stack it took from.
  - `Bag.take_from(slots, slot, many) -> int` keeps the slot's other fields on what's left.
  - `Bag.pour`, `pour_like`, `shift`: carry the source slot's stamp across (`like` = the source's `day`/`off`/`at`);
    `shift` only tops up a `same_stack` slot, otherwise swaps.
  - `Bag.stamp_of(slot: Dictionary) -> Dictionary` — the slot's `day`/`off`/`at` only.
  - `Bag.oldest(took: Array) -> Dictionary` — `Ages.older` over every record's stamp; `{}` for none.
  - `Carry.put(person, item, many, like := {})`, `Carry.put_in(person, list, item, many, like := {})`,
    `Carry.take(person, item, many, took: Array = [])`, `Carry.room_for(person, item, like := {})`, `Carry.landing(person,
    list, item, like := {})`, `Carry.pour_in`, `Carry.pour_like_in`: the same rules.

- [ ] **Step 1: Write the failing tests** in `test_bag_ages.gd`:
  - `test_days_dont_stack`: a row with `{tomatoes, 5, day 1, off 120, at shelf}`; with `Ages.today = 2`,
    `Bag.put(row, "tomatoes", 3)` makes a second stack, unstamped, count 3.
  - `test_same_day_keeps_the_older`: putting tomatoes stamped `{day 1, off 100}` onto `{day 1, off 120}` leaves one stack,
    `off 100`.
  - `test_take_oldest_first`: stacks of day 2 (slot 0) and day 1 (slot 3); `Bag.take(row, "tomatoes", 4, took)` empties
    the day-1 stack first and `took[0].day == 1`.
  - `test_take_from_keeps_the_stamp`: taking 1 of a stamped stack of 5 leaves 4 with the same `day`, `off`, `at`.
  - `test_shift_and_pour_carry_the_stamp`: dragging a day-1 stack onto an empty slot, and pouring it into another row,
    keeps `day 1` and its `off`; shifting it onto a day-2 stack swaps them instead of merging.
  - `test_room_counts_days`: a full row but one slot holding 19 yesterday's tomatoes: `Bag.room_for(row, "tomatoes") == 0`
    (fresh), `Bag.room_for(row, "tomatoes", {"day": yesterday}) == 1`.
  - `test_non_food_is_unchanged`: `Bag.put` of planks makes exactly `{"item": "planks", "count": n}`.
  - `test_carry_keeps_ages`: `Carry.pour_in` from a stamped storage slot into a person gives them a stamped stack.
- [ ] **Step 2: Run, see them fail.**
- [ ] **Step 3: Change `bag.gd` and `carry.gd`** as in the interfaces.
- [ ] **Step 4: Run `test_bag_ages.gd` and the full suite.** Old tests that compare food slots to exact
  `{"item", "count"}` dicts should still pass, because fresh food stays unstamped; fix any that don't by comparing item
  and count, never by loosening the new rules.
- [ ] **Step 5: Commit** ("Food that keeps: slots keep their ages").

### Task 3: Moving food never makes it fresher

**Files:**
- Modify: `game/sim/pockets.gd`, `game/sim/trips.gd`, `game/sim/homestead.gd` (`_spill` ~1105-1118, slot moves ~1800-1810,
  the room count ~1095), `game/rules/stocking.gd` (~657-667), `game/sim/staff.gd` (anything that carries goods by
  `{item: many}`), `game/sim/making.gd` (`store_for`, `put_away`, `stop` give-backs)
- Test: `game/tests/test_moving_ages.gd`

**Interfaces:**
- Consumes: Task 2's `took` and `like` parameters, `Bag.oldest`.
- Produces:
  - `Pockets.take(goods: Dictionary, took := {}) -> bool` — fills `took` with `{item: [records]}`.
  - `Pockets.give(goods, storage_first := false, likes := {}) -> bool` and `give_what_fits(goods, storage_first := false,
    likes := {}) -> Dictionary` — `likes` is `{item: stamp}`; each item goes in with its stamp.
  - A Stocker's load (`trips.gd`, `{item, many, from, cell}`) gains `"like": stamp` — the oldest stamp it picked up — and
    every put from a load (`_drop`, `_unload`, `_spill`, `put_back_in`, `put_away_now`) passes it on. Piles made from a
    load or a spill (`{"what": "pile", ... "slots": [...]}`) get the stamp in their one slot.
  - Every "is there room for this here" check in the files above calls `Bag.room_for(slots, item, like)` or
    `Bag.same_stack`, never `slot.item == item` alone.

- [ ] **Step 1: Write the failing tests** in `test_moving_ages.gd`, using the existing land helpers (see
  `tests/kitchen_land.gd`, `tests/test_stocker*.gd`, `tests/test_storage*.gd` for how lands, Stockers and zones are set up):
  - `test_stocker_keeps_ages`: yesterday's tomatoes in the back store, a shop shelf that wants tomatoes, a Stocker on shift:
    once carried, the shelf's tomatoes are `day == yesterday`.
  - `test_stocker_room_counts_days`: the shop shelf's only free room is on a stack of today's tomatoes; the back store holds
    yesterday's: the Stocker's trip doesn't plan more than fits, and nothing is left on the ground.
  - `test_spilled_pile_keeps_age`: goods spilled onto the ground from someone's hands keep their stamp in the pile, and
    picking the pile up keeps it again.
  - `test_put_away_keeps_age`: someone away at the end of the day has yesterday's lettuces in hand: after `store_for`, the
    storage they went into has them as yesterday's.
- [ ] **Step 2: Run, see them fail.**
- [ ] **Step 3: Thread the stamps** through the files listed. Use `grep -n "\"item\": " game/sim game/rules` and
  `grep -n "\.item == " game/sim game/rules` to find every place a slot is built or room is counted; each one either
  passes a stamp or is about non-food (say which in the commit message).
- [ ] **Step 4: Run the new tests and the full suite.**
- [ ] **Step 5: Commit** ("Food that keeps: moving food keeps its age").

### Task 4: The ageing pass (host)

**Files:**
- Create: `game/sim/ageing.gd` (`class_name Ageing`, the same shape as `Kitchen`: `_init(land: Homestead)`, a weak ref)
- Modify: `game/sim/homestead.gd` (make one in `_init` beside `kitchen`; call `ageing.step(seconds)` where `kitchen.step`
  is called; call `ageing.run()` in `end_day()` before `kitchen.spoil()` and again after the morning's clock is set; call
  `Ages.set_clock(state)` wherever `apply` changes `hour` or `day`, so every PC's clock follows, and after a game loads)
- Test: `game/tests/test_ageing.gd`

**Interfaces:**
- Consumes: `Ages.*`, `Bag.stamp_of`.
- Produces:
  - `Ageing.step(seconds: float) -> void` — runs `run()` once every `Day.SECONDS_AN_HOUR` of play.
  - `Ageing.run() -> int` — for every build with `slots` and every person's `bar` and `pack`: each food slot that isn't a
    dish gets stamped if unstamped (`Ages.stamp(item, place)`), re-rated with `Ages.moved` if its `at` isn't where it is
    now, and becomes `{"item": "rotten_food", "count": n}` (stacking onto rotten food in the same row where it fits) once
    `Ages.now >= off`. Only builds and people whose slots really changed get `set_build`/`set_carried`. Returns how many
    things turned rotten, and adds that to `today.rotted`.
  - `Homestead._blank_day()` gains `"rotted": 0`.

- [ ] **Step 1: Write the failing tests** in `test_ageing.gd`:
  - `test_unstamped_gets_stamped`: a crate with `{lettuces, 3}` at day 1, hour 10: after `run()`,
    `{day 1, off 106.0, at "shelf"}` (`Pages.now` = 1 × 24 + 10 = 34, plus 72).
  - `test_lettuce_rots_after_three_days`: lettuces picked on day 1 are lettuces at day 3, hour 23, and rotten food after
    day 4's pass at the same hour (72 hours), same count, same slot.
  - `test_rotting_counts_for_the_morning`: two stacks rotting overnight make `today.rotted` (then the report's) 2 stacks'
    worth.
  - `test_nothing_sent_when_nothing_changes`: a second `run()` in the same hour makes no `build` or `person` change (spy on
    `land.changes` the way other tests do).
  - `test_rotting_in_hands`: tomatoes in a hotbar rot in place.
  - `test_night_counts`: lettuces stamped at day 1, 22:00, shelf life 72: after `end_day()` and the morning, they are 8 hours
    older (the clock jumped to day 2, 6:00), not unchanged.
  - `test_clients_follow_the_clock`: after `apply`ing a `clock` change and a `morning` change to a copy of the state,
    `Ages.now` and `Ages.today` match it.
- [ ] **Step 2: Run, see them fail.**
- [ ] **Step 3: Write `ageing.gd` and the Homestead hooks.**
- [ ] **Step 4: Run the new tests and the full suite.**
- [ ] **Step 5: Commit** ("Food that keeps: food ages and rots").

### Task 5: Dishes count nights by the day they were made; plates rot; old saves

**Files:**
- Modify: `game/sim/kitchen.gd` (`plate_out`, `plate_in`, `put_plates`, `take_plate`, `spoil`, `_add_yesterdays` goes),
  `game/sim/staff.gd` (~453, the fridge take), `game/sim/homestead.gd` (loading a save; `end_day` report key),
  `game/rules/things.gd` (fridge `slots: 8`), `game/view/panels/morning_card.gd` (~82)
- Modify tests: `game/tests/test_kitchen.gd` (the spoil tests, lines ~80-140) to the new rule, keeping what they prove
- Test: `game/tests/test_dish_nights.gd`

**Interfaces:**
- Consumes: `Ages.stamp` (dishes get `{"day": today}` when made — `Kitchen._finish` gets it for free through `Bag.put`
  leaving them unstamped = today, and the pass stamps them; `Ageing.run` stamps dishes with `{"day": today}` only),
  `Bag.take(.., took)`.
- Produces:
  - A fridge has no `yesterdays` any more. `Kitchen.plate_out(fridge, dish) -> {slots, is_old}`: the oldest plate;
    `is_old` when its `day_of` < `Ages.today`. `Kitchen.plate_in(fridge, dish, is_old) -> {slots}`: puts it back with
    `{"day": Ages.today - 1}` when old.
  - `Kitchen.spoil() -> int`: at the end of the day (before the day changes), every dish stack not in a fridge, and every
    dish stack in a fridge whose `day_of` < `Ages.today`, becomes rotten food in place. Plates in anyone's hands become
    rotten food in their bag (`Carry.put`), or a pile at their feet if there's no room (the existing spill). Returns how many
    rotted. Tickets are cleared as now.
  - `end_day` report: `"rotted"` = `today.rotted + spoil()`; the old `"spoiled"` key stays readable for old reports.
  - Loading: a fridge with `yesterdays` has that many of each dish split off into a stack stamped `{"day": day - 1}`, then
    `yesterdays` is erased; a fridge with fewer than 8 slots is padded with `null` to 8.
  - Morning card, exactly: `"%d %s went rotten."` with `"thing"`/`"things"`.

- [ ] **Step 1: Write the failing tests** in `test_dish_nights.gd`:
  - `test_fridge_dish_keeps_one_night`: 5 salads made on day 1 in a fridge: after one `end_day`, still 5 salads (day 1);
    after the second, 5 rotten food in the fridge.
  - `test_plates_in_hands_rot`: 2 plates in Sam's hands at the end of the day are 2 rotten food in Sam's bag, and
    `plates == []`; with a full bag, they're a pile at Sam's feet.
  - `test_oldest_plate_first`: a fridge with day-1 and day-2 salads, on day 2: `take_plate` takes a day-1 one and adds it
    to `old_plates`.
  - `test_old_save_yesterdays`: a fridge loaded with `{slots: [{garden_salad, 5}], yesterdays: {garden_salad: 2}}` on day 3
    has a stack of 2 at day 2 and 3 at day 3, no `yesterdays`, and 8 slots.
  - `test_morning_card_says_rotten`: a report with `rotted: 3` reads `"3 things went rotten."`.
- [ ] **Step 2: Run, see them fail.**
- [ ] **Step 3: Make the changes;** update `test_kitchen.gd`'s spoil tests to count rotten food instead of things thrown
  out, keeping their scenarios.
- [ ] **Step 4: Run the new tests and the full suite.**
- [ ] **Step 5: Commit** ("Food that keeps: dishes count nights by the day they were made").

### Task 6: The wheelie bin and throwing out

**Files:**
- Modify: `game/rules/things.gd` (`BUILDS.bin`), `game/sim/homestead.gd` (`_request`: `"bin"` and `"throw_out"`),
  `game/net/messages.gd` if requests are listed there, `game/view/build_look.gd` (its look, near `"donation_box"` ~345),
  `game/view/hands.gd` (~764, clickable), `game/view/main.gd` (~977 and ~1486, what clicking it does, as the donation box)
- Modify: `game/view/panels/storage_panel.gd` (a "Throw out the rotten" button)
- Test: `game/tests/test_bin.gd`

**Interfaces:**
- Produces:
  - `Things.BUILDS.bin = {"name": "Wheelie bin", "in": "Kitchen", "cost": {"planks": 3}, "hits": 2, "size": Vector2i(1, 1),
    "foot": Vector2(0.6, 0.6), "about": "Rotten food goes in here, and it's gone."}`. Add `"bin"` to `Things.FACES`.
  - `Homestead.throw_in_bin(name: String, id: int) -> String` (request `"bin"`, args `{id: int}`): the person must reach the
    bin (`why_not_reach`); every `rotten_food` they carry goes. `""`, or `NOTHING_ROTTEN := "Nothing rotten on you."`.
  - `Homestead.throw_out(name: String, id: int) -> String` (request `"throw_out"`, args `{id: int}`): the person must reach
    the storage; a finished bin must be within `BIN_REACH := 4.0` tiles of its middle, else `NO_BIN := "No bin within 4
    tiles."`; every `rotten_food` in it goes.
  - Both add what went to `today.thrown_out` (shown on the morning card beside the rotten count: `"%d thrown out."`).
  - Storage panel: a `ChunkyButton` "Throw out the rotten", shown only when that storage holds rotten food; disabled with
    the `NO_BIN` words as its tip when no bin is near.

- [ ] **Step 1: Write the failing tests** in `test_bin.gd`: throwing in a bin clears carried rotten food and leaves other
  goods; not in reach refuses; `throw_out` with a bin 3 tiles away empties a crate's rotten food only; with the bin 6 tiles
  away refuses with `NO_BIN`; an unfinished bin doesn't count; the biggest request packs under the 2048-byte limit (as
  other pack-size tests do).
- [ ] **Step 2: Run, see them fail.**
- [ ] **Step 3: Write the host side, then the look, the click and the panel button.**
- [ ] **Step 4: Run the new tests and the full suite.**
- [ ] **Step 5: Commit** ("Food that keeps: a wheelie bin").

### Task 7: What you see on a food

**Files:**
- Modify: `game/view/screen/slot_row.gd` (`_draw`, `_look_at`), `game/view/screen/icon_pictures.gd` (a `rotten_food`
  picture: a grey-green heap with a fly speck)
- Modify: wherever plates in hands are drawn for the HUD, if they show a picture (find with `grep -n "plates" game/view`)
- Test: `game/tests/test_food_looks.gd`

**Interfaces:**
- Consumes: `Ages.stage`, `Ages.words`; `SlotRow` needs to know if its row is a fridge's: add `var in_fridge := false`,
  set by the storage panel for fridges.
- Produces:
  - `SlotRow.tint_of(stage: int) -> Color` (static): 0 white; 1 `Color(0.86, 0.84, 0.72)` (a little dull); 2
    `Color(0.72, 0.62, 0.48)` (browned). Stage 2 also draws three 1-pixel dark spots on the picture, at fixed spots per
    item so they don't flicker.
  - The tooltip for a food slot: its name, then `Ages.words(slot, in_fridge)`, then the row's hint.
  - Nothing on non-food slots changes.

- [ ] **Step 1: Write the failing tests:** `tint_of` values; a `SlotRow` holding a stamped tomato with 5 hours left has
  `tooltip_text` containing `"On the turn. Use it soon."`; an unstamped tomato's tip says `"Good for about 4 more days."`;
  rotten food's says `"Rotten. Throw it in a bin."`; a planks slot's tip is unchanged.
- [ ] **Step 2: Run, see them fail.**
- [ ] **Step 3: Draw the tints, spots and rotten picture; add the words.**
- [ ] **Step 4: Run the new tests and the full suite.**
- [ ] **Step 5: Commit** ("Food that keeps: food shows its stage").

### Task 8: See it working, and review

- [ ] **Step 1:** Run the full suite under `timeout 1200`. Record the count in the ledger.
- [ ] **Step 2:** Open a game window with this worktree's `override.cfg`, `--position 4640,90`, no keyboard focus taken,
  from a scratch tool script like earlier try-outs (`game/tools/try_out.gd` is git-excluded): a land with a crate of
  lettuces stamped to be on the turn, a stack already rotten, a fridge of yesterday's and today's salads, and a bin. Take
  screenshots of the hotbar and a storage panel showing each stage and the tooltip words, and of the morning card's
  rotten line. Save them in the notes folder under `food-keeps-shots/`. Close only the Godot instance you started, by its
  pid.
- [ ] **Step 3:** A fresh reviewer (not the builder) reviews the whole branch diff against this plan and the spec, focused on
  the Review Focus list. Fix what's real; have the fixes checked.
- [ ] **Step 4:** Commit any fixes ("Food that keeps: review fixes").
