# Car parks, step 2: one car at a time. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A near-lane car or ute that wants to stop can book a free car space. It turns in off the road, drives the lanes,
and parks nose first. The driver gets out, shops (or eats, or rests) and comes back. The car reverses out, waits for a gap
in the near lane, and drives off. One car moves in the car parks at a time. Every PC sees it, including anyone who joins
partway through.

**Architecture:**
- A new static rules class, `rules/car_park_route.gd` (`CarParkRoute`), turns the step 1 `LaneMap` into routes: points
  every 0.25 tiles, each with the way the car faces. There's one route in (from the road to the parked spot) and one out
  (reverse, then drive to the road).
- `Traffic` gets three new `doing` states for cars off the road. These cars follow their route in two dimensions; the
  road's one-dimensional code never touches them.
- Moving car-park cars go in the traffic message with one new field, the way they face.
- Cars parked in spaces leave that message and go in the state instead: `state.in_spaces`, changed by an `"in_space"`
  change. A full car park costs nothing ten times a second, and joiners get it in the welcome.
- `Highway` draws car-park cars with `SmoothWalk`, the smoothing people use. It keeps the bicycle steering for the road.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`.

**Spec:** `D:/Projects/Plan Ahead/docs/superpowers/specs/2026-12-17-car-parks-design.md` (approved 17 December 2026). This
plan covers its step 2, "One car at a time". Step 1 is in main (`rules/lane_map.gd`, `view/car_park_look.gd`). It was
reviewed once and its findings are folded in. A second, fresh check (17 December 2026) found Task 1's turn rules couldn't
fit a car on a 6-wide lane, plus a dozen smaller faults; Task 1 was rewritten and the rest fixed in place. Its report:
`C:/Users/koda/AppData/Local/Temp/claude/s/922185340167/scratchpad/plan-check-report.md`. A third check of the fixes
modelled Task 1 in Python and found four more rule changes (F1 to F4, now in Task 1) and ten smaller faults, all fixed in
place. Its report is `plan-check-2-report.md` in the same folder, and its working model is `check2/model.py`.

**Where to work:**
- The worktree `D:/Projects/Plan Ahead/.claude/worktrees/suno-game-music-b040b1`, branch `claude/car-parks-2-2f070e`, made
  from `main` at 4c4cbac. Never commit to `main`, merge or push.
- Paths below are relative to the worktree's `game/` folder.
- Tests: `RT = C:/Users/koda/AppData/Local/Temp/claude/s/922185340167/scratchpad/rt.sh`, run from `game/` as
  `bash $RT name... < /dev/null` (it runs `tests/test_<name>.gd` with its own APPDATA).
- Picture kits run from `S = C:/Users/koda/AppData/Local/Temp/claude/s/811211924648/scratchpad`.
- Commit the `.gd.uid` file Godot makes beside each new script (the repo tracks them). Never commit
  `tests/test_window_kept.gd.uid` or `override.cfg`.

## Global Constraints

- **The host decides everything.**
  - Requests go through `Session.ask` → `Homestead.request`; state goes through `change()` and the static
    `Homestead.apply`.
  - Cars and bookings are worked out only on the host, from `LaneMap.of(state)`. Whether a space can be used
    (`CarParkRoute.why_not`) is worked out on every PC from the builds alone, like the lane map, so the grey lines and
    the phone agree everywhere.
- **Nothing new is kept between sessions.**
  - `state.in_spaces` is emptied in `Homestead._init`, beside `visitors_on` (homestead.gd:159), and at `end_day`. It is
    written into the save with the rest of the state (as `visitors_on` is) and emptied on load.
  - `apply` uses `get_or_add("in_spaces", {})`.
  - Vehicles and shoppers stay unsaved, as now. Old saves load and play as before.
- **A land with no car park plays exactly as before.** Every existing traffic, parking, rescue, staff, orders and car-park
  test passes. The only exceptions are tests and fakes that hard-code the vehicle field count
  (`test_news_says_which_bay`, `tests/test_highway.gd:48`'s fake traffic, and `view/first_look.gd:142`'s), which move to
  10 fields.
- **Who uses car spaces:** only vehicles of kind `"car"` or `"ute"` that came for goods, rest or food, or were rung.
  - Never staff (`staff`), applicants (`applying`), the delivery truck (`order`), the ambulance, caravans or semis.
  - Only near-lane traffic in this step. The far lane comes in step 4.
- **One car at a time (owner, 17 December 2026).**
  - At most one car is *moving* in all car parks at once: booked (still on the road, or turning in), or backing out and
    driving to the road. Parked cars don't count. `is_car_park_busy()` is "any vehicle has `lot` and isn't `IN_SPACE`".
  - A car whose driver is back while another moves waits in its space, with `wants_out`.
  - While any car waits with `wants_out`, no new car books a space, so leavers go first.
- **Numbers (my call, tune in pictures):**
  - `CarParkRoute.STEP := 0.25` tiles between route points.
  - `CarParkRoute.TURNS := 2.5`: the largest corner radius.
  - `CarParkRoute.TIGHTEST := 1.2`: the smallest radius allowed.
  - `CarParkRoute.RUN_OUT := 8.0` tiles of near lane after the turn out.
  - `CarParkRoute.HOLDS_BACK := 0.2` tiles: how far short of `Plot.ROAD_EDGE` the waiting car's nose stays.
  - `Traffic.IN_CAR_PARK := 3.0` tiles/s.
  - `Traffic.BACKS := 1.2` tiles/s, reversing.
  - `Traffic.FURTHER_OK := 6.0` tiles: how much further a space may be to walk than the best roadside spot and still be
    chosen.
  - `Traffic.WAITS_TO_LEAVE := 30.0` s: how long a car waits for a way out before quietly leaving the land.
    (`Traffic.GIVES_UP` already exists, traffic.gd:113, as the queue's give-up lines.)
  - `CarParkRoute.STRAIGHT_IN := 1.5`, `CLEARS := 0.1` and `LEAD := 1.0`: see Task 1.
- **The wire contract.**
  - `Traffic.VEHICLE_FIELDS` becomes 10: `[id, kind, x, y, speed, way, doing, spot, bay, facing]`.
  - `facing` is the angle the nose points, as `Vector2.angle()` in tile x/y. It's 0 for road cars.
  - For a car-park car, `bay` carries the space's build id, so `bays_in_use` marks it with no change.
  - The `"traffic"` message's `most_bytes` goes from 4096 to 16384 (spec: "the cap is raised to fit the biggest car park
    plus the road").
  - **Its size is checked with `Messages.pack("traffic", body).size() <= Messages.KINDS.traffic.most_bytes`.**
    `Messages.fits` can't be used: it requires plain types (messages.gd:35, :59), and the traffic fields are packed float
    arrays, so it's always false. `is_too_big` subtracts `WELCOME_ROOM` and is for the welcome.
- **Words.** `Parking.PARKED_THERE` (`"Someone's parked there"`) is reused for a space in use and for driveway under a
  moving car's route. The one new warning is `CarParkRoute.NO_WAY_OUT`, `"No way out"`, which is in the spec's list of
  warnings; a space a car can't drive into reuses `LaneMap.NO_WAY_IN`.
- **Look.** Keep the One Dusk dithered look and pixel text. Nothing overflows at 1090×617.
- **Stuck at the road.** A car waiting at the road edge on a very busy road holds up every car park until a gap comes.
  That's accepted for this step; the backstop for stuck cars is step 3.

## Review Focus

1. **A car park changed while a car is in it.**
   - The car keeps its route.
   - The host refuses to take up the space, or driveway under a moving car's route.
   - If the way out is cut while a car is parked, it waits, then leaves quietly after `WAITS_TO_LEAVE`.
   - Pinned in Task 4.
2. **Joining, and packets out of order.** A parked car shows from the state. A moving one shows where the host has it. A
   late snapshot never brings a parked car back to life, and no car vanishes for more than a moment. Pinned in Task 5.
3. **The day's end, and loading.** The spaces are empty; no look stays behind. Pinned in Tasks 4 and 5.
4. **The road around a turning or leaving car.**
   - A booked car stays a road car until its turn starts, braking for it, so cars behind follow it as now.
   - Cars behind never overlap a turning car while any of it is still in the lane.
   - A roadside car never pulls out in front of a booked car still on the road.
   - A leaving car joins only when `_road_clear_at` says so.
   - Two roadside cars still never pull out together (the strip rules are unchanged).
   - Pinned in Tasks 2 and 3.
5. **Players in a car park.** They're pushed out of a parked car sideways, and a reversing car pushes from its back end.
   (Cars waiting for people is step 3.) Pinned in Task 6.

---

### Task 1: Routes from the road to a space and back

**Files:**
- Create: `rules/car_park_route.gd` (`class_name CarParkRoute`, static functions only).
- Test: `tests/test_car_park_route.gd`.

**Facts the rules rest on (checked in the plan check):**
- A lane cars use is 6, 7 or 8 wide (`LaneMap.TWO_WAY` 6 <= width < `TOO_WIDE` 9). A space is 2 wide and 4 deep. A ute is
  3.2 long and 1.5 wide (`Traffic.HALF_WIDE` 0.75).
- `LaneMap.spaces` is keyed by the space's **cell**, and the map holds no build ids. So every function below takes the
  space's cell. The host goes from a build id to it with `Vector2i(state.builds[id].cell)`. Working by cell also lets the
  placing preview (whose ghosts have no id) and every PC ask.
- `keep_left(way)` is `Vector2i(way.y, -way.x)`: going `-x` the car keeps to `+y`.
- A car turning on a circle sweeps its outer front corner `sqrt((r + 0.75)^2 + 1.6^2) - (r + 0.75)` (0.37 at r 2.5) past
  its outer side. So a turn into a space has to finish well before the mouth line, and a space hard against the end of a
  lane can't be driven into or backed out of at all. Such spaces are **not usable, and say why** (spec: "a space with a
  warning isn't used", and "nothing says why" is an anti-goal).

**Interfaces:**
- **Consumes:**
  - `LaneMap.of(state)` with `lanes`, `ways`, `drive`, `usable`, `openings`, `spaces`, `keep_left(way)`, `mouth_of(space)`;
  - `Plot.middle_of`, `Plot.area`, `Plot.side_way("front", turn)`, `Plot.SIDES`, `Plot.NEAR_LANE`, `Plot.ROAD_EDGE`;
  - `Traffic.LENGTHS`, `Traffic.HALF_WIDE`.
- **Produces:**
  - `const NO_WAY_OUT := "No way out"`: a spec warning ("No way out"), new to the game. `LaneMap.NO_WAY_IN` is reused for
    a space a car can't drive into.
  - `static func parked_at(map: LaneMap, cell: Vector2i) -> Dictionary`, giving `{position: Vector2, facing: float}`.
    - `position` is the middle of the space (`Plot.middle_of` of `{"what": Parking.SPACE, "cell": cell, "turn": t}`, with
      `t` the turn whose `Plot.side_way("front", t)` is `map.spaces[cell].faces`).
    - `facing` is `Vector2(-faces).angle()`: into the space.
  - `static func why_not(map: LaneMap, cell: Vector2i) -> String`: `""` when a car can drive in and back out. Otherwise
    the step 1 reason (`map.spaces[cell].why`) if there is one, else `LaneMap.NO_WAY_IN` or `NO_WAY_OUT`.
    - Cheap: the two searches run once per map, and each space's answer is kept, all cached on the map with
      `map.set_meta("car_park_routes", {...})` (`LaneMap` is RefCounted).
    - **The built map is pinned.** `LaneMap.preview` keeps the map with no ghosts and nothing moving in its own static
      slot (keyed, like `_kept`, on `is_same(builds)` and `layout()`), outside the 4-map LRU. So placing ghosts never
      evicts it, and its route cache survives a placing session.
    - **Placing previews don't run routes.** A preview map (ghosts, or a build being moved) gets `var base: LaneMap`, the
      pinned built map of the same state. `why_not` on a preview map gives the step 1 reason if there is one, else the
      base map's route reason for a space that's built there, else `""`. So built spaces keep their grey lines while
      someone places, and a ghost space shows step 1's reasons until it's placed. No route pass per ghost cell.
    - It must agree with the full routes: `why_not == ""` if and only if `way_in` and `way_out` both give routes whose
      body passes the corner test below. A test pins that on four layouts.
    - **How to make it cheap** (the literal way, building every route, is about 590 points a space and 1 to 3 s on the
      biggest car park):
      - the searches over int-indexed packed arrays with a bucket queue (steps only cost 10 or 15), not Dictionaries
        and a heap;
      - each line's cross-section worked out once per (cell, heading);
      - every space sits on whole cells, so each manoeuvre (turn in, straight in, back out, each corner and S-bend
        shape) sweeps the same cells relative to where it starts: work those out once per shape and check the 20 to 40
        cells per space;
      - straight legs checked with running counts of clear cells along each line.
      - If 70 ms (first 30 ms; raised after Task 1 measured 47 ms, the searches alone being ~13 ms) can't be met with exact agreement, stop and report the numbers (DONE_WITH_CONCERNS); don't weaken the
        agreement test.
  - Both route functions also return `along: PackedFloat32Array`, the distance in tiles from the first point to each
    point. Points aren't evenly spaced (each piece ends on its own end point), so cars move by distance (Task 2).
  - `static func is_routable(map: LaneMap, cell: Vector2i) -> bool`: `why_not(...) == ""`.
  - `static func unused_words(map: LaneMap) -> Array[String]`: as `LaneMap.unused_words()`, but
    counting `why_not` reasons (the same `LaneMap.UNUSED`/`UNUSED_ONE`/`MORE_UNUSED` words, with the reason lower-cased
    as step 1 does).
  - `static func way_in(map: LaneMap, cell: Vector2i) -> Dictionary`, giving
    `{points: PackedVector2Array, facings: PackedFloat32Array, starts: float}`, or `{}` when `why_not != ""`.
    - `points[0]` is `(starts, Plot.NEAR_LANE)` facing `-x` (`PI`), `LEAD` before the turn off the road begins. The last
      point is `parked_at.position`.
    - Built once per space and kept in the same cache.
  - `static func way_out(map: LaneMap, cell: Vector2i, kind: String) -> Dictionary`, giving
    `{points, facings, backs: int, holds: int}`, or `{}` when `why_not != ""`.
    - Points `0..backs` are driven in reverse.
    - `holds` is the last point where the nose, `point + Vector2.from_angle(facing) * LENGTHS[kind]/2`, still has
      `y >= Plot.ROAD_EDGE + HOLDS_BACK`.
    - The last point is `RUN_OUT` along the near lane past the turn, at `y == Plot.NEAR_LANE`, facing `-x`.
    - Also `joins: float`, the road x where the route reaches the near lane (where the car looks for a gap).
    - Built for a ute (the longest) and cached; `kind` only changes `holds`.
    - It's `{}` only when the way *out* fails, not whenever `why_not` isn't `""`: a parked car whose way *in* was cut can
      still leave.

**New numbers** (beside the Global Constraints ones): `STRAIGHT_IN := 1.5` (a turn into a space ends at least this far
before the mouth line), `CLEARS := 0.1` (reversing goes on until the nose is this far past the mouth line), `LEAD := 1.0`.

**The algorithm.** The signatures and tests don't decide everything; these rules do.

**A working model exists:** `C:/Users/koda/AppData/Local/Temp/claude/s/922185340167/scratchpad/check2/model.py`, a Python model of exactly these rules by the plan checker. Run with
`OPTS = {"share_turnin": 1, "skip_sbend": 1, "all_headings": 1}`, mode `"A"` and fallback on (see `check2/run4.py`), it
routes 23 of 23 spaces on `roomy()`, exactly the 4 end spaces fail on `sample()`, and 342 of 342 on the biggest car park.
Port its geometry (`build_in`, `build_out`, `corner_radii`, `route_space`, `body_fails`) rather than reinventing it; where
it and the text below differ, say so in your report. It's a reference for the geometry, not for speed.

Words used below, for one space: `c` its middle, `f` its `faces` (from the space towards the lane), `a` a way along the lane
(at right angles to `f`). The **mouth line** is `c + f * 2`. A point's **depth** is how far it is past the mouth line along
`f`. The lane's **depth in front**, `D`, is the number of lane cells straight out from the mouth along `f`, taking the
smaller of the two mouth cells and counting no more than 8.

1. **Searches over cells and headings.**
   - States are `(cell, heading)`. A step is to a neighbour in `map.ways[cell]`. It costs 10, plus 5 if it turns. A car
     never turns back on itself (no step that reverses the heading). Ties break in `Plot.SIDES` order, so every PC and
     every build order gives the same routes.
   - **In:** one Dijkstra from every usable opening cell (`Vector2i(x, -2)` for `x` in `[from, to)` of each opening with
     `why == ""`), heading `+y`.
   - **Out:** one Dijkstra *backwards* from the same opening cells, heading `-y` (out to the road), giving the cost to
     leave from every `(cell, heading)`.
   - These two searches are all the searching (the spec: "one search from each opening and one back from each way out").
   - The search *can* turn round with two quarter turns in a wide lane; the geometry then rejects routes that don't fit,
     which is harmless.
2. **How a car gets into a space**, by the heading it reaches a mouth cell with:
   - **Along the lane** (heading `a`), a *turn in*. The car's line in front of the space is at depth `3 * D / 4` (the far
     line: 4.5 on a 6-wide lane). From that line it turns with radius `r = min(TURNS, 3 * D / 4 - STRAIGHT_IN)` (at least
     `TIGHTEST`), so the turn ends `STRAIGHT_IN` or more before the mouth line, facing `-f` on the space's centre line.
     Then it drives straight in to `parked_at`. The leg before the turn runs on that far line (when the car's keep-left
     line is the near one, the join before it aims at the far line instead: the car swings wide).
   - **Straight at the space** (heading `-f`, e.g. the spaces opposite a crossing), a *straight in*. The car's line
     S-bends onto the space's centre line, and the S-bend ends `STRAIGHT_IN` before the mouth line.
   - **F1.** The turn in is a join on the leg before it. If the room across, from the previous leg's line to the
     space's centre line, is less than that corner's radius plus the turn in's, both radii become half that room (at
     least `TIGHTEST`). That makes a U-turn for a space beside a crossing, e.g. (26, 6) in `roomy()`, radius 1.25.
   - **F3.** Try every candidate in cost order until one fits: both turn-in headings and the straight in. Ties go in
     `Plot.SIDES` order. If none fits (see 6), the space is `NO_WAY_IN`.
   - **Swinging wide** runs the whole leg before a turn in on the far line, even when that's the other side's line. With
     one car moving at a time nobody meets it; step 3 (many cars) must revisit this (keep left, then S-bend just before
     the turn in).
3. **How a car gets out**, a *back out*:
   - Reverse straight along `f` until the nose is `CLEARS` past the mouth line.
   - Then reverse round a quarter circle so it ends facing `b`, one of the two ways along the lane, with radius `r`, trying
     `min(TURNS, the depth of b's keep-left line - LENGTHS.ute/2 - CLEARS)` first and then `TIGHTEST`. A reversing car
     swings its back towards `-b`, so `b` is the way it drives off.
   - Then forward, S-bending onto `b`'s keep-left line if it isn't on it.
   - **F2.** Leave that S-bend out when it plus a `TIGHTEST` corner won't fit before the next corner. The car stays on
     its own line (at most about 4 tiles) and the corner starts from there.
   - **F3.** Try both `b` and both reversing radii in order of out cost from the mouth cell the car ends beside, ties in
     `Plot.SIDES` order, until one fits. If none fits, the space is `NO_WAY_OUT`.
   - The facing never flips: while reversing it's the way of travel turned round. At `backs` it equals the forward heading.
4. **Lines for the rest of the route.**
   - Split the cell route into straight runs. A run of one or two cells at right angles between two runs with the same
     heading is dropped, and those two runs are joined by an S-bend (a lane meeting a crossing off-centre).
   - For each run with heading `d`, measure the cross-section across `d` (stepping `±keep_left(d)` while cells are in
     `map.ways`) at every cell of the run *carried on along `d` for as long as it stays in `map.ways`*, and keep the
     narrowest. That way a run lying inside a junction is measured on the lane it leads into, not across the junction.
   - The car's line runs along `d` through that cross-section's middle plus `keep_left(d) * width / 4`, except the leg
     into a space (step 2).
5. **Joins.**
   - **Corners** (legs at right angles): an arc of radius `min(TURNS, the room on each neighbouring leg)`, at least
     `TIGHTEST`. **F4:** a leg is halved only between two corners. A corner beside a turn in, an S-bend or the road's
     `LEAD` gets the rest of the leg (F1 covers the turn in itself).
   - **S-bends** (parallel legs offset sideways by `o`): two arcs over `max(3.0, 2 * o)` tiles along the way.
   - **The road.** In: the first leg is the near lane, heading `-x`, from `starts`. Out: after the crossing's line heading
     `-y` comes the near lane heading `-x`, for `RUN_OUT` after the turn. Both join the crossing as corners.
6. **What fits.** A route fits when, at every point, the four corners of a ute (`LENGTHS.ute` long, `2 * HALF_WIDE` wide,
   centred on the point, along its facing) are each in a `map.lanes` cell, a cell of the space itself, or have `y < -2`
   (the road). (A corner inside another space is in neither, so that's covered.) A join that won't fit its leg doesn't
   fit.
   `why_not` may use any cheaper check (e.g. the cells each manoeuvre sweeps, worked out once per `D`, `f` and `b`), as
   long as the agreement test passes.
7. **Points.** Each piece (straight, arc, S-bend arc) is sampled every `STEP` from its own start, plus its end point, with
   the facing at each. A piece's end point is left out when the next piece starts there, so there are no zero-length
   steps, and the reversing cusp is exactly one point, point `backs`. Arcs are sampled exactly, so the
   facing changes by at most `STEP / r` between points.

**Steps:**

- [ ] **Step 1: Write the failing tests** in `tests/test_car_park_route.gd`.
  - Copy `put`, `pave`, `fresh`, `sample` and `map()` from `tests/test_car_parks.gd` (lines 7-30 and 157-196).
  - Add `roomy(seed := -1, leave: Array = [])`: `sample(seed, leave)` plus driveway at x 6..9 and 36..39, y 10..15, so the lane carries on 4 tiles
    past each row of spaces. That's a car park built with room at the ends.
  - Add `body_fits(map, cell, route) -> bool`: the corner test of rule 6, for every point.
  - Tests:
    - `test_every_space_with_room_has_a_way_in_and_out`: with `roomy()`, all 23 spaces are `is_routable`, and `way_in`
      and `way_out(..., "ute")` are not `{}`.
    - `test_a_space_hard_against_a_lane_end_says_why`: with `sample()`, the spaces at x 10 and x 34 (both rows) have
      `why_not` of `LaneMap.NO_WAY_IN` or `NO_WAY_OUT`, and `unused_words` lists them.
    - `test_why_not_agrees_with_the_routes`: for every space of `sample()`, `roomy()`, the broken lane
      (`sample(-1, gap)` with the gap at x 18..19, y 10..15, as in `test_a_broken_lane_greys_what_it_cut_off`) and the
      biggest car park (the layout of `test_the_biggest_car_park_is_quick`): `why_not == ""` exactly when both routes exist
      and `body_fits` both.
    - `test_a_route_in_ends_nose_first_in_the_space` (`roomy()`, every space): the last point is within 0.01 of
      `parked_at.position`, and the last 4 facings are within 0.05 rad of `parked_at.facing`.
    - `test_a_car_body_stays_on_driveway_or_road_and_out_of_other_spaces` (`roomy()`, every space, both ways):
      `body_fits`.
    - `test_a_route_turns_smoothly`: neighbouring facings differ by at most `STEP / TIGHTEST + 0.01` rad, including
      across `backs`.
    - `test_cars_keep_left_on_the_crossing`: going in, on the crossing (`y` in -2..0), `x > 23`; going out (after
      `backs`), `x < 23`.
    - `test_reversing_out_then_driving_forward`:
      - for `i < backs`, travel `points[i+1] - points[i]` points against `Vector2.from_angle(facings[i])` (dot < -0.9);
      - after `backs` it points with it (dot > 0.9);
      - the last point has `y == Plot.NEAR_LANE` and facing `-x`;
      - `holds` is as defined, for a car and for a ute.
    - `test_no_route_without_a_crossing`: `sample(-1, [], true)` (no crossing on the strip) gives `{}` and a reason for
      every space.
    - `test_routes_are_the_same_whatever_the_build_order`: `roomy(3)` and `roomy(8)` give equal routes.
    - `test_a_placing_preview_keeps_the_built_reasons`: with `sample()`, `LaneMap.preview(state, [a ghost driveway
      tile beside the lane])` gives the same `why_not` as the built map for every built space (the end spaces stay
      refused), a ghost car space gets its step 1 reason only, and asking it doesn't evict or rebuild the built map's
      route cache (`LaneMap.of` is the same object, with its meta, afterwards).
    - `test_routing_the_biggest_car_park_is_quick`: on the biggest car park, `why_not` for every space takes under 70 ms
      (best of 3; each time build a fresh `LaneMap.make` map first, outside the timer, and time only the `why_not` pass), then `way_in` and `way_out` for the furthest space take under 30 ms more.
- [ ] **Step 2: Run them** (from `game/`): `bash $RT car_park_route < /dev/null`. Expected: they fail because
  `CarParkRoute` doesn't exist.
- [ ] **Step 3: Write `rules/car_park_route.gd`** as above.
- [ ] **Step 4: Run them again.** Expected: 12 passed. Also run `bash $RT car_parks < /dev/null`: step 1 is untouched.
- [ ] **Step 5: Commit:** "Car parks: routes from the road to a space and back".

### Task 2: A car books a space, turns in and parks

**Files:**
- Modify: `sim/traffic.gd`.
- Modify: `sim/homestead.gd` (`apply`, `_init`).
- Modify: `sim/rescue.gd` (`_is_clear`).
- Test: `tests/test_car_park_cars.gd` (new).

**Interfaces:**
- **Consumes:** Task 1.
- **Produces:**
  - **New states:** `Traffic.TURNING_IN := 4`, `IN_SPACE := 5` and `BACKING_OUT := 6`.
  - **New vehicle keys**, only on a booked car (still `DRIVING` on the road) or in these states:
    - `lot: int`, the space's build id, set when it books;
    - `route: PackedVector2Array` and `facings: PackedFloat32Array`, set when it books;
    - `door: Vector2`, set when it books;
    - `at: float`, how far along the route in **tiles** (compare with the route's `along`), from `TURNING_IN` on. "Before
      `backs`" means `at < along[backs]`, and likewise for `holds`;
    - `along: PackedFloat32Array`, set with the route;
    - `backs: int`, `holds: int` and `goes: bool`, while `BACKING_OUT`;
    - `facing: float`, from `TURNING_IN` on.
    - `x` and `y` are the car's real middle in tiles. `spot` is `way_in.starts`, the road x where the route begins.
  - **`static func is_on_strip(vehicle) -> bool`:** `doing` in `[PULLING_IN, PARKED, LEAVING]`.
  - **`static func is_in_car_park(vehicle) -> bool`:** `doing` in `[TURNING_IN, IN_SPACE, BACKING_OUT]`.
  - **`func is_car_park_busy() -> bool`:** any vehicle has `lot` and isn't `IN_SPACE` (booked on the road, turning in,
    or backing out).
  - **The change** `{"do": "in_space", "space": int, "car": Dictionary}`.
    - `car` is `{id, kind}` to fill the space, or `{}` to empty it.
    - `space == 0` with `{}` empties them all.
  - **`_door_of(vehicle)` stays static.** It returns `vehicle.door` when present.
    - A car-park car's door is `parked.position + front * (depth / 2 + 0.6) + keep_left(front) * 0.4`, where `depth` is
      the space's depth (4). So its `floor()` is in the lane, never in the space.
- **Where the roadside code changes.** Every place that takes "not DRIVING" to mean "parked on the strip" uses
  `is_on_strip`:
  - `_leaves_room`, `is_parked_in` and `_is_waiting`;
  - `_has_someone_in_it`'s callers.
  - Leave `Rescue._is_clear` alone: it already ignores cars away from the lay-by (rescue.gd:132-134).
  - `_can_pull_out` skips others where `is_in_car_park(other)`, except a `TURNING_IN` car still on the road
    (`y < Plot.ROAD_EDGE`) and a `BACKING_OUT` car from its look point on (`goes`, or `at >= along[holds] - 1.0`): both are on,
    or about to be on, the road and count as traffic. (`at >= along[holds] - 1.0`, as in Task 3.) A booked car still `DRIVING` already counts.
  - `_room_ahead` counts a car-park car only while any of it is in the lane: `other.y < Plot.ROAD_EDGE + LENGTHS/2`.
  - Check the rest with `grep -n "DRIVING\|PARKED\|LEAVING\|PULLING_IN" sim/*.gd rules/*.gd view/*.gd`. Everything that
    reads `spot` as a place on the strip needs `is_on_strip`.
- **`_drive`:** for states 4-6 it calls `_follow` (or does nothing for `IN_SPACE`) and returns before the
  `x += ...; y = across(...)` lines at the end.
- **Deciding early.** `_can_decide` also returns true while `vehicle.x < Plot.SIZE.x + DECIDES_BEFORE` when the vehicle
  may use spaces and any car space is `is_routable`, as it does for bays. Otherwise a car park upstream of the sign would
  never be used (cars decide within `READS_FROM` of the sign, after they've passed it).
- **Choosing a place.**
  - When the vehicle may use spaces, `not is_car_park_busy()` and no car has `wants_out`, `places_for` takes the free
    usable spaces: car-space builds (`state.builds[id].what == Parking.SPACE`) with `CarParkRoute.is_routable(map,
    Vector2i(build.cell))`, not in `state.in_spaces`, no vehicle's `lot`, and `vehicle.x - way_in.starts > maxf(12.0, BAY_ROLLS_ON +
    BAY_TURNS_IN)` (room to brake, as for bays).
  - It takes the one nearest `near` by straight-line distance from `parked_at.position`, then by id. That gives
    `{"space": id}`.
  - That entry goes first when its distance is at most the best roadside place's distance (`Vector2(spot, Plot.LAYBY)`
    to `near`) plus `FURTHER_OK`, or when there's no roadside place. Otherwise it goes last.
- **Booking.** `_pull_in` with a `"space"` entry (its own branch, before the `spot` merge):
  - it sets `lot`, `route`, `facings` and `door`, `spot = starts` and `bay = lot` (so `bays_in_use` shows the space
    taken on every PC from the moment it's booked), and **leaves the car `DRIVING`**, so the road code still drives it,
    cars behind follow it, and every PC steers it as a road car;
  - it merges the extras.
  - **In `_drive`'s `DRIVING` branch, a car with `lot` skips the whole `_think_about_*` chain.** Its `wants` stay set
    (traffic.gd:737, cleared only in `_send_in`), so without this it would decide again on the next tick, book a roadside
    spot while still holding `lot`, and block the car park for good.
- **Braking for the turn.** In `_drive`'s `DRIVING` branch, a car with `lot` brakes so it reaches `spot` at
  `IN_CAR_PARK`: its speed is at most `sqrt(IN_CAR_PARK^2 + 2*BRAKES*maxf(x - spot, 0))`, beside the `cruise` and
  `_room_ahead` limits. When `x <= spot` it becomes `TURNING_IN` with `at = 0` and `facing = PI`.
  - `_can_decide`'s "any car space is routable" is asked per vehicle per tick: keep the count on the map (with the route
    cache).
- **`_follow(vehicle, dt)`:**
  - **Target speed:**
    - turning in: `IN_CAR_PARK`, limited by `_room_ahead` while still on the road (`y < Plot.ROAD_EDGE`);
    - before `backs`: `BACKS`;
    - backing out, between `backs` and the road: `IN_CAR_PARK`;
    - past `holds`, heading `-x` on the road: `cruise`, limited by `_room_ahead` (Task 3);
    - near the last point of the way in, or near `holds` while the car mustn't go: braking to a stop,
      `sqrt(2*BRAKES*left)`, `left` in tiles.
  - Speed changes at `PICKS_UP` and `BRAKES*2`.
  - It advances `at` by `speed*dt` (tiles), and sets `x`, `y` and `facing` by interpolating the points and facings at
    that distance along `along`.
- **Parking.** At the last point of the way in:
  - `doing = IN_SPACE`, `speed = 0`, and the place and facing of the route's last point (which is `parked_at` of the map
    it booked on; the map may have changed since);
  - `change({"do": "in_space", "space": lot, "car": {"id": id, "kind": kind}})`;
  - then `_send_in(vehicle)`.

**Steps:**

- [ ] **Step 1: Write the failing tests** in `tests/test_car_park_cars.gd`.
  - Helpers:
    - `sample()`, `put`, `pave` and `fresh` as in Task 1;
    - `drive(seconds)` stepping `land.traffic.step(0.05)`;
    - `open_up(["wood"], {"wood": 10})` as in `test_traffic.gd:11`, but with the crate on free grass at (27, 2) and the
      sign at (28, 0) (signs must be within `Plot.BY_ROAD`; the crate is nearest the top row's east spaces). `test_traffic`'s
      own spots, (24, 3) and (20, 1), are on the crossing.
    - Use `roomy()` from Task 1 as the car park, so every space can be used. `open_up` calls `start()` and
      `clear_land()`, and `roomy()` calls `fresh()`: call `roomy()` first and put the crate and sign after it without
      wiping (split `open_up` into a wipe and a put-things part if needed).
  - Tests:
    - `test_a_car_parks_nose_first_in_a_space`:
      - `add(true, "car", ["wood"])`, then drive until `IN_SPACE` (within 40 s);
      - its place is within 0.05 of `parked_at`, and its facing within 0.05 rad;
      - `land.state.in_spaces[car.lot] == {"id": car.id, "kind": "car"}`.
    - `test_on_its_way_its_body_stays_on_driveway_or_road`: the corners check from Task 1, every 0.05 s while
      `TURNING_IN`.
    - `test_cars_behind_never_overlap_one_turning_in`:
      - a second near car (no wants) 6 tiles behind;
      - while the first's `y < Plot.ROAD_EDGE + LENGTHS.car/2`, the gap along x is at least `LENGTHS.car`.
    - `test_only_one_car_moves_in_the_car_park`: a second customer deciding while the first is `TURNING_IN` parks on the
      roadside (`PARKED`, no `lot`).
    - `test_a_far_space_loses_to_a_near_roadside_spot`: the sign by the road at x 70 and the crate there too; the car
      parks on the roadside.
    - `test_trucks_staff_and_caravans_never_use_spaces`: a caravan with wants, `send_truck`, and a staff car (set up as
      in `test_staff.gd`); none ever has `lot`.
    - `test_an_unused_space_is_never_chosen`: `roomy()` with the broken-lane gap at x 18..19, y 10..15, so the spaces
      at x < 19 can't be used (`roomy(-1, gap)`), and the crate at (12, 2) beside them; ten customers never book any of those spaces.
    - `test_a_car_park_upstream_of_the_sign_is_used`: the sign at (5, 0) and the crate at (27, 2); a customer books a
      space (it decided before reaching the crossing).
    - `test_a_booked_car_stays_a_road_car_until_its_turn`: after booking it's `DRIVING` with `lot` until `x <= spot`,
      reaches `spot` no faster than `IN_CAR_PARK + 0.3`, and never gets a roadside place (`doing` never `PULLING_IN`).
    - `test_no_one_pulls_out_in_front_of_a_booked_car`: a roadside car whose driver comes back while a booked car is on
      the road within `LOOKS_BACK` of it stays put until the booked car has turned off the road.
    - `test_the_roadside_is_unchanged_without_a_car_park`: 20 customers on a land with only roadside never make a
      car-park state, and two cars parked side by side never pull out at the same time (as `test_parking.gd` checks).
- [ ] **Step 2: Run them.** `bash $RT car_park_cars < /dev/null`. Expected: they fail; there's no `IN_SPACE`.
- [ ] **Step 3: Write it.**
- [ ] **Step 4: Run** `bash $RT car_park_cars car_park_route traffic parking rescue staff orders bbq car_parks < /dev/null`.
  Expected: all pass.
- [ ] **Step 5: Commit:** "Car parks: cars book a space, turn in and park nose first".

### Task 3: Getting out, coming back, reversing out and leaving

**Files:**
- Modify: `sim/traffic.gd`.
- Test: `tests/test_car_park_cars.gd`.

**Interfaces:**
- **Consumes:** Task 2, and Task 1's `way_out`.
- **Produces:**
  - **`func _leave(vehicle) -> void`:** the one way a visitor's car leaves.
    - A roadside car does what both sites do today: `doing = LEAVING`, `passes = true`.
    - A car-park car calls `_start_out`, or else sets `wants_out = true` and `passes = true`.
    - Both today's sites use it: the `"back"` arrival (traffic.gd:952-956), and the rung visitor with no seat
      (traffic.gd:865-869).
  - **`func _road_clear_at(vehicle, x: float) -> bool`:** the body of `_can_pull_out` with x as a parameter.
    `_can_pull_out(v)` becomes `_road_clear_at(v, v.x)`.
  - **`func _start_out(vehicle) -> bool`:**
    - when `not is_car_park_busy()` and `way_out` isn't `{}`, it sets the route, `backs`, `holds`, `at = 0`,
      `doing = BACKING_OUT` and erases `wants_out`;
    - then it sends `change({"do": "in_space", "space": lot, "car": {}})` and returns true;
    - otherwise it returns false.
- **Rules:**
  - **Waiting to leave.** An `IN_SPACE` car with `wants_out` tries `_start_out` every step. It counts its waiting time
    while `way_out` is `{}` (the way out was cut).
  - **Giving up.** After `WAITS_TO_LEAVE` s the car is removed from `vehicles`, and the space emptied by the change: it
    quietly drives off unseen. (On other PCs it vanishes from its space after the 3 s grace of Task 5. Step 3's backstop
    replaces this.)
  - **At the road.** The car looks once, a tile before `holds` (`at >= along[holds] - 1.0`): if `_road_clear_at(vehicle, joins)`
    (`way_out.joins`, the x where it really reaches the near lane, kept on the vehicle; not `spot`, which is the way in's
    start, several tiles up the road)
    it sets `goes = true` and drives on without stopping. Otherwise it brakes to a stop at `holds` and checks every step
    until the road is clear, then sets `goes`. (At `IN_CAR_PARK` it needs about 0.7 tiles to stop, so a look at `holds`
    itself would come too late.)
  - **At the last point:**
    - `doing = DRIVING`, `y = Plot.NEAR_LANE`, `way = -1`, `speed` kept;
    - erase `lot`, `route`, `facings`, `along`, `at`, `backs`, `holds`, `goes`, `joins`, `facing` and `door`;
    - `passes = true`.

**Steps:**

- [ ] **Step 1: Write the failing tests.**
  - `test_the_driver_gets_out_behind_the_car_and_comes_back`:
    - the shopper's first `at` equals `car.door`, and `Vector2i(car.door.floor())` is a lane cell (`map.lanes`);
    - the money goes up by 4 per item;
    - within 90 s, `vehicles`, `shoppers` and `land.state.in_spaces` are all empty.
  - `test_it_reverses_out_then_drives_forward`: as Task 1's test, on the live car.
  - `test_it_waits_for_a_gap_in_the_near_lane`:
    - when the car starts `BACKING_OUT`, add a near car at `spot + 10`, held still (`speed = 0`, `cruise = 0`);
    - for 5 s the leaving car's nose stays at `y >= Plot.ROAD_EDGE`;
    - then let the held car go (`cruise = Traffic.CRUISE`); the leaving car's nose stays at `y >= Plot.ROAD_EDGE` until
      that car has passed `joins`, and then it leaves.
  - `test_a_roadside_car_and_a_car_park_car_never_pull_out_together`: a roadside car parked just up the road from the
    crossing and a car-park car both get their drivers back in the same tick; they never both have `speed > 0` with their
    noses past the road edge within `LOOKS_BACK` of each other.
  - `test_a_car_leaving_waits_while_another_moves_in`: force a second car `TURNING_IN`; the first stays `IN_SPACE` with
    `wants_out`, and backs out after the other has parked.
  - `test_leavers_go_first`: while a car has `wants_out`, a new customer parks on the roadside.
  - `test_a_rung_visitor_with_no_seat_backs_out`:
    - `call_in` with no seat built;
    - the car parks in a space, then backs out;
    - `in_spaces` is empty afterwards and the car is never `LEAVING` off the strip.
  - `test_resting_and_hungry_visitors_use_spaces_too`:
    - with a rest area sign and good seats (from `test_traffic.gd`'s resting test), a resting car uses a space;
    - with an open counter, a hungry car does too;
    - both leave cleanly.
- [ ] **Step 2: Run them.** Expected: they fail.
- [ ] **Step 3: Write it.**
- [ ] **Step 4: Run** `bash $RT car_park_cars traffic parking rescue staff < /dev/null`. Expected: all pass.
- [ ] **Step 5: Commit:** "Car parks: drivers get out and come back, cars reverse out and leave".

### Task 4: Keeping it straight: taking things up, the day's end, the count

**Files:**
- Modify: `sim/homestead.gd` (`_move` and `_take_down`, around lines 1153 and 1214; `end_day`).
- Modify: `sim/traffic.gd` (`cells_in_use`).
- Modify: `rules/parking.gd` (a new `tonight`).
- Modify: `view/panels/phone/parking_app.gd` (:89 the count, :103 the unused list, :131 a space's reason).
- Modify: `view/car_park_look.gd:87` and `view/screen/map_view.gd:443` (grey lines for spaces cars can't use).
- Tests: `tests/test_car_park_cars.gd`, `tests/test_car_parks.gd`, `tests/test_phone_screens.gd`
  (`test_parking_app_lists_unused_spaces`, :357-373: the gap layout now also loses (34,6), (34,16) and (20,16), so its
  expected list changes; confirm the new list against `why_not`, don't just copy the output).

**Interfaces:**
- **Produces:**
  - **`func cells_in_use() -> Dictionary`:** `{Vector2i: true}` of every cell under the car's body (the floor cells of
    its four corners and its middle, as in Task 1's corner test) at every point of the route of every car that
    `is_car_park_busy` counts (booked, turning in or backing out). The body is 1.5 wide, so the middle's cell alone would
    let a friend take up driveway still under a wheel.
    - A driveway build on one of those cells can't be moved or taken up.
    - Nor can a car space that a vehicle has as `lot`, or that's in `state.in_spaces`.
    - Both are refused with `Parking.PARKED_THERE`.
  - **`static func tonight(state: Dictionary) -> int`:** `capacity(state)` plus the spaces in `LaneMap.of(state).spaces`
    that are `CarParkRoute.is_routable`.
    - The phone's "Parks %d tonight" uses it.
    - `capacity` itself is unchanged, so the placing count ("Parks 6 (was 10)") and its speed tests stay as they are.
  - **The day's end.** `end_day` sends `{"do": "in_space", "space": 0, "car": {}}` before `traffic.clear()`.
  - **Unused spaces say why everywhere (spec: "Unused spaces stay visible", "Pointing at one says why", the phone lists
    it).** Every view reader of a space's `why` goes through `CarParkRoute.why_not(map, cell)` instead: the grey dashed
    lines in `car_park_look.gd:87` and `map_view.gd:443`, the phone's list (`CarParkRoute.unused_words(map)` in place of
    `LaneMap.unused_words()`) and its per-space reason (:131). Check the rest with
    `grep -rn "\.why\b\|why_unused\|why_of\|unused_words\|usable_spaces" view rules sim`. That includes pointing at
    a space (`Hands.car_park_why`, hands.gd:1480-1483, which calls `LaneMap.why_of`) and the words under a ghost space
    while placing (`side_marks.gd:249`): both go through `why_not` for spaces, using the preview map and the ghost's cell.
    - On the biggest land this costs one `why_not` pass (under 70 ms, Task 1) each time the layout changes, and nothing
      while someone places (previews reuse the built map's reasons).

**Steps:**

- [ ] **Step 1: Write the failing tests.**
  - `test_a_space_in_use_cant_be_taken_up`:
    - while `IN_SPACE`, `take_down` and moving the space are refused with `"Someone's parked there"`;
    - after it leaves, taking it up works.
  - `test_driveway_under_a_moving_car_cant_be_taken_up`: the same for the driveway under the car's route while
    `TURNING_IN`.
  - `test_a_cut_way_out_waits_then_gives_up`:
    - a car `IN_SPACE`; take up the crossing at x 20..25, y -2..-1 (allowed, since nothing is moving);
    - the driver comes back; the car stays `IN_SPACE`;
    - after `WAITS_TO_LEAVE + 1` s it's gone, and `in_spaces` is empty.
  - `test_the_day_ends_with_the_spaces_empty`: a car in a space, then `end_day()`; `in_spaces`, `vehicles` and `shoppers`
    are all empty.
  - `test_a_loaded_save_has_empty_spaces`: a land made from `saved()` with a car in a space has `in_spaces == {}`. Use the
    load pattern in `test_session.gd`.
  - In `tests/test_car_parks.gd` (copy `roomy()` from Task 1 into it):
    - `test_tonight_counts_usable_spaces`: `roomy()` gives `Parking.tonight == capacity + 23`; `sample()` gives
      `capacity + 23 - ` the spaces `why_not` refuses; take up the crossing and it's `capacity + 0`.
    - `test_car_spaces_dont_count_yet` stays, renamed `test_spaces_dont_change_the_roadside_count`.
    - `test_the_phone_lists_spaces_cars_cant_use`: with `sample()`, `CarParkRoute.unused_words` names the end spaces'
      reasons; with `roomy()` it's `[]`.
- [ ] **Step 2: Run them.** Expected: they fail.
- [ ] **Step 3: Write it.**
- [ ] **Step 4: Run** `bash $RT car_park_cars car_park_route car_parks parking session phone_screens < /dev/null`.
  Expected: all pass.
- [ ] **Step 5: Commit:** "Car parks: spaces in use stay put, the day empties them, the phone counts them".

### Task 5: Sending car-park cars to every PC and drawing them

**Files:**
- Modify: `sim/traffic.gd` (`VEHICLE_FIELDS := 10`; `packed()` adds `facing` and leaves out `IN_SPACE` cars).
- Modify: `net/messages.gd` (`"traffic"` `most_bytes` 16384).
- Modify: `net/session.gd` (`_step_host`, around line 320).
- Modify: `view/highway.gd` (`hear`, `step`, `_forget`, and a new `show_parked`).
- Modify: `view/main.gd` (call `_highway.show_parked` on the `"in_space"` change, and in `_on_joined` right after
  `empty()` (main.gd:442), which clears the highway. Not in `_ready`: a joiner's `empty()` would wipe it).
- Modify: `view/land_sounds.gd` (states 4 and 6 are moving, 5 is parked).
- Modify: `view/first_look.gd:142` (10 fields, facing 0).
- Tests: `tests/test_highway.gd` (also its 9-field fake at :48, which moves to 10), `tests/test_parking.gd`
  (`test_news_says_which_bay`), `tests/test_session.gd`.

**Interfaces:**
- **Produces:**
  - **The host's send.** `Session._step_host` checks the packed size (Global Constraints: `Messages.pack(...).size() <=
    most_bytes`; not `Messages.fits`, which is always false for packed arrays). If it's too big, it trims whole people
    (`Traffic.SHOPPER_FIELDS` floats at a time) off the end of `people` until it fits or
    `people` is empty, so no PC is ever cut off and the loop always ends. A test proves the trim is never needed for the
    biggest car park.
  - **`Highway.show_parked(in_spaces: Dictionary, builds: Dictionary) -> void`.**
    - `state.in_spaces` is the truth for parked cars.
    - Each entry gets a vehicle record in `_vehicles` (`kind`, `look`, `doing` 5, `bay` = the space, drawn at `Plot.middle_of(builds[space])`
      facing into the space, `Vector2(-Plot.side_way("front", turn)).angle()`, so no lane map is needed),
      so `bays_in_use`, `before`, `in_the_way` and sounds all see it. It also carries every field the other readers
      use on every record (`speed` 0, `way`, `to_x`, and whatever else `heard()`, `in_the_way()` and `step()` read,
      highway.gd:101, :179, :226).
    - **`_forget` never frees a doing-5 record.** Only `show_parked` removes those, because parked cars are never in a
      snapshot.
    - A record already moving under that id (doing 4) becomes parked, not remade.
    - Entries that went stay as records with doing 6 until a snapshot moves them, or up to 3 s, then they're freed.
  - **`hear`:**
    - skips any snapshot vehicle whose id is in the last `in_spaces` given, so a late `TURNING_IN` snapshot can't undo a
      parking;
    - for doing 4 or 6, the record gets a `walk: SmoothWalk`, fed `hear(_time, Vector2(x, y), facing)`;
    - `_forget` keeps a record with doing 4 or 6 that's missing from a snapshot for up to 3 s, not freeing it at once.
  - **Drawing.** States 4 and 6 are drawn at `walk.step(...)`, with `look.rotation.y = -facing` (as `_steer` sets road
    cars). State 5 is drawn at the parked place.
  - **Reversing is sent as a negative speed.** The host packs `-speed` while a car is `BACKING_OUT` before `backs`,
    so every PC knows it's reversing (Task 6 needs it). Every reader of a vehicle's speed (`Highway`, `land_sounds`,
    `round_vehicles`, `hit_by`; grep them) uses `absf` where it means how fast.
  - **Handovers without a jump.** On the first car-park sample, or parked → moving, seed the walk with
    `walk.hear(_time - SmoothWalk.BEHIND_SECONDS, drawn_middle, drawn_facing)`. Moving → road sets `x` from the drawn
    place and `back` from the drawn facing, so `_steer` carries on.

**Steps:**

- [ ] **Step 1: Write the failing tests.**
  - In test_highway.gd:
    - `test_a_car_park_car_is_drawn_where_the_host_has_it`:
      - one car through the whole visit, with `highway.hear(land.traffic.packed())` every 6th frame,
        `highway.show_parked(land.state.in_spaces, land.state.builds)` whenever it changes, and `highway.step(FRAME, 0.0)`
        every frame;
      - in states 4 to 6, the look is never more than 0.6 tiles from the host's place 0.12 s earlier; on the road
        (states 0 to 3, drawn extrapolated to the host's current x, highway.gd:103-106) it's never more than 0.6 tiles
        from the host's place now;
      - no frame moves it more than 0.35 tiles, or turns it more than 0.2 rad.
    - `test_a_late_snapshot_doesnt_undo_parking`: `show_parked` with the car in, then an older snapshot showing it
      `TURNING_IN`; it stays drawn parked.
    - `test_a_dropped_snapshot_doesnt_lose_a_car`: the car leaves `in_spaces` and no snapshot comes for 1 s; its look is
      still there.
    - `test_parked_cars_arent_in_the_traffic_message`: with a car `IN_SPACE`,
      `packed().vehicles.size() == 10 * (cars not in spaces)`.
    - `test_a_reversing_car_is_sent_backwards`: a `BACKING_OUT` car before `backs` packs a negative speed, and after
      `highway.hear` of that, `in_the_way()` gives its box `backwards: true` (that last part once Task 6 adds it: write it
      in Task 6 if `backwards` doesn't exist yet).
  - `test_the_biggest_car_park_full_fits_the_messages`:
    - the layout of `test_the_biggest_car_park_is_quick`, with every space in `in_spaces`;
    - one shopper per parked car, 60 road vehicles and 20 more people;
    - `Messages.pack("traffic", packed()).size() <= Messages.KINDS.traffic.most_bytes` and
      `not Messages.is_too_big("welcome", {...})`;
    - also, with 600 people, the host's trimmed message fits.
  - `test_a_joiner_sees_the_parked_car` (test_session.gd, its two-session pattern): a car in a space before the join is
    in the joiner's `Session.state.in_spaces`, and, after the joiner's `empty()` and `show_parked`, in its Highway's
    records with doing 5 (test the joiner's drawing, not only its state; if main.gd can't run headless, test the same
    order of calls on a Highway: `clear()`, then `show_parked`, then a snapshot without the car).
  - Update `test_news_says_which_bay` to 10 fields, `news[9]` being 0 for a road car.
- [ ] **Step 2: Run them.** Expected: they fail.
- [ ] **Step 3: Write it.**
- [ ] **Step 4: Run** `bash $RT highway parking session car_park_cars traffic < /dev/null`. Expected: all pass.
- [ ] **Step 5: Commit:** "Car parks: every PC sees cars drive in, park and leave".

### Task 6: Walkers step out of a car-park car's way sideways

**Files:**
- Modify: `view/highway.gd` (`in_the_way` adds `off_road: true` for states 4-6, and `backwards: true` while reversing).
- Modify: `sim/walking.gd` (`round_vehicles`).
- Test: `tests/test_traffic.gd`, which tests `round_vehicles` (:165, :180). There is no `test_walking.gd`.

**Rules:**
- For an `off_road` box, the overlap push goes out of the box's nearest long side, not `+y`.
- A moving `off_road` box sweeps ahead of the end it travels towards: the back while `backwards` (from the negative
  speed, Task 5). Its ahead nudge (walking.gd:157) also goes out of the nearest long side, not `+y`, which for a car
  driving up the crossing would push the player into its path.
- Road boxes behave as now.

**Steps:**

- [ ] **Step 1: Write the failing tests.**
  - `test_a_player_inside_a_parked_car_steps_out_the_side`:
    - a box at (30, 8) facing `+y` (as every sample space faces), `off_road`, speed 0, and a player at its middle;
    - after 1 s of `round_vehicles` the player is outside the box, having moved in x (out of a long side), not y.
    - (A box facing `+x` would pass today: the road push already goes `+y`, walking.gd:168-170, so it wouldn't fail
      first.)
  - `test_a_reversing_car_pushes_from_its_back`: the player behind a `backwards` box moving backwards is nudged; one in
    front isn't.
  - `test_a_road_car_still_nudges_towards_the_land`: the existing behaviour for a road box.
- [ ] **Step 2: Run them.** Expected: the first two fail.
- [ ] **Step 3: Write it.**
- [ ] **Step 4: Run** `bash $RT traffic highway < /dev/null`. Expected: all pass.
- [ ] **Step 5: Commit:** "Car parks: walkers step out of the way of car-park cars sideways".

### Task 7: Pictures, the changelog, the whole suite

- [ ] **Step 1: A picture kit,** `$S/prun/cp2.gd`.
  - It builds `roomy()` (Task 1) with the crate at (27, 2) and the sign at (28, 0), and sends four customers. It also
    shows one plain `sample()` space greyed as unusable.
  - It takes shots every 0.5 s of: the turn in, parking, the driver walking, reversing out, and joining the road.
  - Also one at camera turn 1 (straight on) and one at night.
  - Run: `T=150 N=40 bash $S/prun/playw.sh "D:/Projects/Plan Ahead/.claude/worktrees/suno-game-music-b040b1" cp2 < /dev/null`.
    Shots go to `$S/prun/shots`. Never commit `override.cfg`.
  - Look at every shot. Cars stay inside the lines, never overlap a parked car or cut across grass, and turn smoothly.
  - Tune `TURNS`, `IN_CAR_PARK` and the door if not, and rerun Tasks 1-3's tests after any tune.
- [ ] **Step 2: Add a line to `CHANGELOG.md`** under the version in progress: "Cars and utes turn into your car parks, park
  nose first in a free space, and reverse out when they leave. One car moves in the car parks at a time for now. Leave a
  few tiles of lane past the end of a row: a space hard against the end says "No way in" or "No way out"."
- [ ] **Step 3: Run the whole suite, alone:**
  `APPDATA=C:/Users/koda/AppData/Local/Temp/claude/s/922185340167/scratchpad/appdata-cp2 timeout 1500 godot_console --headless --path . --audio-driver Dummy -s tests/run.gd -- res://tests 300 < /dev/null`.
  Expected: everything passes.
- [ ] **Step 4: Commit:** "Car parks step 2: changelog".
