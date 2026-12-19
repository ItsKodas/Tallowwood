# Car parks, step 3: many cars. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Any number of cars use the car parks at once. Each car books the stretch of lane ahead of it, so two cars never
meet head on or overlap. A car waits for people in its way, toots, creeps, and they step aside. A car stuck in a real
jam for 10 seconds quietly drives through, so a jam always clears. Drivers walk round parked cars, cars keep left until
just before their turn, and the ambulance stops clear of driveway mouths.

**Architecture:**
- `CarParkRoute` (step 2) gives each route its **moves**, the ranges of points booked whole, and the tiles under a car's
  body at each point. Its turn in keeps left and swings out only just before the turn.
- `Traffic` (host only) keeps `_claims` (which car holds which tile) and `_wanted` (tiles a waiting car needs next, in the
  order cars started waiting). A car holds the tiles under its body from where it is to a little past where it could
  stop, and drives only onto tiles it holds. A move is held all at once or not at all. A car refused a move waits its
  turn, and later cars keep off what it needs.
- The one-car lock of step 2 (`is_car_park_busy`) goes.
- Parked cars become a layer of `Obstacles` that's cheap to add to and take from, so drivers path round them.
- People: the host buckets everyone it knows about by tile once a step. A car looks only at the buckets on its way ahead.
- Nothing new is saved. The only new message is a sound event, `"toot"`, sent like `"bell"`.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-17-car-parks-design.md` (approved 17 December 2026), its step 3, "Many cars":
"Booking, several cars at once, people in the way, and the backstop", and the "Driving" section. The step 2 plan is
`docs/superpowers/plans/2026-12-17-car-parks-step-2-one-car.md`. Its final review and ledger are in the shared notes
folder, `car-parks-step-2-records/`.

**Plan checks (19 December 2026).** Three fresh reviewers checked the first draft: booking and geometry (with a Python
model of the claims on the real routes), multiplayer and engineering (with timings on the biggest land), and player,
balance and scope. Their reports are in `C:/Users/koda/AppData/Local/Temp/claude/s/466776878369/scratchpad/`
(`review-booking.md`, `review-multiplayer.md`, `review-player.md`; the model is in `review-booking/`). This version folds
in their fixes. The main ones: wrong-side stretches booked whole (a head-on deadlock otherwise), waiting turns for moves
(starvation otherwise), only the head of a jam counts as stuck, push until clear, people bucketed by tile, the door out
of the lane, and parked cars in a cheap layer. A fourth reviewer then checked the fixes, extending the model
(`review-fixes.md`, model in `review-fixes/`). It found three more, now fixed here: waiting turns that stopped cars
already on their way froze the car park for good in 23 of 24 model runs (now only cars that hold nothing wait for
turns: 0 freezes, 0 backstops); a push ended the moment it began; and a roadside car pulling in could wait forever on a
leaver that waited for it. A fifth check (`review-fixes-2.md`) confirmed the model's numbers under these rules and found
a timing race in that last fix, a test that couldn't pass, and a test that spaces-last broke; all fixed here.

**The owner decided (19 December 2026):**
- A car that can't get its turn in yet waits in the near lane, holding up the traffic behind it.
- A car toots once when it starts creeping at someone in its way.

**What step 2 left for this step** (its hand-over and final review):
- drivers walk through other parked cars (Task 3);
- cars swing wide against the arrows (Task 1);
- about 2 cars a minute while one moves at a time (Task 2);
- a car-park car drives through an ambulance stopped across the driveway mouth (Tasks 2 and 4);
- a blocked side step lets a car pass through a person, and the parked push has no `is_free` (Task 4);
- the traffic trim drops staff and rescue before shoppers (Task 5);
- a test layout with two crossings (Tasks 1 and 2).

**Where to work:**
- The worktree `D:/Projects/Plan Ahead/.claude/worktrees/car-parks-step-3-8a7310`, branch
  `claude/car-parks-step-3-8a7310`, from local `main` at 6c654b5. Never commit to `main`, merge or push.
- Paths below are relative to the worktree's `game/` folder.
- Tests: `RT=C:/Users/koda/AppData/Local/Temp/claude/s/466776878369/scratchpad/rt.sh`, run from `game/` as
  `bash $RT name... < /dev/null`. It runs `tests/test_<name>.gd` with its own APPDATA and prints the failures.
- The baseline on 6c654b5: `car_park_route car_park_cars car_park_view car_parks` gives 97 passed, 3 failed. The three
  are step 1's speed tests in `test_car_parks.gd`, which fail when the PC is busy (other sessions run Godot). Rerun a
  speed failure alone before blaming a change.
- Commit the `.gd.uid` file Godot makes beside each new script. Never commit `tests/test_window_kept.gd.uid` or
  `override.cfg`.
- Other sessions change `view/hands.gd`, `view/build_mode.gd`, `view/main.gd`, the build tray, `sim/homestead.gd` (moves)
  and the traffic car looks. Keep to car-park and traffic driving code. Expect merge conflicts in `sim/traffic.gd` and
  `CHANGELOG.md`.

## Global Constraints

- **The host decides everything.** Claims, wants, people checks and the backstop run only in the host's `Traffic`.
  Nothing new is saved. A land with no car park plays exactly as before: every existing traffic, parking, rescue, staff,
  orders, bbq and car-park test passes, except the step 2 tests of the one-car lock and the busy count, which this plan
  replaces.
- **Old saves** load and play as before. `state.in_spaces` is unchanged.
- **Who uses car spaces** is unchanged: cars and utes on the near lane that came for goods, rest or food, or were rung.
- **Tiles that can be claimed** are the strip and the land, `y >= -2`. Road tiles (`y <= -3`) are never claimed: the
  road's own rules (`_room_ahead`, `_road_clear_at`) keep cars apart there, as in step 2. On a 6-wide crossing the in and
  out halves never share a tile, so the opening itself never conflicts; leavers give way to cars on the road by
  `_road_clear_at`, not by claims. Don't add overlap to "fix" that.
- **Speed.** `traffic.step` runs once per rendered frame on the host (60 Hz, or more: no fps cap is set). Everything
  new is incremental or bucketed, never "every car against every person" or "rebuild every step". Speed tests time
  `traffic.step(1.0 / 60.0)` and budget the **increase** over the same land with no car-park cars. Anti-goal: "It slows
  the game down on a big land with a big car park, or with ten players."
- **Numbers (my call, tune in pictures):**
  - `Traffic.CLAIM_MARGIN := 1.0` tiles: a car holds its way at least this far past where it could stop.
  - `Traffic.CLAIMS_FROM := 12.0` tiles: how far before its turn a booked car on the road starts claiming its turn off
    the road. Just over the braking distance from cruise (8.5² / 6.4 = 11.3).
  - `Traffic.SEES_AHEAD := 1.0` tiles: how far past its stopping point a car looks for people.
  - `Traffic.CREEPS_AFTER := 3.0` s and `Traffic.CREEP := 0.5` tiles/s: waiting for people, then creeping.
  - `Traffic.CLEAR_FOR := 0.5` s: nobody in its look-ahead this long and a creeping car is back to normal.
  - `Traffic.BACKSTOP := 10.0` s (spec: "about 10 seconds").
  - `Traffic.PUSHES_MOST := 12.0` tiles: the furthest a push goes.
  - `Traffic.STUCK_RESET := 0.5` tiles: moving this far since it began counting resets a car's `stuck`.
  - `CarParkRoute.SETTLES := Traffic.LENGTHS.ute`: how far past the end of a join its move runs.
  - `CarParkRoute.PAD := 0.1` tiles: how much bigger than the body the claimed tiles are, all round.
- **Words.** No new words in the game. The morning card's "N drove on while a car was coming or going in the car park."
  line goes, with the count behind it, since nothing can raise it now.
- **Look and sound.** Pixel text, One Dusk look, nothing new on screen. The one new sound is the existing `"toot"`.

## Review Focus

1. **Claims that outlive their car.** A car leaves `vehicles` (`gone`, `clear()` at the day's end, the x cull),
   parks, rejoins the road, or is a rung visitor who parks and leaves in one step. Expected: it holds no tile and wants
   none afterwards. Pinned in Task 2 (`test_claims_go_with_the_car`).
2. **A queue at an opening:** several booked cars waiting on the road for their turn in while leavers stream out.
   Expected: it clears without the backstop. Pinned in Task 2 (`test_a_busy_opening_clears`).
3. **The car park changing under moving cars.** Driveway under any moving car's route stays refused (`cells_in_use`);
   claims follow the route the car already has; a new space is used by the next customer. Pinned in Task 2
   (`test_a_new_space_while_cars_move`).
4. **Ten players and many drivers about a busy car park.** Cars wait, toot, creep, push through when they must, and the
   host stays fast. Pinned in Task 4 (`test_a_crowd_in_the_car_park`, `test_people_checks_are_quick`).
5. **Joining partway through with several cars moving, or one waiting on the road at its turn.** Every moving car
   shows where the host has it, with no jump. Pinned in Task 5.

---

### Task 1: Routes keep left, and say what's booked whole

**Files:**
- Modify: `rules/car_park_route.gd`.
- Test: `tests/test_car_park_route.gd`.

**Interfaces:**
- **Consumes:** step 2's `CarParkRoute`, and its tests' layouts (`sample`, `roomy`, the broken lane, the biggest).
- **Produces:**
  - `static func body_cells(at: Vector2, facing: float, kind: String, pad := PAD) -> Array[Vector2i]`: every tile the
    rectangle `Traffic.LENGTHS[kind] + 2 * pad` long and `2 * Traffic.HALF_WIDE + 2 * pad` wide, centred on `at` along
    `facing`, overlaps by more than `NUDGE`. Exact: test each tile of its bounding box against the rectangle by separating
    axes. Sorted by `y`, then `x`.
  - `way_in` and `way_out` results gain:
    - `cells: Array`: for each point `i`, the sorted union of `body_cells` (ute, `PAD`) at point `i` and at the pose
      halfway to point `i + 1` (so a corner sweeping between points on a tight arc is covered), keeping only tiles with
      `y >= -2`. Worked out once per route and kept in the route cache, like the points. `way_out(..., kind)` returns
      the same ute cells for every kind.
    - `moves: PackedInt32Array`: pairs `[from, to]` of point indices, both included, sorted, not overlapping. Each pair
      is booked whole.
  - **The moves:**
    - Every arc and S-bend piece, from its first point to its last, carried on to the last point within `SETTLES`
      tiles (route distance) after it.
    - A way in: `[0, k]`, `k` the first point where all four of a ute's corners have `y >= 0` (off the road and the
      strip).
    - A way in's last move runs to its last point, and starts no later than the last point before the car's body first
      has a tile on the far half of the lane it turns from (the half the other direction keeps to). So every stretch on
      the wrong side, the fallback far-line leg included, is inside one move, and the car waits for it on its own half
      or on the crossing.
    - A way out's first move starts at 0 and covers `backs`.
    - Pairs that touch or overlap are merged.
  - **Keeping left (spec: "Cars keep left"; anti-goal "The arrows say one thing and the cars do another").** For a turn
    in along the lane (`_ending`, which today moves the whole last leg to the far line at `3 * D / 4`), each candidate
    is tried two ways, in this order, everywhere candidates are listed (`_build_in`, `_in_fits`, `tries()`):
    1. the last leg stays on its own keep-left line, then S-bends onto the far line over `maxf(3.0, 2.0 * offset)` tiles
       (`offset` the distance between the lines), ending exactly where the turn in starts (`ending[0]`). It's only
       tried when the leg has room for the S-bend plus a `TIGHTEST` corner after the join before it (the room rule of
       F2 in the step 2 plan, `_drive_off`);
    2. step 2's way: the whole last leg on the far line.
    - The first that fits is used. `_in_fits` gives the same answer as `_build_in`: the S-bend start replaces
      `target.dot(d)` in the radius sums (`_build_in`'s `ends` for `_radii`, `_in_fits` around line 892). Put that sum in
      one function both call (the step 2 deferred minor "fast-path radius formulas duplicated").
    - The spaces used must not drop: roomy 23/23, sample 19/23, broken 10/23, sideways 22/22, biggest 342/342. The
      routing speed test (70 ms) still passes. If either fails, stop and report.
  - The lane's middle, for tests and for "the far half": the middle of the narrowest cross-section the route's run lies
    in (`line_of`'s cross-section, without the keep-left offset), never a crossing column's whole length.

- [ ] **Step 1: Write the failing tests** in `tests/test_car_park_route.gd`.
  - Add `two_ways()`: `roomy()` plus driveway x 36..41, y -2..15 (a second 6-wide crossing down to the lane's east end).
    Print how many of its spaces are routable; every space of `roomy()` must still be routable on it, or widen the join
    and say so.
  - `wrong_side(lanes, route, i) -> bool`: point `i` is on a lane run (not a crossing), facing within 0.1 rad of a way
    along the lane, and its offset from the lane's middle along `keep_left(that way)` is below -0.25.
  - `test_every_wrong_side_stretch_is_booked_whole`: on `roomy()` and `two_ways()`, for every routable space's way in,
    every `wrong_side` point is inside a move, and that move's first point has no body tile on the far half of the lane.
    It fails today (there are no moves). Also print the longest wrong-side stretch, before and after (about 8.9 before).
  - `test_cars_keep_left_where_there_is_room`: on `roomy()`, the spaces (10,16), (12,16) and (34,6) use the S-bend: their
    wrong-side stretch is at most 7.0 tiles. Print which spaces fall back to the far-line leg (the reviewers' model:
    (26,6), (28,6), (30,6), (32,6), (14,16), (16,16), (18,16)).
  - `test_moves_cover_every_join`: for every routable space of `roomy()`, both ways: `moves` sorted and not overlapping;
    every point where the facing changes by more than 0.001 rad from the point before is inside a move; the way in's
    `[0, k]` is covered and its last move ends at its last point; the way out's first move starts at 0 and covers
    `backs`.
  - `test_body_cells_are_exact`: a car at (10.5, 10.5) facing 0 with `pad` 0 gives exactly x 9..11, y 9..11; a ute at
    (10.5, 10.5) facing 0.3, `pad` 0, gives exactly the 13 tiles it overlaps, including (8, 9) and (12, 11).
  - `test_route_cells_cover_the_body_between_points`: for every point of every route of `roomy()`, 50 random points
    inside the ute body at 0, 0.25, 0.5, 0.75 and 1 of the way to the next point (interpolated as `_put_on_route` does)
    all fall in `cells[i]` or `cells[i + 1]`.
  - Keep every step 2 test passing unchanged, except where a test pins the old far-line leg (say which, and why).
- [ ] **Step 2: Run them.** `bash $RT car_park_route < /dev/null`. Expected: the new tests fail.
- [ ] **Step 3: Write it** in `rules/car_park_route.gd`.
- [ ] **Step 4: Run** `bash $RT car_park_route car_parks car_park_cars < /dev/null`. Expected: all pass.
- [ ] **Step 5: Commit:** "Car parks: cars keep left until just before their turn; routes say what's booked whole".

### Task 2: Booking, waiting turns, and many cars at once

**Files:**
- Modify: `sim/traffic.gd`; `view/panels/morning_card.gd` (the busy line goes); `sim/homestead.gd` (the two
  `car_park_busy` defaults, lines 226 and 287, go: nothing reads the key, and saved days that have it still load);
  `rules/car_park_route.gd` (only to hand out `cells` and `moves` without copying them, see "Not copied").
- Test: `tests/test_car_park_cars.gd`, `tests/test_morning_card.gd` (its busy-line case and the height check that uses
  it, lines 29-41, go or change to another line).

**Interfaces:**
- **Consumes:** Task 1's `cells` and `moves`.
- **Produces:**
  - `var _claims := {}`: `{Vector2i: {id: int count}}`, the tiles held and by whom, with how many of the car's points
    hold each. Never keeps an empty inner dictionary. `func claims() -> Dictionary` returns it, for tests.
  - `var _wanted := {}`: `{Vector2i: [tier, n, id]}`, the waiting car that wants each tile first. `func wanted()`
    for tests.
  - New vehicle keys while a car has a route (booked on the road, `TURNING_IN`, `BACKING_OUT`): `cells`, `moves`,
    `held_from: int`, `held_to: int` (`-1`: none), and while it waits for a move `ticket: Array` (`[tier, n]`).
  - `stopped_for: String`, set every step on a car with a route: `""` when it isn't held back, else `"claim"`,
    `"strip"`, `"person"` (Task 4) or `"road"` (waiting at its hold point for a gap). `blocked_by: int`, the id of the
    car holding the tile it was refused, or failing that the car wanting it (0 if none). It keeps its value while the
    version gate skips a retry. A car waiting in its space for its way out also keeps a `blocked_by`, as a guard.
  - `func _hold(vehicle, seconds) -> void`: let go behind, then claim forward. Once a step for each car with a route,
    in `vehicles` order, before it moves.
  - `func _let_go(vehicle) -> void`: drop all its claims and wants and the keys above.
  - `var pushed_through := 0`: Task 4 counts backstops here.
  - `is_car_park_busy()` goes. `cells_in_use()` is worked out once per step and kept: for a moving car, its route from
    `held_from` on; for a booked car on the road, its whole route.
- **Rules.**
  - **Setting up.** `_book` sets `cells`, `moves`, `held_from = 0`, `held_to = -1` from the way in. `_start_out` sets
    them from the way out, then claims. A booked car still `DRIVING` has no `at`: it holds from point 0.
  - **Holding.** A car holds every tile of `cells[i]` for `held_from <= i <= held_to`.
    - `held_from` is the point at or just behind `at` (`along.bsearch(at, false) - 1`, clamped). Points behind it are let
      go of.
    - It claims forward point by point while `along[held_to] < at + speed² / (2 * BRAKES) + CLAIM_MARGIN` and points are
      left. Reaching the first point of a move, it claims the whole move or nothing.
    - A point (or move) can be claimed when none of its tiles is held by another car or is under a strip vehicle (see
      below). Wants don't stop a car that already holds tiles: only claims do.
    - **Speed.** Its target speed is at most `sqrt(2 * BRAKES * maxf(along[held_to] - at, 0.0))` while `held_to` isn't
      the last point, and `at` is clamped to `along[held_to]` (Task 4's push excepted).
    - A move that was refused is tried again only when `_claims`, `_wanted`, the strip tiles or the `LaneMap` changed
      since (one version number, bumped by all four), so a car waiting for 60 tiles doesn't test them every frame. That includes
      `_start_out` for a car waiting in its space.
  - **Waiting turns (they only hold back cars that hold nothing).** A car refused a move takes a ticket, if it has
    none: `[0, n]` for a booked car on the road (the near lane has priority), `[1, n]` for a car already on its way,
    `[2, n]` for a car in its space wanting out (a driver waiting in their space holds nobody up), `n` counting up. It
    marks the move's tiles in `_wanted` where its ticket is earlier than the one there. A car that **holds nothing**
    (a booked car on the road claiming its first move, a car in a space starting out) can't claim a tile wanted by an
    earlier ticket. A car that holds tiles ignores wants. When a car gets its move, or lets go, its wants and ticket go.
    - Why it can't freeze: cars holding nothing can't be waited on through claims; among themselves, wants follow
      ticket order, which can't loop; cars holding tiles never wait on wants. The fix check's model, with these rules:
      0 freezes, 0 backstops and 0 cycles in 24 continuous runs, the busy opening clear by about 59 s, and the longest
      wait on the road 12.6 s there (it was 34 s with cars in spaces first).
  - **Not copied.** `way_in` and `way_out` deep-copy the route dictionary today. `cells` and `moves` come from the cache
    as shared, read-only arrays (a separate call, or left out of the copy), so a waiting car doesn't copy 150 arrays a
    frame.
  - **Moves and the far half.** The far-half rule of Task 1 applies to every way in, westbound included: a westbound
    car touches the far half as it leaves the crossing, so its last move starts on the crossing. That's what removes
    the head-on cycles; don't shorten it.
  - **The turn off the road.** A booked car still `DRIVING` holds nothing until `x - spot <= CLAIMS_FROM`. From there it
    tries each step to claim its first move. Until it holds it, `_drive_to_turn` also limits its speed to
    `sqrt(2 * BRAKES * maxf(x - spot, 0.0))`, so it stops at its turn, on the road (owner: it waits there), and the road
    holds the traffic behind it. It becomes `TURNING_IN` only when it holds it (not just when `x <= spot`).
  - **Leaving a space.** `_start_out` succeeds when the way out exists and its first move can be claimed whole.
    Otherwise the car keeps `wants_out`, takes a ticket and tries again. A car in a space holds nothing.
  - **Rejoining.** `_rejoin` calls `_let_go`.
  - **Parking.** `_park` calls `_let_go` first, then sends the `in_space` change, then `_send_in`. (A rung visitor with
    no seat leaves inside `_send_in`, and `_start_out` claims its way out there.)
  - **Leaving `vehicles`.** `_let_go` runs for every car the filter in `step` drops, and `clear()` empties `_claims`,
    `_wanted` and the kept `cells_in_use`.
  - **Booking a space.** `_space_for` loses the lock: no `is_car_park_busy`, no "anyone waiting to leave", no
    `even_if_busy`. `_no_place` always counts `today.no_space`.
  - **Strip vehicles.** While any car has a route, the tiles under every vehicle that `is_on_strip` (an axis-aligned
    rectangle at its x, y, `LENGTHS[kind]` by `2 * HALF_WIDE`, rows -2 and -1 only) can't be claimed. A car refused for
    one has `stopped_for = "strip"`.
  - **A car pulling in that can't stop in time goes first.** For claims, the row -2/-1 tiles a `PULLING_IN` car will
    still sweep on its way to its spot count as under it as soon as it couldn't stop before them
    (`x - speed² / (4 * BRAKES)` is past their east edge minus `GAP`, for a car heading west). So a leaver about to
    claim its strip tiles waits a moment (`"strip"`) instead of backing into a car that can't stop.
  - **The other way round.** In `_room_ahead`, a car `PULLING_IN` or `LEAVING` counts as in its way any car
    `is_in_car_park` holding a tile in rows -2/-1 that the mover's own body will sweep on its way. While that is the
    nearest limit in `_room_ahead` (at any speed: a car closing on its stop never reaches exactly 0), it keeps
    `waits_for`, that car's id, and clears it otherwise.
  - **No waiting on each other at the road.** In `_road_clear_at`, a car `BACKING_OUT` doesn't count a car whose
    `waits_for` is its own id, when that car's nearer end is at least `GAP` from the leaver's furthest point on the road
    (the way out's points with `y < -2`). (A roadside spot can be 2 tiles from a crossing, so a car pulling in to it
    crosses the exit half while a leaver waits there for the road. Without this, each waits for the other for good: the
    fix check, C-C. The two rules together also close the race where a fast pull-in car stops inside the leaver's
    turn: review-fixes-2 I-1.)
  - **Stopped traffic lets a car out.** In `_road_clear_at`, when `vehicle` is `BACKING_OUT`, a near-lane `DRIVING` car
    with `speed < 0.1` whose nearer end is past the leaver's turn
    (`other.x - LENGTHS[other.kind] / 2 > x + CarParkRoute.TURNS + LENGTHS[vehicle.kind] / 2 + GAP`) doesn't count.
    Roadside cars pulling out are unchanged.
  - **Cars behind see a leaver going.** In `_room_ahead`, a `BACKING_OUT` car with `goes` counts as in the near lane for
    cars behind it.

- [ ] **Step 1: Write the failing tests** in `tests/test_car_park_cars.gd`.
  - Helpers:
    - `two_ways()` as in Task 1.
    - `busy_car_park()`: `two_ways()` or `roomy()` (a parameter), with the crate holding 2000 wood and `strip_full()`
      (step 2's helper), so customers can only use spaces.
    - `customers(many, every, seconds)`: adds a near car wanting wood every `every` seconds, `many` times, while driving
      `seconds` in all, running `check` (a Callable) every step; returns the cars.
    - `quiet_car()`: `add(true, "car")` with `wants = []`, `rests = false`, `hungry = []` set, so it only drives by.
    - `bodies_touch(a, b) -> bool`: the two bodies (`LENGTHS`, `2 * HALF_WIDE`, centred on x, y, along `facing`, or along
      x with no `facing`), each shrunk by 0.02, overlap (separating axes).
    - `invariants(t)`: every step, (1) no tile in `claims()` has two ids, unless one of them is pushing (Task 4); (2) no
      two vehicles with any body tile at `y >= -2` have `bodies_touch`, unless one is pushing; (3) no car with a route has
      been stopped (`speed == 0`) for 0.2 s or more with `stopped_for == "claim"` and `at` strictly inside a move (after
      its first point, before its last).
  - Replace step 2's lock tests (`test_only_one_car_moves_in_the_car_park`,
    `test_a_car_leaving_waits_while_another_moves_in`, `test_leavers_go_first`,
    `test_turned_away_while_a_car_moves_isnt_nowhere_to_park`, `test_the_busy_count_keeps_with_the_day`,
    `test_a_hungry_driver_turned_away_while_a_car_moves`) with:
    - `test_two_cars_park_at_once`: two customers 4 s apart on `busy_car_park()`. At some step both are moving in the car
      park, and both are `IN_SPACE` within 60 s.
    - `test_many_cars_never_touch` (on `roomy` and on `two_ways`): `customers(24, 3.0, 420.0)` with `invariants`, and a
      `quiet_car()` every 6 s for the first 300 s. Also assert that some car moves in the car park in every 30 s window
      while any car is in it (a frozen car park otherwise passes the invariants). Every customer booked a `lot` or was counted in
      `today.no_space` (with drivers waiting in their spaces last, the odd one finds the car park full); at least 4 cars were moving in the car parks at
      once at some step (assert, and print the most); at the end every car has gone, `in_spaces`, `claims()` and
      `wanted()` are empty, and `pushed_through == 0`. On `two_ways`, some ways in start on each crossing.
    - The same on the biggest car park, with 40 customers: `invariants` hold and every car leaves (junctions with
      through traffic, reviewer finding I2).
    - `test_the_car_park_takes_many_cars_a_minute`: `busy_car_park(two_ways)`, `customers(30, 2.0, 60.0)`: at least 12
      are in spaces by 60 s (step 2 managed about 2; the model gives about 17). Print the count, and the same on
      `roomy` (the model gives about 12).
    - `test_cars_coming_the_other_way_both_turn_in`: two cars heading opposite ways along `roomy()`'s lane, each turning
      into a space on the other's side, timed to arrive together: both park, with `invariants` and
      `pushed_through == 0`.
    - `test_a_car_waits_at_its_turn_for_the_way_in`: a fake claim (`claims()[cell] = {999: 1}`) on one tile of a booked
      car's first move, and a `quiet_car()` 8 tiles behind it. The booked car stops with `x >= spot - 0.05`, still
      `DRIVING`, and the car behind never comes within `LENGTHS.car + 0.5` of it. Drop the claim after 5 s: it turns in,
      and the car behind drives on.
    - `test_a_leaver_waits_its_turn`: a parked car whose driver is back, and a fake claim on one tile of its first move.
      It stays `IN_SPACE` with `wants_out` and a ticket, and its move's tiles are in `wanted()`. A car already driving
      through those tiles carries on (wants don't stop it). Drop the claim: it backs out within 1 s.
    - `test_a_waiting_car_on_the_road_goes_before_a_leaver`: a booked car refused its first move on the road and a car in
      its space refused the same tiles; when the tiles come free, the car on the road turns in first.
    - `test_stopped_traffic_lets_a_car_out`: a car at its hold point, and a `quiet_car()` held still (`speed 0`,
      `cruise 0`) 10 tiles behind where it joins: it goes, and never `bodies_touch`es it. Held 3 tiles behind: it waits.
      The same held car beside a roadside car pulling out (`parked_on_roadside`, driver back): that car waits, as before.
    - `test_strip_cars_and_car_park_cars_keep_apart`: a roadside **car** (not a ute) pulling in to the spot nearest the
      crossing on its west side (next to the kept-clear columns, 2 tiles from the driveway) while a car backs out of the
      car park towards its hold point. Sweep the roadside car's start over 20 offsets 0.25 s apart: in every one,
      `invariants` hold, no two bodies touch on the road either, and both have finished (one parked, one back on the
      road) within 30 s.
    - `test_claims_go_with_the_car`: after each of these, the car's id is in no `claims()` or `wanted()` entry and no inner
      dictionary is empty: (a) a car parks; (b) a car rejoins the road; (c) a rung visitor with no seat parks and backs
      out in one step (only its way out is held, right after); (d) `end_day()` with three cars moving.
    - `test_a_busy_opening_clears`: on `busy_car_park(roomy)`, three parked cars at (26,6), (28,6) and (30,6) whose drivers
      come back in the same step, four customers 1.5 s apart, and a `quiet_car()` every 5 s for the first 20 s. Within
      90 s every customer is in a space and every leaver has gone, `pushed_through == 0`, `invariants` throughout. (The
      reviewers' model deadlocked this 20 times in 20 without the wrong-side moves, and backstopped it without waiting
      turns.)
    - `test_a_new_space_while_cars_move`: while two cars move, place a new car space (and its driveway) beside the lane
      away from their routes. They carry on along their routes; the next customer may take the new space; `invariants`
      throughout.
    - `test_booking_is_quick`: the biggest car park, 20 customers moving at once with their drivers walking, and the
      same land with no car-park cars (customers on the roadside instead): the average of 300 `traffic.step(1.0 / 60.0)`
      is at most 1.5 ms more with the car-park cars. Print both.
  - Keep every other step 2 test passing. Where one assumed only one car moves (`one_turning_in`, `stuck_leaving`),
    change its setup, not what it checks, and say which.
- [ ] **Step 2: Run them.** `bash $RT car_park_cars < /dev/null`. Expected: the new tests fail.
- [ ] **Step 3: Write it.**
- [ ] **Step 4: Run**
  `bash $RT car_park_cars car_park_route car_park_view morning_card traffic parking rescue staff orders bbq car_parks < /dev/null`.
  Expected: all pass.
- [ ] **Step 5: Commit:** "Car parks: cars book the lane ahead and take turns, and many use the car parks at once".

### Task 3: Walkers go round parked cars

**Files:**
- Modify: `rules/obstacles.gd` (a car layer), `sim/homestead.gd` (`in_the_way`, `change`), `sim/walking.gd`
  (`_bodies_near`), `sim/crowd.gd` (`_boxes_of`), `sim/traffic.gd` (`_look_again`, `_head_back`, `_eat_by_car`, `_book`'s
  door), `sim/staff.gd` (`_walk`).
- Test: `tests/test_car_park_cars.gd`, `tests/test_crowd.gd`.

**Rules (spec: "Parked cars are in the way of walkers").**
- **A car layer in `Obstacles`:** `func park(id: int, box: Box) -> void` and `func unpark(id: int) -> void`, with
  `car_boxes: {id: Box}`, `car_covered: {cell: count}`, `car_shut: {edge: count}` (from the same `_keeps_out_of`, so the
  same cache), and a tile index `{cell: [ids]}` of the cells each box's `around(1)` touches.
  - `is_taken` and `is_open` also look at the car layer. `_sizes()` adds a car-layer version, so the explored memo
    forgets when cars come and go.
  - `Walking._bodies_near` adds car boxes only from the tile index round the spot (not every box), as `[box, 0.0]`.
- **`Homestead`:** `in_the_way()` builds the layer from `state.in_spaces` when it builds the obstacles. On an `"in_space"`
  change it calls `park` or `unpark` (or, for space 0, `unpark` on all) on the cached obstacles, if built: no rebuild.
  - The box for a space: `Box.of(Plot.middle_of(builds[space]), Vector2(Traffic.LENGTHS[car.kind], 2 * Traffic.HALF_WIDE),
    Vector2(-Plot.side_way("front", builds[space].turn)).angle())`, where `Highway.show_parked` draws it. Skip an entry
    whose space build is gone.
- **`Crowd._boxes_of`** turns a box by the vehicle's `facing` when it has one (today they're all along x), and leaves
  out cars in spaces (the car layer covers them), so `_is_clear` doesn't loop over every parked car.
- **Staff re-check their way.** `Staff._walk` checks `in_the_way().is_open_any(here, way[0])` as `Traffic._walk` does,
  and finds a new way to the same goal when it's shut (`_go_to`), so a car parking across a stocker's way is walked
  round.
- **`_look_again`** first looks for a new way to the same goal (`way[-1]`) for any `doing`, as it already does for
  `"in"`, and only heads back when there's none. So a car parking across a walker's path doesn't send them home.
- **The door moves to the mouth of the space**, so a driver at their door isn't in passing cars' way: `door = parked +
  front * (depth / 2 + 0.3) + keep_left(front) * 0.4`. (On `sample()` a bottom-row door is at y 15.7, 0.42 from a
  passing car's body on its keep-left line; at 0.6 it was inside it.) Its tile is still a lane tile, and never covered by
  its own car's box.
- **Drivers stand at the door point itself.** A way back to the car (`_head_back`, `_eat_by_car`) ends with a last step
  from the door tile's middle to the door point, so someone eating by their car for 30-45 s stands 0.45 from passing
  cars, not 0.25. (Every lane is two-way and 6 to 8 wide until step 5; one-way lanes are step 5's to check.)

- [ ] **Step 1: Write the failing tests.**
  - `test_drivers_walk_round_parked_cars`: on `busy_car_park(roomy)`, every top-row space but (26, 6) in `in_spaces`;
    a car parks in a bottom-row space. Every step until its driver reaches the crate, their `at` is at least
    `Walking.ELBOW - 0.01` from every parked car's box.
  - `test_a_car_parking_across_a_walker_doesnt_send_them_home`: a hungry driver walking to a counter, with their way
    across an empty space; a car parks in it. They still reach the queue (`doing` `to_queue` or `queued`).
  - `test_the_way_opens_when_a_car_leaves`: `in_the_way()` is the same object before and after a car parks and leaves
    (no rebuild), `is_taken` is true under the car while it's there and false after.
  - `test_parked_cars_are_cheap_for_walkers`: the biggest car park full: `Walking.is_free` takes at most twice as long as
    with it empty (best of 3, 1000 calls); one `park` plus `unpark` takes under 0.5 ms.
  - `test_staff_walk_round_a_car_that_parks_on_their_way`: a stocker carrying across an empty space when a car parks in
    it: they never come within `Walking.ELBOW - 0.01` of its box, and they get there.
  - `test_walkers_see_a_turned_car_turned` (test_crowd): `Crowd._boxes_of([{x: 30, y: 12, kind: "car", facing: PI / 2}])`
    gives a box 3.0 long along y.
  - `test_a_driver_at_their_door_is_clear_of_passing_cars`: every space of `roomy()`, and of the same layout with the lane
    7 and 8 wide: the door is a lane tile, at least `Walking.ELBOW` outside the ute body of every point of every other space's way in and out that runs along the lane
    (not turning into or out of a space beside it).
- [ ] **Step 2: Run them.** Expected: they fail.
- [ ] **Step 3: Write it.**
- [ ] **Step 4: Run** `bash $RT car_park_cars traffic staff crowd orders rescue < /dev/null`. Expected: all pass.
- [ ] **Step 5: Commit:** "Car parks: drivers and staff walk round parked cars, and get out at the mouth of the space".

### Task 4: People in the way, the toot, and the backstop

**Files:**
- Modify: `sim/traffic.gd`, `sim/walking.gd` (`round_vehicles`), `sim/rescue.gd` (`_stops_by`),
  `view/land_sounds.gd` (the `"toot"` news).
- Test: `tests/test_car_park_cars.gd`, `tests/test_rescue.gd`, `tests/test_traffic.gd` (`round_vehicles`).

**Interfaces:**
- **Consumes:** Task 2's claims, `stopped_for`, `blocked_by`; Task 3's door.
- **Produces:**
  - `func _people_by_tile() -> Dictionary`: once per step, `{Vector2i: [[key, at], ...]}` of everyone the host knows
    about: players (`people_here()` with `spot_of()`), shoppers (`id`, not `gone`), staff walkers, and the rescue crew
    (`call.crew[].at`). Only built while some car-park car is moving.
  - The change `{"do": "toot", "id": int, "at": Vector2}`: an event like `"bell"`, not applied to the state.
- **Rules.**
  - **People in the way (spec: "A car waits for someone standing in its way; after a few seconds it creeps forward and
    they step aside").**
    - A moving car-park car (doing 4 or 6) looks at the tiles of `cells[i]` for its points from `at` to
      `at + speed² / (2 * BRAKES) + SEES_AHEAD`. For each person in those buckets (not its own driver, key == its id):
      they're in the way when they're inside the body at that point (not padded), lengthened by `Walking.ELBOW` at the
      end it's travelling towards only. Then it brakes to stop at the last point before them, `stopped_for = "person"`.
    - After `CREEPS_AFTER` s stopped for people, it sends the toot (once per wait, at its middle), and creeps at `CREEP`
      until its unpadded body would come within `Walking.ELBOW` of the person, then waits there. It's back to normal
      once nobody has been in its look-ahead for `CLEAR_FOR`.
    - Booked cars on the road don't look: the road's rules apply there.
    - Stopping for a person mid-move is safe: the car still holds the whole move.
  - **Standing people step aside.** When a car starts creeping, each shopper in its way who is standing (empty `way`,
    not seated, not in a queue, not at a grill) gets a one-tile `way` to the nearest walkable tile next to them (the
    8 neighbours, then the ring beyond) that `is_open_any` from theirs and isn't in the `cells` of the car's route from
    `at` to the end of its current move (or `at + 4` tiles, whichever is further). Tiles off the lanes come first, then
    the nearest, then `Plot.SIDES` order. The crowd
    code walks them there; nothing touches `aside`. Players are moved on their own PCs by `round_vehicles`, as now.
    Staff walkers aren't moved (they work at posts); the car creeps and, if it must, pushes through.
  - **`Walking.round_vehicles` (step 2 deferred):** when the side it would step to isn't free, try the other side, then
    stay put; and the stopped-car push (`fast <= 0`) only moves someone to a spot that `is_free`.
  - **The toot (owner).** `land_sounds.gd` plays `"toot"` at `news.at` on a `"toot"` change, as for `"bell"`, so every
    PC hears it.
  - **Who counts as stuck (the backstop's clock).** Each step, a car with a route:
    - counts `stuck` when `stopped_for` is `"person"`, at any speed up to `CREEP` (so creeping up to them counts);
    - counts when `stopped_for` is `"strip"` and `speed < 0.05` (not for a stopped ambulance: it always leaves);
    - when `stopped_for` is `"claim"`, counts only if following `blocked_by` from car to car comes back to itself (a
      real deadlock); a chain that ends at a moving car, a car waiting for the road, a person, or the strip doesn't
      count;
    - never counts while `stopped_for` is `"road"`, or in a space.
    - `stuck` resets when the car has moved `STUCK_RESET` tiles since it began counting, or has gone `CLEAR_FOR`
      without counting.
  - **The backstop (spec: "a car stuck for more than about 10 seconds quietly drives through whatever's in its way").**
    - At `BACKSTOP` it sets `pushes = true` and `pushed_through += 1`. A booked car on the road (only a strip stop can
      do this) becomes `TURNING_IN`, once `x <= spot`.
    - While pushing it drives at `IN_CAR_PARK`, its claims ignore other cars' claims, wants and strip vehicles (both
      holders are recorded), and it doesn't stop for people.
    - It stops pushing when no tile it holds (`held_from` to `held_to`) is also held by another car and nobody is in its
      body. After `PUSHES_MOST` tiles it stops only if its body is clear, and otherwise goes on to the end of its
      current move. At the end of its route it stops. Then `stuck` and `pushes` go. (Ending on "its body is clear" alone
      would end the push as it starts: a stuck car is stopped short of what it waits for.)
    - Cars waiting on it start their counts again.
  - **The ambulance (step 2 final review M-2).** `Rescue._stops_by` first looks for a spot whose ambulance body doesn't
    cover `Parking.driveway_ends(state)` (`Parking.covers`); only if there's none does it take any spot, as now.
- [ ] **Step 1: Write the failing tests.**
  - `test_a_car_waits_for_someone_standing_in_its_way`: `land.stand(SAM, ...)` on a lane tile on a booked car's way in.
    The car stops with its body at least `Walking.ELBOW` from SAM, a `"toot"` change goes out once after
    `CREEPS_AFTER`, then it moves at most `CREEP + 0.05`.
  - `test_someone_who_never_moves_is_driven_through`: SAM stays put (the host can't move a player). The car creeps up to
    SAM and waits; it's moving again by 11 s after it first stopped, has gone past SAM, parks, and `pushed_through == 1`.
  - `test_a_driver_standing_in_the_lane_steps_aside`: a shopper with an empty `way` standing on another car's way in.
    The car creeps, the shopper walks to a tile outside its way, and the car parks with `pushed_through == 0`.
  - `test_a_queue_behind_a_waiting_car_never_pushes`: a car stopped for SAM, and a second car behind it waiting on its
    claim. Only the front car ever pushes (`pushed_through == 1`), and the cars never `bodies_touch`. Also two leavers
    queued at one exit with a `quiet_car()` every 1.5 s for 20 s: `pushed_through == 0`.
  - `test_a_jam_always_clears`: two cars made to wait on each other: fake claims under each **other** car's id on each
    one's next tiles (so `blocked_by` makes a cycle), removed by the test as below. One pushes within 10.5 s of both stopping,
    ends clear of the other (no `bodies_touch`) with its push longer than 1 tile, and both reach their spaces. Remove
    each fake claim only once the pusher's `held_from` is past its tile (removing them as the push starts would end the
    push at once), and pick two cars whose routes don't share the fake tiles.
  - `test_a_car_waits_for_a_car_stopped_across_its_way`: a roadside car forced `PARKED` across the crossing (x 22,
    `Plot.LAYBY`). A car leaving the car park stops short of it, then pushes through after `BACKSTOP`. With an ambulance
    there instead, it waits and doesn't push.
  - `test_an_ambulance_stops_clear_of_a_driveway` (test_rescue): on `roomy()`, someone knocked down at x 23 on the road:
    the ambulance's spot doesn't cover `driveway_ends`. With the rest of the strip taken, it still comes and stops.
  - `test_a_blocked_side_step_tries_the_other_side` (test_traffic): a player beside a moving off-road box with a wall on
    the side it would step to ends up on the other side, never inside the box.
  - `test_a_crowd_in_the_car_park`: ten players (`arrive` each, then `stand`) about the lanes of `busy_car_park(roomy)`,
    and `customers(10, 3.0, 120.0)`: every car parks and leaves within 120 s. Print `pushed_through` and the toots.
  - `test_people_checks_are_quick`: the biggest car park, 20 cars moving, 300 shoppers walking, ten players: the average
    `traffic.step(1.0 / 60.0)` is at most 1.5 ms more than the same people with no car-park cars. Print both.
  - `test_a_dusk_with_a_counter_by_the_car_park`: `busy_car_park(roomy)` with an open counter beside the lane, the hour at
    18.5, five players' `more_hands`, real wants, for 240 s, with `invariants`. Every car leaves. Print, for the owner:
    stops for people per visit, toots, backstops, and the longest time a car waited on the road at its turn.
- [ ] **Step 2: Run them.** Expected: they fail.
- [ ] **Step 3: Write it.**
- [ ] **Step 4: Run** `bash $RT car_park_cars rescue traffic parking crowd < /dev/null`. Expected: all pass.
- [ ] **Step 5: Commit:** "Car parks: cars wait for people, toot, creep, and push through a real jam after ten seconds".

### Task 5: Many moving cars on every PC

**Files:**
- Modify: `net/session.gd` (`fitted_traffic`, only if its test fails), `view/highway.gd` (only if a test fails).
- Test: `tests/test_highway.gd` (it already preloads `test_car_park_cars.gd`), `tests/test_session.gd`,
  `tests/test_car_park_cars.gd`.

- [ ] **Step 1: Write the tests.**
  - `test_many_moving_cars_are_drawn_where_the_host_has_them` (test_highway, beside step 2's whole-visit test, same
    pattern): `customers(8, 2.0, 60.0)` on `busy_car_park(roomy)`. In states 4 to 6 every car's look stays within 0.6
    tiles of the host's place 0.12 s earlier, and no frame moves a look more than 0.35 tiles.
  - `test_a_car_waiting_at_its_turn_is_drawn_without_a_jump` (test_highway): a booked car held at its turn by a fake
    claim for 3 s, then turning in: no frame moves its look more than 0.35 tiles.
  - `test_a_joiner_sees_every_moving_car` (test_session, step 2's joiner pattern): three cars moving and two parked when
    the joiner arrives. Its Highway has all five, the moving ones within 0.6 tiles of the host after 0.5 s.
  - `test_many_moving_and_the_biggest_full_fit_the_message` (test_car_park_cars): `biggest_full()` with 30 of its cars
    moving instead of parked (doing 4, on their routes), 60 road vehicles and one shopper per car (with real `way` and
    `wait` fields): the packed traffic fits `most_bytes` without trimming. Print the bytes.
  - `test_the_trim_keeps_staff_and_the_crew` (test_session): a traffic message over the cap, with staff and rescue
    crew at the end of `people`: `fitted_traffic` drops shoppers, never staff or crew (step 2 deferred).
- [ ] **Step 2: Run** `bash $RT highway session car_park_cars car_park_view < /dev/null`. Fix what fails and say what.
- [ ] **Step 3: Commit:** "Car parks: many moving cars on every PC".

### Task 6: Pictures, the changelog, the whole suite

- [ ] **Step 1: A picture kit** in this session's scratchpad (copy `playw.sh` and `play_go.gd` from
  `C:/Users/koda/AppData/Local/Temp/claude/s/811211924648/scratchpad/prun/`).
  - `two_ways()` with the crate, sign and a counter by a lane, eight customers 2 s apart, near-lane traffic, and a
    friend stood in a lane.
  - Shots every 0.5 s: several cars turning in and backing out at once, a car waiting behind another, a car waiting at
    its turn on the road with traffic behind it, one waiting for the friend and creeping, a car keeping left then
    swinging into a space, drivers walking round parked cars, at camera turn 1 and at night.
  - Run with `--position 4640,90` and a temporary `override.cfg` (`[display] window/size/no_focus=true`), its own APPDATA
    and `Session.folder = "user://car_parks_3_tests/"`. Don't turn the camera with the player's camera code (it writes
    `view.cfg`). Close Godot by its process id. Never commit `override.cfg`.
  - Look at every shot: no cars overlapping or meeting head on, cars on their own side of the lane until just before
    a turn, no car through a person or a parked car, the swing into a space reads as "swinging in" rather than
    "swerving". Tune the numbers if not, and rerun Tasks 2 and 4's tests.
  - Measure the traffic message at the busiest moment and note the bytes for the owner.
- [ ] **Step 2: Add to `CHANGELOG.md`** under the version in progress: "Lots of cars can use your car parks at once now.
  Each books the lane ahead so nobody meets head on, takes its turn, waits for people in the way (with a toot), and keeps
  left until just before turning into a space. Drivers walk round parked cars, and the ambulance stops clear of
  driveways."
- [ ] **Step 3: Run the whole suite, alone:** from `game/`,
  `APPDATA=<scratchpad>/appdata-cp3 timeout 1800 godot_console --headless --path . --audio-driver Dummy -s tests/run.gd -- res://tests 1400 < /dev/null`.
  Expected: everything passes.
- [ ] **Step 4: Commit:** "Car parks step 3: changelog".
