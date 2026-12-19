# Sleep Moves Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Lying down, getting into bed and getting up look like a person doing it, and nobody gets into bed through a wall.

**Architecture:** A new `Lying` (view/lying.gd) holds keyed poses that Person goes between with its own arm and leg
bending, like Moves does a swing. `ToBed.way_in()` picks the side of a bed to get in from. Folks walks there by Route and
syncs the swing into bed with how far the body has lain down. Nothing new goes over the network.

**Tech Stack:** Godot 4.8 GDScript; tests run with `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/<file>.gd`.

**Spec:** docs/superpowers/specs/2026-12-19-sleep-moves-design.md

## Global Constraints

- Ground: about 1.6 s down, 1.3 s up. Bed or swag: about 1.3 s once sitting, 1.1 s out.
- Side order: nearer free long side, the other long side, over the foot; with none free, the nearer long side.
- Knocked flat by a car keeps the old quick fall ("fall").
- No change to Messages, Homestead or saves.
- Pixel text only for any in-game words (none planned).

## Review Focus

- A friend joining while someone is asleep in a bed: seen lying in it at once, and gets out of a free side. Test in Task 3.
- A bed moved or a wall built beside it while someone sleeps: they get out of a side that's free now. Test in Task 3.
- Waking on the ground and pressing a move key at once: no sliding along while still getting up. Test in Task 3.
- Getting up off a bed keeps the body above the mattress the whole way (it sank through in the try). Test in Task 2.
- Camera turned while someone's asleep on the ground: they stay across the screen, without spinning on waking. Task 3.

---

### Task 1: Which side to get into bed from

**Files:**
- Modify: `game/view/to_bed.gd` (SITS_IN, FOOT, STANDS_OFF, `way_in`, `_way`)
- Test: `game/tests/test_bed_side.gd`

**Interfaces:**
- Produces: `static func way_in(build: Dictionary, from: Vector2, blocked: Obstacles) -> Dictionary` returning
  `{side: Vector2, edge: Vector2, stand: Vector2}`; side is a unit vector out from the bed's middle.

- [ ] **Step 1: Tests** (each for both "bed" and "swag", each turn 0 to 3; a bed at cell 21, 20 on floor; walls raised
  with `{"do": "piece"}` on the edges along a whole side):
  - `test_nearer_side_with_nothing_in_the_way`: from either side, `side` points to the side I'm on, at right angles to the
    feet (`Vector2.from_angle(Plot.angle_of(bed) + PI / 2)`), and `edge`/`stand` are `middle + side * 0.36 / 0.84` for a bed.
  - `test_wall_on_my_side`: wall along my side, `side` is the other long side.
  - `test_walls_both_sides`: `side` is the feet direction.
  - `test_corner`: wall along my side and across the head end: the other long side. Wall along my side and across the
    foot: the other long side.
  - `test_something_solid_beside_it`: a crate on the cell beside my side: the other side.
  - `test_walled_all_round`: walls on all four sides: the nearer long side.
  - `test_stand_is_free_and_clear`: for every case above but the last, `Walking.is_free(stand)` and
    `Edges.is_clear(stand, middle, blocked.edges)`.
- [ ] **Step 2:** Run, see the tests that reach `way_in` fail before it exists (it exists in the try: check them against it).
- [ ] **Step 3:** Commit.

### Task 2: The poses

**Files:**
- Create: `game/view/lying.gd`
- Modify: `game/view/person.gd` (`lie(high, is_quiet, how)`, `_lie_how`, `_lie_on`, UNBENT, `pose.back/toes/knees`)
- Test: `game/tests/test_lying.gd`

**Interfaces:**
- Produces: `Lying.pose(how: String, through: float, on: float, body: Dictionary) -> Dictionary`,
  `Lying.swung(through: float) -> float` (0 on the edge, 1 by `SWUNG_BY` 0.45), `Lying.takes(how, is_down) -> float`.
- Produces: `Person.lie(high: float, is_quiet := false, how := "ground")`, `how` one of "ground", "bed", "fall".

- [ ] **Step 1: Tests:**
  - `test_ground_down_and_up`: a Person stepped 0.05 s at a time after `lie(0.0)`: `lying()` reaches 1 by 1.7 s and not
    before 1.5 s; the body is never turned as one (`_body.rotation.x == 0`); the head ends below 0.4 m; hips pass below
    0.35 m before the head drops below 0.8 m (they sit before they lie). `lie(-1.0)` back to 0 in 1.2 to 1.4 s.
  - `test_bed_stays_on_the_mattress`: `lie(0.42, true, "bed")` to 1, then `lie(-1.0, true, "bed")`: every step the hips
    stay at or above 0.42 m until `lying()` is under 0.45.
  - `test_fall_is_the_old_quick_fall`: `lie(0.0, false, "fall")` lies flat in 0.45 s with `_body.rotation.x` near -PI/2.
  - `test_seen_already_lying`: `lie()` while not visible is at `lying() == 1` at once.
  - `test_poses_are_sound`: `Lying.pose` for each how, through 0 to 1 by 0.05: every number finite; through 0 of "ground"
    has drop 0 and lean 0.
- [ ] **Step 2:** Run, fix what fails. **Step 3:** Commit.

### Task 3: Folks, into and out of bed and off the ground

**Files:**
- Modify: `game/view/folks.gd` (`_into_bed(player, bed, is_in := false)`, `_out_of_bed`, `_bedtime`, `_lay`, `_lay_facing`,
  IN_BED, SITS_ON_EDGE, walking blocked while `_lay` has me)
- Test: `game/tests/test_sleep_moves.gd` (opens main with `tests/build_main.gd`)

**Interfaces:**
- Consumes: `ToBed.way_in`, `Lying.swung`, `Person.lie(..., how)`.

- [ ] **Step 1: Tests:**
  - `test_into_bed_round_the_wall`: bed with a wall along the side Sam stands on; ask to lie down; step main 0.05 s at a
    time: every step's drawn spot to the next is `Edges.is_clear`; Sam ends lying (`lying() == 1`) and the bed is in
    `folks.tucked_in()`; while sitting on the edge he was on the free side.
  - `test_out_of_the_free_side`: then `get_up`: he ends standing at the free side's `stand`, facing out.
  - `test_wall_built_while_asleep`: a wall raised along the side he got in from while asleep: he gets out the other side.
  - `test_friend_already_asleep`: Jo asleep in a bed before Sam first sees her: her Person is at `lying() == 1` on the first
    frame, and when she gets up she ends on a free side.
  - `test_ground_no_spin_and_no_sliding`: Sam lies down on the ground; his facing never jumps more than 0.5 rad a step;
    after `get_up` with a move key held, `folks.spot` doesn't move until `lying() == 0`, and his facing then is the one he
    lay with.
- [ ] **Step 2:** Run, fix what fails. **Step 3:** Commit.

### Task 4: See it and check everything

- [ ] Film ground, bed and swag by walls (all four turns, both walls, a corner) with tools/try_out.gd; look at every clip.
- [ ] The full suite in the background (about 20 minutes); car-park speed tests may be flaky under load.
- [ ] Fresh reviewers (Task 5 of the session plan); merge main in, merge back, clean up.
