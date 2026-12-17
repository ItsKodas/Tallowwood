# Parking, step 1: roadside bays. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Parking bays and long bays you build on the roadside strip, with a nose arrow, a who-parks-here setting (Anyone, Big
rigs, Deliveries, Closed), drivers that go to the best free bay, overflow onto the strip only where nothing's built behind,
a count of tonight's parking while placing, and delivery trucks that use delivery bays and drop the pallet beside them.

**Architecture:** A new static rules file, `rules/parking.gd` (`class_name Parking`), holds every parking rule so the host
and every PC agree. Bays on the strip are parallel, so cars still move along the road in one dimension: a bay is just a
fixed `spot` (its middle x) plus the bay's id. `Traffic` asks `Parking` where it may stop; the view learns which bay each car
is in from one extra number in the vehicle news.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`.

**Spec:** `D:/Projects/Plan Ahead/docs/superpowers/specs/2026-12-16-parking-design.md` (approved 16 December 2026). This plan
covers only its step 1 ("Roadside bays"). Steps 2 to 4 get their own plans after the owner has played step 1.

**Where to work:** the git worktree `C:/Users/koda/AppData/Local/Temp/claude/s/811211924648/scratchpad/wt-parking`, branch
`parking`. Paths below are relative to its `game/` folder. Read
`C:/Users/koda/AppData/Local/Temp/claude/s/811211924648/scratchpad/session-rules.md` before starting; its safety rules are
never broken.

## Global Constraints

- Saved names never change. New build names: `parking_bay`, `long_bay`. The bay setting is the build field `parks`, one of
  `"anyone"` (also what a missing field means), `"big_rigs"`, `"deliveries"`, `"closed"`.
- New build menu group: `"Parking"`, added at the end of `Things.CATEGORIES`.
- Sizes before turning (across, deep): `parking_bay` `Vector2i(2, 7)` (6 in the first draft; made 7 while building, see the ledger), `long_bay` `Vector2i(2, 12)`. Costs: `parking_bay`
  `{"gravel": 6}`, `long_bay` `{"gravel": 12}`. `hits` 0, `is_solid` false. (The design said 5 and 9; the plan review showed a
  car can't pull smoothly into a 5-long roadside bay beside a parked one. Sizes were Claude's call; the owner is told.)
- A bay fits a vehicle when `Traffic.LENGTHS[kind] <= bay length - 0.15`, so `parking_bay` (7) takes car, ute and truck (caravans and semis are kept to long bays), and
  `long_bay` (12) takes everything. The ambulance never uses bays.
- Pulling into or out of a bay never turns a car more than the existing 35 degree limit in
  `tests/test_highway.gd::test_they_turn_smoothly`. A bay whose neighbour's car leaves too little room counts as taken for
  now.
- The roadside strip is rows `y = -2` and `y = -1`. A bay on the strip must be turned lengthways along the road (turn 1 or 3),
  so its area is exactly those two rows. In step 1 bays can go **only** on the strip.
- Words, exactly (pixel text, Australian English, no he/she/they/them for a person):
  - Placing refusals: `"Bays go on the roadside or the land, not both"`, `"Roadside only for now. Driveways come next"`,
    `"Someone's parked there"`.
  - Bay kind: `"Parallel"`. Setting names: `"Anyone"`, `"Big rigs"`, `"Deliveries"`, `"Closed"`.
  - Count: `"Parks %d (was %d)"` when it changes, `"Parks %d"` when it doesn't.
  - Warnings: `"No room for a pallet"`, `"Big rigs is for long bays"`.
  - Orders: `NO_ROOM_BY_BAY := "There was nowhere beside the delivery bay to put a pallet down. Clear two tiles beside it, and it'll try again later."`
- No text overflows at 1090x617. Keep the dithered pixel dusk look. Comments in plain English. Anything read from a
  Dictionary or untyped expression gets an explicit type.
- With no bay a driver could use, everything behaves exactly as now. Every existing test keeps passing.
- Multiplayer: requests go through `Session.ask` / `Homestead.request`; state changes through `change()`. Works for up to 10
  players and people joining midway. Old saves load unchanged.
- Safety: `main.uses_router = false` before adding Main in any script or test. Test windows only through the scripts in
  session-rules.md. Never push.

## Review Focus

- A car pulling into a strip bay, or leaving one, must never overlap a car parked in the next bay along. Pinned in Task 3.
- A Closed bay, a Deliveries bay or a too-short bay must never take a customer's car, and must not stop customers parking
  on the strip as they do today. Pinned in Task 3.
- An overflow car must never stop on the strip in front of a build in the first 3 rows of land, or on top of a bay. Pinned
  in Task 3.
- A bay a car is parked in, or heading for, can't be taken up or moved. Pinned in Task 2.
- Someone joining midway sees parked cars in their bays; vehicle news stays small. Pinned in Task 5 (packed field test).

---

### Task 1: The parking rules

**Files:**
- Create: `rules/parking.gd`
- Modify: `rules/things.gd` (BUILDS, CATEGORIES, `can_share`)
- Test: `tests/test_parking.gd` (new)

**Interfaces:**
- Produces, all `static` on `class_name Parking`:
  - `const STRIP := Rect2i(0, -2, Plot.SIZE.x, 2)`; `const BAYS := ["parking_bay", "long_bay"]`
  - `const SETTINGS := ["anyone", "big_rigs", "deliveries", "closed"]`, `const NAMES := {"anyone": "Anyone", ...}`
  - `const BEHIND_ROWS := 3` (overflow: nothing built in land rows 0..2 behind a car)
  - `is_bay(what: String) -> bool`
  - `length_of(what: String) -> float` (6.0 or 12.0)
  - `is_on_strip(build: Dictionary) -> bool` (area inside STRIP)
  - `setting(build: Dictionary) -> String` (`build.get("parks", "anyone")`)
  - `fits(what: String, kind: String) -> bool`
  - `is_for(build: Dictionary, kind: String) -> bool`: anyone → every kind but `"ambulance"`; big_rigs → `"caravan"`,
    `"semi"` and only on a `long_bay`; deliveries → `"truck"`; closed → none.
  - `usable(state: Dictionary, kind: String) -> Array[int]`: ids of finished (`left <= 0`) bays on the strip that are for
    and fit this kind, smallest bay kind first, then by id. For `"truck"`: Deliveries bays first, then Anyone bays.
  - `spot_of(build: Dictionary) -> float` (middle x of its area)
  - `nose(build: Dictionary) -> Vector2` (always `Vector2.LEFT` on the strip: traffic on this side goes towards x 0)
  - `kind_words(build: Dictionary) -> String` (`"Parallel"` on the strip)
  - `is_clear_behind(state: Dictionary, x: float, kind: String) -> bool`: no build whose category isn't `"Ground"` or
    `"Parking"` has a cell in `Rect2(x - length/2, 0, length, BEHIND_ROWS)`, and no bay on the strip overlaps
    `[x - length/2, x + length/2]`.
  - `capacity(state: Dictionary) -> int`: how many cars fit tonight (see Step 5).
  - `count_words(state: Dictionary, build: Dictionary, id := 0) -> String`: `capacity` with and without `build`, as
    `"Parks %d (was %d)"` or `"Parks %d"`. The "with" state is a copy whose builds have `build` merged with `{"left": 0}`
    (previews from `Homestead.where()` have no `left`) under `id`, replacing the build being moved, or under a new key when
    `id` is 0, so a moved bay isn't counted twice.
- Things: `BUILDS.parking_bay` = `{"name": "Parking bay", "in": "Parking", "cost": {"gravel": 6}, "hits": 0, "size": Vector2i(2, 6),
  "is_solid": false, "about": "One car, ute or delivery truck. Goes beside the road."}`; `BUILDS.long_bay` the same with
  `"Long bay"`, `{"gravel": 12}`, `Vector2i(2, 12)`, `"about": "Room for a caravan or a semi. Goes beside the road."`.
  `can_share(one, other)` returns false if either is in `"Parking"`.

- [ ] **Step 1: Write the failing tests** in `tests/test_parking.gd` (extends `res://tests/helper.gd`, same style as
  `tests/test_traffic.gd`):
  - `test_bays_fit_by_length`: `Parking.fits("parking_bay", "truck")` true; `fits("parking_bay", "caravan")` false;
    `fits("long_bay", "semi")` true.
  - `test_who_a_bay_is_for`: for a `parking_bay` build with no `parks`: car true, ambulance false; `"big_rigs"` on a
    `long_bay`: semi true, car false; on a `parking_bay`: semi false; `"deliveries"`: truck true, car false; `"closed"`: all false.
  - `test_usable_takes_the_smallest_first`: state with a long bay (id 5) and a parking bay (id 9) on the strip →
    `usable(state, "car") == [9, 5]`; `usable(state, "semi") == [5]`; a deliveries parking bay and an anyone parking bay →
    the truck gets the deliveries one first.
  - `test_unfinished_and_land_bays_are_not_usable`: `left > 0`, or area off the strip → not in `usable`.
  - `test_paths_and_bays_never_share`: `Things.can_share("gravel_path", "parking_bay")` false;
    `can_share("gravel_path", "crate")` still true.
  - `test_clear_behind`: crate at cell (20, 1) → `is_clear_behind(state, 20.5, "car")` false, at x 30 true; a gravel path at
    (20, 1) → true; a strip bay covering x 28..33 → `is_clear_behind(state, 30.0, "car")` false.
  - `test_count_changes_with_the_first_bay` (the "was" number must equal how many cars `Traffic` really fits; check it by
    adding cars that want wood until one drives on): empty land with a sign → `capacity` equals the old strip count; with a crate row
    built along rows 0..2 and one bay added, `count_words` reads `"Parks %d (was %d)"` with the first number smaller.

- [ ] **Step 2: Run them to see them fail.** `bash S/prun/tw.sh <worktree> parking` → errors, `Parking` not found.

- [ ] **Step 3: Add the two builds and `"Parking"` to `rules/things.gd`, and the `can_share` rule.**

- [ ] **Step 4: Write `rules/parking.gd`** with the interfaces above. Plain-English comments; typed reads from dictionaries.

- [ ] **Step 5: `capacity(state)`.** Fill an empty road with made-up parked cars the way traffic really does. Start with one
  made-up car in each usable bay (`{"kind": "car", "doing": Traffic.PARKED, "spot": spot_of(bay), "bay": id}`). Then go
  through `Traffic.SPOTS` round the nearest finished sign's middle x (or `Plot.START.x` with none), clamped to
  `4.0 .. Plot.SIZE.x - 4.0`, in order, adding a made-up car at each place where every made-up car passes
  `Traffic._leaves_room(other, car, spot)` and, when there are usable bays, `is_clear_behind(state, spot, "car")`. The count
  is how many made-up cars there are.

- [ ] **Step 6: Run the tests.** `bash S/prun/tw.sh <worktree> parking` → all pass. Then `side_marks map building` still pass.

- [ ] **Step 7: Commit** (`git add game/rules/parking.gd game/rules/things.gd game/tests/test_parking.gd`), message
  "Parking bays: the rules", with the Co-Authored-By line.

### Task 2: Placing bays on the strip, the bay setting, and keeping parked bays

**Files:**
- Modify: `sim/homestead.gd` (`why_not_there`, `request`, `_take_down`, `_move`)
- Modify: `sim/traffic.gd` (only `is_parked_in(bay: int) -> bool`)
- Test: `tests/test_parking.gd`

**Interfaces:**
- Consumes: Task 1's `Parking`.
- Produces:
  - `Homestead.why_not_there` allows a bay whose area is exactly on `Parking.STRIP`; refuses, in this order: a bay partly on
    the strip and partly on land (including any bay turned across the road there) → `"Bays go on the roadside or the land,
    not both"`; a bay wholly on land → `"Roadside only for now. Driveways come next"`. Nothing that
    isn't a bay may go on the strip (unchanged `NOT_CLEAR`).
  - Request `"parking"` with args `{"id": TYPE_INT, "parks": TYPE_STRING}` → `Homestead.set_parking(name: String, id: int,
    parks: String) -> String`: `NONSENSE` unless the build exists, is a bay and `parks` is in `Parking.SETTINGS`;
    `"Big rigs is for long bays"` for big_rigs on a parking bay; otherwise `set_build(id, {"parks": parks})` and
    `change({"do": "parking", "by": name, "id": id})`.
  - `Traffic.is_parked_in(bay: int) -> bool`: any vehicle whose `bay` is that id (heading there, parked or leaving).
  - Taking up or moving a bay with `is_parked_in` true → `"Someone's parked there"`.

- [ ] **Step 1: Write the failing tests.** Building is only allowed within `Homestead.BUILD_REACH` of the builder, so every
  test puts SAM near first with `land.stand(SAM, Vector2(x, 0.5))`.
  - `test_a_bay_goes_on_the_strip`: `build(SAM, "parking_bay", Vector2i(10, -2), 1)` gives an id; the same at turn 0 gives
    0 with `why_not_here` == `"Bays go on the roadside or the land, not both"`; at `Vector2i(10, 4)`, turn 1 →
    `"Roadside only for now. Driveways come next"`; a crate at `Vector2i(10, -1)` still can't go.
  - `test_setting_a_bay`: `land.request(SAM, "parking", {"id": bay, "parks": "closed"})` == `""` and the build's `parks` is
    `"closed"`; `"parks": "valet"` → `Homestead.NONSENSE`; `"big_rigs"` on a parking bay → `"Big rigs is for long bays"`.
  - `test_cant_take_up_a_bay_in_use`: a vehicle dictionary with `"bay": id` in `land.traffic.vehicles` → `take_down` and
    `move` requests give `"Someone's parked there"`; with it gone, they succeed.
- [ ] **Step 2: Run; see them fail.**
- [ ] **Step 3: Implement** the placement rules (before the `is_land` check, since strip cells aren't land), the request,
  and the two refusals. `Plot.is_land` itself doesn't change.
- [ ] **Step 4: Fix `tests/test_homestead.gd::test_taking_down_gives_it_all_back`**, which builds every build at (24, 2),
  turn 0: bays go at (24, -2), turn 1. Run `parking building moving homestead` → pass.
- [ ] **Step 5: Commit** "Parking bays go on the roadside, and say who they're for".

### Task 3: Drivers park in bays, and overflow onto the strip

**Files:**
- Modify: `sim/traffic.gd`
- Test: `tests/test_parking.gd` (traffic tests use `drive()` and `open_up()` copied from `tests/test_traffic.gd`)

**Interfaces:**
- Consumes: `Parking.usable`, `spot_of`, `is_clear_behind`, `Traffic.is_parked_in`.
- Produces:
  - Every vehicle dictionary gets `"bay": 0` in `add()`; `bay` is the bay's id while it's heading for, parked in or leaving
    a bay.
  - `const DECIDES_BEFORE := 14.0`; `func _can_decide(vehicle: Dictionary, at: float) -> bool`: `vehicle.x > at and
    (vehicle.x - at < READS_FROM or (not Parking.usable(state, vehicle.kind).is_empty() and vehicle.x < Plot.SIZE.x +
    DECIDES_BEFORE))`. Used in place of the `vehicle.x - at < READS_FROM` checks in `_think_about_work`,
    `_think_about_eating`, `_sign_ahead` (the read case), `_rest_sign_ahead`, and in `_think_about_unloading` in place of
    its `PICKS_FROM` check whenever the truck has usable bays.
  - `static func _leaves_room(other: Dictionary, vehicle: Dictionary, spot: float, in_bay := false) -> bool`: the deciding
    car's turn lengths are the bay ones when `in_bay`, and `other`'s when `other.bay != 0`. `sim/rescue.gd:108` keeps
    calling it without `in_bay`.
  - When a LEAVING car turns back into DRIVING, its `bay` goes back to 0, so the bay is free again at once.
  - `func places_for(vehicle: Dictionary, near: Vector2) -> Array`: best first, each `{"spot": float, "bay": int}`. With
    usable bays: free ones (not `is_parked_in`, reachable as `spots_for` checks distance, and leaving room by the bay turn
    lengths), smallest kind first, then nearest `near`; after them, `spots_for(vehicle, near.x)` filtered by
    `Parking.is_clear_behind` with `bay` 0. With none usable: `spots_for(vehicle, near.x)` exactly as now, `bay` 0.
  - `func _pull_in(vehicle: Dictionary, place: Dictionary, extra := {}) -> void` merges `doing`, `spot`, `bay`, and extra.
  - Turns in and out of a bay are tighter: `const BAY_ROLLS_ON`, `BAY_TURNS_IN`, `BAY_TURNS_OUT` (dictionaries by kind,
    tuned so the overlap and smoothness tests pass; with 6-long bays a car needs a turn of about 4.7 tiles to stay under
    35 degrees, and `ROLLS_ON + TURNS * CLEAR_AFTER` must stay under the 3-tile gap; work the numbers out before tuning).
    `static func across(kind, way, doing, spot, x, in_bay := false) -> float` uses them when `in_bay`.
  - `func _target(vehicle: Dictionary, wanted: Array, fallback: float) -> Vector2` (`_think_about_stopping` empties
    `vehicle.wants` before it parks, so it passes `wanted`), what they came for: for shoppers the middle of the
    nearest finished storage holding a wanted item, for the hungry their counter, for resters the nearest free good seat
    (`_free_good_seats`), otherwise `Vector2(fallback, 0.0)`.
  - Resting keeps "room for one more": it needs `places_for(...).size() >= 2`, as now with `spots`.
  - The ambulance and `Highway.add_guest` never use bays (the ambulance doesn't go through `places_for`).

- [ ] **Step 1: Write the failing tests:**
  - `test_cars_park_in_a_bay_not_by_the_sign`: `open_up(["wood"], ...)`, a parking bay at x 30 on the strip; a car that
    wants wood ends `PARKED` with `bay` == that id and `spot` == `Parking.spot_of(bay)`.
  - `test_closed_and_delivery_bays_leave_customers_alone`: the only bay closed (then deliveries) → the car parks on the strip
    near the sign as today (`bay` 0), proving these don't switch on the overflow rules.
  - `test_overflow_keeps_off_nice_spots`: one bay, already taken; a bench in row 1 right behind the sign → the next car's
    spot is never within the bench's x span ± half a car, and is `is_clear_behind`.
  - `test_cars_leave_long_bays_for_rigs`: one long bay and one parking bay, a car comes → it takes the parking bay.
  - `test_neighbouring_bays_never_touch`: three parking bays end to end; three cars park one after another and then leave;
    every 0.05 s their boxes never overlap. Each box is `Box.of(Vector2(x, y), Vector2(LENGTHS[kind], 1.5), heading)` with
    the heading from the slope of `across` between x and x + 0.1.
  - `test_bays_turn_smoothly`: the same check as `test_highway.gd::test_they_turn_smoothly`, for a car pulling into and out
    of a bay: never more than 35 degrees.
  - `test_far_bays_are_reached`: a bay at x 40 and the sign at x 20 → the car still parks in it.
  - `test_no_bays_is_exactly_as_before`: run `tests/test_traffic.gd` unchanged (Step 4).
- [ ] **Step 2: Run; see them fail.**
- [ ] **Step 3: Implement** `places_for`, `_pull_in`, `_can_decide`, `_target`, bay turn lengths, and switch the six places
  that call `spots_for` (`_think_about_work`, `_think_about_eating`, `_think_about_resting`, `_think_about_stopping`,
  `_think_about_unloading`, the last only for its no-bay case until Task 4) to `places_for`. `_leaves_room` uses the bay
  turn lengths for whichever car is in a bay.
- [ ] **Step 4: Run** `parking traffic rest kitchen staff orders rescue` → all pass.
- [ ] **Step 5: Commit** "Drivers park in the best free bay, and overflow only where nothing's behind".

### Task 4: Delivery bays

**Files:**
- Modify: `sim/orders.gd`, `sim/traffic.gd` (`_think_about_unloading`)
- Test: `tests/test_parking.gd`

**Interfaces:**
- Produces:
  - `static func Orders.room_in(state: Dictionary) -> Dictionary` (today's `room()` body, using `Plot.blocked(state)`);
    `room()` calls it with the host's state.
  - `static func Orders.place_in(state: Dictionary, x: float, among: Dictionary, spots: Array) -> Dictionary` (today's
    `place_by` body; `_is_planned` made static on `state`); `place_by(x, among)` calls it with `land.spots_here()`.
  - `static func Orders.has_pallet_room(state: Dictionary, bay: Dictionary) -> bool` = `not place_in(state,
    Parking.spot_of(bay), room_in(state), []).is_empty()`.
  - `const NO_ROOM_BY_BAY` (words in Global Constraints). `put_off` treats it like `NO_ROOM_FOR_IT`.
  - The truck, when it has usable bays: the first free one (in `usable` order) where `place_by(spot)` isn't empty; else an
    overflow place from `places_for` (strip, clear behind) where `place_by` isn't empty; else `put_off(order,
    NO_ROOM_BY_BAY)` if a free usable bay had no room beside it, or `NO_PARKING` if every bay was taken. With no usable bays:
    today's behaviour exactly.
- [ ] **Step 1: Write the failing tests:**
  - `test_the_truck_uses_the_delivery_bay`: an anyone bay at x 12 and a deliveries bay at x 34; `land.traffic.send_truck`
    for a paid order → the truck parks with `bay` == the deliveries bay and the pallet's middle is within
    `Orders.ALONG` of x 34.
  - `test_the_truck_waits_when_bays_are_full`: the only deliveries bay taken by a parked truck and no overflow room → put
    off with `NO_PARKING`, not `NO_ROOM_BY_BAY`.
  - `test_no_room_by_the_bay`: crates fill rows 0..4 along x 28..42 beside the only (deliveries) bay → the order is put off
    with `NO_ROOM_BY_BAY`, and `Orders.has_pallet_room(state, bay)` is false.
- [ ] **Step 2: Run; see them fail.** **Step 3: Implement.** **Step 4: Run** `parking orders traffic` → pass.
- [ ] **Step 5: Commit** "Delivery trucks use delivery bays".

### Task 5: Seeing bays: the look, the news, placing marks, the map, the panel

**Files:**
- Modify: `view/build_look.gd` (meshes `parking_bay`, `long_bay`: a flat gravel slab 0.02 high over the whole area with
  cream painted lines on its two short ends and road-side long edge, in `Paint` colours; and in `standing_at`, a bay on the
  strip stands shifted towards the road so its middle line is at `Plot.LAYBY`, where cars stand, so the built bay, the
  placing ghost and clicks all agree)
- Modify: `sim/traffic.gd` `packed()` and `view/highway.gd` `hear()`/`step()`/`_steer()`: `VEHICLE_FIELDS := 9`, the 9th
  field is `bay`; the view passes `bay != 0` to `Traffic.across` as `in_bay`. `add_guest` sets `bay` 0. The two other
  places that build 8-number vehicle news get a 9th `0.0`: `view/first_look.gd::_traffic` and the `one` lambda in
  `tests/test_highway.gd`.
- Modify: `view/highway.gd`: `func bays_in_use() -> Dictionary` (`{bay id: true}` from the news). `Hands._why_not_hold`
  and the take-down cursor use it to show `"Someone's parked there"` before anyone asks the host.
- Modify: `view/side_marks.gd`: `arrows_for` adds the nose arrow (`Parking.nose`) in the middle of a bay, colour `FRONT`;
  `tiles_for` marks the road row `y = -3` beside a strip bay green (special-cased: `Plot.can_walk_on` is false there, so
  the normal rule would grey it) (`COLORS[Things.ANYONE]`) as where cars get in; `words`
  for a bay gives `"Parallel. Anyone. Parks 6 (was 10)"` style text (kind, setting name, `Parking.count_words`), plus
  `"No room for a pallet"` for a Deliveries bay without room. For any other build with a cell in rows 0..2, when
  `Parking.usable(state, "car")` isn't empty, `words` adds the count.
- Modify: `view/screen/map_view.gd`: `KINDS["Parking"]`, a bay drawn as its area with the nose arrow
  (`SideMarks.arrow_shape`) with the arrow coloured by setting so who it's for shows without words (Anyone cream, Big rigs amber, Deliveries blue, Closed hatched over with `_hatch`); `view/panels/build_menu.gd`
  `TAB_ICONS["Parking"] = "parking"`; `view/screen/icon_pictures.gd` a `"parking"` picture (white P on blue, the Australian
  parking sign) drawn in the same grid as the others.
- Create: `view/panels/parking_panel.gd` (`class_name ParkingPanel extends ChunkyPanel`, modelled on `menu_panel.gd`):
  title `"Who parks here?"`, one `ChunkyButton` per setting with `is_main` on the current one (Big rigs only on long bays),
  the kind words, `"No room for a pallet"` when it applies, and `Done`/E. Buttons send `Session.ask("parking", {"id": id,
  "parks": setting})`.
- Modify: `view/main.gd` (click a bay → `_open(ParkingPanel.new(id))`; hint `"Click to choose who parks here"`) and
  `view/hands.gd` (`can_use` includes bays; `keeps_placing` includes `"Parking"`, so holding the button lays a row of bays).
- The map part is the small piece of the design's step 2 that step 1 needs, because the map draws every build by its group
  and would have no colour for `"Parking"`.
- Test: `tests/test_parking.gd`, `tests/test_side_marks.gd`, `tests/test_map.gd`, `tests/test_ui_size.gd`

- [ ] **Step 1: Write the failing tests:**
  - `test_news_says_which_bay`: after a car parks in a bay, `land.traffic.packed().vehicles.size()` is a multiple of 9 and
    the 9th number is the bay's id.
  - In `test_side_marks.gd`: `SideMarks.arrows_for(bay)` has one arrow pointing `Vector2.LEFT`; `words(bay)` begins
    `"Parallel. Anyone."`.
  - No panel test exists to copy, so fitting is checked in the Step 5 picture at 1090x617: the panel, and all 10 build
    menu tabs in the 470-wide build menu.
- [ ] **Step 2: Run; see them fail.** **Step 3: Implement.** Run `godot_console --headless --path <worktree>/game --import`
  after adding the new files.
- [ ] **Step 4: Run** `parking side_marks map ui_size highway arrival title` → pass.
- [ ] **Step 5: One picture check.** A kit `S/prun/park_bays.gd` (copy `kit43.gd`): a sign, two parking bays and a long
  bay on the strip, one Deliveries, cars parked, and the placing marks of a bay. `T=100 bash S/prun/playw.sh <worktree>
  park_bays`, with the window at 1090x617. Look at the shots: lines line up with parked cars, arrow and words readable,
  the panel and the build menu's 10 tabs fit, nothing overflows.
- [ ] **Step 6: Commit** "Bays have a look, a panel, placing marks and a place on the map".

### Task 6: Finish

- [ ] **Step 1:** Add under "0.3.0 (not out yet)" in `game/CHANGELOG.md`, in the file's style:
  - "Parking bays and long bays go beside the road. Drivers pick the best free bay for what they came for."
  - "Click a bay to say who parks there: anyone, big rigs, deliveries or nobody. Delivery trucks use delivery bays and leave
    the pallet beside them."
  - "Once you have bays, cars that find them full only stop where nothing's built behind them. Placing a bay shows how many
    can park tonight."
- [ ] **Step 2:** Run the whole suite in batches of 7 (every `tests/test_*.gd`), all pass.
- [ ] **Step 3: Commit** "Parking step 1: changelog".
