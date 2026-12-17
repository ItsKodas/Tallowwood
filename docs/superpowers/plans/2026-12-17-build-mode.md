# Build Mode Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** B opens a build mode with Plan and Build. In Build, your own character walks over and builds or takes down what
you mark, using what you carry plus nearby storage. The hammer stops being something you hold, its box becomes an Off
hand slot, the camera roams and glides into a straight-down square view, and the M map stops building.

**Architecture:**
- **The client walks your own character through a job list,** the way Z already walks you to bed (`view/to_bed.gd`). It
  sends only requests the host already checks.
- **Pure logic and UI are kept apart:**
  - `Jobs` holds the job list, its order, where to stand and the budget, and is testable without a scene;
  - `Worker` walks and swings;
  - `BuildMode` owns being in build mode and its camera;
  - `BuildTray` and `JobSheet` are the screen parts.
- **The host changes in only three places:** clearing plans, the `heading` news, and take-down marks.

**Tech Stack:** Godot 4.8, GDScript. Tests use the project's own runner, `game/tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-17-build-mode-design.md` (approved by the owner on 17 December 2026). Read it
first. Where this plan is silent, the spec decides.

## Global Constraints

- The host is authoritative. Every change to the land goes through `Session.ask` and is checked in `sim/`.
- Old saves keep loading. `Session.SAVE_FORMAT` stays at 2, and every new state field is optional on load.
- **Pixel text everywhere:** all words go through `Chunky`, `Brush` or `ChunkyButton`, with no default fonts.
- **No text overflow at a 1090×617 window,** at every UI size `UiSize` offers.
- **People:** Male/Female only by icons, and no he/she/they in any game text.
- No real brand names.
- **Australian English,** in short, plain words, in all game text.
- **Owner's words for the modes:** "Plan" and "Build".
- **Owner's look choices:**
  - take-down marks are an **orange spray-painted cross**;
  - the jobs list is a **job sheet on a clipboard**;
  - plans keep today's hatched look.
- **Tests:**
  - run headless with `APPDATA` set to a scratch folder;
  - `main.uses_router = false` and `main.uses_discord = false` in any test that makes a `Main`;
  - test saves go in their own folder (`Session.folder`), and tests never write `user://view.cfg`. Use `settings_path =
    "user://test_view.cfg"`.
- **Test windows** use `--position 4640,90` and an untracked `game/override.cfg` with `[display]
  window/size/no_focus=true`. Never commit it.
- Never contact api.ipify.org.
- **Two other sessions are changing the game at the same time,** so expect merges: "Bigger starting plot" (`Plot.SIZE`)
  and "One more zoom-in level" (`PixelScreen.ZOOMS`). Use `Plot.SIZE` and `ZOOMS.size()`, never their current numbers.
- **CHANGELOG:** one line per task that changes what players see, under `## 0.4.2 (not out yet)` in `game/CHANGELOG.md`.
- **Steps 1 and 2 of the spec go into `main` together.** Step 3 (marks) may follow later.
- **Commit messages** end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

**Running tests** (from `game/`, in Git Bash):

```bash
export APPDATA="$SCRATCH/appdata"   # any scratch folder
godot_console --headless --path . --audio-driver Dummy -s tests/run.gd -- res://tests 300
```

Task 1 adds running one file: `-- res://tests/test_jobs.gd 120`.

## Review Focus

The five things most likely to bite a player that the spec implies but doesn't spell out:

1. **The host leaves, or the connection drops, mid-job.** The worker stops at once, the list is emptied, and nothing is
   asked of a land that's gone. (Task 9 test `test_lost_host_empties_the_list`.)
2. **B pressed at a bad moment:** while seated, asleep, in a chat, with the map open, or with a radio in hand being set
   down. Seated, asleep or in a chat, nothing happens. With the map open, the map closes and build mode opens. With a
   radio in hand, setting it down stops first. (Task 7 test `test_b_at_awkward_moments`.)
3. **The longest name in the tray at the smallest window and the biggest UI size.** "Help Wanted sign", "Serving window"
   and the long pictures row must not overflow. (Task 8 test `test_tray_fits_at_every_ui_size`.)
4. **A friend moves, replaces or finishes the thing your character is walking to.** The job drops off. Your character
   never hits something else that now stands there. (Task 3 test `test_a_moved_target_drops_the_job`.)
5. **The camera glides or turns (V, Q/E) while your character is mid-walk.** The walk carries on unchanged, because routes
   are in land coordinates and never depend on the camera. (Task 9 test `test_turning_mid_walk_keeps_the_route`.)

---

## Part A: the host

### Task 1: Clearing plans is safe from afar, and one test file can be run

**Files:**
- Modify: `game/sim/carpentry.gd` (`unplan`, `unwant`)
- Modify: `game/sim/homestead.gd` (the `"unplan"` case in `request`)
- Modify: `game/tests/run.gd` (`_test_files`)
- Modify: `game/tests/test_building.gd` (`test_clearing_an_area_only_takes_plans` line ~214; `test_planning_a_crate` line
  ~294)
- Test: `game/tests/test_clearing_plans.gd` (new)

**Interfaces:**
- Produces: `Carpentry.unplan(name: String, from: Vector2i, to: Vector2i, mine_only := false) -> String`.
  - It clears only plans in `state.plans` (pieces).
  - It **no longer** touches `state.wanted`.
  - Someone else's piece plan is cleared only if `mine_only` is false and `Pieces.far_from(spot, at) <=
    Homestead.BUILD_REACH + Homestead.REACH_SLACK`.
  - Your own are cleared from anywhere.
  - Others out of reach are skipped silently.
  - It answers `""`.
- Produces: `Carpentry.unwant(name: String, id: int) -> String`. Someone else's planned build is cleared only within
  `BUILD_REACH + REACH_SLACK` of `Plot.area(want)`. Otherwise it answers `""` and changes nothing.
- Produces: the request `"unplan"` takes an optional `"mine_only": bool` arg.
- Produces: `run.gd` accepts a single `.gd` file as the first extra.

- [ ] **Step 1: Write the failing tests** in `test_clearing_plans.gd`. It extends `res://tests/test_building.gd` to reuse
  `begin`, `draw` and `raise`. Sam stands at `Plot.START_SPOTS[0]`; plans "far" are at least 12 tiles away.
  - `test_own_plans_clear_from_anywhere`: Sam draws a far floor, then `unplan` from and to that place. `state.plans` is
    `{}`.
  - `test_a_friends_far_plan_stays`: Jo draws a far floor, and Sam asks `unplan` for it. The plan is still there, and
    the answer is `""`.
  - `test_a_friends_near_plan_clears_unless_mine_only`: Jo draws a floor beside Sam. With `"mine_only": true` it stays.
    Without it, it goes.
  - `test_unplan_leaves_planned_builds`: Jo wants a `"crate"` on a cell, and Sam draws and clears a floor plan on the
    same cell. `state.wanted.size() == 1`.
  - `test_a_friends_far_want_stays`: Jo wants a far crate, and Sam asks `unwant`. It stays. Then Sam stands beside it and
    asks again, and it goes.
  - `test_own_want_clears_from_anywhere`.
- [ ] **Step 2: Run them and see them fail.**
  Run `-- res://tests 300`. Expected: the new tests FAIL (friends' plans are cleared, and wants are swept).
- [ ] **Step 3: Implement** the interfaces above.
  - Route `mine_only` in `Homestead.request` as `bool(args.get("mine_only", false))`.
  - In `run.gd`, `_test_files` returns `[_test_dir]` when `_test_dir.ends_with(".gd")`.
- [ ] **Step 4: Rewrite the two old tests.**
  - "anyone can clear them" becomes: Jo clears only what's within reach of Jo, and Sam's far plans stay.
  - "cleared along with the rest" becomes: the planned bed is cleared with its own `unwant`.
- [ ] **Step 5: Run the whole suite.** Expected: `N passed, 0 failed`.
- [ ] **Step 6: Commit:** `git commit -m "Clearing plans: friends' plans only from close by, and unplan leaves planned builds"`.

### Task 2: "Jo's on it" news from the host

**Files:**
- Modify: `game/sim/homestead.gd`:
  - `request`: new `"heading"` case;
  - `apply`: new `"heading"` change;
  - `_init`: reset `state.heading = {}` beside `visitors_on`.
- Test: `game/tests/test_heading.gd` (new)

**Interfaces:**
- Produces: the request `"heading"`, whose args are one of:
  - `{"at": Vector2i}`, a piece plan's edge;
  - `{"id": int}`, a wanted or started build;
  - `{}`, to clear.
- The host checks that the plan or build exists (the answer `GONE` if not). It then sends the change `{"do": "heading",
  "name": name, "to": args}`, and `apply` sets `state.heading[name] = args`, or erases it for `{}`.
- Produces: `state.heading: Dictionary` (`name -> {"at"} | {"id"}`). It's reset on every `_init`, so it's never carried
  from a save. A person leaving (`leave`) also erases theirs.

- [ ] **Step 1: Write the failing tests.**
  - `test_heading_is_shared`: Sam heads for Jo's wall plan, and `state.heading.Sam == {"at": wall}`.
  - `test_heading_to_nothing_is_gone`: the answer is `Homestead.GONE`.
  - `test_heading_is_cleared`: asking with `{}` erases it.
  - `test_heading_never_comes_back_from_a_save`: save with `Saves`, load, and `state.heading == {}`.
  - `test_leaving_clears_heading`.
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.** Arg checks use `_are`. Anything that isn't exactly one of the three shapes is `NONSENSE`.
- [ ] **Step 4: Run the whole suite.** PASS.
- [ ] **Step 5: Commit:** `"Heading: friends can see which plan your character is walking to"`.

---

## Part B: jobs and the worker (client logic, no scene)

### Task 3: The job list

**Files:**
- Create: `game/view/jobs.gd`, with `class_name Jobs extends RefCounted`
- Test: `game/tests/test_jobs.gd` (new; it extends `res://tests/helper.gd`)

**Interfaces:**
- Produces: these constants for job kinds:
  - `PIECE`, `WANT`, `FINISH`, `TAKE_DOWN`, `TAKE_PIECE`, `CLEAR_SOIL`, `UNPLAN`, `UNWANT`.
- Produces: a job, which is `{"kind": String, "place": Dictionary, "batch": int, "why": String, "in_budget": bool}`.
  `place` depends on the kind:
  - `{"at": Vector2i}` for `PIECE`, `TAKE_PIECE` and `UNPLAN`;
  - `{"cell": Vector2i}` for `CLEAR_SOIL`;
  - for `WANT`, `FINISH`, `TAKE_DOWN` and `UNWANT`, the build's `what`, `cell` and `turn`, plus `at` and `angle` when it
    has them. These are compared with `Homestead.same_place`.
- Produces: these on the list:
  - `var list: Array[Dictionary]`;
  - `func add(kind: String, place: Dictionary, batch: int) -> bool`, which is false if the same kind and place is
    already on the list;
  - `func drop(index: int) -> void` and `func clear() -> void`;
  - `func new_batch() -> int`.
- Produces: `static func is_done(state: Dictionary, job: Dictionary) -> bool`:
  - `PIECE`: true once the plan is gone, whether or not it's built.
  - `WANT`: true once no `state.wanted` entry has the same place. It then becomes a `FINISH` if a build with `left > 0`
    stands there. See `prune`.
  - `FINISH`: true once that build has `left == 0` or is gone.
  - `TAKE_DOWN`, `TAKE_PIECE` and `CLEAR_SOIL`: true once the thing is gone, or a different thing now stands there.
  - `UNPLAN` and `UNWANT`: true once that plan is gone.
- Produces: `static func id_of(state: Dictionary, job: Dictionary) -> int`. That's the wanted id for `WANT` and
  `UNWANT`, the build id for `FINISH` and `TAKE_DOWN`, and 0 if none.
- Produces: `func prune(state: Dictionary) -> void`. It drops done jobs, and turns a `WANT` whose build has started into
  a `FINISH` in the same place in the list.
- Produces: `func next(state: Dictionary, from: Vector2, out_of_build_mode: bool) -> int`. It's an index into `list`, or
  -1. It skips jobs with a `why`. When `out_of_build_mode` is true, it also skips jobs that aren't `in_budget`. The order:
  1. lowest `batch` first;
  2. within a batch, nearest to `from` by straight line to the job's middle;
  3. a `PIECE` edge whose floor (`Carpentry.first_for`) is itself a `PIECE` job on the list waits for it;
  4. a `TAKE_DOWN`, `TAKE_PIECE` or `CLEAR_SOIL` job whose place clashes with a `WANT` or `PIECE` job on the list goes
     before it, whatever the batches.
- Produces: `func cost_of(state: Dictionary, job: Dictionary) -> Dictionary`. That's the piece or build cost for `PIECE`
  and `WANT`, and `{}` otherwise.

- [ ] **Step 1: Write the failing tests** (`begin()` as in `test_building.gd`):
  - `test_no_twice`: `add` the same kind and place twice, and the second answers false.
  - `test_batches_then_nearest`: two batches of three floors, and `next` follows batch, then distance.
  - `test_floors_before_walls`: a wall job added before its floor job still goes after it.
  - `test_take_down_in_the_way_first`: a crate `TAKE_DOWN` in batch 2, under a floor `PIECE` in batch 1, comes first.
  - `test_done_from_state`: one each of `PIECE`, `WANT`, `FINISH`, `TAKE_DOWN`, `TAKE_PIECE`, `CLEAR_SOIL`, `UNPLAN` and
    `UNWANT`, made done by changing `land.state` directly. `prune` empties the list.
  - `test_a_started_want_becomes_finish`: Sam `start`s a wanted crate. After `prune`, the job's kind is `FINISH`, in the
    same place in the list.
  - `test_a_moved_target_drops_the_job` (Review Focus 4): a `FINISH` crate is moved by Jo with `move`, and `prune` drops
    it.
  - `test_waiting_jobs_are_skipped`: a job with `why` set is skipped by `next`.
- [ ] **Step 2: Run** `-- res://tests/test_jobs.gd 120`, and see them FAIL (no class `Jobs`).
- [ ] **Step 3: Implement** `game/view/jobs.gd`, following the header comment style of the other `view/` files.
- [ ] **Step 4: Run.** PASS.
- [ ] **Step 5: Commit:** `"Jobs: the list your character works through"`.

### Task 4: Where to stand, and never walling yourself in

**Files:**
- Modify: `game/view/jobs.gd`
- Test: `game/tests/test_jobs.gd`

**Interfaces:**
- Consumes: `Plot.way(from, goals, blocked)`, `Plot.can_walk_on`, `Pieces.far_from`, `Plot.far_from`,
  `Homestead.is_clear_to_build`, `Plot.cells_of`, `Plot.blocked(state)` and `Carpentry.piece_at`.
- Produces: `static func goals(state: Dictionary, job: Dictionary, blocked: Obstacles) -> Dictionary`, which is `{cell:
  true}`. These are the cells whose middle your character may stand on to do the job. The constants:
  - `const STAND_IN := 0.5`, how far inside the host's reach it stands;
  - for `PIECE`, `far <= Homestead.REACH - STAND_IN`;
  - for `WANT` and `FINISH`, `far <= Homestead.REACH - STAND_IN`, never one of the build's own cells, and with
    `Homestead.is_clear_to_build(middle, build, blocked)` true;
  - for `TAKE_DOWN`, `TAKE_PIECE`, `CLEAR_SOIL`, `UNPLAN` and `UNWANT`, `far <= Homestead.BUILD_REACH - STAND_IN`;
  - for a `PIECE` that is a floor, never the floor's own cell;
  - for a `PIECE` whose `Things.PIECES[what].stops` is true, only cells that still reach the road row once that piece is
    up. The road row is `Vector2i(x, -1)` for `x` in `Plot.SIZE.x`, the same test as `Carpentry._is_shut_in`. Check it
    with `Plot.way` against `Plot.blocked` of a copy of `state` with the piece added to `walls`.
- Produces: `static func middle(state: Dictionary, job: Dictionary) -> Vector2`, the job's middle in land coordinates.

- [ ] **Step 1: Write the failing tests.**
  - `test_pieces_stand_close_but_off_the_tile`: a floor `PIECE` job never includes its own cell, and every goal has
    `Pieces.far_from <= REACH - 0.5`.
  - `test_builds_need_a_clear_line`: a crate behind a finished wall has no goals on the far side.
  - `test_take_down_reaches_further`: a `TAKE_DOWN` goal 6 tiles away is allowed.
  - `test_never_walled_in`: Sam's room is three walls up, and the last wall's job is planned. Every goal for that last
    wall is outside the room.
  - `test_every_goal_is_walkable`.
- [ ] **Step 2: Run, and see them FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run.** PASS.
- [ ] **Step 5: Commit:** `"Jobs: where your character stands to build, and never shut in"`.

### Task 5: The budget, and why a job waits

**Files:**
- Modify: `game/view/jobs.gd`
- Test: `game/tests/test_jobs.gd`

**Interfaces:**
- Consumes: `Homestead.has_of(state, name, spot, item)` and `Homestead.storage_for`.
- Produces: `func set_budget(state: Dictionary, me: String, stand_at: Callable) -> void`.
  - `stand_at(job) -> Vector2` gives where it'll stand.
  - It walks `list` in order and keeps a running `{item: spent}`.
  - A job is `in_budget` only if, for every item in `cost_of(job)`, `has_of(state, me, stand_at(job), item) - spent[item]
    >= cost[item]`. Then it adds the cost to `spent`.
  - Jobs with no cost are always `in_budget`.
- Produces: `func clear_budget() -> void`, which sets every job's `in_budget` to true. It's used on entering build mode.
- Produces: `static func reason(state: Dictionary, me: String, job: Dictionary, host_why: String, at: Vector2) ->
  String`. When the host said "Needs …" (from `Carpentry.still_needs`) but there's enough of that item in storage
  anywhere on the land, it gives `FAR_STORAGE % Things.ITEMS[item].name` instead. Otherwise it gives `host_why`.
- Produces these constants:
  - `CANT_GET_THERE := "Can't get there"`;
  - `FAR_STORAGE := "%s in storage too far away: carry some"`;
  - `WALKING := "walking"` and `BUILDING := "building"`;
  - `STOPPED := "Stopped while you were away"`;
  - `COUNTDOWN := "Stopping in %d s, move the mouse to keep going"`.
- Produces: `func wake(only_paths := false) -> void`.
  - It clears `why` on waiting jobs.
  - With `only_paths` true, it only clears `CANT_GET_THERE`.
  - With it false, it clears everything except `CANT_GET_THERE`.

- [ ] **Step 1: Write the failing tests.**
  - `test_budget_counts_down_the_list`: Sam carries 4 planks and has five timber-wall jobs at 2 planks each. Only the
    first two are `in_budget`.
  - `test_a_refill_doesnt_raise_the_budget`: set the budget, then give Sam 20 planks. `in_budget` is unchanged.
  - `test_storage_too_far_away_says_so`: planks are in a crate 20 tiles from the job. `reason` gives "Planks in storage
    too far away: carry some".
  - `test_wake_leaves_cant_get_there`.
- [ ] **Step 2: Run, and see them FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run.** PASS.
- [ ] **Step 5: Commit:** `"Jobs: a budget for when you step out of build mode, and clearer reasons"`.

### Task 6: Answers to the right place, and walking routes shared with walk-to-bed

**Files:**
- Modify: `game/net/session.gd` (`ask`, the answer handler near line 752, `leave`)
- Create: `game/view/route.gd`, with `class_name Route extends RefCounted`. It's lifted out of `ToBed` (`_way`,
  `_straighten`, `step`, `is_there`, `is_stuck`, `STUCK_SECONDS`, `ARRIVED`).
- Modify: `game/view/to_bed.gd` (it uses `Route`; its behaviour doesn't change)
- Test: `game/tests/test_session.gd`, `game/tests/test_to_bed.gd` (must still pass), `game/tests/test_route.gd` (new)

**Interfaces:**
- Produces: `Session.ask(action: String, args := {}, by := "") -> bool`.
  - When it returns true, it appends `by` to `_askers`.
  - Before each `answered` emit, it sets `Session.answer_by` to the front of `_askers`, then pops it.
  - When hosting, `answered` emits inside `ask`, so `answer_by` is `by`.
  - `leave` clears `_askers`.
- Produces: `Route.find(from: Vector2, goals: Dictionary, blocked: Obstacles) -> Route`, or null when there's no way.
  Also `facing: float`, `step(spot: Vector2, seconds: float, blocked: Obstacles) -> Vector2`, `is_there() -> bool`,
  `is_stuck() -> bool` and `ends_at() -> Vector2i`.

- [ ] **Step 1: Write the failing tests.**
  - `test_answers_know_who_asked` (in `test_session.gd`): a joined pair. The client asks `"swing"` with `by =
    "worker"`, then `"drop"` with `by = ""`. The answers arrive with `answer_by` `"worker"`, then `""`.
  - `test_route_walks_round_a_wall` (`test_route.gd`).
  - `test_route_is_stuck_against_a_crowd`.
- [ ] **Step 2: Run, and see them FAIL.**
- [ ] **Step 3: Implement.** Move the code from `ToBed` into `Route` without changing behaviour. `ToBed` keeps its own
  bed rules and holds a `Route`.
- [ ] **Step 4: Run the whole suite.** PASS, including every `test_to_bed.gd` test, unchanged.
- [ ] **Step 5: Commit:** `"Route: walking a way round things, shared by walk-to-bed and build jobs. Answers know who asked"`.

---

## Part C: build mode (the spec's step 1)

### Task 7: The hammer goes, the Off hand slot comes, the map stops building, and B opens build mode

**Files:**
- Create: `game/view/build_mode.gd`, with `class_name BuildMode extends Node`
- Modify: `game/view/hands.gd`
- Modify: `game/view/main.gd`
- Modify: `game/view/screen/hud.gd`
- Modify: `game/view/screen/map_view.gd`
- Modify these texts:
  - `game/view/around/esc_menu.gd`;
  - `game/view/screen/guide.gd`;
  - `game/sim/farming.gd` (`CLEAR_DEAD`);
  - `Hands.DIG_IT_UP`.
- Delete: `game/view/panels/build_menu.gd` (and its `.uid`). Its picture rows (`BuildRow`) stay for Task 8.
- Test: `game/tests/test_build_mode.gd` (new), `game/tests/test_map.gd` (rewrite `test_from_the_map_it_is_always_a_plan`),
  `game/tests/test_radio_tops_view.gd`, `game/tests/test_watering_look.gd` (drop `pick_hammer` uses)

**Interfaces:**
- Produces, on `BuildMode`:
  - `signal opened` and `signal closed`;
  - `var is_on := false`, `var is_build := true` (the Build side; Plan is false), `var tool := PLACE`;
  - `var eye: Vector2`, where the camera looks while it's on;
  - `var top_down := false`, remembered in `ViewSettings` under `"build_top_down"` and `"build_side"`;
  - the tools `const PLACE := "place"`, `TAKE_DOWN := "take_down"`, `MOVE := "move"` and `ROOF := "roof"`;
  - `func open() -> void`, `func close() -> void` and `func toggle() -> void`;
  - `func back() -> void`: Esc first drops what's picked (`hands.stop()`), then closes;
  - `func hear_key(event: InputEventKey) -> bool`, true if it used the key;
  - `func step(seconds: float) -> void`.
- WASD in build mode pans `eye` by `Iso.map_direction(input) * PAN_SPEED * seconds`, with `const PAN_SPEED := 14.0`. The
  result is clamped to `MapView.AREA`. Space sets `eye` to `folks.spot`. `open` takes `folks.keys` and `close` gives it
  back.
- `open()` does nothing when any of these are true:
  - you're asleep;
  - `Rescue.is_out(person)`;
  - you're seated;
  - a talk is open;
  - `around.has_menu()`.

  It closes any `panel`, closes the map if it's open, and calls `hands.stop()`.
- `step` closes build mode when you're asleep or `Rescue.is_out(person)` (passed out, or knocked over and waiting for
  rescue).
- Produces, on `Hands`:
  - `var in_build := false`, which replaces `is_on_map`;
  - `var is_build_side := true`.
- Removed from `Hands`: `has_hammer_out`, `pick_hammer`, `is_on_map`, `walk_over`, `_step_on_map` and `WALK_OVER`.
  `would_plan()` returns true whenever `in_build` is on, except for table-top things.
- Produces, on `Hud`: `var off_hand := SlotRow.new(1)`. It's faded, has no key, shows the tooltip "Off hand", and is
  never chosen. `signal hammer_clicked` is removed. `show_state(state, me, slot)` loses its `has_hammer_out` parameter.
- Produces, on `Main`: `var build_mode: BuildMode`, and `_middle()` returns `build_mode.eye` while `build_mode.is_on`.
- Outside build mode:
  - the left button only swings what's in your hand, uses things and opens doors;
  - **X** only stops (`hands.stop()`);
  - **B** calls `build_mode.toggle()`;
  - on the map, **B** closes the map and opens build mode.
- The map's `KEY` line becomes `"B for build mode"`. Placing, drawing and clearing on the map are removed
  (`_hear_map_mouse` keeps only zoom and closing).
- New texts:
  - Esc menu `["B", "Build mode: plan, or have your character build"]`;
  - the right-click line loses "Move things with your hammer";
  - `CLEAR_DEAD := "To clear it, press B, then Take down"`;
  - `DIG_IT_UP := "Something's growing there. To dig it up, press B, then Take down."`;
  - guide line 41 becomes `[{"icon": "hammer"}, {"words": "Finish what you're building: B, then click it"}]`;
  - guide line 69 becomes `[{"icon": "hammer"}, {"words": "In build mode, click a plan to build it, floors first"}]`.

- [ ] **Step 1: Write the failing tests** in `test_build_mode.gd`, making a `Main` as `test_map.gd`'s
  `test_map_closes_when_i_am_needed` does.
  - `test_b_opens_and_closes`: press B (`main._hear_key` with a fake `InputEventKey`), and `build_mode.is_on`. Press B
    again, and it's off. Esc twice from a picked crate: the first drops the pick, the second closes.
  - `test_no_hammer`: `hud` has no hammer slot, and `hud.off_hand.chosen == -1`. A left press on a wall plan outside build
    mode sends no `"build_piece"`.
  - `test_wasd_moves_the_camera_not_me`: while on, a simulated `move_up` for 1 s changes `build_mode.eye` and not
    `folks.spot`.
  - `test_camera_stays_on_the_land`: panning for 60 s in one direction keeps `eye` inside `MapView.AREA`.
  - `test_closes_on_sleep_and_rescue`.
  - `test_b_at_awkward_moments` (Review Focus 2):
    - seated, asleep or in a talk: B does nothing;
    - map open: B closes the map and opens build mode;
    - a radio in hand mid set-down: it stops setting down first.
  - Rewrite `test_from_the_map_it_is_always_a_plan` as `test_in_build_mode_it_is_always_a_plan`: `hands.in_build = true`.
    A crate in reach with the wood still only asks `"want"`.
- [ ] **Step 2: Run, and see them FAIL.**
- [ ] **Step 3: Implement.** In `main._hear_key`:
  - while `build_mode.is_on`, call `build_mode.hear_key(event)` first and return if it used the key;
  - Q/E still turn, +/- still zoom, and Esc calls `build_mode.back()`;
  - the hotbar is hidden, so number keys do nothing.

  While `build_mode.is_on`, hide `hud.bar`, `hud.off_hand`, the phone, the sleep button and the hint line.
- [ ] **Step 4: Run the whole suite.** PASS.
- [ ] **Step 5: Commit:** `"Build mode: B opens it, the hammer is only in the animation, an Off hand slot, the map just shows"`.

### Task 8: The tray and the clipboard

**Files:**
- Create: `game/view/screen/build_tray.gd` (`class_name BuildTray extends Control`)
- Create: `game/view/screen/job_sheet.gd` (`class_name JobSheet extends Control`)
- Modify: `game/view/main.gd` (adds both to `ui`, connects them to `build_mode` and `hands`)
- Modify: `game/view/screen/cursors.gd` (a `"pencil"` cursor)
- Test: `game/tests/test_build_tray.gd` (new), `game/tests/test_ui_size.gd` (`test_build_menu_tabs_fit` becomes
  `test_tray_fits_at_every_ui_size`)

**Interfaces:**
- Consumes: `BuildRow` (the picture rows), `BuildMenu.TAB_ICONS` (move the constant to `BuildTray.TAB_ICONS`) and
  `Things.CATEGORIES`.
- Produces, on `BuildTray`:
  - `signal picked(what: String)`, for a build from `Things.BUILDS`;
  - `signal piece_picked(what: String)`, for a piece from `Things.PIECES`;
  - `signal tool_picked(tool: String)`, `signal side_changed(is_build: bool)` and `signal top_down_pressed`;
  - `func show_counts(has: Callable) -> void`, where `has(item) -> int` gives what you carry plus storage near your
    character;
  - `func set_side(is_build: bool) -> void`.
- The tray's layout, all in one strip with one picture row under it:
  - the Plan/Build switch, labelled `"Plan"` / `"Build"` with key `"Tab"`;
  - category icon buttons (tooltip: the category name);
  - the tools `"Place"`, `"Take down"`, `"Move"`, `"Roof"` and `"Top-down"` (key `"V"`).
  - Move and Roof are disabled while `is_build` is false. Their tooltip then says "Switch to Build".
- **Pictures:**
  - each picture shows its name and `"%d/%d" % [has, need]` for the first item of its cost;
  - pointing at one shows the whole cost;
  - in Plan, table-top things are greyed, with the note "Switch to Build to put this on a table".
- **The edge of the tray is tinted by side.** The colours come from `Chunky`: the warm accent for Build, and the faint
  one for Plan.
- Produces, on `JobSheet`:
  - `signal dropped(index: int)`;
  - `func show_jobs(jobs: Jobs, state: Dictionary, top_line: String) -> void`.
- The sheet is drawn as a clipboard: a dark board, a pale sheet and a clip at the top, in the palette's colours. It shows:
  - the title `"Your jobs (%d)"`;
  - up to `const SHOWN := 6` lines of name and status (`Jobs.WALKING`, `Jobs.BUILDING` or the job's `why`);
  - then `"and %d more"`;
  - `top_line` (the countdown or `STOPPED`), in place of the title's second line when it isn't `""`.
- Clicking a line emits `dropped`.

- [ ] **Step 1: Write the failing tests.**
  - `test_tray_fits_at_every_ui_size` (Review Focus 3): for each `UiSize` and window `Vector2i(1090, 617)`, the tray's
    rect sits inside the window. No label's minimum width is more than its given width, for every category, including
    "Help Wanted sign" and "Serving window".
  - `test_picking_keeps_placing`: click a picture, and `picked` is emitted once. `hands.mode == Hands.PLACING` is still
    true after two placings.
  - `test_plan_greys_move_and_roof`.
  - `test_counts_show_have_and_need`: with 4 planks carried, the "Timber wall" picture reads "4/2".
  - `test_sheet_shows_six_then_more`: ten jobs show 6 lines and "and 4 more".
- [ ] **Step 2: Run, and see them FAIL.**
- [ ] **Step 3: Implement.**
  - **Keep placing:** in `Hands._step_placing`, don't call `stop()` after a placing while `in_build`. In `_step_drawing`,
    the piece stays picked.
  - **The pointer:** `cursor` is `"pencil"` in Plan and `Things.HAMMER` in Build. The note beside the pointer starts with
    `"Plan: "` or `"Build: "`.
- [ ] **Step 4: Run the whole suite.** PASS.
- [ ] **Step 5: Commit:** `"Build mode: the tray along the bottom and the job sheet on a clipboard"`.

### Task 9: The worker walks and builds

**Files:**
- Create: `game/view/worker.gd` (`class_name Worker extends RefCounted`)
- Modify: `game/view/main.gd`:
  - `_process` calls `worker.step` after `_walk_to_bed`;
  - the answers handler;
  - `_on_changed`;
  - the take-over points listed below.
- Modify: `game/view/hands.gd` (in Build, placing and pointing hand jobs to the worker)
- Test: `game/tests/test_worker.gd` (new)

**Interfaces:**
- Consumes: `Jobs`, `Route`, `Session.ask(…, by)`, `Session.answer_by`, `Folks` (`spot`, `facing`, `work`, `pace`,
  `look_towards`, `land_mine`, `blocked()`, `vehicles`), `Homestead.swing_seconds` and `Moves.LANDS`.
- Produces: `const ASKER := "worker"`, `var jobs := Jobs.new()`, `var idle := 0.0` and `var top_line := ""`.
- Produces: `func step(seconds: float, in_build: bool) -> void`, `func take_over() -> void` (stops now and keeps the
  list), `func hear(action: String, why: String) -> void`, `func forget() -> void` (empties everything) and `func
  touched() -> void` (resets `idle`).
- **What `step` does:**
  1. `jobs.prune(state)`.
  2. Choose `jobs.next(state, folks.spot, not in_build)`.
  3. Find a `Route` to `Jobs.goals`. If there's none, set `why = Jobs.CANT_GET_THERE`.
  4. Walk it, as `_walk_to_bed` does. The first time stuck, look again. The second time, `CANT_GET_THERE`.
  5. Once there, swing. Set `folks.work = "hammer"` and `folks.pace = Homestead.swing_seconds(...)`. At `Moves.LANDS`
     into each swing, `Session.ask` the request below with `by = ASKER`:

     | Job | Request |
     |---|---|
     | `PIECE` | `build_piece {at}` |
     | `WANT` | `start {id}` |
     | `FINISH` | `hammer {id}` |
     | `TAKE_DOWN` | `take_down {id}` |
     | `TAKE_PIECE` | `take_piece {at}` |
     | `CLEAR_SOIL` | `clear_soil {cell, what}` |
     | `UNPLAN` | `unplan {from: at, to: at}` |
     | `UNWANT` | `unwant {id}` |

  6. Whenever the job it's on changes, it sends `heading` with the job's `{"at"}` or `{"id"}`, or `{}` when idle.
- **What `hear` does:**
  - a non-empty `why` sets the current job's `why = Jobs.reason(...)`, and the worker moves on;
  - `Homestead.TOO_FAR` and `BEHIND_WALL` mean "look for a closer place" once, then wait.
- **The idle rules:**
  - `idle` grows while there's no input event;
  - at `IDLE_STOP - COUNTDOWN_SECONDS`, `top_line` becomes the countdown;
  - at `IDLE_STOP`, the worker stops and `top_line = Jobs.STOPPED`;
  - `touched()` clears both and carries on, if `in_build`;
  - the constants are `const IDLE_STOP := 300.0` and `const COUNTDOWN_SECONDS := 30.0`;
  - moving the camera counts as input.
- **Trying again:**
  - `const RETRY_SECONDS := 4.0`;
  - while `in_build`, it calls `jobs.wake()` every `RETRY_SECONDS`, and also when your carried things or any storage
    change (from `Main._on_changed`: `"person"` for you, and `"build"` with `slots`);
  - `jobs.wake(true)` runs only when the land changes: `"piece"`, `"build"` with no `slots`, `"wild"` and `"floors"`.
- **In `Main`:**
  - Answers with `Session.answer_by == Worker.ASKER` go to `worker.hear`, and everything else goes to `hands.hear_answer`
    as now.
  - `worker.take_over()` is called from:
    - `_open()` (any panel), `start_talk`, `toggle_map`, `sleep`, `toggle_character` and `toggle_crafting`;
    - picking a hotbar slot;
    - any walking input while `folks.keys.are_free()` and not in build mode;
    - any left or right press outside build mode.
  - `worker.forget()` is called on `Session.lost_host`, `close_game` and `empty`, and when hosting or joining.
  - **Leaving build mode** calls `worker.jobs.set_budget(...)`. **Opening** it calls `clear_budget()`.
- **In `Hands`, while `in_build and is_build_side`:**
  - **Placing:**
    - each `want` or `plan_these` it sends records the place in `worker.expecting`, a `{key: msec}` dictionary;
    - when `Main._on_changed` sees a `"wanted"` or `"plans"` change by you for an expected key, it calls
      `jobs.add(WANT or PIECE, …)`;
    - expected keys expire after 5000 ms.
  - **Clicking:** clicking an existing plan (yours or a friend's) adds `PIECE` or `WANT`, and clicking a build with `left >
    0` adds `FINISH`.
  - **Dragging an area over plans** adds every plan inside, in one `new_batch()`.
  - **Take down, by what's pointed at:**
    - your own plan: `unplan` with `mine_only: true`, or `unwant`, at once;
    - a friend's plan: `UNPLAN` or `UNWANT`;
    - a build: `TAKE_DOWN`;
    - a piece: `TAKE_PIECE`;
    - soil or a dead crop: `CLEAR_SOIL`.
  - **An area drag takes only the kind under the press:** plans, soil, or built things. Built things are pieces whose
    `built` isn't you, and builds whose `by` isn't you. Those are skipped in a drag.
  - **In Plan,** Take down only clears your own plans (`mine_only: true`), by click or drag. `Drafting.clear`'s count
    counts only your own pieces and wants.
  - **Move, Roof and table-top things** act from where you stand, as the hammer's right click, `open_roofs` and `place`
    did. While one is picked, `Hands` shows a ground ring of radius `Homestead.BUILD_REACH` round `folks.spot`. Beyond it,
    the note is `"Too far: leave build mode and walk closer"`.

- [ ] **Step 1: Write the failing tests.** Drive a `Worker` with a real `Homestead` as host (`Session.world`, `state` and
  `me`, as in `test_map.gd`) and a bare `Folks`.
  - `test_builds_a_room_from_a_list`: 4 floors and 8 walls, with planks carried. After stepping 60 s of 0.1 s frames, all
    are built, and nothing was paid twice: the planks spent equal the summed costs.
  - `test_two_workers_pay_once`: Sam's and Jo's workers both have the same wanted crate. It's built once and paid once.
  - `test_short_waits_and_moves_on`: two jobs, the first unaffordable. The first gets a "Needs" why, and the second is
    built.
  - `test_answers_go_to_the_list_not_the_pointer`: a job's "too far" doesn't call `hands.hear_answer`.
  - `test_take_over_stops_at_once`: `take_over()` mid-walk sets `folks.work == ""`, and nothing more is asked.
  - `test_leaving_keeps_the_budget`: from 4 planks, only 2 walls are built after leaving, even though 20 more planks are
    given.
  - `test_idle_counts_down_then_stops`: at 271 s `top_line` is the countdown, at 301 s it's `STOPPED`, and after
    `touched()` it's `""`.
  - `test_cant_get_there_waits_for_the_land`: walled off, so no retry on the timer for 20 s. After a wall is taken down,
    it walks.
  - `test_lost_host_empties_the_list` (Review Focus 1).
  - `test_turning_mid_walk_keeps_the_route` (Review Focus 5): change `Iso.turn` mid-walk, and the walk still arrives.
    Put `Iso.turn = 0` back after.
  - `test_heading_follows_the_job`: `state.heading.Sam` matches the job being walked to, and is `{}` once the list is
    empty.
  - `test_area_takedown_skips_friends_builds`: a drag over Sam's and Jo's crates adds only Sam's.
- [ ] **Step 2: Run, and see them FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the whole suite.** PASS.
- [ ] **Step 5: Commit:** `"Build mode: your character walks over and builds what you mark"`.

### Task 10: Every building is open to the pointer, and you can find your character

**Files:**
- Modify: `game/view/houses.gd` (`can_point_at` and `can_point_at_wall` get `var open_all := false`; roofs are hidden
  while it's on)
- Modify: `game/view/main.gd` (while build mode is on: `_houses.open_all = true`; the indoor darkening and cutaway that
  follow your room are off; your character's marker)
- Modify: `game/view/folks.gd` (`func show_marker(on: bool)`, a small ring in your colour at your feet, drawn over
  everything)
- Test: `game/tests/test_build_mode.gd`

**Interfaces:**
- Produces: `Houses.open_all: bool`. When it's on, `can_point_at` and `can_point_at_wall` are true for every cell and
  edge, and every roof mesh is hidden.
- Produces: `Folks.show_marker(on: bool)`.

- [ ] **Step 1: Write the failing tests.**
  - `test_roofed_rooms_open_in_build_mode`: a roofed room Sam isn't in. With build mode on, `can_point_at(cell)` and
    `can_point_at_wall(edge)` are true. Off, false.
  - `test_indoors_doesnt_limit_pointing`: Sam is indoors in room A, and a wall of room B can be pointed at.
  - `test_space_finds_me`.
- [ ] **Step 2: Run, and see them FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the whole suite.** PASS.
- [ ] **Step 5: Commit:** `"Build mode: see into every building, and a marker to find your character"`.

---

## Part D: the top-down view and seeing friends (the spec's step 2)

### Task 11: The camera tips straight down, square to the tiles

**Files:**
- Modify: `game/view/iso.gd`:
  - `SLOPE` stays const as the playing slope;
  - add `static var slope := SLOPE` and `static var eighth := 0.0`;
  - `camera_basis_at(turns)` uses `slope` and adds `eighth`;
  - `right`, `up` and `map_direction` turn by `eighth` too;
  - `pixels_per_unit(h, view_height, is_square := false)`.
- Modify: `game/view/pixel_screen.gd` (`func tip(amount: float) -> void` from 0, the playing view, to 1, straight down
  and square; the extra zooms)
- Modify: `game/view/main.gd` (`turn_camera` keeps `Iso.eighth`; V and the tray's Top-down glide over `TIP_SECONDS`)
- Modify: `game/view/build_mode.gd` (`top_down` drives the glide; leaving always tips back to 0)
- Test: `game/tests/test_top_down.gd` (new), `game/tests/test_iso.gd` (must still pass)

**Interfaces:**
- Produces:
  - `Iso.TOP_DOWN := PI / 2.0` and `Iso.slope: float`;
  - `Iso.eighth: float`, which is 0.0 or 0.5 quarter turns;
  - `PixelScreen.tip(amount: float)`, which sets `Iso.slope = lerpf(SLOPE, TOP_DOWN, amount)` and `Iso.eighth = 0.5 *
    amount`, then calls `glide(Iso.turn)`;
  - `Main.TIP_SECONDS := 0.5`.
- `camera_basis_at` passes an up vector `Vector3(ahead.x, 0, ahead.y)` to `Basis.looking_at`, so straight down isn't
  degenerate.
- In top-down, `PixelScreen.ZOOMS` gets two more steps beyond its last, each 1.35 times the one before. They're dropped
  again when you tip back, and a zoom past the end goes back to the last playing zoom.

- [ ] **Step 1: Write the failing tests.**
  - `test_straight_down_looks_down`: at `tip(1.0)`, the camera's `-basis.z` is within 0.001 of `Vector3.DOWN`.
  - `test_tiles_are_square_to_the_screen`: at `tip(1.0)`, `Iso.right()` is parallel to a land axis, within 0.001.
  - `test_tiles_are_whole_pixels_straight_down`: at `tip(1.0)`, `on_screen` of `(0,0)` and `(1,0)` are whole pixels apart,
    for every zoom.
  - `test_q_and_e_keep_square_tiles`: after `turn_camera(1)` in top-down, `Iso.eighth == 0.5`.
  - `test_wasd_pans_along_the_screen`: in top-down, `move_up` moves `eye` straight up the screen.
  - `test_leaving_tips_back`: after closing build mode, `Iso.slope == Iso.SLOPE` and `Iso.eighth == 0.0`.
  - Every test puts `Iso.turn`, `Iso.slope` and `Iso.eighth` back when it's done.
- [ ] **Step 2: Run, and see them FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the whole suite.** PASS, including `test_iso.gd` and `test_map.gd`.
- [ ] **Step 5: Look at it.** Take pictures in a test window (`--position 4640,90`) at `tip(0)`, `0.5` and `1`, plus a few
  frames mid-glide, with a `tools/try_out.gd` that isn't committed (see the spec's camera test). Nothing should shimmer
  between frames of a still camera.
- [ ] **Step 6: Commit:** `"Build mode: glide into a straight-down view, square to the tiles"`.

### Task 12: What top-down needs: no cutaway, thinned treetops, friends' names, the edge arrow, and "Jo's on it"

**Files:**
- Modify: `game/view/main.gd` and `game/view/pixel_screen.gd` (the `to_camera` global is used for the cutaway)
- Modify: `game/view/hiding.gd` (thins treetops over plans, jobs and the pointer while tipped past 0.5)
- Modify: `game/view/folks.gd` (`func show_names(on: bool)` for everyone; an edge arrow when your own character is off
  screen)
- Modify: `game/view/wishes.gd`, or whichever view draws plans: a name tag in the person's colour, from `state.heading`
- Test: `game/tests/test_top_down.gd`

**Interfaces:**
- Consumes: `state.heading` (Task 2) and `Iso.slope` (Task 11).
- Produces: `Folks.show_names(on: bool)` and `Folks.edge_arrow(on: bool)`.
- Produces: `Hiding.thin_over(spots: Array[Vector2])`.
- **The cutaway is off** while `Iso.slope > (SLOPE + TOP_DOWN) / 2`. Set the `to_camera` global to straight up, so
  `thin.gdshaderinc` cuts nothing.

- [ ] **Step 1: Write the failing tests.**
  - `test_no_cutaway_straight_down`.
  - `test_names_from_above`: in top-down, every `Person` in `folks` shows its name.
  - `test_edge_arrow_when_off_screen`.
  - `test_jos_on_it`: with `state.heading.Jo = {"at": wall}`, the plan view shows a tag reading "Jo".
- [ ] **Step 2: Run, and see them FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the whole suite.** PASS.
- [ ] **Step 5: Look at it.** Take pictures of a room, trees and two friends from above. Rooms must not look broken, and
  names must be readable.
- [ ] **Step 6: Commit:** `"Top-down: whole rooms, thinner trees, everyone's names, and who's on which plan"`.

---

## Part E: take-down marks (the spec's step 3)

### Task 13: Marks on the host

**Files:**
- Modify: `game/sim/homestead.gd`:
  - `_init` and `start` add `"marks": {}` to the field list;
  - `request` gets `"mark"` and `"unmark"`;
  - `apply` clears marks when their thing goes.
- Modify: `game/sim/carpentry.gd` (`drop_bad_plans` drops bad marks; `is_sound` ignores marks)
- Test: `game/tests/test_marks.gd` (new)

**Interfaces:**
- Produces: `state.marks`, a `{key: {"by": String}}` dictionary, where the key is an `int` build id or a `Vector2i`
  piece edge.
  - If saves can't keep mixed key types (check `net/saves.gd`), use two fields, `marks_builds` and `marks_pieces`, and
    say so in the commit.
- Produces: the request `"mark"` with `{"id": int}` or `{"at": Vector2i}`. Its answers:
  - `GONE` if there's nothing there;
  - `Carpentry.TOO_MANY` past `const MOST_MARKED := 300` for one person;
  - `""` otherwise, with the change `{"do": "mark", "key": key, "mark": {"by": name}}`.
- Produces: the request `"unmark"` with the same args, which anyone can send from anywhere. It answers `""`.
- **In `apply`:**
  - a `"piece"` change with `piece == null`, or with a different `what`, erases that edge's mark;
  - a `"build"` change with `build == null`, or not `Homestead.same_place` as before, erases that id's mark;
  - a `"build"` change that only changes `slots` or `left` keeps it.

- [ ] **Step 1: Write the failing tests.**
  - `test_mark_and_unmark`.
  - `test_storing_keeps_the_mark`: Jo stores wood in a marked crate, and the mark stays.
  - `test_taking_down_clears_the_mark`.
  - `test_moving_clears_the_mark`.
  - `test_a_rebuilt_wall_has_no_mark`.
  - `test_old_save_without_marks_loads`: remove `marks` from a saved dictionary, load it, and `state.marks == {}`.
  - `test_a_bad_mark_doesnt_stop_a_save`: a mark on a missing id is dropped on load, and the save opens.
  - `test_most_marks`.
- [ ] **Step 2: Run, and see them FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the whole suite.** PASS.
- [ ] **Step 5: Commit:** `"Take-down marks: say what should come down, for everyone to see"`.

### Task 14: Marks in build mode

**Files:**
- Modify: `game/view/hands.gd` (Take down in Plan: a friend's plan or anything built sends `"mark"`; a marked thing in Plan
  sends `"unmark"`)
- Modify: `game/view/jobs.gd` and `game/view/worker.gd` (in Build, clicking a mark adds the matching `TAKE_DOWN` or
  `TAKE_PIECE`)
- Create: `game/view/mark_look.gd` (the orange spray-painted cross, dithered, lying on the ground or across a wall's
  face)
- Test: `game/tests/test_marks.gd`

- [ ] **Step 1: Write the failing tests.**
  - `test_plan_takedown_leaves_a_mark`.
  - `test_build_takedown_of_a_mark_makes_a_job`.
  - `test_mark_look_shows_for_every_mark`.
- [ ] **Step 2: Run, and see them FAIL.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the whole suite.** PASS.
- [ ] **Step 5: Look at it.** Take a picture of the cross on a crate and on a wall, in both views.
- [ ] **Step 6: Commit:** `"Take-down marks: an orange cross, and Build takes them down"`.

---

## Part F: finishing

### Task 15: Changelog, the whole suite, and seen working

**Files:**
- Modify: `game/CHANGELOG.md` (under `## 0.4.2 (not out yet)`, if not already added by each task)
- Modify: `docs/game-plan.md`, only if anything built differs from Part 1's new line

- [ ] **Step 1: Run the whole suite** on the branch merged with the latest `main`. Expected: `N passed, 0 failed`.
- [ ] **Step 2: Take pictures in the game** at 1090×617 and at 1600×900, with a `tools/try_out.gd` that isn't committed:
  - the tray in Plan and in Build;
  - the clipboard with six jobs and a countdown;
  - a character mid-swing on a wall;
  - top-down, still and mid-glide;
  - two friends from above, with "Jo's on it";
  - the orange cross.

  Put them in the shared notes folder.
- [ ] **Step 3: Have a fresh reviewer check the whole branch** against the spec and CLAUDE.md's checks.
- [ ] **Step 4: Fix what's real, and have the fixes checked.**
- [ ] **Step 5: Commit**, then merge into local `main` only after Steps 3 and 4. Don't push.
