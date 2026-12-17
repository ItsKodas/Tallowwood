# Livelier people, step 1: moving. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Drivers, visitors and staff stop moving like robots. Each stranger has their own walk and speed, glances about,
slows and picks up, may pause on the way back, and truckers and travellers stretch after the drive. Strangers and staff step
around each other and give way to players. None of it costs a sale.

**Architecture:** Two halves, as the design splits them. **What changes where people are** (speed, drift, pauses, the
stretch's hold, stepping around, patience and the queue) is the host's, in `sim/`: a new `Moving` (static rules from a
person's number) and a new `Crowd` (stepping around), called from `Traffic._walk` and `Staff._walk`. Positions already reach
every PC in `Traffic.packed()`, so nothing new is sent. **What's only looked at** (each person's walk style, the stretch pose,
glances) is worked out on every PC in `view/`: a new `WalkStyle` that `Person` uses on top of `Gait`, and a new `Glances`
that `Highway` uses. Everything per person comes from their id through a seeded `RandomNumberGenerator`, so every PC agrees.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`.

**Spec:** `D:/Projects/Plan Ahead/docs/superpowers/specs/2026-12-17-livelier-people-design.md` (approved 17 December 2026).
This plan covers only its step 1, "Moving". Step 2 (kinds of people, in today's clothes, with the shapes-and-colours fix) and
step 3 (new looks) get their own plans after the owner has seen step 1 working.

**Where to work:** a new git worktree from `main`, branch `livelier-people`, made with superpowers:using-git-worktrees.
Paths below are relative to its `game/` folder.

## Global Constraints

- **Today's walking speed stays the yardstick:** `Traffic.WALK` and `Staff.WALK` stay `2.1`. Staff always walk at exactly
  `2.1` and never pause or stretch.
- **Stranger speeds in step 1:** from `Moving.SPEEDS := Vector2(1.8, 2.4)`, spread evenly, so the average is `2.1`. (Kinds in
  step 2 narrow this per kind within `1.4` to `2.4`, keeping food customers' average at `2.1`.) Nobody is ever above `2.4`.
- **Drift:** a stranger's speed wanders smoothly between `0.9` and `1.1` times their own, never outside it.
- **Players are untouched:** their movement, speed and walk look stay exactly as today (`WalkStyle.PLAIN`). Players still pass
  through each other and through strangers on their own PC.
- **Staff** are drawn by `Highway` alongside strangers (their positions come in `Traffic.packed().people` from
  `Staff.packed()`). They get their own `WalkStyle.of(id)` for looks, like anyone, but on the host they walk at exactly
  `2.1`, never pause, and **never stretch**. A staff member's id is in `Session.state.staff[*].look`.
- **A test switch:** `Traffic.lively := true`. With it false, every stranger walks at `2.1`, nobody drifts, pauses or
  stretches, exactly as today. Any existing test that depends on timing sets `land.traffic.lively = false` (as `grill_odds`
  is used now). New tests leave it on.
- **Per-person numbers come from the id only,** through `RandomNumberGenerator` with `seed = hash([id, "<salt>"])`, a
  different salt for each use (`"walk"`, `"speed"`, `"stretch"`, `"pause"`, `"glance"`), never the global `randf()`. They
  never touch `RestTalk.look_of`, so nobody's clothes or name change in this step.
- **Network:** `Traffic.SHOPPER_FIELDS` stays `6` and `Traffic.VEHICLE_FIELDS` stays `9`. Nothing new is sent or saved.
  Old saves load unchanged.
- **No sale is lost to any of this:** see Review Focus. `Dishes.PATIENCE`, `PATIENCE_BACK`, `PATIENCE_SEAT`,
  `Traffic.SITS_FOR` and `Dishes.EATS_FOR` keep their values.
- **Widths stay:** everyone's half width for bumping stays `Walking.ELBOW` (`0.28`).
- **Keeps left:** when two people pass, each steps to their own left, as Australians do on a footpath.
- Comments in plain English, in the code's existing voice. Anything read from a Dictionary or untyped expression gets an
  explicit type. No new words on screen.
- Every existing test keeps passing.
- Safety, from the owner's standing rules: test windows open on the right-hand screen with `--position 4640,90` and never
  take keyboard focus; close any Godot you started by its process id, never others; never push; commit only on the
  `livelier-people` branch.

## Review Focus

- **A hungry driver who walks slowly, stretches or is held up must never give up sooner than the same driver would today.**
  Pinned in Task 4 (`test_slow_walkers_keep_their_patience`, `test_held_up_keeps_patience`).
- **A queue must never stall behind someone still walking while a later arrival stands at the counter.** Pinned in Task 4
  (`test_first_to_arrive_orders_first`).
- **Two strangers must never lock up in a doorway or a one-cell gap,** and nobody walking may wait for good behind anyone
  who isn't walking: a player away from the keyboard, a seated visitor, someone queued, eating or applying. Pinned in Task 5
  (`test_doorway_never_locks`, `test_a_still_player_is_passed`, `test_nobody_waits_for_good_behind_someone_still`).
- **A queued customer must still give up** when the counter never serves them, exactly as today. Pinned in Task 4
  (`test_queued_still_give_up`).
- **Stepping aside must never put anyone inside a wall, a build or a parked car,** or off the land. Pinned in Task 5
  (`test_stepping_aside_stays_on_open_ground`).
- **A friend joining midway must see the same walks, and must not see everyone on the lot stretch at once.** Pinned in
  Task 1 (`test_same_id_same_walk`) and Task 3 (`test_stretch_is_the_same_on_every_pc`, `test_a_joiner_sees_no_late_stretch`).

---

### Task 1: Each person's own walk

**Files:**
- Create: `view/walk_style.gd`
- Modify: `view/person.gd` (`_walk`, `_add_steps`), `view/highway.gd` (`_stranger`)
- Test: `tests/test_walk_style.gd` (new)

**Interfaces:**
- Produces, on `class_name WalkStyle extends RefCounted`:
  - `var stride: float` (times `Gait.LONG`, `0.88` to `1.12`), `var bounce: float` (times `Gait.BOBS` and `SINKS`, `0.6` to
    `1.4`), `var swing: float` (times the hand swing from `Gait.hand`, `0.5` to `1.3`), `var lean: float` (added to the
    walk's lean, `-0.02` to `0.05`, positive is forward), `var jog_look: float` (times `Gait.pace(speed)` for everything
    that makes a walk look like a jog, `0.45` to `0.6`; at `0.6` and `2.4`, `down_for` is `0.502`, still a walk)
- Changes on `Gait`: `long(speed: float, stride := 1.0)` and `foot(phase: float, speed: float, stride := 1.0)`, so the
  planted foot and the step count use the same stride. Defaults keep today's results.
  - `static var PLAIN: WalkStyle` with `1, 1, 1, 0, 1`, which is exactly today's walk
  - `static func of(id: int) -> WalkStyle`, the same for the same id on every PC
- Produces on `Person`: `var walk_style: WalkStyle = WalkStyle.PLAIN`

- [ ] **Step 1: Write the failing tests** in `tests/test_walk_style.gd`:
  - `test_same_id_same_walk`: `WalkStyle.of(4242)` and a second `WalkStyle.of(4242)` have equal `stride, bounce, swing,
    lean, jog_look`.
  - `test_feet_stay_put`: for a `Person` with `stride = 1.12`, walked 20 cells, a foot that's down moves less than `0.01`
    along the ground while it's down (the feet and the step count use the same stride).
  - `test_walks_stay_in_range`: for ids `1..500`, every field is within the ranges above.
  - `test_people_walk_differently`: among ids `1..50`, at least 45 distinct `stride` values (rounded to 3 places), and the
    same for `bounce`.
  - `test_plain_is_todays_walk`: a `Person` with `walk_style = WalkStyle.PLAIN` and a `Person` before this change, given the
    same `stand_at` calls along a 20-cell line at `2.1`, take the same `steps()`. (Use the recorded count from running it
    once on `main` as the expected number; write it into the test.)
  - `test_long_strides_take_fewer_steps`: two `Person`s walked 20 cells at `2.1`, one with `stride = 1.12`, one with
    `stride = 0.88`: the long stride takes fewer `steps()`.
  - `test_brisk_is_still_a_walk`: a `Person` walked at `2.4` with `jog_look = 0.6` has its feet down for at least half of
    each step (`Gait.down_for` at the looked-at pace `>= 0.5`), so it never reads as a jog.
- [ ] **Step 2: Run; see them fail.** `godot --headless --path game -s tests/run.gd` → the new tests fail (no `WalkStyle`).
- [ ] **Step 3: Implement `WalkStyle`** in `view/walk_style.gd`, and make `Person` use `walk_style`: `Gait.long` times
  `stride`; the body's `up` and sink times `bounce`; `Gait.hand` times `swing`; `lean` added in `_add_steps`; and every
  `Gait` call that takes `speed` for its look (`foot`, `body`, `down_for`, `APART` via `pace`) gets a "looked-at speed" so
  `pace` comes out as `Gait.pace(speed) * jog_look`. Speed itself, and where the feet land, still come from real movement,
  with `stride` passed to `Gait.long` and `Gait.foot`. In `Highway._stranger`, set `out.walk_style = WalkStyle.of(id)`
  (staff included). Players, drawn by `Folks`, keep `PLAIN`.
- [ ] **Step 4: Run** the suite → all pass, including `test_moving`, `test_moves` and `test_manner`.
- [ ] **Step 5: Commit** "Every stranger walks their own way".

### Task 2: Speeds that differ and drift, and a pause on the way back

**Files:**
- Create: `sim/moving.gd`
- Modify: `sim/traffic.gd` (`_send_in`, `_walk`, `_shop` for `"back"`, `step`, where `no_space` is counted)
- Test: `tests/test_moving_people.gd` (new)

**Interfaces:**
- Produces, `static` on `class_name Moving extends RefCounted`:
  - `const SPEEDS := Vector2(1.8, 2.4)`, `const DRIFT := 0.1`, `const DRIFT_SECONDS := 4.0` (how slowly the drift changes)
  - `static func speed_of(id: int) -> float`
  - `static func drift(id: int, time: float) -> float`, smooth in `time`, within `1 - DRIFT` to `1 + DRIFT`
  - `const PAUSE_CHANCE := 0.3`, `const PAUSES := Vector2(1.0, 3.0)`
  - `static func pause_of(id: int) -> float`, `0.0` or a length within `PAUSES`
- Produces on `Traffic`: `var lively := true` (the test switch); shopper field `"speed"` (set in `_send_in`; anything
  reading it uses `shopper.get("speed", WALK)`, since some tests build shoppers by hand); `var walked := 0.0` (seconds of
  walking time, for `drift`); `func has_room_to_spare() -> bool`: true only when no vehicle is `PULLING_IN`, no vehicle is
  `DRIVING` within `READS_FROM` of the land, and fewer than `Dishes.MOST_PARKED - 1` hungry cars are parked. Pauses only
  happen while it's true, so dawdling never holds a space someone is about to want.

- [ ] **Step 1: Write the failing tests** in `tests/test_moving_people.gd` (extends `res://tests/helper.gd`, using the
  `open_up` and `drive` helpers copied from `test_traffic.gd`):
  - `test_speeds_average_todays_walk`: the mean of `Moving.speed_of(id)` for ids `1..2000` is within `0.03` of `2.1`; every
    one is within `SPEEDS`.
  - `test_drift_stays_close`: for ids `1..20` and `time` every `0.1` s over `60` s, `drift` stays within `0.9..1.1` and never
    changes by more than `0.02` between samples.
  - `test_a_shopper_walks_at_their_own_speed`: a car pulls in for wood; the shopper's `speed` equals `Moving.speed_of(id)`,
    and over one second of `_walk` on a straight way they move `speed` cells, within `0.05` (drift changes a little over
    the second).
  - `test_lively_off_is_today`: with `lively = false`, a shopper covers `2.1` cells in one second, and doesn't pause or
    stretch.
  - `test_staff_walk_as_today`: a hired staff walker covers `2.1` cells in one second on a straight way.
  - `test_some_pause_on_the_way_back`: over 40 shoppers who bought something, at least one stands still for
    `pause_of(id)` seconds after turning `"back"`, and every pause is within `PAUSES`.
  - `test_no_pausing_when_room_is_short`: with a car `PULLING_IN`, or `MOST_PARKED - 1` hungry cars parked, no shopper
    heading back pauses.
- [ ] **Step 2: Run; see them fail.**
- [ ] **Step 3: Implement.** `Moving` in `sim/moving.gd`, seeded per id and salt as in Global Constraints; `drift` as a sum
  of two slow sines with phases from the id. In `Traffic._send_in`, set `shopper.speed = Moving.speed_of(vehicle.id)`. In
  `Traffic._walk`, move by `shopper.speed * Moving.drift(shopper.id, walked) * seconds` instead of `WALK * seconds`. In
  `_head_back`, when `has_room_to_spare()`, set `shopper.wait = Moving.pause_of(shopper.id)` (the wait already stops them).
  All of it only while `lively`. `Staff` is not changed.
- [ ] **Step 4: Run** the suite. Any existing test that now fails only because of timing gets `land.traffic.lively = false`
  at its start, with a comment saying why; any other failure is a real problem to fix. Then all pass, including
  `test_traffic`, `test_parking`, `test_kitchen`, `test_bbq`, `test_phone` and `test_staff`.
- [ ] **Step 5: Commit** "Strangers walk at their own speed, and some stop for a look on the way back".

### Task 3: The stretch after a long drive

**Files:**
- Modify: `sim/moving.gd`, `sim/traffic.gd` (`_send_in`), `view/highway.gd` (`hear`), `view/idles.gd` (a second stretch)
- Test: `tests/test_moving_people.gd`, `tests/test_highway.gd`

**Interfaces:**
- Produces on `Moving`:
  - `const STRETCHES := {"semi": 1.0, "caravan": 0.6, "car": 0.15, "ute": 0.15}` (chance, by vehicle; nobody else
    stretches)
  - `const STRETCH_SECONDS := 3.2` (the idle's `2.8` plus getting into it)
  - `static func stretches(id: int, kind: String) -> bool`
  - `static func stretch_pose(id: int) -> String`, `"stretch"` or `"stretch_back"`
- Produces on `Idles`: a new entry `"stretch_back": {"seconds": 2.8, "hands": [""]}`: both hands to the lower back, a lean
  back of about `0.15`, then easing out, with the same faces as `"stretch"`.

- [ ] **Step 1: Write the failing tests:**
  - In `test_moving_people.gd`, `test_truckers_always_stretch`: `Moving.stretches(id, "semi")` is true for ids `1..100`;
    for `"car"` it's true for between `5` and `30` of ids `1..100`; for `"truck"` and `"ambulance"`, never.
  - `test_the_stretch_holds_them_at_the_door`: a semi's driver pulls in for wood; their `wait` on getting out is
    `0.6 + Moving.STRETCH_SECONDS`, and they don't move for that long.
  - In `test_highway.gd`, `test_stretch_is_the_same_on_every_pc`: two `Highway`s hear the same `packed()` news for a semi
    whose driver gets out; within `1.0` s, both drivers' `person.manner.idle` is `Moving.stretch_pose(id)`.
  - `test_a_joiner_sees_no_late_stretch`: a `Highway` that first hears a semi driver halfway along their walk (more than
    `0.3` from the door) never sets the stretch.
  - `test_staff_never_stretch`: a staff walker whose id would stretch, arriving by car, isn't held by the host beyond
    `0.6` s and never gets `then("stretch")` in `Highway`.
  - In `test_manner.gd` (or `test_moves.gd`, wherever idles are tested now), `test_back_stretch_pose`: posing
    `"stretch_back"` halfway through gives both hands behind the hips and a backward lean.
- [ ] **Step 2: Run; see them fail.**
- [ ] **Step 3: Implement.** In `Traffic._send_in` (shoppers only, never `Staff.arrived`), if `lively` and
  `Moving.stretches(vehicle.id, vehicle.kind)`, the shopper's first `wait` is `0.6 + STRETCH_SECONDS`. In `Highway.hear`,
  when a shopper is first seen, `_vehicles` has a `PARKED` vehicle with the same id, the shopper is within `0.3` of that
  vehicle's door (`Traffic._door_of`, made `static` or copied as a static helper), the id isn't a staff member's, and
  `Moving.stretches(id, kind)`, call `person.manner.then(Moving.stretch_pose(id))`. Add `"stretch_back"` to
  `Idles.ALL`, `Idles.face` and `Idles.pose`, but leave it out of whatever `Manner._pick` chooses at random (it only comes
  after a drive).
- [ ] **Step 4: Run** the suite → all pass.
- [ ] **Step 5: Commit** "Truckers and travellers stretch after the drive".

### Task 4: Patience and the queue stay fair

**Files:**
- Modify: `sim/traffic.gd` (`_join_queue`, `_queues`, `_in_queue`, `_walk`)
- Test: `tests/test_moving_people.gd`, `tests/test_kitchen.gd` if its queue tests need the new order

**Interfaces:**
- Consumes: shopper `"speed"` from Task 2. (Patience goes by how far they actually moved, so it works the same before and
  after Task 5's stepping around.)
- Produces on `Traffic`: shopper fields `"reached"` (a running count, set when they first stand in the line, else absent),
  and the rule below.

The rules:
- **While walking to the queue,** patience goes down by `minf(seconds, moved / WALK)`, where `moved` is how far they
  actually got this frame: it only counts the time today's 2.1 walk would take, and being slowed, held up or stepping aside
  never costs more. **During a `wait`** (the stretch), it doesn't go down. **Once queued** (standing in the line), it goes
  down by `seconds`, exactly as today. Nobody is held for more than about `Crowd.PASSES_AFTER`, so patience can never stay
  frozen.
- `_in_queue` sorts those who have `"reached"` first, by `reached`; then everyone still walking, by `joined`. Goals are only
  worked out again when that order changes. Moving up the line uses a straight way when the cells between are open
  (`Obstacles.is_open_any`), and `Plot.way` only when they aren't.
- `_join_queue` gives `Dishes.PATIENCE + seat_too`. When they first reach the line, `place * Dishes.PATIENCE_BACK` is added,
  where `place` is how many in that line already have `"reached"`.

- [ ] **Step 1: Write the failing tests:**
  - `test_slow_walkers_keep_their_patience`: two hungry cars, the same distance from the counter, one shopper's `speed`
    forced to `1.4` and one to `2.1`: on reaching the line, both have the same `patience` left, within `0.1`.
  - `test_held_up_keeps_patience`: a hungry semi driver who stretches reaches the line with the same patience as a car
    driver who didn't, from the same distance, within `0.1`.
  - `test_first_to_arrive_orders_first`: a slow shopper (`speed 1.4`) gets out first, far away; a fast one (`2.4`) gets out
    a second later, close by. The fast one reaches the line first and is the one whose order goes on the ticket.
  - `test_the_back_of_the_queue_gets_more_patience_on_arrival`: the third to reach the line has `2 * PATIENCE_BACK` more
    added at that moment than the first.
  - `test_queued_still_give_up`: a customer standing in the line at a counter nobody serves gives up after the same time
    as today (`PATIENCE + seat_too` plus their place's share, within `0.2` s).
  - Existing `test_traffic` and `test_kitchen` queue tests keep passing; where one relied on getting-out order, its new
    expectation is the order of reaching the line.
- [ ] **Step 2: Run; see them fail.**
- [ ] **Step 3: Implement** the three rules above in `sim/traffic.gd`.
- [ ] **Step 4: Run** the suite → all pass.
- [ ] **Step 5: Commit** "Slow walkers and stretchers keep their patience, and the queue goes by who gets there".

### Task 5: Stepping around each other

**Files:**
- Create: `sim/crowd.gd`
- Modify: `sim/traffic.gd` (`_walk`), `sim/staff.gd` (`_walk`), `sim/homestead.gd` (owns one `Crowd`, feeds it players'
  spots), `rules/plot.gd` (a short way round, below)
- Test: `tests/test_crowd.gd` (new)

**Interfaces:**
- Produces on `class_name Crowd extends RefCounted`:
  - `const APART := 0.56` (two `Walking.ELBOW`s), `const PLAYER_ROOM := 0.9`, `const LOOKS_AHEAD := 0.9`,
    `const SIDESTEP := 0.3`, `const BACKS_OFF_AFTER := 1.0`, `const PASSES_AFTER := 2.0`, `const GUESSES_AHEAD := 0.35`
    (seconds of a player's heading to allow for lag)
  - `func players_at(spots: Dictionary) -> void`: each frame, `{name: Vector2}` of players at the stop. Crowd guesses each
    player's heading from the change since that spot last changed (the host only hears other players' spots now and
    then), not from one frame to the next.
  - `func next_spot(me: Dictionary, to: Vector2, speed: float, seconds: float, others: Array, blocked: Obstacles, vehicles: Array) -> Vector2`:
    where `me` (a shopper or staff walker, with `id` and `at`) moves this frame on its way to `to`, the middle of their next
    cell. `others` is everyone else at the stop who has an `at`, walking or not. `vehicles` is `Traffic.vehicles`.
  - Walker fields Crowd owns: `"held"` (seconds held up), `"aside"` (`Vector2`, how far stepped off the way). The way is
    followed at `at - aside`: `_walk` moves on to the next cell once `at - aside` has reached or passed the middle of the
    current one, and the open-way check (`is_open_any`) uses `at - aside` too, so stepping aside never sends anyone home.
  - `func ask_reroute(id: int) -> void` (called by `next_spot` when someone is held for `BACKS_OFF_AFTER`) and
    `func reroute_next() -> Variant`: Traffic and Staff each call `reroute_next()` once a frame and give that one walker a
    new way. At most one a frame, for both together.
- Produces on `Plot`: `static func way_near(from: Vector2i, goals: Dictionary, blocked: Obstacles, avoid: Vector2i, most := 40) -> Variant`:
  like `Plot.way` but never through `avoid` and giving up after looking at `most` cells, so going round someone is cheap.
- Consumes: `Walking.is_free` / `Obstacles` from `sim/walking.gd`.

The rules, in order:
1. **Players first.** For each player within `LOOKS_AHEAD + PLAYER_ROOM` of the line ahead, using their spot plus heading
   times `GUESSES_AHEAD`, step aside to the left by up to `SIDESTEP`, or wait. If held by a player who hasn't moved for
   `PASSES_AFTER`, ignore that player and walk on (they pass through, as today).
2. **Then each other.** Someone within `APART` sideways and `LOOKS_AHEAD` ahead: step to your own left by up to `SIDESTEP`.
   If the spot to the left isn't free (`Walking.is_free`), try the right; if neither is, one waits: staff never wait for a
   stranger; otherwise whoever is already in the narrower cell goes first, then the lower id.
3. **Never stuck.** Held for `BACKS_OFF_AFTER` by someone walking, the lower-priority one calls `ask_reroute` and gets a new
   way from `Plot.way_near` that avoids the other's cell; if none comes back, it backs off one cell and tries again.
   **Held for `PASSES_AFTER` by anyone who isn't walking** (a player, someone sitting, queued, eating, grilling or applying,
   a boxed-in stranger), **they walk through, as today.** People standing in a queue line never hold up the one behind
   them in the same line: they're moving up, not in the way.
4. **Never off open ground.** A sidestep only goes where `Walking.is_free` says, and never within `0.5` of a vehicle's box
   (worked out from `Traffic.LENGTHS`, `HALF_WIDE` and its `x`, `y`), and eases back to the middle of the way once clear.

- [ ] **Step 1: Write the failing tests** in `tests/test_crowd.gd`:
  - `test_head_on_they_pass`: two shoppers walking at each other along a 3-wide path pass with their middles never closer
    than `APART * 0.9`, each stepping to their own left, and both arrive.
  - `test_doorway_never_locks`: two shoppers meet at a one-cell doorway from either side: within `4.0` s both are through.
  - `test_stepping_aside_stays_on_open_ground`: 20 shoppers crossing a lot with builds, walls and a parked car: every frame,
    every position passes `Walking.is_free`.
  - `test_a_still_player_is_passed`: a player standing still across a one-cell gap: the shopper waits, then walks through
    within `PASSES_AFTER + 0.5` s.
  - `test_they_make_room_for_a_moving_player`: a player walking at `3.6` straight at a shopper: the shopper has stepped aside
    by at least `0.2` before the player's guessed spot is within `APART`.
  - `test_staff_are_never_held_long`: a staff walker meeting a boxed-in shopper is never held more than `PASSES_AFTER + 0.5`.
  - `test_nobody_waits_for_good_behind_someone_still`: a visitor sitting on a bench across a one-cell gap: a shopper walking
    through the gap is past within `PASSES_AFTER + 1.0` s.
  - `test_aside_still_moves_on`: a shopper stepped `0.3` aside still moves on cell by cell and reaches the storage, with no
    `no_way` counted.
  - `test_only_one_new_way_a_frame`: ten walkers held at once: `reroute_next()` gives at most one id per frame.
  - Timing lives in the bench (Task 7), not the suite, so the suite never fails on a slower PC.
- [ ] **Step 2: Run; see them fail.**
- [ ] **Step 3: Implement** `Crowd`, and use `next_spot` in `Traffic._walk` and `Staff._walk` instead of `move_toward`;
  `Homestead` calls `players_at` once a frame before traffic and staff step, with players at the stop only. Compare everyone
  with everyone (40 is cheap); only re-route through `reroute_next()`, with `Plot.way_near`.
- [ ] **Step 4: Run** the suite → all pass, including every traffic, kitchen, staff, parking and rest-area test.
- [ ] **Step 5: Commit** "Strangers and staff step around each other and give way to players".

### Task 6: Glances, and a wave or a shaded look at dusk

**Files:**
- Create: `view/glances.gd`
- Modify: `view/person.gd` (a head turn while walking), `view/highway.gd` (`step`), `view/idles.gd` (`"shade"`, `"wave"`)
- Test: `tests/test_glances.gd` (new)

**Interfaces:**
- Produces, `static` on `class_name Glances extends RefCounted`:
  - `const EVERY := Vector2(2.0, 6.0)` (seconds between glances), `const LASTS := Vector2(0.6, 1.5)`, `const SEES := 7.0`
    (cells)
  - `static func pick(at: Vector2, facing: float, things: Array, luck: RandomNumberGenerator) -> Variant`: from `things`
    (`[{at: Vector2, worth: float}]`), a spot within `SEES` and within `Person.SEES_TO` of `facing`, weighted by `worth`, or
    `null`.
  - Worth, set by `Highway`, friends' work first as the design asks: the Sign (a build with `sells`) and garden beds (tilled
    soil and crops) `3`; a player and a passing vehicle `2`; any other finished build `1`. Finds from town join at `3` when
    the town exists.
- Produces on `Person`: `func glance(spot: Variant) -> void`, turning the head towards `spot` by at most
  `Person.LOOKS_ROUND`, while walking or standing, and back when `null`.
- Produces on `Idles`: `"shade"` (a flat hand over the eyes, `2.0` s) and `"wave"` (a hand lifted, `1.6` s), both for empty
  hands only, and never picked at random.

- [ ] **Step 1: Write the failing tests** in `tests/test_glances.gd`:
  - `test_nothing_behind_them_is_picked`: things only behind (more than `SEES_TO` off `facing`) give `null`.
  - `test_friends_work_is_looked_at_most`: with one `worth 3` and one `worth 1` thing in view, over 1000 picks the first is
    picked between 65% and 85% of the time.
  - `test_the_head_never_turns_all_the_way`: after `glance` at a spot straight behind, the neck's turn is at most
    `LOOKS_ROUND`.
  - `test_glancing_keeps_them_walking`: a `Person` walked 20 cells while glancing takes the same `steps()` as one not
    glancing.
  - `test_wave_at_a_passing_truck`: in `Highway`, a standing shopper with empty hands within `SEES` of a semi driving past
    at dusk gets `manner.then("wave")` at most once per truck.
- [ ] **Step 2: Run; see them fail.**
- [ ] **Step 3: Implement.** `Highway.step` keeps a per-shopper timer, with its own `RandomNumberGenerator` seeded by
  `hash([id, "glance"])`; when it runs out, `Glances.pick` from nearby players, vehicles and builds, then `person.glance`
  for a `LASTS` time. When the news shows a walking stranger has stopped away from their door, seat or queue (a pause),
  they glance at once, so a pause reads as stopping to look rather than a dead stop. Between `17.5` and `18.5` o'clock
  (`Session.state.hour`; the busiest hour in `Day.traffic`, and close to dusk until seasons move it), a standing stranger
  facing within `0.6` of the sun's way may `then("shade")`, at most once per visit. Players' own `Person`s don't glance
  (they're turned by their player).
- [ ] **Step 4: Run** the suite → all pass.
- [ ] **Step 5: Commit** "Strangers glance at what's around, and wave at a passing truck".

### Task 7: Keep it cheap, and measure it

**Files:**
- Modify: `view/highway.gd` (`step`), `view/person.gd` (`_show_pose`), `view/far_face.gd` (`of`)
- Create: `tests/bench_people.gd` (not a `test_` file, so the suite doesn't run it)
- Test: `tests/test_highway.gd`

**Interfaces:**
- Produces on `FarFace`: `static func key_of(look: Dictionary) -> String`, worked out once per look; `of` takes it instead of
  building the string every frame.

- [ ] **Step 1: Write the failing tests** in `test_highway.gd`:
  - `test_people_out_of_sight_are_not_posed`: with `sees` returning false for one shopper, that `Person`'s pose isn't worked
    out that frame (count calls with a flag on `Person`), but its `position` still follows the news, and once seen again it
    walks on without a jump in `steps()`.
  - `test_face_name_is_worked_out_once`: with a `static var keys_made := 0` on `FarFace` that `key_of` adds one to, 60
    frames of a walking stranger add exactly one (from `wear`).
- [ ] **Step 2: Run; see them fail.**
- [ ] **Step 3: Implement.** In `Highway.step`, work out `sees` first, and only call `person.stand_at` for those seen; for
  the rest set `person.position` and keep the seconds to hand on when next seen. Person keeps its face key from `wear`.
- [ ] **Step 4: Write `tests/bench_people.gd`**, a `SceneTree` script that puts 20 and then 40 strangers (and 6 and 10
  players' `Person`s) walking on a lot for 60 seconds each and prints: the slowest 1 in 100 frames, the slowest frame,
  posing time per frame, Crowd and new-route time per frame on the host, and draw calls per person. Run it with
  `godot --path game -s tests/bench_people.gd --position 4640,90`.
- [ ] **Step 5: Run the bench on this PC** and write the numbers in the ledger at the end of this plan, next to the
  design's pass marks: 20 strangers under 16.7 ms for the slowest 1 in 100; 40 under 33 ms with none over 50 ms; posing 40
  under 3 ms; Crowd and routes under 1 ms on average and no frame over 4 ms; no more than 25 draw calls a person. The
  weakest PC's run happens when the owner can get the bench to that PC; until then, say so. If posing 40 misses its mark
  here, scaled by 3 for a weak PC, pose strangers more than 12 cells from the camera every other frame (the design's
  fallback) and run it again. The "friend joins mid-rush" and "a car pulls in" marks are about making bodies, which is step
  2's shapes-and-colours fix; record today's numbers for them here so step 2 has something to beat.
- [ ] **Step 6: Commit** "Nobody out of sight is posed, and a bench for crowds".

### Task 8: See it working, and finish

- [ ] **Step 1: Watch it in the game.** Start a game on the right-hand screen (`--position 4640,90`), open a sign and a
  counter, and let a dusk rush come in. Take a short recording or a few shots: different walks and speeds, a trucker
  stretching, a wave at a passing truck, two strangers passing on the left, someone waiting at a doorway, a player walking
  through a queue without being blocked. Close the Godot you started, by its id.
- [ ] **Step 2: Add to `game/CHANGELOG.md`** under the next version, in the file's style:
  - "Drivers and visitors each walk their own way, at their own pace, and look about as they go."
  - "Truckers and travellers stretch after the drive."
  - "Strangers and staff step around each other and make way for you. Nobody walks through anybody."
- [ ] **Step 3: Run** the whole suite → all pass.
- [ ] **Step 4: Commit** "Livelier people, step 1".
- [ ] **Step 5: Tell the owner** what changed, show the shots, and say what's next (step 2: kinds of people). Don't push.

## Ledger

*Numbers and changes made while building go here.*

- 17 December 2026, plan review (a fresh reviewer, checked against `main`): fixed before building. Strangers no longer wait
  for good behind anyone standing still; patience goes by distance actually walked and still runs once queued; the stretch
  only shows at the door, never for a joiner or for staff (staff are drawn by `Highway`, not `Folks`); `jog_look` capped at
  `0.6` (the old `0.85` test failed on the numbers) and the stride passed into `Gait.foot` so feet don't slide; pauses only
  while there's room to spare, not after a car is already lost; a `lively` switch for timing-dependent old tests; stepping
  aside follows the way from `at - aside`; going round uses a short `Plot.way_near` search; glances favour friends' work;
  dusk is 17.5 to 18.5 o'clock for now.
- 17 December 2026, bench on this PC (RX 7900 XTX), `tests/bench_people.gd`, against the design's marks:
  - 20 strangers and 6 of us: slowest 1 in 100 frames 4.6 ms (mark 16.7, met). Posing 1.18 ms. Host stepping 0.46 ms on
    average and 1.75 ms at most (marks 1 and 4, met). 13 draw calls a person (mark 25, met).
  - 40 strangers and 10 of us: slowest 1 in 100 frames 8.9 ms (mark 33, met). Slowest frame 105 ms in the first second
    while everyone's bodies are made, 16.6 ms after (mark 50, missed at start-up only). Posing 2.34 ms (mark 3, met here,
    but not with three times the margin for a weak PC, so strangers more than 12 cells away are posed every other frame).
    Host stepping 1.23 ms on average (mark 1, narrowly missed) and 3.86 ms at most (mark 4, met).
  - One new driver 1.5 ms. A friend joining with 40 about 114 ms, for step 2 to beat.
  - Not measured: the weakest PC, and memory over the second hour.
- 17 December 2026, the owner, mid-build: people turned too suddenly. They now curve round corners.
- 17 December 2026, final review (one fresh reviewer): nothing critical. Fixed: looking backwards in the second half of a
  corner; waving now dusk only, about one in four, at a truck they face. Changelog no longer says nobody walks through
  anybody.
