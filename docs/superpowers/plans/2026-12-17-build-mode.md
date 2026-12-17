# Build Mode Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** B opens a build mode with two sides, Plan and Build. In Build, your own character walks over and builds or takes
down what you mark, using what you carry plus nearby storage. Along with that:
- the hammer stops being something you hold, and its box becomes an Off hand slot;
- the camera roams, and glides into a straight-down view square to the tiles;
- the M map stops building.

**Architecture:**
- **Your own client walks your character through a job list,** the way Z already walks you to bed. It sends only
  requests the host already checks.
- **Logic is kept apart from the scene:**
  - `Jobs` (list, order, where to stand, waiting, budget) is pure logic, testable without a scene.
  - `Worker` walks and swings.
  - `BuildMode` owns being in build mode and its camera.
  - `BuildTray` and `JobSheet` are the screen parts.
- **The host changes in three places only:**
  - clearing plans is limited by reach;
  - answers echo a tag;
  - `heading` news, and in step 3, take-down marks.

**Tech Stack:** Godot 4.8 and GDScript. Tests use the project's own runner, `game/tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-17-build-mode-design.md` (approved by the owner on 17 December 2026). Read it
first. Where this plan is silent, the spec decides.

## Global Constraints

- **The host is authoritative.** Every change to the land goes through `Session.ask` and is checked in `sim/`.
- **Old saves keep loading.**
  - `Session.SAVE_FORMAT` stays at 2.
  - Every new state field is optional on load.
- **Game text:**
  - Pixel text everywhere: all words go through `Chunky`, `Brush` or `ChunkyButton`.
  - No text overflow at a 1090×617 window, at every UI size `UiSize` offers.
  - Male and Female are shown only by icons, and no game text uses he, she or they.
  - No real brand names.
  - Short, plain Australian English.
- **The owner's words and looks:**
  - the modes are "Plan" and "Build";
  - take-down marks are an **orange spray-painted cross**;
  - the jobs list is a **job sheet on a clipboard**;
  - plans keep today's hatched look.
- **Tests:**
  - run headless, with `APPDATA` set to a scratch folder;
  - any test that makes a `Main` sets `main.uses_router = false`, `main.uses_discord = false` and `main.settings_path =
    "user://test_view.cfg"`, so tests never write `user://view.cfg`;
  - test saves go in their own folder (`Session.folder`).
- **Test windows:**
  - open at `--position 4640,90`;
  - use an untracked `game/override.cfg` holding `[display] window/size/no_focus=true`, and never commit it.
- **Never contact api.ipify.org.**
- **Other sessions are changing the game at the same time.**
  - "Bigger starting plot" changes `Plot.SIZE`; "One more zoom-in level" changes `PixelScreen.ZOOMS`.
  - Use the names, never their current numbers.
  - Merge `main` into the branch before Task 9 and before Task 17.
- **CHANGELOG:** add a line under `## 0.4.2 (not out yet)` in `game/CHANGELOG.md` for each task that changes what players
  see.
- **Landing in main:**
  - Steps 1 and 2 of the spec (Tasks 1 to 17) go into local `main` together.
  - Step 3, the marks (Tasks 18 to 20), follows separately.
  - Nothing is pushed.
- **Commit messages** end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Input tests go through `main._unhandled_input`** with real `InputEventKey`/`InputEventMouseButton` events, never
  `_hear_key` directly, so they catch input that never arrives.

**Running tests** (from `game/`, in Git Bash). The whole suite:

```bash
export APPDATA="$SCRATCH/appdata"
godot_console --headless --path . --audio-driver Dummy -s tests/run.gd -- res://tests 300
```

One file, once Task 1 allows it: `-- res://tests/test_jobs.gd 120`.

## Calls made while planning

These decide what the spec left open, and the owner can overrule them:

- **Which view build mode opens in:** the playing view the first time. After that, it opens in whichever view you left
  it in.
- **Taking down a mark:** follows the same rule as clearing a friend's plan. Your own marks can go from anywhere; anyone
  else's only from within reach.
- **The clipboard uses short words** for the host's reasons, such as "short 2 planks", "tree in the way", "someone
  there" and "planks too far away". Pointing at a line shows the full reason.
- **Clearing a friend's plans** is one job per standing spot, which clears everything of theirs in reach with one
  request. It is not one swing per piece.
- **Your character skips pieces a friend's character is already heading for,** so several friends split a room between
  them. This applies to pieces only: two characters still help each other on one build (`WANT`/`FINISH`), as the spec
  promises.
- **The mouse wheel zooms in build mode,** because the hotbar is hidden.

These are where the plan differs from the approved spec's wording. Each one serves the spec's own goals, and the owner
can overrule them:

- **Answers are matched to their job by a tag the host echoes,** not first-in, first-out. The host silently drops
  requests sent faster than 30 a second, which would put a queue out of step.
- **`unplan` can also clear your own planned builds** (`my_wants`) in one request, besides `unwant`. One `unwant` per
  build from an area clear would be dropped as too fast.
- **A run of clicks keeps click order,** where the spec says nearest first. Each click's plan arrives on its own, and
  the list never reshuffles. Drags and existing plans still go nearest-first within their batch.
- **Waiting jobs try again on a 10-second timer,** for land reasons only: a tree, not clear, someone there, floor first,
  and walls first.
  Being short of goods is checked locally, with no request, whenever goods change. "Can't get there" still waits for the
  land to change.

## Review Focus

The five most likely failures the spec implies but doesn't spell out. Each is pinned by the named test.

1. **The host drops a request** (too fast, or lag), so an answer never comes. Later answers must still reach the right
   job. Tested by Task 2's `test_answers_carry_their_tag` and Task 10's `test_a_lost_answer_doesnt_shift_the_rest`.
2. **B or Esc pressed at an awkward moment:** while seated, asleep, in a chat, with the map open, or while setting a
   radio down. Tested by Task 7's `test_b_at_awkward_moments`, which goes through `_unhandled_input`.
3. **The longest names and reasons at the smallest window and the biggest UI size.** Tested by Task 8's
   `test_tray_fits_at_every_ui_size` and Task 11's `test_sheet_fits`.
4. **A friend moves, replaces or finishes the target your character is walking to.** Tested by Task 3's
   `test_a_moved_target_drops_the_job`.
5. **The camera glides or turns while your character is walking.** Tested by Task 10's
   `test_turning_mid_walk_keeps_the_route`.

---

## Part A: the host and the network

### Task 1: Clearing plans is safe from afar, and one test file can be run

**Files:**
- Modify: `game/sim/carpentry.gd` (`unplan`, `unwant`)
- Modify: `game/sim/homestead.gd` (the `"unplan"` case in `request`)
- Modify: `game/view/drafting.gd` (`clear`: the count and the request)
- Modify: `game/tests/run.gd` (`_test_files`)
- Create: `game/tests/building_land.gd`, a helper extending `res://tests/helper.gd`. Move `begin`, `draw`, `hit`, `take`,
  `raise` and `fill_bar` there from `test_building.gd`, which then extends it. Never extend a `test_` file: its tests
  would run twice.
- Modify: `game/tests/test_building.gd` (`test_the_most_one_person_can_plan`, line 211 "anyone can clear them";
  `test_planning_a_crate`; `test_clearing_an_area_only_takes_plans`, if Jo is too far away)
- Test: `game/tests/test_clearing_plans.gd` (new)

**Interfaces:**
- **`Carpentry.unplan(name: String, from: Vector2i, to: Vector2i, mine_only := false, my_wants := false) -> String`**
  - Clears piece plans in the rectangle:
    - your own from anywhere;
    - others' only when `mine_only` is false and `Pieces.far_from(spot, at) <= Homestead.BUILD_REACH +
      Homestead.REACH_SLACK`.
  - With `my_wants` true, it also clears your own planned builds (`wanted_in`) in the rectangle, in the same request.
  - It never clears other people's planned builds.
  - Plans out of reach are skipped without a word, and the answer is `""`.
- **`Carpentry.unwant(name: String, id: int) -> String`:** someone else's planned build goes only within
  `BUILD_REACH + REACH_SLACK` of `Plot.area(want)`. Otherwise it answers `""` and changes nothing.
- **The `"unplan"` request** takes the optional bools `"mine_only"` and `"my_wants"`.
- **`Drafting.clear`:** today's clearing (Plan side) sends `mine_only: true, my_wants: true`. Its "Clear N plans" counts
  only your own pieces and wants in the area.
- **`run.gd`:** `_test_files` returns `[_test_dir]` when it ends in `.gd`.

- [ ] **Step 1: Write the failing tests.** Sam stands at `Plot.START_SPOTS[0]`, and "far" means at least 12 tiles away.
  - `test_own_plans_clear_from_anywhere`
  - `test_a_friends_far_plan_stays`: the answer is `""`, and the plan is still there.
  - `test_a_friends_near_plan_clears_unless_mine_only`
  - `test_unplan_leaves_wants_unless_asked`: Sam's crate want under the rectangle stays without `my_wants`, and goes with
    it. Jo's want stays either way.
  - `test_a_friends_far_want_stays`: then Sam stands beside it, and it goes.
  - `test_own_want_clears_from_anywhere`
  - `test_six_planners_can_still_join`: a lived-in land (made in the test: 60 crates, each with every slot full of
    mixed goods), with ten people. Each has `Carpentry.MOST_PLANNED` piece plans and 300 planned builds, at
    scattered random places from a fixed seed, so they don't squeeze well. The welcome state fits `Messages.fits("welcome", …)`, whose limit is 256 KB squeezed. If
    this fails, stop and report: the owner decides whether to lower the cap.
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Rewrite the old tests.**
  - "anyone can clear them" becomes: Jo clears only Sam's plans near Jo.
  - The planned bed is cleared with `unwant`, or with `my_wants`.
- [ ] **Step 5: Run the whole suite.** Expected: `N passed, 0 failed`.
- [ ] **Step 6: Commit:** `"Clearing plans: friends' plans only from close by, wants only when asked"`.

### Task 2: Answers carry a tag, and "heading" news

**Files:**
- Modify: `game/net/session.gd`:
  - `ask`;
  - the host's request handler, near line 716, where it sends `"answer"`;
  - the client's `"answer"` handler, near line 751.
- Modify: `game/sim/homestead.gd`:
  - `request`: a new `"heading"` case;
  - `apply`: a new `"heading"` change;
  - `_init`: `state.heading = {}`, beside `visitors_on`;
  - `go_away`: clears that person's heading with a change.
- Test: `game/tests/test_session.gd` and `game/tests/test_heading.gd` (new)

**Interfaces:**
- **`Session.ask(action: String, args := {}, tag := "") -> bool`**
  - It sends `{"action", "args", "tag"}`.
  - The host answers `{"action", "why", "tag"}`, echoing the tag (`""` if it's missing).
  - `Session.answer_tag: String` is set just before every `answered` emit, on the host too.
  - Untagged answers and old peers carry `""`.
- **`"heading"` request args:** one of `{"at": Vector2i}`, `{"id": int}`, `{"cell": Vector2i}` or `{}`.
  - The host answers `GONE` when no plan, piece, wanted, build or soil is there. Anything else is `NONSENSE`.
  - Otherwise it sends the change `{"do": "heading", "name": name, "to": args}`.
  - `apply` sets `state.heading[name]`, or erases it for `{}`.
- **`state.heading`** maps a name to its args. It is reset on every `_init`, so it never comes back from a save.

- [ ] **Step 1: Write the failing tests.**
  - `test_answers_carry_their_tag`: a joined pair, as `test_session.gd`'s `pc()` sets up.
    - The client asks with tag `"a"`, then sends 40 more in one frame, so some are dropped as too fast.
    - It runs both PCs on for 1.1 s, as `run(1.1)` does, so the host's own clock moves too, then asks with tag `"z"`.
    - The answer to `"z"` arrives with `answer_tag == "z"`.
  - `test_heading_is_shared`
  - `test_heading_to_a_built_piece_and_a_cell`
  - `test_heading_to_nothing_is_gone`
  - `test_heading_is_cleared`
  - `test_heading_never_comes_back_from_a_save`
  - `test_a_quitter_loses_their_heading`: `go_away("Jo")`, and the change reaches clients.
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Commit:** `"Answers come back with a tag, and friends can see which plan your character is heading for"`.

---

## Part B: jobs (client logic, no scene)

### Task 3: The job list and its order

**Files:**
- Create: `game/view/jobs.gd` (`class_name Jobs extends RefCounted`)
- Test: `game/tests/test_jobs.gd` (new; extends `res://tests/building_land.gd`)

**Interfaces:**
- **Kinds:** `PIECE`, `WANT`, `FINISH`, `TAKE_DOWN`, `TAKE_PIECE`, `CLEAR_SOIL` and `UNPLAN`. `UNWANT` is folded into
  `UNPLAN`.
- **A job** is `{"kind", "place", "why", "in_budget"}`. Its `place` depends on its kind:
  - `{"at": Vector2i}` for a piece;
  - `{"cell": Vector2i, "what": String}` for soil, where `what` is what grows there now;
  - for builds: `what`, `cell` and `turn`, plus `at` and `angle` if they're set, compared with `Homestead.same_place`;
  - `{"rect": Rect2i, "who": String}` for `UNPLAN`, covering edges, which clears that friend's piece plans and planned
    builds in the rectangle.
- **`var list: Array[Dictionary]`** is kept in the order the character will do the jobs, and never reshuffled.
- **`func add_batch(kind_places: Array, from: Vector2) -> int`:** adds the jobs that aren't already on the list, and
  returns how many it added. It sorts only the new batch, then appends it:
  1. take-downs whose place clashes with a piece or want on the list come first;
  2. then every floor;
  3. then everything else.

  Within each group, it goes nearest-neighbour, starting from the list's last job, or from `from` (the character's
  spot) when the list is empty.
- **`func next(state: Dictionary, me: String, out_of_build: bool) -> int`:** the first job in `list` that:
  - has no `why`;
  - is `in_budget` if `out_of_build`;
  - for pieces only, isn't another person's `state.heading`.

  It answers -1 when there's none.
- **`func drop(index: int)`** and **`func clear()`.**
- **`static func is_done(state: Dictionary, job: Dictionary) -> bool`:**
  - `PIECE`: the plan at `at` is gone.
  - `WANT`: no wanted entry has the same place.
  - `FINISH`: the build at that place has `left == 0`, or is gone.
  - `TAKE_DOWN`: no build at that place.
  - `TAKE_PIECE`: the piece is gone, or it's a different `what`.
  - `CLEAR_SOIL`: the soil is gone, or its `what` differs.
  - `UNPLAN`: nothing of `who`'s is left in `rect`.
- **`static func id_of(state, job) -> int`:** the wanted or build id at the place, or 0.
- **`func prune(state: Dictionary) -> void`:** drops done jobs. A `WANT` whose build has started becomes a `FINISH` in
  the same place on the list.
  - It's called only when `Session.changed` fires or a job ends, never every frame.
  - It looks things up through a `{place key: index}` map that it rebuilds on change.
- **`static func cost_of(job) -> Dictionary`:** the piece or build cost for `PIECE` and `WANT`. Otherwise `{}`.

- [ ] **Step 1: Write the failing tests.**
  - `test_no_twice`
  - `test_a_batch_goes_nearest_neighbour`
  - `test_every_floor_before_any_wall`: a 3×3 room. The middle floor comes before every wall.
  - `test_take_down_in_the_way_first`
  - `test_done_from_state`, one case for each kind
  - `test_a_started_want_becomes_finish`
  - `test_a_moved_target_drops_the_job` (Review Focus 4)
  - `test_clear_soil_done_when_bare`: planted cell → cleared → `is_done`
  - `test_waiting_jobs_are_skipped`
  - `test_skips_a_friends_heading`
  - `test_the_list_never_reshuffles`: after `next` and `prune`, the remaining order is unchanged
- [ ] **Step 2: Run** `-- res://tests/test_jobs.gd 120` and watch them fail.
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run them.** They pass.
- [ ] **Step 5: Commit:** `"Jobs: the list your character works through, in the order it shows"`.

### Task 4: Where to stand, and never shut in

**Files:**
- Modify: `game/view/jobs.gd`
- Test: `game/tests/test_jobs.gd`

**Interfaces:**
- **Consumes:**
  - `Plot.can_walk_on`, `Plot.blocked(state) -> Obstacles` and `Obstacles.is_open_any`;
  - `Pieces.far_from(spot, at)`, `Plot.far_from(spot, rect)` and `Edges.rect(at)`;
  - `Walking.ELBOW` and `Walking.CLOSE`;
  - `Homestead.is_clear_to_build(spot: Vector2, build: Dictionary, around: Obstacles) -> bool`.
- **`const STAND_IN := 0.5`**
- **`static func goals(state: Dictionary, job: Dictionary, blocked: Obstacles, mine: Array) -> Dictionary`:**
  `{cell: true}` for the cells whose middles the character may stand on.
  - Every goal is walkable.
  - **Pieces:** within `Homestead.REACH - STAND_IN`, and never on a floor's own cell.
  - **A wall that stops people:** never inside `Edges.rect(at).grow(Walking.ELBOW - Walking.CLOSE * 2.0)`. Never inside
    that strip for any wall plan in `mine` either. `mine` is the list's own pieces plus every piece in another person's
    `state.heading`.
  - **`WANT`/`FINISH`:** within `REACH - STAND_IN`, never on the build's own cells, and with `is_clear_to_build`.
  - **Take-downs, soil and `UNPLAN`:** within `BUILD_REACH - STAND_IN`. For `UNPLAN`, it's within reach of the nearest
    plan in the rectangle.
  - **A piece that stops people:** only cells still joined to the road once it's up. Use one flood fill for each job:
    start from every walkable road-row cell (`Vector2i(x, -1)`), using a copy of `blocked` with only its edges
    duplicated and this wall added. Never copy `state`.
- **`static func middle(state, job) -> Vector2`**

- [ ] **Step 1: Write the failing tests.**
  - `test_floors_stand_close_but_off_the_tile`
  - `test_walls_stand_off_the_strip`
  - `test_builds_need_a_clear_line`
  - `test_take_down_reaches_further`
  - `test_never_walled_in`
  - `test_every_goal_is_walkable`
  - `test_goals_are_quick`: 40 wall jobs on an empty plot take under 200 ms in total.
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run them.** They pass.
- [ ] **Step 5: Commit:** `"Jobs: where your character stands, never in a wall's way or shut in"`.

### Task 5: Waiting, reasons and the budget

**Files:**
- Modify: `game/view/jobs.gd`
- Test: `game/tests/test_jobs.gd`

**Interfaces:**
- **Consumes:** `Homestead.has_of(state, name, spot, item)`, `Homestead.storage_for` and
  `Carpentry.still_needs(cost, has)`.
- **`static func local_why(state: Dictionary, me: String, job: Dictionary) -> String`:**
  - It gives "Needs …" when `still_needs` fails, using `has_of` from the job's `middle`.
  - It's checked before walking, so a job that's short never sends a request or walks.
- **`static func reason(state, me, job, host_why: String) -> String`:** gives `FAR_STORAGE % item name` when the host
  said "Needs" but there's enough in storage elsewhere on the land.
- **`static func short_words(why: String) -> String`:** the clipboard's short wording, in the planning calls above. The
  full reason stays in `why`.
- **Constants:**

  | Name | Text |
  |---|---|
  | `CANT_GET_THERE` | "Can't get there" |
  | `FAR_STORAGE` | "%s in storage too far away: carry some" |
  | `WALKING` | "walking" |
  | `BUILDING` | "building" |
  | `STOPPED` | "Stopped while you were away" |
  | `COUNTDOWN` | "Stopping in %d s: move the mouse" |

- **`func wake(kind_of_change: String, near: Variant) -> void`:** it does nothing while out of build mode (the worker
  passes `in_build`).
  - `"goods"` with a spot clears the "Needs" and far-storage waits for jobs whose `middle` is within
    `Homestead.storage_for`'s reach of that spot, or all of them for a change to your own pockets.
  - `"land"` clears `CANT_GET_THERE` and the land reasons: a tree, not clear, someone there, `FLOOR_FIRST` and
    `WALLS_FIRST`.
  - `"timer"` clears the land reasons but never `CANT_GET_THERE`. The worker calls it every `const RETRY_SECONDS :=
    10.0` while in build mode.
- **`func wake_all() -> void`:** clears every wait, `CANT_GET_THERE` included. It's called when build mode opens, so
  changes made while you were away count.
- **`func set_budget(state, me) -> void`:** goes down `list`, counting `cost_of` against `has_of` at each job's `middle`,
  and sets `in_budget`. Jobs that cost nothing are always in.
- **`func clear_budget() -> void`**

- [ ] **Step 1: Write the failing tests.**
  - `test_short_jobs_never_ask`: `local_why` is set before any walk.
  - `test_budget_counts_down_the_list`: 4 planks pays for 2 of 5 walls.
  - `test_a_refill_doesnt_raise_the_budget`
  - `test_storage_too_far_away_says_so`
  - `test_far_storage_change_doesnt_wake`: storage 40 tiles from every job changes, and nothing wakes.
  - `test_short_words`: each host reason maps to its short words.
  - `test_wake_land_only_for_land`
  - `test_timer_retries_someone_there_but_not_cant_get_there`
  - `test_no_waking_out_of_build_mode`
  - `test_opening_build_mode_wakes_everything`
  - `test_budget_is_quick`: 2,000 jobs take under 100 ms.
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run them.** They pass.
- [ ] **Step 5: Commit:** `"Jobs: waiting reasons, and a budget for when you step out of build mode"`.

### Task 6: One walking route for walk-to-bed and jobs

**Files:**
- Create: `game/view/route.gd` (`class_name Route extends RefCounted`), lifted out of `ToBed` (`_way`, `_straighten`,
  `step`, `is_there`, `is_stuck`, `STUCK_SECONDS`, `ARRIVED`).
- Modify: `game/view/to_bed.gd`. It holds a `Route` and keeps `step`, `is_there`, `is_stuck` and `facing` as pass-throughs,
  and still applies its `NEARBY` limit using `Route.length()`.
- Test: `game/tests/test_route.gd` (new). `game/tests/test_to_bed.gd` must pass unchanged.

**Interfaces:**
- `static func find(from: Vector2, goals: Dictionary, blocked: Obstacles) -> Route`, or null when there's no way.
- `var facing: float`
- `func step(spot: Vector2, seconds: float, blocked: Obstacles) -> Vector2`
- `func is_there() -> bool`, `func is_stuck() -> bool` and `func length() -> float`

- [ ] **Step 1: Write the failing tests:** `test_route_walks_round_a_wall` and `test_route_is_stuck_against_a_crowd`.
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Move the code over.**
- [ ] **Step 4: Run the whole suite.** Everything passes, and `test_to_bed.gd` is untouched.
- [ ] **Step 5: Commit:** `"Route: one way of walking round things, for walk-to-bed and build jobs"`.

---

## Part C: build mode (the spec's steps 1 and 2)

### Task 7: B opens build mode, and the camera roams

**Files:**
- Create: `game/view/build_mode.gd` (`class_name BuildMode extends Node`)
- Modify: `game/view/main.gd`:
  - `_unhandled_input`: a branch for `build_mode.is_on` using `folks.keys.are_free_but(build_mode)`, like the map's,
    plus a step in the `ui_cancel` chain, after `hands.mode != ""` stops and before `panel != null`;
  - `_middle()` returns `build_mode.eye` while it's on;
  - B calls `build_mode.toggle()`; on the map, B closes the map and opens build mode.
- Test: `game/tests/test_build_mode.gd` (new; it makes a `Main` the way `test_map_closes_when_i_am_needed` does)

**Interfaces:**
- **Signals:** `signal opened` and `signal closed`.
- **State:**
  - `var is_on := false` and `var is_build := true`;
  - `var tool := PLACE`, where the tools are `PLACE`, `TAKE_DOWN`, `MOVE` and `ROOF`;
  - `var eye: Vector2`;
  - `var top_down := false`.
- **`func open()`:**
  - does nothing while asleep, `Rescue.is_out(person)`, seated, in a talk, or while `around.has_menu()`;
  - otherwise closes the map and any `panel`, calls `hands.stop()`, and takes `folks.keys`.
- **`func close()`** gives the keys back. **`func toggle()`.**
- **`func back()`:** Esc first drops what's picked, then closes.
- **`func hear_key(event: InputEventKey) -> bool`**
- **`func step(seconds: float)`:**
  - WASD pans `eye` by `Iso.map_direction(input) * PAN_SPEED * seconds`, clamped to `MapView.AREA`;
  - `const PAN_SPEED := 14.0`;
  - Space sets `eye` to `folks.spot`;
  - it closes build mode when you're asleep or `Rescue.is_out(person)`.
- **`ViewSettings` keys:** `"build_top_down"` and `"build_side"`.
- **While it's on, these are hidden:** the hotbar, the phone, the sleep button and the hint line. Q/E and +/- still
  work, and the mouse wheel zooms instead of changing the hotbar slot (`_hear_mouse`).

- [ ] **Step 1: Write the failing tests.** All go through `main._unhandled_input`.
  - `test_b_opens_and_closes`
  - `test_esc_drops_then_closes`
  - `test_wasd_moves_the_camera_not_me`
  - `test_camera_stays_on_the_land`
  - `test_space_finds_me`
  - `test_closes_on_sleep_and_rescue`
  - `test_b_at_awkward_moments` (Review Focus 2)
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Commit:** `"Build mode: B opens it, and the camera roams your land"`.

### Task 8: The tray replaces the build menu

**Files:**
- Create: `game/view/screen/build_tray.gd` (`class_name BuildTray extends Control`)
- Move: `BuildMenu.TAB_ICONS` and `BuildMenu._names()` go to `BuildTray`, including the "Buildings" tab, which isn't in
  `Things.CATEGORIES`.
- Delete: `game/view/panels/build_menu.gd` (and its `.uid`)
- Modify:
  - `game/view/main.gd`: the tray in `ui`, and the places that opened `BuildMenu`;
  - `game/view/hands.gd`: keeps placing while `in_build`;
  - `game/view/screen/cursors.gd`: a `"pencil"` cursor.
- Test:
  - `game/tests/test_build_tray.gd` (new);
  - `game/tests/test_ui_size.gd`: `test_build_menu_tabs_fit` becomes `test_tray_fits_at_every_ui_size`.

**Interfaces:**
- **Signals:** `signal picked(what)`, `signal piece_picked(what)`, `signal tool_picked(tool)`,
  `signal side_changed(is_build: bool)` and `signal top_down_pressed`.
- **`func show_counts(has: Callable)`** and **`func set_side(is_build: bool)`.**
- **The layout:**
  - one strip holds the Plan/Build switch (Tab), the category icons and the tools: Place, Take down, Move, Roof, and
    Top-down (V);
  - a picture row sits under it;
  - each picture shows its name and `"%d/%d"` of the first cost item;
  - in Plan, Move and Roof are disabled with the tooltip "Switch to Build", and table-top things are greyed with the note
    "Switch to Build to put this on a table";
  - the strip's edge is tinted warm for Build and faint for Plan.
- **`Hands`:**
  - `var in_build := false` and `var is_build_side := true`;
  - `would_plan()` is true in Plan, and in Build only beyond reach, until Task 12;
  - the cursor is `"pencil"` in Plan and `Things.HAMMER` in Build;
  - the note starts `"Plan: "` or `"Build: "`;
  - with Shift or Ctrl+Shift not held, the note ends with `"Shift: line, Ctrl+Shift: area"`.

- [ ] **Step 1: Write the failing tests.**
  - `test_tray_fits_at_every_ui_size` (Review Focus 3): every category, including "Help Wanted sign" and "Serving
    window".
  - `test_picking_keeps_placing`
  - `test_plan_greys_move_roof_and_table_tops`
  - `test_counts_show_have_and_need`
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Commit:** `"Build mode: the tray along the bottom replaces the build menu"`.

### Task 9: The camera tips straight down, square to the tiles

It comes this early because it's the riskiest unknown. Merge `main` first, for the other session's zoom change.

**Files:**
- Modify: `game/view/iso.gd`:
  - `SLOPE` stays const;
  - add `static var slope := SLOPE` and `static var eighth := 0.0`;
  - `camera_basis_at(turns)` uses both;
  - `right`, `up` and `map_direction` turn by `eighth`.
- Modify: `game/view/pixel_screen.gd`:
  - `func tip(amount: float)`;
  - `ZOOMS` stays const, and `func zooms() -> Array` adds 2 steps beyond the last, each ×1.35, while tipped past 0.5;
  - every use of `ZOOMS[_zoom]` (`zoom`, `view_height`, `_fit`) goes through `zooms()`;
  - `tip` clamps `_zoom` to `zooms().size() - 1`, and calls `_fit()` when square-ness changes.
- Modify: `game/view/panels/build_shot.gd`. It calls `Iso.camera_basis` with the playing slope and no eighth, so tray
  pictures never come out top-down. Leave `game/view/builds.gd:233`, the radio dial, on the live camera: it must agree
  with the shader's real `to_camera`.
- Modify: `game/tests/run.gd` (between files, reset `Iso.slope = Iso.SLOPE` and `Iso.eighth = 0.0` beside `Iso.turn = 0`)
- Modify:
  - `game/view/main.gd`: `turn_camera` keeps `eighth`, V glides, and `const TIP_SECONDS := 0.5`;
  - `game/view/build_mode.gd`: `top_down` drives the glide, and closing always tips back.
- Test: `game/tests/test_top_down.gd` (new). `test_iso.gd`, `test_map.gd` and `test_hiding.gd` must pass.

**Interfaces:**
- **`Iso.TOP_DOWN := PI / 2.0`**
- **`camera_basis_at`** passes the up vector `Vector3(ahead.x, 0, ahead.y)`.
- **`PixelScreen.tip(amount)`** sets `Iso.slope = lerpf(SLOPE, TOP_DOWN, amount)` and `Iso.eighth = 0.5 * amount`, then
  calls `glide(Iso.turn)`.

- [ ] **Step 1: Write the failing tests.**
  - `test_straight_down_looks_down`
  - `test_tiles_are_square_to_the_screen`
  - `test_tiles_are_whole_pixels_straight_down`, at every zoom
  - `test_q_and_e_keep_square_tiles`
  - `test_wasd_pans_along_the_screen`
  - `test_leaving_tips_back`
  - `test_pictures_never_tip`: a build picture made while tipped matches one made untipped.
  - `test_tipping_back_from_the_furthest_zoom`: zoom out to the last top-down step, tip back, and the zoom is the last
    playing one, with no error.
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Look at it.** Take pictures in a test window at `tip(0)`, `0.5` and `1`, plus a few frames mid-glide,
  with an uncommitted `tools/try_out.gd`. A still camera must not shimmer.
- [ ] **Step 6: Commit:** `"Build mode: glide into a straight-down view, square to the tiles"`.

### Task 10: The worker walks and swings

**Files:**
- Create: `game/view/worker.gd` (`class_name Worker extends RefCounted`)
- Modify: `game/view/main.gd`:
  - `_process` calls `worker.step` after `hands.step` and `_walk_to_bed`, and before `folks.step`, which sends `held`
    and `work`;
  - answers with a `"job:"` tag go to `worker.hear`, `"heading"` answers are dropped, and everything else goes to
    `hands.hear_answer`;
  - `_on_changed` calls `jobs.prune` and `wake`.
- Modify: `game/view/hands.gd`. While `in_build`, `step` skips `_step_working`, so no tool is swung by clicking.
- Test: `game/tests/test_worker.gd` (new)

**Interfaces:**
- **`func _init(session: Object, body: Object, blocked: Callable)`.**
  - `body` is anything with `spot`, `facing`, `held`, `held_count`, `work` and `pace`. In the game it's `Folks`; tests
    pass a small fake, because `Folks` reads the `Session` autoload.
  - `blocked() -> Obstacles` is `folks.blocked` in the game.
  - The session is injected so tests can run two players, as `test_session.gd`'s `pc()` does.
- **State:** `var jobs := Jobs.new()`, `var idle := 0.0` and `var top_line := ""`.
- **`func step(seconds: float, in_build: bool)`:**
  1. Pick `jobs.next(...)`.
  2. Check `local_why`.
  3. Find a `Route` to `goals`. With no route, the job waits as `CANT_GET_THERE`.
  4. Walk. The first time it's stuck, look for another way. The second time, `CANT_GET_THERE`.
  5. Swing, with `folks.work = "hammer"`, `folks.held = Things.HAMMER`, `held_count = 1` and
     `folks.pace = Homestead.swing_seconds(...)`. It sets these after `hands.step` each frame.
  6. At `Moves.LANDS` into each swing, ask with the tag `"job:%d" % serial`:

     | Job | Request |
     |---|---|
     | `PIECE` | `build_piece` |
     | `WANT` | `start` |
     | `FINISH` | `hammer` |
     | `TAKE_DOWN` | `take_down` |
     | `TAKE_PIECE` | `take_piece` |
     | `CLEAR_SOIL` | `clear_soil` with `cell` and `what` |
     | `UNPLAN` | `unplan` over the rectangle, which clears the friend's plans in reach. Then it asks `unwant` for each of that friend's planned builds within reach, at most 5 a second. |

  - `heading` is asked with the tag `"heading"`:
    - when a walk starts;
    - again when a `WANT` becomes a `FINISH`;
    - `{}` whenever `next()` gives -1, or the worker stops or takes over, but only if the last heading sent wasn't
      already `{}`. It never sends one each frame.

    An `UNPLAN` job heads for the edge or id of the nearest plan in its rectangle.
- **`func hear(tag: String, why: String)`:**
  - It finds the job by the serial the tag records, never by "the current job".
  - It sets `why = Jobs.reason(...)`.
  - `TOO_FAR` and `BEHIND_WALL` look for a closer spot once, then wait.
- **`func take_over()`** stops at once and keeps the list. **`func forget()`** empties it all.
- **`func touched()`** resets `idle`.
- **It also stops at once when you're asleep or `Rescue.is_out(person)`,** in build mode or not.

- [ ] **Step 1: Write the failing tests.** Use a real `Homestead` as the host and a bare `Folks`.
  - `test_builds_a_room_from_a_list`: the planks spent equal the summed costs.
  - `test_two_workers_pay_once`
  - `test_short_waits_and_moves_on`
  - `test_holds_a_hammer_while_swinging`: `folks.held == "hammer"` even with a watering can chosen.
  - `test_answers_go_to_their_own_job`: two jobs. Job A's answer arrives after the worker has moved on to job B, and it
    marks A.
  - `test_a_lost_answer_doesnt_shift_the_rest` (Review Focus 1)
  - `test_heading_answers_never_mark_a_job`
  - `test_take_over_stops_at_once`
  - `test_stops_when_passed_out`
  - `test_cant_get_there_waits_for_the_land`
  - `test_a_stuck_walk_gives_up`: a crowd blocks the way.
  - `test_turning_mid_walk_keeps_the_route` (Review Focus 5)
  - `test_heading_follows_the_job`
  - `test_heading_clears_when_only_waiting_jobs_are_left`
  - `test_old_half_built_save_can_be_finished`: load a save with a build at `left > 0`. A `FINISH` job finishes it.
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Commit:** `"Build mode: your character walks over and builds"`.

### Task 11: The job sheet, stepping away, and leaving build mode

**Files:**
- Create: `game/view/screen/job_sheet.gd` (`class_name JobSheet extends Control`)
- Modify: `game/view/worker.gd` (idle) and `game/view/main.gd` (input calls `worker.touched()`, including camera moves;
  opening build mode calls `clear_budget`, and closing it calls `set_budget`)
- Test: `game/tests/test_job_sheet.gd` (new) and `game/tests/test_worker.gd`

**Interfaces:**
- **`JobSheet`:**
  - `signal dropped(index)`;
  - `func show_jobs(jobs: Jobs, state, top_line: String)`;
  - drawn as a clipboard: a dark board, a pale sheet and a clip, in the palette's colours;
  - the title `"Your jobs (%d)"`, then up to `const SHOWN := 6` lines of name and short words, then `"and %d more"`;
  - `top_line` sits under the title;
  - pointing at a line shows the full reason.
- **The worker's idle:**
  - `const IDLE_STOP := 300.0` and `const COUNTDOWN_SECONDS := 30.0`;
  - the countdown shows in `top_line`;
  - at the stop, it shows `STOPPED`, and nothing more is asked.

- [ ] **Step 1: Write the failing tests.**
  - `test_sheet_fits` (Review Focus 3): six lines with the longest names and short words, at every UI size and
    1090×617.
  - `test_sheet_shows_six_then_more`
  - `test_sheet_matches_the_order`: the top line is the job being walked to.
  - `test_idle_counts_down_then_stops`: nothing is asked after 300 s, a camera pan resets the timer, and `touched()`
    carries on.
  - `test_leaving_keeps_the_budget`
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Commit:** `"Build mode: your jobs on a clipboard, and a timeout when you step away"`.

### Task 12: Build-side clicks and drags become jobs

**Files:**
- Modify: `game/view/hands.gd`, `game/view/drafting.gd` and `game/view/worker.gd`
- Test: `game/tests/test_build_clicks.gd` (new)

**Interfaces:**
- **`Worker.expect(kind: String, places: Array, from: Vector2)`** is called *before* the `want`, `plan` or `plan_these`
  request is asked.
  - For `plan` with `from` and `to`, the places are `Pieces.laid(...)`, which is what the host lays.
  - When `Main._on_changed` sees each place arrive as yours, it goes into one `add_batch`.
  - A drag's existing plans, yours or a friend's, are held with its expectations and go into the same `add_batch`, so
    floors still go before walls. When the drag's last expectation arrives or expires, whatever is held goes into
    `add_batch`, even if nothing new arrived.
  - Expectations expire after 5000 ms.
- **In Build:**
  - `would_plan()` is always true, except for table-top things.
  - **A batch** is one drag, or one run of clicks while the same thing stays picked.
  - **Clicking:**
    - an existing plan, yours or a friend's, adds a `PIECE` or `WANT`;
    - a build with `left > 0` adds a `FINISH`.
  - **A line or area drag over plans** adds them all as one batch.
  - **Take down, by what's under the press:**
    - your own plan: `unplan` with `mine_only` and `my_wants` over the area, straight away;
    - a friend's plans: one `UNPLAN` job;
    - a build: `TAKE_DOWN`;
    - a piece: `TAKE_PIECE`;
    - soil or a dead crop: `CLEAR_SOIL`.
  - **A take-down drag takes only that kind,** and skips friends' built pieces and builds.
- **In Plan,** nothing ever adds a job.
- **Move, Roof and table-top things** work from where you stand.
  - While one is picked, a ground ring of radius `Homestead.BUILD_REACH` shows round `folks.spot`.
  - Beyond it, the note says `"Too far: leave build mode and walk closer"`.
  - Opening the roof panel from build mode doesn't call `take_over()`.

- [ ] **Step 1: Write the failing tests.**
  - `test_plan_never_adds_a_job`
  - `test_build_click_on_a_friends_plan_adds_it`
  - `test_build_drag_over_plans_adds_one_batch`
  - `test_line_drag_becomes_jobs`
  - `test_drag_over_friend_walls_and_new_floors_puts_floors_first`
  - `test_drag_over_only_existing_plans_still_adds_them`
  - `test_click_on_half_built_finishes_it`
  - `test_area_takedown_skips_friends_builds`
  - `test_clearing_a_friends_area_is_one_job`
  - `test_move_beyond_reach_says_too_far`
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Commit:** `"Build mode: what you mark in Build becomes your character's jobs"`.

### Task 13: Taking over stops the work

**Files:**
- Modify: `game/view/main.gd`
- Test: `game/tests/test_build_mode.gd`

**Interfaces:**
- **`worker.take_over()`** is called outside build mode on any of these:
  - walking input;
  - left or right press;
  - F (use, and hold-F);
  - a hotbar pick;
  - `_open()` (storage, phone, character, crafting);
  - `toggle_map`, `start_talk` and chat;
  - Z.
- **`worker.forget()`** is called on `Session.lost_host`, `close_game` and `empty`, and when hosting or joining.

- [ ] **Step 1: Write the failing test.** `test_each_take_over_stops_the_work` is a table-driven test through
  `_unhandled_input` and the real calls, one case for each item above.
  - Also `test_lost_host_empties_the_list` and `test_hosting_again_empties_the_list`.
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Commit:** `"Build mode: your character stops the moment you take over"`.

### Task 14: No hammer item, an Off hand slot, and the map just shows

**Files:**
- Modify: `game/view/hands.gd`. Remove `has_hammer_out`, `pick_hammer`, `is_on_map`, `walk_over`, `_step_on_map` and
  `WALK_OVER`.
- Modify: `game/view/screen/hud.gd`. Remove the hammer `SlotRow` and `hammer_clicked`, and add
  `var off_hand := SlotRow.new(1)`: faded, no key, the tooltip "Off hand", and never chosen. `show_state` loses
  `has_hammer_out`.
- Modify: `game/view/screen/map_view.gd`.
  - The key says `"B for build mode"`.
  - Remove placing, drawing and clearing.
  - Keep `plan_at` and `is_on_something` for `test_finding_a_plan_on_the_map`.
- Modify: `game/view/main.gd`.
  - `_hear_map_mouse` keeps only zoom and close.
  - Remove "Hold the mouse button to build it" (lines 1059 to 1063).
  - X only stops.
- **Text:**

  | Where | New text |
  |---|---|
  | Esc menu | `["B", "Build mode"]`. The X line and "Move things with your hammer" are removed. |
  | `Farming.CLEAR_DEAD` | "To clear it, press B, then Take down" |
  | `Hands.DIG_IT_UP` | "Something's growing there. To dig it up, press B, then Take down." |
  | Guide line 41 | "Finish what you're building: B, then click it" |
  | Guide line 69 | "In build mode, click a plan to build it, floors first" |

- Test:
  - `game/tests/test_map.gd`: `test_map_closes_when_i_am_needed` loses its `is_on_map` lines (140 and 145).
    `test_from_the_map_it_is_always_a_plan` becomes `test_the_map_never_asks_anything`, where map clicks ask nothing.
  - `game/tests/test_watering_look.gd` (lines 181 to 193) and `test_radio_tops_view.gd` stop using the hammer and the
    map.
  - `game/tests/test_building.gd:353` ("Hold the mouse on a plan", from guide line 69) and `game/tests/test_farming.gd:201`
    (the `DIG_IT_UP` wording) follow the new text.
  - `game/tests/test_build_mode.gd` gets `test_no_hammer`.

- [ ] **Step 1: Update and write the tests.**
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Commit:** `"The hammer is only in the animation now, an Off hand slot, and the map just shows"`.

### Task 15: See into every building, and find your jobs and your character

**Files:**
- Modify: `game/view/houses.gd`. Add `var open_all := false`. When it's true, `can_point_at` and `can_point_at_wall` are
  true everywhere, roofs are hidden, and `Blocks.cut_away` is off.
- Modify: `game/view/main.gd` (the indoor darkening is off in build mode)
- Modify: `game/view/folks.gd` (`func show_marker(on)`: a ring at your feet, in your colour, drawn over everything)
- Modify: `game/view/wishes.gd` (`func mark_jobs(places: Array, colour: Color)`: plans on your list carry a small mark in
  your colour)
- Test: `game/tests/test_build_mode.gd`

- [ ] **Step 1: Write the failing tests.**
  - `test_roofed_rooms_open_in_build_mode`
  - `test_indoors_doesnt_limit_pointing`
  - `test_my_jobs_are_marked`
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Commit:** `"Build mode: see into every building, and marks on your jobs and your character"`.

### Task 16: What top-down needs

**Files:**
- Modify: `game/view/houses.gd` (no cutaway while `Iso.slope` is more than halfway to `TOP_DOWN`)
- Modify: `game/view/thin.gdshaderinc`. Guard `dot(rise, rise)` near zero at line 41, which divides 0 by 0 when looking
  straight down.
- Modify: `game/view/hiding.gd` (`func thin_over(spots: Array)` thins treetops over plans, jobs and the pointer while
  tipped)
- Modify: `game/view/folks.gd` (`func show_names(on)`, and `func edge_arrow(on)` for when your character is off screen)
- Modify: `game/view/wishes.gd` (a "Jo's on it" tag in Jo's colour, from `state.heading`)
- Test: `game/tests/test_top_down.gd`

- [ ] **Step 1: Write the failing tests.**
  - `test_no_cutaway_straight_down`
  - `test_trees_over_hidden_people_straight_down_are_finite`, with no NaN
  - `test_names_from_above`
  - `test_edge_arrow_when_off_screen`
  - `test_jos_on_it`: the tag reads "Jo's on it".
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Look at it.** Take pictures of a room, trees and two friends from above.
- [ ] **Step 6: Commit:** `"Top-down: whole rooms, thinner trees, everyone's names, and who's on which plan"`.

### Task 17: Finish steps 1 and 2

- [ ] **Step 1: Merge `main` and run the whole suite.** It passes.
- [ ] **Step 2: Take pictures** at 1090×617 and 1600×900:
  - the tray in Plan and in Build;
  - the clipboard with a countdown;
  - a character mid-swing;
  - top-down, still and mid-glide;
  - two friends from above.

  Put them in the shared notes folder.
- [ ] **Step 3: Play it in a test window:**
  - plan a room;
  - switch to Build;
  - watch it built;
  - walk away mid-list.
- [ ] **Step 4: Have fresh reviewers check the whole branch** against the spec and CLAUDE.md's checks.
- [ ] **Step 5: Fix what's real, and have the fixes checked.**
- [ ] **Step 6: Update CHANGELOG lines,** and `docs/game-plan.md` if anything differs.
- [ ] **Step 7: Merge into local `main`.** Don't push.

---

## Part D: take-down marks (the spec's step 3)

### Task 18: Marks on the host

**Files:**
- Modify: `game/sim/homestead.gd`:
  - `_init` and `start` add `"marks": {}`;
  - `request` handles `"mark"` and `"unmark"`;
  - `apply` erases marks.
- Modify: `game/sim/carpentry.gd` (`drop_bad_plans` drops bad marks, and `is_sound` ignores them)
- Test: `game/tests/test_marks.gd` (new)

**Interfaces:**
- **`state.marks`** is `{key: {"by": name}}`, where the key is an `int` id (wanted and builds share `next_id`) or a
  `Vector2i` edge. Saves keep mixed keys.
- **`"mark"`** takes lists, `{"ids": [...], "ats": [...]}` (ruled on 17 Dec, see the
  [select design](../specs/2026-12-17-select-and-marks-design.md): a box can hold hundreds and the host drops more than 30
  requests a second). The change is one `{"do": "marks", "by", "keys", "on": bool}`.
  - It answers `GONE` when nothing's there.
  - It answers `Carpentry.TOO_MANY` past `const MOST_MARKED := 300` for one person.
  - Otherwise the change is `{"do": "mark", "key", "mark"}`.
- **`"unmark"`:** your own from anywhere, anyone else's only within `BUILD_REACH + REACH_SLACK`.
- **`apply` erases an edge mark** on any `"piece"` or plan change at that edge.
- **`apply` erases an id mark** when that wanted entry or build is removed, or isn't `same_place` as before. A change
  that only touches `slots` or `left` keeps it.

- [ ] **Step 1: Write the failing tests.**
  - `test_mark_and_unmark`
  - `test_storing_keeps_the_mark`
  - `test_taking_down_clears_the_mark`
  - `test_moving_clears_the_mark`
  - `test_building_a_marked_plan_clears_the_mark`
  - `test_a_cleared_plan_loses_its_mark`
  - `test_marks_go_to_someone_joining`
  - `test_old_save_without_marks_loads`
  - `test_a_bad_mark_doesnt_stop_a_save`
  - `test_most_marks`
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Commit:** `"Take-down marks: say what should come down, for everyone to see"`.

### Task 19: Marks in build mode

**Files:**
- Modify: `game/view/hands.gd`. In Plan, Take down on a friend's plan or on anything built sends `"mark"`, and Take down
  on a mark sends `"unmark"`.
- Modify: `game/view/worker.gd`. In Build, clicking a mark adds its `TAKE_DOWN` or `TAKE_PIECE`.
- Create: `game/view/mark_look.gd`, the dithered orange spray-painted cross, on the ground or across a wall's face.
- Test: `game/tests/test_marks.gd`

- [ ] **Step 1: Write the failing tests.**
  - `test_plan_takedown_leaves_a_mark`
  - `test_build_takedown_of_a_mark_makes_a_job`
  - `test_mark_look_shows_for_every_mark`
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite.** Everything passes.
- [ ] **Step 5: Look at it.** Take a picture of the cross on a crate and on a wall, in both views.
- [ ] **Step 6: Commit:** `"Take-down marks: an orange cross, and Build takes them down"`.

### Task 20: Finish the marks

- [ ] **Step 1:** Run the whole suite, take pictures, and have a fresh reviewer check it.
- [ ] **Step 2:** Fix what's real, have the fixes checked, add the CHANGELOG line, and merge into local `main`.

### Task 21: Drag to select

The owner's request, approved on 17 December 2026: [the design](../specs/2026-12-17-select-and-marks-design.md).

**Files:**
- Create: `game/view/selection.gd`, a static `Selection` that works out what a box of cells holds:
  `to_build(state, box) -> Array` (PIECE, WANT and FINISH jobs) and `to_clear(state, me, box, in_build) -> Dictionary`
  (`{"unplan": bool, "marks": {"ids", "ats"}, "jobs": Array}`).
- Modify: `game/view/hands.gd` (the box with an empty hand, `delete_selection()`, Esc clears it first) and
  `game/view/main.gd` (Del).
- Test: `game/tests/test_selection.gd` (new)

- [ ] **Step 1: Write the failing tests.**
  - `test_a_box_holds_what_it_covers`
  - `test_letting_go_in_build_adds_jobs`
  - `test_del_in_plan_clears_mine_and_marks_the_rest`
  - `test_del_in_build_takes_down_mine_and_marked`
  - `test_esc_clears_the_box_first`
  - `test_a_click_still_adds_one_job`
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the whole suite, and take pictures of a box, Del in Plan, and the crosses, at 1090x617 and 1600x900.**
- [ ] **Step 5: Commit:** `"Build mode: drag a box to select; Del clears, marks or takes down what's in it"`.

