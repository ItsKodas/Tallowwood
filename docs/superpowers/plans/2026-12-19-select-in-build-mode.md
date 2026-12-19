# Select in Build Mode Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** In build mode with nothing picked, click or box-drag to select; act on the selection with a card (Del: take down
or mark), or drag it to leave a *planned move* that anyone in Build can work at until it all jumps. Right drag and arrows
pan the camera, WASD walks. The Take down tool, Place/Take down switch, X and the Move tool go.

**Spec:** `docs/superpowers/specs/2026-12-19-select-in-build-mode-design.md` (owner approved 19 Dec 2026, reshaped the same
day after review: planned moves, friends help, Plan plans moves, only friends' marks count for moving, staff later).
Read it in full before any task. Code is Godot 4.8 GDScript in `game/`. Local main is 6c654b5.

**Architecture:**
- `rules/shifting.gd` (`class_name Shifting`, static only): every pure rule of a move. What a box or one thing moves,
  what rides along, how much work it is, whether it can go (on a hypothetical after-state), and the ordered list of
  existing change kinds that does it. Host and client use the same functions.
- Host (`sim/homestead.gd`, with the move code in a new `sim/shifts.gd`, `class_name Shifts`, owned by `Homestead` as
  `shifts`, holding a weak ref as `Carpentry` does): new saved state `moves`, change `"move_plan"`, requests
  `plan_move`, `work_move`, `call_off_move`, news `"moved"`.
- Client selection (`view/selection.gd` grows; `view/hands.gd` loses the Take down and Move tools): a selection is a
  *held* dictionary, from a box or one click. `Selection.to_clear` and a new `Selection.card` work on it.
- Jobs (`view/jobs.gd`, `view/builder.gd`): a new `Jobs.SHIFT` kind replaces the client's carry-it-there `Jobs.MOVE`.
- Look (`view/wishes.gd` or a new `view/move_looks.gd`): planned-move outlines for everyone.
- Screen: a selection card (`view/screen/selection_card.gd`) and a confirm panel (`view/panels/take_down_panel.gd`);
  `PlaceSwitch` goes; build mode gets camera keys and walking.

**Tech Stack:** Godot 4.8, GDScript, the project's own test runner.

## Global constraints

- Run tests from `game/`: `godot_console --headless --path . -s tests/run.gd` (full suite ~8 minutes, baseline 2061
  passed). One file: add `-- <path>` only if `tests/run.gd` supports it; otherwise read `tests/run.gd` for how to run a
  subset. After adding a file with a new `class_name` or a new test file, run `godot_console --headless --path . --import`
  first.
- TDD: write the failing test, see it fail, then the code. Commit after each task with a message like the repo's
  ("Build mode: ..."), ending with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Never touch the owner's files: tests use `user://test_view.cfg` (see `tests/build_main.gd`), never turn the camera in
  tests. Never use bare `git stash`. Don't push.
- All in-game words go through the existing pixel text (`Chunky`, `Brush`, `ChunkyButton`). No he/she/they in game text.
  Nothing overflows at 1090x617 at the smallest and largest UI size.
- Host-authoritative: the client's checks are a preview; the host re-checks everything with the same `Shifting` rules.
- Requests stay under the 2048-byte `request` limit (`net/messages.gd`): a box move sends the box, never a list of
  places. Add a pack-size test for the biggest request.
- Numbers, exactly: `Shifting.MOST := 400` things a move; `Shifting.MOST_EACH := 20` planned moves a person;
  work `maxi(2, ceili((pieces + sum of each build's Things.BUILDS[what].hits) / 3.0) + slots holding goods)` (riders
  included), split
  `pack := ceili(work / 2.0)`, `set_up := work - pack`; `Hands.DRAGS_FROM` (18 px) is the drag distance for left and
  right; the confirm panel asks above 10 take-down jobs (`Selection.ASKS_OVER := 10`).
- "Mine" for take-down: `by`/`built` is me or empty/missing. "Mine" for moving: the same, or marked by someone else
  (`marks[key].by != me`). Marks I made myself count for take-down (owner's 17 Dec ruling), never for moving.
- Words, exactly (constants where the task says):
  - Card buttons: `"Take down"`, `"Mark to come down"`, `"Clear marks"`, `"Call off the move"`; key cap `Del`.
  - Card names: one thing's name (`Things.BUILDS/PIECES[what].name`), `"Plan: %s"`, `"Roof"`, `"Tilled soil"` or the
    crop's `Things.ITEMS[what].name`, `"%s's move: %s"`; many: `"%d things"`.
  - Greyed reasons: `"Not yours: mark it in Plan first"`, `"Marked by %s: take it down in Build"`, `Hands.TOO_FAR_IN_BUILD`,
    `"Switch to Build to take this down"`.
  - Confirm: `"Take down %d things?"`, buttons `"Take down"` (Enter) and `"Keep them"` (Esc).
  - Move notes: `"Finish it first, or clear its plans"`, `"Not yours: someone else has to mark it"`,
    `"Already being moved"`, `"Move car parks one piece at a time"`, `"Too much to move at once: %d at most"`,
    `"That's as many moves as one person can plan"`, `"A string of lights is hung from something staying"`,
    `"The roof covers floor that's staying"`, `"A wall would be left without a floor"`, `"Move what's on it too"`,
    `"There's a path there"`, `"Something's changed. Try again"`, `"The move of %s is off: something in it went"`;
    otherwise the existing reasons (`Homestead.NOT_CLEAR`, `CLEAR_IT`, `SOMEONE_THERE`, `PLANNED`, `Farming.GROWING`,
    `Tops.*`, `Parking.*`, `TAKEN`, `SITTING`, `CARRIED`, `IM_THERE`).
  - Setting: row `"Camera keys"`, button words `"Arrows"` / `"WASD"`.

## Task 1: Shifting rules (pure)

**Files:** create `game/rules/shifting.gd`, `game/tests/test_shifting.gd`.

A move is `{"ids": [build id], "ats": [piece place], "off": Vector2i}` for a group, or `{"ids": [id], "ats": [],
"to": {cell, turn[, at, angle, on]}}` for one build placed by its ghost. Write, with tests for each:

- [ ] `static func for_box(state, box: Rect2i) -> Dictionary` → `{"ids", "ats"}`: `Selection.in_box`'s builds and
  pieces, keeping a wall only if a floor beside it is in the move and no floor on its other side stays (a neighbour's
  shared wall stays with the neighbour).
  Builds that ride (`Tops.rides`) are left out; they come with what they're on.
- [ ] `static func riders(state, move) -> Dictionary` → `{"ids": riders on moved tables (`Tops.riders_on`) and moved
  windows' ledges (`Tops.riders_at`), "roofs": [cell], "strings": [id], "marks": {key: by}}`. Roofs: every cell of
  `state.roofs` whose floor moves. Strings: every string whose hooks (post id or wall edge) are both in the move.
- [ ] `static func work(state, move) -> int` and `static func halves(work) -> Vector2i` (pack, set_up).
- [ ] `static func why_not_plan(state, me, move, busy_ids: Dictionary) -> String`: the move-level rules, in this order:
  empty → `Homestead.GONE`; size > MOST; any thing in a planned move (`busy_ids`) → already; any plan, planned thing or
  half-built thing in it (for a box the caller passes `Selection.in_box` plans/wants count too) → finish it; any car park
  build in a group of more than one → car parks; any thing not movable by me (rule above) → not yours.
- [ ] `static func why_not_land(state, me, move, spots: Array) -> String`: everything about where it lands and what's left.
  For a single build with `to`: return `Homestead.why_not_move(state, id, to, spots)`. For a group, build an after-state:
  a copy of `builds`, `floors`, `walls`, `plans`, `wanted`, `roofs`, `strings`, `soil`, `wild` (deep-copy only the
  dictionaries you change) with every moved piece and build (and its riders and roofs) taken off and put back at
  `+off` (`at` +off*2 for pieces and ledges, `cell` +off, `at` (Vector2) +off for free things, roof cells +off, string
  wall hooks +off*2). Then check, returning the first reason:
  - a destination piece place already holding a piece that isn't moving, or a plan, or a planned build, or another
    planned move's landing (`Shifting.landing(state, except_id)`, below) → `Homestead.NOT_CLEAR` / `Homestead.PLANNED`;
  - each moved floor: `Carpentry.why_not(after, what, at, spots)` (wild, planted soil, parking, campfire), plus a path
    (`Things.BUILDS[what].in == "Ground"` build on the cell) → path note;
  - each moved wall: `Carpentry.why_not(after, ...)` (floor beside, strings crossing, builds over it, someone there);
  - each moved build: `Homestead.why_not_there(after, build, spots, id)`;
  - each wall not moving: a floor beside it in `after` → else "wall left without a floor";
  - each build not moving and not riding that stood on a moved floor's old cell → "Move what's on it too";
  - each string with exactly one hook moving → strings note; each `Roofs.under` stretch partly moving → roof note;
  - everything inside `Plot.SIZE` (`Pieces.is_on_land`, `Plot.is_land`).
  `spots` only block solid things landing (moved walls that stop, moved builds), never floors or where things were.
  Tests: a 3x3 shed (floors, walls, door, shelves on the floor, a radio on a table, a roof, a string between two of its
  walls, marks by two people) nudged one tile each way succeeds; blocked by a tree, a friend's plan, planted soil, a
  path, a person (spots), a staying wall, a string to a post outside, a roof over a staying floor, a bed on a moved
  floor that isn't selected; a box over two rooms sharing a wall moves only one room's walls.
- [ ] `static func landing(state, except_id := 0) -> Dictionary` → `{"cells": {cell: id}, "edges": {edge: id}}` covered
  by every planned move's landing (floors' cells, builds' cells, walls' edges at `+off`), and `static func moving(state)`
  → `{"ids": {id: move id}, "ats": {at: move id}, "cells": {cell of a moving floor: move id}}`. Both cached on a marker
  that changes with `moves` (or simply recomputed; measure).
- [ ] `static func zone_note(state, move) -> String`: "Leaves %s" when moved storage would leave a named zone it's in.
- [ ] `static func changes(state, by: String, move) -> Array[Dictionary]`: the ordered changes. Every one carries
  `"moved": true`. Order: `unroof` the moving roof cells (with `at`, `by`, `"gives": {}`) → each moved piece
  `{"do":"piece","at": old,"piece": null}` → each moved piece at its new place (same dictionary) → each moved build and
  rider `{"do":"build","id","build": moved}` (riders via the same offset; for `to` moves use `Tops.carried` as
  `Homestead._move` does) → `roof` the new cells grouped by `(what, of, turn, by)` with `at` and `"gives": {}` → each
  moved string with new hooks → one `marks` change per marker, keys at their new places, `"on": true` → news
  `{"do": "moved", "by": by, "ids": [...], "ats": [old places], "off" or "to"}`. Test by applying the list to a copy
  with `Homestead.apply` and comparing with the expected land, and that everyone's goods and storage are unchanged.
- [ ] `static func is_mine(state, me, key, for_moving: bool) -> bool` (shared with Task 3).
- [ ] Commit.

## Task 2: Planned moves on the host

**Files:** create `game/sim/shifts.gd`; modify `game/sim/homestead.gd` (state field, `apply`, `_request`, load,
`change`), `game/rules/old_land.gd`, `game/view/land_sounds.gd`, `game/view/main.gd` (`_on_changed` for `moved`
flags), `game/net/...` only if welcome validation lists fields; tests `game/tests/test_shifts.gd`.

- [ ] State `moves: {id: {"by", "ids", "ats", "off" | "to", "pack", "set_up", "of": a short name for notes}}`, ids from
  `next_id`. Added to `Homestead.start`, the "older saves" field list, `OldLand.grow` (ats +by_half, `off` unchanged,
  `to` moved like a build), and `Shifts.drop_bad(state)` on load (drop moves whose things are gone or malformed).
- [ ] `apply`: `"move_plan"` `{id, move | null}` sets or erases `moves[id]`, bumping `next_id`. `"moved"` is news only.
- [ ] Requests (validated with `_are`): `plan_move` `{"box": Rect2i, "ids": Array, "pieces": int, "off": Vector2i}` (host
  recomputes `Shifting.for_box`; its build ids and piece count must match or "Something's changed") or `{"ids": Array, "ats": Array, "off"| "to"}` with
  at most one thing; checks `why_not_plan` (busy ids from all moves), `MOST_EACH`, and `why_not_land` with players'
  spots (preview-level); then `move_plan` change. `work_move` `{"id"}`: in reach (`BUILD_REACH + REACH_SLACK` of the bounding tiles of that end) of the
  end with work left (pack: where it is; set_up: where it's going; pack first only if the asker is in reach of both),
  `is_too_soon`, decrement, `"tap"`-like news `{"do":"move_tap","by","id","at"}` for the swing sound. When both reach 0:
  `why_not_plan` minus busy, then `why_not_land` with everyone standing (players, staff walkers, shoppers and drivers on
  foot — find where traffic and staff keep their spots) and in-use checks (`why_not_touch_seat`, `_is_in_use`); a prep
  table moved away stops its prep as the kitchen already does (`Kitchen` `MOVED_AWAY`); if fine, every change from `Shifting.changes`, `traffic.has_moved` and
  `staff.has_moved` for each moved build, then `move_plan` null; else return the reason (the job waits).
  `call_off_move` `{"id"}`: by the planner, or anyone with something of theirs in it, from anywhere; anyone else only
  in reach of either end (`TOO_FAR` otherwise).
- [ ] Holding its place: the host's `place`, `set_down`, `want`, piece plans (`Carpentry._plan_all`), `move` and other
  `plan_move`s refuse `Homestead.PLANNED` on a planned move's landing; `place`/`set_down`/`want` refuse "A move is
  planned here" on a moving floor's cell or onto a moving table; `take_down`, `take_piece`, `unroof` and `unhang`
  refuse "Call off the move first" for anything in a move. Overnight regrowth (`_grow_overnight`) skips landing cells.
- [ ] When anything in a move is gone anyway (in `change()`, after a `build` null or `piece` null that isn't `moved`), the
  move goes with a `move_plan` null and news `{"do": "move_off", "of": name}` → the client says the note.
- [ ] Listeners: `land_sounds` plays nothing for changes flagged `moved`, one `"finished"` sound at the move's middle on
  `moved` news, and the hammer tap on `move_tap`. `main._on_changed`
  skips floating goods and reach-for on `moved` roof changes, and batches `_houses.change()`/`_strings.walls_changed()`
  so a big move redraws once (e.g. mark dirty, redraw next frame).
- [ ] Tests: plan/work/finish a group move end to end on `Homestead` with two players (one at each end halves it);
  refusal reasons; a walker standing in it makes it wait; taking down a thing in it calls the move off; a joiner's
  welcome state has `moves`; an old save without `moves` loads; the biggest `plan_move` request packs under 2048 bytes.
- [ ] Commit.

## Task 3: The selection model

**Files:** modify `game/view/selection.gd`; tests in `game/tests/test_selection.gd` (new) and fix
`test_build_clicks.gd` uses as needed.

- [ ] A held selection: `{"box": Rect2i or Rect2i() for one thing, "plans", "wants", "builds", "pieces", "strings",
  "roofs" (one roof cell, standing for `Roofs.under`), "soil" (one cell), "moves" (one id)}`. `Selection.of_box(state,
  box)` (today's `in_box` plus the box), `Selection.of_one(kind, key)`, `Selection.still_there(state, held)` (drops gone
  things; empty → `{}`), `Selection.count(held)`.
- [ ] `to_clear(state, me, held, in_build)` takes a held selection. Unplan from/to: the box's, or the one plan's place.
  No-owner things count as mine. Strings/roofs: `"unhang"`/`"unroof"` asks when mine or no owner. Soil: a
  `CLEAR_SOIL` job in Build. Moves: `call_off_move`. Keep today's behaviour for boxes.
- [ ] `Selection.card(state, me, held, in_build, spot) -> {"name", "what" (for the picture) or "icon", "button",
  "greyed": reason or ""}` per the spec's card rules (friend's unmarked in Build, friends' marks, far roof or string
  using `Homestead.BUILD_REACH`, soil in Plan).
- [ ] `Selection.takes_down(out) -> int`: the TAKE_DOWN and TAKE_PIECE jobs, for the confirm.
- [ ] Commit.

## Task 4: Jobs for planned moves

**Files:** `game/view/jobs.gd`, `game/view/builder.gd`, `game/view/wishes.gd` (drop `show_moves`), `game/view/main.gd`
(drop the `Jobs.MOVE` ghost line and job-sheet branch), `game/view/screen/job_sheet.gd`; tests in `test_jobs.gd`,
`test_job_sheet.gd`, a builder test.

- [ ] Remove the client's `Jobs.MOVE` carry flow (builder `_keep_or_put_back` move parts, `carrying` handling, jobs
  `MOVE` branches, wishes move ghosts, the related tests 389-470 in `test_build_clicks.gd`). Leave the host's `move` and
  `carry` requests alone.
- [ ] `Jobs.SHIFT := "shift"`, place `{"move": id}`. `is_done`: the move's gone. Goals: in `BUILD_REACH` of the end with
  work left (pack end first). Work: one `work_move` request a swing at the usual pace. Job sheet line `"Move %s"`.
- [ ] Builder `heard`: a `move_plan` change by me in Build (and not null) puts the move on my jobs (clicking a
  move's outline in Build also adds it; selecting what's moving doesn't); a `moved` news drops
  every job whose place was in it (TAKE_DOWN/FINISH by build place of the moved ids, TAKE_PIECE/PIECE by old `at`).
- [ ] Pause while walking: `Builder.pause()` called each frame while my walking keys are held in Build: it `_stop()`s and
  skips work; the list carries on when it isn't called.
- [ ] Commit.

## Task 5: Selecting, Del and dragging in hands

**Files:** `game/view/hands.gd`, `game/view/main.gd` (Del/Esc/right-click routing), tests in `test_build_clicks.gd`,
`test_hanging.gd`, `test_build_mode.gd`.

- [ ] Remove the `TAKING_DOWN` mode, `start_taking_down`, `_step_taking_down`, `_take_down_area`, `_takes`, the Move
  tool step, `take_hold_at_pointer`, `SWITCH_TO_MOVE`. Keep the single-thing pick helpers (`wish_at_pointer`,
  `string_at_pointer`, `_house_under_pointer`, `_build_at_pointer`, `piece_at_pointer`, soil) and use them in a
  `_thing_at_pointer()` in the spec's order, returning `{kind, key}`; planned-move outlines first.
- [ ] Hover: light the thing, note its name; in Build plans/half-built say `ADD_JOB`; lift and parked reasons as today.
- [ ] Press/let-go state machine with `DRAGS_FROM`: click selects (and adds the job in Build); press outside the
  selection + drag → box (today's `_step_box`); press inside → move drag; click on nothing clears.
- [ ] Move drag: one build → `start_moving`-style ghost on the *left* button (R turns, Shift free), letting go sends
  `plan_move` with `to`; else tile marks following whole-tile `off` with `Shifting.why_not_plan` + `why_not_land`
  (no spots: people only hold a move up at the finish) cached per offset; letting go on off == 0 does nothing; letting go elsewhere sends `plan_move` (box
  form for a box selection) and clears the selection. In Plan the same (no job). Esc during the drag calls it off.
  Dragging a selection of one roof, string, soil or move says "Select what it's on to move it" / "Soil stays where it
  is". The note also shows `Shifting.zone_note`.
- [ ] `delete_selection()` works on the held selection (Task 3), including roofs, strings, soil and moves. `selection()`
  returns the held dictionary; `has_selection()` for main. In Build, if `Selection.takes_down(out) > ASKS_OVER`, emit
  `asks_to_take_down(count)` instead of acting, and `confirm_take_down()` acts.
- [ ] Tests (rewrite the broken ones, each failing first): click selects one thing of each kind; box; click on nothing
  clears; Del per kind in Plan and Build; friend's unmarked thing in Build does nothing; no-owner pile comes down; drag a
  shelf plans a move; drag a box shed plans a group move; drag in Plan plans without a job; Esc mid-drag; the strings
  take-down tests in `test_hanging.gd` select then Del.
- [ ] Commit.

## Task 6: Planned moves on screen

**Files:** new `game/view/move_looks.gd` (or in `wishes.gd`), `game/view/main.gd`, `game/view/hands.gd` (hit test);
tests.

- [ ] Everyone sees each planned move: the builds' ghosts (`BuildLook.mesh`, `Houses.plan_paint()` tinted with the
  planner's `Folks.colour_of`), the moved pieces' outlines at the new place (the same tile/edge marks hands uses), and a
  thin line from the old middle to the new. Redrawn on `move_plan`, `moved`, `build`, `piece` changes. On my jobs: the
  job diamond, as plans.
- [ ] Hands can point at an outline (its cells) to select the move.
- [ ] Commit.

## Task 7: Build mode, tray, camera and walking

**Files:** `game/view/build_mode.gd`, `game/view/screen/build_tray.gd`, delete `game/view/screen/place_switch.gd` (and
its `.uid`), `game/view/main.gd`, `game/view/folks.gd`, `game/view/view_settings.gd`, `game/view/around/esc_menu.gd`;
tests `test_build_mode.gd`, `test_build_tray.gd`, a settings test.

- [ ] Tools are `PLACE` (the select state) and `ROOF`. Remove `TAKE_DOWN`, `MOVE`, X. The tray keeps one tool button,
  Roof, which toggles; Esc with Roof picked puts it away before closing build mode.
- [ ] Right button: press starts a possible pan; moving past `DRAGS_FROM` pans (the ground point under the pointer stays
  under it: move `eye` by the difference of `ground_under` before and after); let go without dragging → today's
  right-click action (drop what's picked) — on release. Middle and wheel unchanged.
- [ ] Keys in build mode: camera pan from arrows (default) or WASD (setting); walking from the other set. Walking uses
  the existing `move_*` actions when WASD walks; when arrows walk, feed folks the arrow vector. `folks._walk` and the
  `main.gd:319` take-over check use `keys.are_free_but(build_mode)` while in build mode. In Build, while walking, call
  `worker.pause()` every frame.
- [ ] `ViewSettings.load_camera_keys / save_camera_keys` ("arrows"/"wasd", default arrows); Esc → Settings row
  "Camera keys" with a `ChunkyButton` that flips it; build mode reads it live.
- [ ] Commit.

## Task 8: Selection card and the confirm panel

**Files:** new `game/view/screen/selection_card.gd` (beside `HoldingCard`, same style), new
`game/view/panels/take_down_panel.gd` (like `SleepPanel`), `game/view/main.gd` (`_open`, `_place_panel` branch, Esc/Del/
Enter routing), tests.

- [ ] The card shows while something's selected and nothing's picked: picture (`BuildShot.of` or an `Icons` icon), name,
  one `ChunkyButton` with words and a `Del` key cap; greyed with tooltip when `card.greyed != ""`. Pressing it =
  `hands.delete_selection()`.
- [ ] The confirm panel: "Take down %d things?", Take down (Enter, or a fresh non-echo Del) and Keep them (Esc). Esc
  closes it and keeps the selection (route before the selection-clearing Esc branch). It closes if the selection
  changes. `_place_panel` gets its own branch (centred like `SleepPanel`, never the `panel.id` lookup).
- [ ] Tests at 1090x617, smallest and largest UI size: the card's longest name and button fit; the panel's flow.
- [ ] Commit.

## Task 9: Words and hints

- [ ] Esc menu `KEYS`: drop nothing outside build mode; add build-mode lines ("Del", "Take down or mark what's selected
  in build mode"), ("Right drag", "Look around in build mode. Arrows too"). Fix `Hands.DIG_IT_UP` ("press B, click it,
  then Del"), the take-down guide hint in `main.gd` (~1281), `_holding`, `_placing_keys` (single-build move: R Turn and
  Shift as today). `CHANGELOG.md` "Next version": replace the Place/Take down switch sentence and add the new lines.
- [ ] Full suite green. Commit.

## Self-review against the spec

Every spec bullet maps to a task above: select (5), card (8, 3), take down (3, 5, 8), planned moves (1, 2, 4, 5, 6),
camera and walking (7, 4), gone (5, 7, 9), multiplayer and saves (2).
