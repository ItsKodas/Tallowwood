# Car parks, step 1: lay it out. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Driveway you paint (tile by tile, or a line or rectangle with Shift and Ctrl+Shift) and car spaces you put on it.
The game works out a lane map from them, paints white lines, arrows and a dashed centre line, and greys out what cars
couldn't use, saying why. The roadside count changes with every crossing of the strip, and the parking bay leaves the build
menu. No car uses a car park yet.

**Architecture:** A new static rules class, `rules/lane_map.gd` (`class_name LaneMap`), works the lane map out from tile
numbers only, in tile order, on every PC, so nothing new is saved or sent. It keeps the maps it has made until a driveway or
car space changes (`Homestead.apply` tells it), so asking every frame is free. `rules/parking.gd` gains the placing rules
for driveway and car spaces on the strip and the land, and the kept-clear columns beside each crossing. One view node,
`view/car_park_look.gd` (`CarParkLook`), draws the driveway surface, lines and arrows from a `LaneMap`. While placing,
`Hands` names the ghosts and `LaneMap.preview` makes the map with them in, so the preview is the same map as the real one.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`.

**Spec:** `D:/Projects/Plan Ahead/docs/superpowers/specs/2026-12-17-car-parks-design.md` (approved 17 December 2026, with
one-way lanes later). This plan covers only its step 1, "Lay it out". Steps 2 to 5 get their own plans.

**Where to work:** a new git worktree on a new branch `car-parks`, made from `main` when building starts, in
`D:/Projects/Plan Ahead/.worktrees/car-parks`. **`.worktrees` is not ignored by git today** (the root `.gitignore` has only
`.godot/`, `dist/`, `.superpowers/`), so first add the line `.worktrees/` to `D:/Projects/Plan Ahead/.git/info/exclude`
(local only, nothing to commit), then
`git -C "D:/Projects/Plan Ahead" worktree add .worktrees/car-parks -b car-parks main`.
Paths below are relative to its `game/` folder. `S` is `C:/Users/koda/AppData/Local/Temp/claude/s/811211924648/scratchpad`
(picture kits only); `W` is `D:/Projects/Plan Ahead/.worktrees/car-parks`.

## Global Constraints

- Saved build names never change. New build names: `driveway`, `car_space`. `parking_bay` and `long_bay` keep theirs.
- `driveway`: `{"name": "Driveway", "in": "Parking", "cost": {"gravel": 1}, "hits": 0, "size": Vector2i(1, 1), "is_solid": false,
  "about": "Where cars drive. Lay it across the roadside for a way in. Shift drags a line, Ctrl and Shift a rectangle."}`.
- `car_space`: `{"name": "Car space", "in": "Parking", "cost": {"gravel": 2}, "hits": 0, "size": Vector2i(2, 4), "is_solid": false,
  "about": "One car or ute. Goes on driveway, its open end facing a lane."}`. Its front (open end) is `Plot.side_way("front", turn)`.
- Both go in `Things.BUILDS` before `parking_bay`, so the Parking tab reads Driveway, Car space, Long bay.
- Step 1 is two-way only (owner): every lane is two-way, every opening is both a way in and a way out. Sizes (my call,
  builder may tune): `LaneMap.ONE_WAY := 3`, `TWO_WAY := 6`, `TOO_WIDE := 9` (a lane square this big is an open area).
  Strip: `Parking.STRIP_MOST := 8` columns per crossing, `RUNS_APART := 4` columns of roadside between crossings,
  `TURN_ROOM := 2` columns kept clear either side of a crossing.
- Car spaces don't count in `Parking.capacity` until step 2, when cars use them.
- Words, exactly. Spec's: `"No way in"`, `"Doesn't face a lane"`, `"Two-way needs %d wide (this is %d)"`,
  `"Too wide for a lane: add spaces or narrow it"`, `"Too narrow to drive through"`, `"Parks %d (was %d)"`, `"Parks %d"`,
  `"Big rigs: nowhere to stop"`, `"%d spaces unused: %s"` (`"No way out"` comes with one-way lanes in step 5). Mine:
  `"1 space unused: %s"`, `"%d more spaces unused"`, `"Driveway crosses the roadside at most 8 wide"`,
  `"Leave 4 tiles of roadside between driveways"`, `"Leave 2 tiles beside a driveway for turning"`,
  `"Car spaces go on driveway"`, `"Car spaces go on the land, not the roadside"`, `"Take up the car space first"`,
  `"Take up the driveway first"`, `"Driveway, kept clear"`, `"Car space"`,
  `"No parking yet. Lay driveway and car spaces from the Parking tab of the build menu."`, and `Parking.ROADSIDE_ONLY`
  becomes `"Bays only go beside the road"`.
- All game text is pixel text. Nothing overflows at the smallest window, 1090×617. No real brand names. No he/she/they in
  game text. Keep the One Dusk dithered pixel look; lines in the cream `BuildLook.BAY_LINE`.
- Old saves load and play as before: built `parking_bay`s keep working, can be moved and taken down; only the build menu
  stops offering them (`"is_retired": true`).
- The host decides everything: requests go through `Session.ask` / `Homestead.request`, state changes through `change()`.
  Every PC works out the same lane map from tile numbers only, in tile order (y, then x; neighbours in `Plot.SIDES` order),
  never build ids or the order builds were placed. A test shuffles build order. Works for up to 10 players and joiners,
  who work the map out themselves.
- Speed: a full car park is about 6,000 builds. Nothing goes over every build every frame for car parks. Work done once per
  change (making a map, laying out a drag) stays within about 16 ms on a full land; timing tests print the number.
- Tests are `.gd` files in `tests/`, `extends RefCounted` (here via `res://tests/helper.gd`), with `func test_x(t)` using
  `t.eq`, `t.ok` and `t.near`. Run a few (from `$W/game`):
  `mkdir -p tests/mine; cp tests/test_X.gd tests/mine/; APPDATA=$S/prun/appdata-car-parks timeout 500 godot_console --headless --path . --audio-driver Dummy -s tests/run.gd -- res://tests/mine 300; rm -r tests/mine`.
  Below, "run `car_parks parking`" means copy `tests/test_car_parks.gd` and `tests/test_parking.gd` and run that.
  Run all with `-- res://tests 300`. A new `class_name` needs `godot_console --headless --path . --import` first; commit the
  new `.gd.uid` files with their scripts.
- Keep each file's line endings. Every file this plan touches is LF today.
- Commit only named paths. Messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Never commit
  `override.cfg`, `.godot/` or `tests/mine/`.
- Seeing it in the game: pictures from a kit script on the side monitor via `T=100 bash $S/prun/playw.sh $W <kit>`, which
  runs with `--position 4640,90` and a temporary `override.cfg` holding `[display]\nwindow/size/no_focus=true`, never
  committed. Kits set `Session.folder = "user://car_park_tests/"` before hosting. Close any Godot left running by its
  process id.
- Comments in plain English. Anything read from a Dictionary or an untyped expression gets an explicit type.

## Review Focus

- **Two PCs, or one land built in a different order, must show the same arrows and the same grey spaces.** Pinned in Task 2
  (`test_same_map_whatever_order_it_was_built`).
- **A friend takes up driveway in the middle of a lane: the spaces it cut off go grey, saying why, on every PC, and the view
  redraws without anyone re-placing anything.** Pinned in Task 2 (`test_a_broken_lane_greys_what_it_cut_off`,
  `test_the_map_is_kept_until_the_layout_changes`) and Task 5 (`test_look_follows_the_map`).
- **Two lanes that only touch at one tile must not count as joined.** Pinned in Task 2 (`test_a_pinch_isnt_a_way`).
- **A rectangle dragged across the strip wider than 8, or beside a bay: the host builds only what the rules allow, and the
  marks shown while dragging said exactly that.** Pinned in Task 4 (`test_a_rectangle_keeps_the_strip_rules`,
  `test_known_gives_the_same_answers`).
- **The biggest land covered in car park, with as many crossings as allowed: placing and dragging stay smooth.** Pinned in
  Task 2 (`test_the_biggest_car_park_is_quick`) and Task 4 (`test_a_big_drag_is_quick`).

---

### Task 1: Driveway and car spaces as builds, and the rules for the strip

**Files:**
- Modify: `rules/things.gd` (`BUILDS`, `FACES`, `can_share`, `builds_in`, new `is_retired`, `lies_flat`)
- Modify: `rules/parking.gd`
- Modify: `sim/homestead.gd` (`why_not_there`, `why_not_move`, `_move`, `_take_down`)
- Modify: `sim/carpentry.gd` (`why_not`: no floor over driveway or a car space)
- Modify: `sim/traffic.gd` (`_why_no_room`)
- Modify: `tests/test_homestead.gd` (`test_taking_down_gives_it_all_back`)
- Test: `tests/test_car_parks.gd` (new; copy `put()` from `tests/test_parking.gd`)

**Interfaces:**
- Produces, on `Things`:
  - `static func is_retired(what: String) -> bool` (`BUILDS[what].get("is_retired", false)`); `builds_in` leaves retired
    builds out. `parking_bay` gets `"is_retired": true`.
  - `static func lies_flat(what: String) -> bool`: `BUILDS[what].in == "Ground" or what == "driveway"`. What lies flat is
    picked after what stands on it (Task 6 uses it).
  - `can_share(one, other)`: `driveway` with `car_space` (either way round) → true; otherwise anything in `"Parking"` → false,
    as now. `"car_space"` is added to `FACES`.
- Produces, on `Parking` (all `static`):
  - `const DRIVEWAY := "driveway"`, `const SPACE := "car_space"`, the strip constants and words in Global Constraints.
  - `is_car_park(what: String) -> bool`.
  - `strip_of(state: Dictionary, moving := 0, plans := true) -> Dictionary`: `{"columns": {x: true}, "bays": Array[Vector2i]}`:
    columns with driveway in either strip row (built, and planned in `state.wanted` when `plans`), leaving out build
    `moving`, and each strip bay's columns as `Vector2i(from, to)`, `to` exclusive.
  - `crossings(columns: Dictionary) -> Array[Vector2i]`: the runs of those columns, left to right, `to` exclusive.
  - `why_not_cross(strip: Dictionary, x: int) -> String`: with column x added, its run is wider than `STRIP_MOST` →
    `CROSS_ONLY`; fewer than `RUNS_APART` columns between it and another run → `KEEP_APART`; a bay within `TURN_ROOM`
    columns of the run → `ROOM_TO_TURN`; else `""`. Planned driveway counts, so plans can't add up past 8.
  - `why_not_put(state: Dictionary, build: Dictionary, moving := 0, strip := {}) -> String` (replaces `why_not_put(build)`;
    `strip` is `strip_of(state, moving)` when not given), for anything in `"Parking"`:
    - bay: today's rule, then `ROOM_TO_TURN` if any crossing comes within `TURN_ROOM` columns of its columns.
    - driveway on the land → `""`; on `STRIP` → `why_not_cross(strip, cell.x)`; elsewhere → `Homestead.NOT_CLEAR`.
    - car space: any cell off the land → `ON_LAND`; any cell without a finished driveway (other than `moving`) → `ON_DRIVEWAY`.
    - driveway or car space on a cell where a floor is planned (`state.plans`) → `const FLOOR_PLANNED := "A floor's planned
      here"` (after review: otherwise a friend's driveway makes a planned house impossible to finish, since floors now refuse
      driveway). Test `test_no_driveway_on_a_planned_floor`: a planned `timber_floor` at (12, 12) → driveway there gives
      `FLOOR_PLANNED`; driveway at (13, 12) gives `""`.
  - `driveway_ends(state: Dictionary) -> Dictionary`: `{x: true}` for every built crossing column (`strip_of(state, 0,
    false)`) and `TURN_ROOM` either side, on the land's width. `kept_clear(state, marks, paths)` merges it in whenever `paths`
    is true, so traffic never stops there.
  - `why_not_lift(state: Dictionary, id: int) -> String`: `SPACE_ON_IT` for a driveway with a car space over its cell, else `""`.
  - `const TAKE_UP_FIRST := "Take up the driveway first"`.
  - `is_clear_behind` ignores everything in `"Parking"` (driveway and spaces are ground, like paths), not only bays.
- Produces, in `Homestead`: `why_not_there` sends everything in `"Parking"` to `Parking.why_not_put(in_state, build, moving)`
  in place of today's bay branch, and treats `"Parking"` like `"Ground"` for `Carpentry.ON_A_FLOOR`. `_take_down`, `_move`
  and `why_not_move` return `Parking.why_not_lift` when it isn't `""`.
- `Carpentry.why_not` for a floor cell returns `Parking.TAKE_UP_FIRST` when anything in `"Parking"` is on it (today it only
  checks wild, soil and campfires, and building a floor only clears `"Ground"` builds, so a floor would bury the driveway).
- `Traffic._why_no_room` blames paths (`Orders.NO_PARKING_PATHS`) when `path_ends` or `driveway_ends` isn't empty and the
  truck could have stopped without them.

- [ ] **Step 1: Write the failing tests** in `tests/test_car_parks.gd`. Building needs SAM within `BUILD_REACH`, so stand
  SAM near first (`land.stand(SAM, Vector2(x, 0.5))`), as `test_parking.gd` does.
  - `test_driveway_goes_on_land_and_across_the_strip`: `build(SAM, "driveway", ...)` gives an id at (10, 0), (10, -1),
    (10, -2); `why_not_here` for a crate, a gravel path and another driveway at (10, 0) is `Homestead.NOT_CLEAR`; driveway
    at (10, -3) is `NOT_CLEAR`.
  - `test_a_crossing_is_at_most_8_wide`: `put` driveway at x 10..17, y -2 → `why_not_here(driveway, (18, -2))` and
    `(18, -1)` are `Parking.CROSS_ONLY`; `(9, -1)` too.
  - `test_planned_crossings_count`: the same 8 tiles only planned (`land.change({"do": "wanted", ...})`) → `(18, -2)` is
    still `CROSS_ONLY`.
  - `test_crossings_keep_apart`: a run at x 10..13 → `(16, -2)` gives `Parking.KEEP_APART`, `(18, -2)` gives `""`.
  - `test_bays_leave_room_to_turn`: driveway at (20, -2) → a `long_bay` at (22, -2) turn 1 gives `Parking.ROOM_TO_TURN`,
    at (23, -2) gives `""`; with a bay at (23, -2), driveway at (21, -2) gives `ROOM_TO_TURN`.
  - `test_a_car_space_goes_on_driveway`: no driveway → `ON_DRIVEWAY`; driveway over (10..11, 4..7) → `""`; driveway
    missing one tile → `ON_DRIVEWAY`; at (10, -2) → `ON_LAND`; a second space overlapping → `NOT_CLEAR`.
  - `test_driveway_under_a_space_stays`: `take_down` and `move` on a driveway tile under a space give
    `Parking.SPACE_ON_IT`; once the space is taken down, both work.
  - `test_no_floor_over_driveway`: driveway at (10, 4) → `Carpentry.why_not(state, "timber_floor", Edges.of_cell((10, 4)),
    [])` is `Parking.TAKE_UP_FIRST`; at (11, 4), with nothing there, `""`.
  - `test_the_parking_bay_leaves_the_menu`: `Things.builds_in("Parking") == ["driveway", "car_space", "long_bay"]`;
    `parking_bay` still `build`s, `move`s and is in `Parking.usable(state, "car")`.
  - `test_the_roadside_keeps_clear_of_crossings`: driveway at (30..31, -2..-1) → `Parking.driveway_ends(state).keys()`
    sorted is `[28, 29, 30, 31, 32, 33]`, all in `kept_clear(state)`, none in `kept_clear(state, true, false)`.
  - `test_the_truck_blames_a_crossing`: `no_parking` on every column except a stretch just long enough for the truck round
    the sign, and a crossing in that stretch → `land.traffic._why_no_room({"kind": "truck", ...}, x, true)` is
    `Orders.NO_PARKING_PATHS`.
  - `test_driveway_isnt_built_behind`: driveway at (20, 1) → `Parking.is_clear_behind(state, 20.5, "car")` is true.
- [ ] **Step 2: Run `car_parks`; see them fail** (`driveway` isn't a build).
- [ ] **Step 3: Implement** the builds and `Things` helpers, then the `Parking` rules, then the `Homestead`, `Carpentry`
  and `Traffic` hooks.
- [ ] **Step 4: Fix `tests/test_homestead.gd::test_taking_down_gives_it_all_back`**: for `car_space`, `put` driveway over
  (24..25, 2..5) first, then build the space at (24, 2).
- [ ] **Step 5: Run `car_parks parking homestead building moving traffic orders`** → all pass.
- [ ] **Step 6: Commit** `game/rules/things.gd game/rules/parking.gd game/sim/homestead.gd game/sim/carpentry.gd
  game/sim/traffic.gd game/tests/test_homestead.gd game/tests/test_car_parks.gd`, "Car parks: driveway and car spaces, and
  the rules for the strip".

### Task 2: The lane map

**Files:**
- Create: `rules/lane_map.gd`
- Modify: `sim/homestead.gd` (`apply`: tell `LaneMap` when a driveway or car space changes)
- Test: `tests/test_car_parks.gd`

**Interfaces:**
- Consumes: `Parking.DRIVEWAY`, `Parking.SPACE`, `Parking.is_car_park`.
- Produces `class_name LaneMap extends RefCounted`:
  - `const ONE_WAY := 3`, `TWO_WAY := 6`, `TOO_WIDE := 9`, `ARROW_EVERY := 4`, `DASH_WIDE := 0.1`,
    `const GRID := Rect2i(0, -2, Plot.SIZE.x, Plot.SIZE.y + 2)` (the strip and the land); the words as consts:
    `NO_WAY_IN`, `NOT_FACING`, `TWO_WAY_NEEDS`, `OPEN_AREA`, `TOO_NARROW`, `UNUSED`, `UNUSED_ONE`, `MORE_UNUSED`,
    `const MOST_LINES := 3`.
  - `var drive := {}`: `{cell: true}`, every finished driveway tile.
  - `var lanes := {}`: `{cell: width}`, driveway not under a space; width is the side of the biggest all-lane square holding
    the cell, 1 to `TOO_WIDE`.
  - `var ways := {}`: `{cell: Array[Vector2i]}` for drivable cells (`TWO_WAY <= width < TOO_WIDE`): the side neighbours a
    car may move to, in `Plot.SIDES` order. A neighbour counts only when it's drivable and one all-lane `TWO_WAY` square
    covers both cells, so lanes that only touch at a tile aren't joined.
  - `var usable := {}`: `{cell: true}`, drivable cells reached along `ways` from any opening, in one search from all of them.
  - `var openings: Array[Dictionary]`, left to right: `{"from": int, "to": int, "wide": int, "why": String}`, one per run
    of driveway on strip row y -2 (where it meets the tarmac). In step 1 each is both a way in and a way out.
  - `var spaces := {}`: `{space cell: {"mouth": Array[Vector2i], "faces": Vector2i, "why": String}}`.
  - `var why_at := {}`: `{cell: String}` for every lane cell not in `usable`.
  - `var centre: Array[Rect2]` (dashes, flat, in ground units) and `var arrows: Array[Dictionary]` (`{"at": Vector2,
    "way": Vector2}`).
  - Later steps add to this, not here: step 2 adds routes from each opening and to it over `ways`; step 5 makes `ways`
    one-way, picks which openings are in and out, and adds "No way out".
  - `static func make(drive_cells: Array[Vector2i], spaces_at: Array[Dictionary]) -> LaneMap` (`spaces_at` are
    `{"cell", "turn"}`; both sorted into tile order first).
  - `static func changed() -> void` bumps a static layout number; `static func layout() -> int` reads it.
    `Homestead.apply` calls `changed()` on a `"build"` change whose old or new build is a car-park build. It runs on the
    host and on every PC, so all caches stay right.
  - `static func preview(state: Dictionary, ghosts: Array, moving := 0) -> LaneMap`: the map of `state` with `ghosts` (builds
    being placed, counted as finished) in, and build `moving` taken out. Keeps the last 4 maps, each with its `state.builds`
    (compared with `is_same`), `layout()`, `ghosts.map(Plot.place_of)` and `moving`. Only a miss goes over `state.builds`:
    it gathers the finished driveway cells and spaces (leaving out `moving`), adds the ghosts', and calls `make`. Nothing is
    copied. `static func of(state) -> LaneMap` is `preview(state, [])`.
  - `static func keep_left(way: Vector2i) -> Vector2i`: `Vector2i(way.y, -way.x)`, the side traffic going `way` drives on
    (going towards x 0 it's +y, as on the highway's near lane).
  - `static func mouth_of(space: Dictionary) -> Array[Vector2i]`: the two cells just in front of its open end.
  - `static func two_way_words(wide: int) -> String`: `TWO_WAY_NEEDS % [TWO_WAY, wide]`.
  - `func why_unused(space: Dictionary) -> String` (by `space.cell`; `""` if usable or unknown), `func usable_spaces() -> int`,
    `func unused_words() -> Array[String]`: spaces grouped by `why`, most first then by words, `"%d spaces unused: %s"` or
    `UNUSED_ONE`, the reason with its first letter lowered; past `MOST_LINES` the last line is `"%d more spaces unused"`.

- [ ] **Step 1: Write the failing tests.** A helper `sample(order_seed := -1)` lays one car park with `put()`: a crossing
  at x 20..25, y -2..-1; driveway x 20..25, y 0..9; a lane x 10..35, y 10..15; 13 spaces (turn 0) along y 16..19 from
  x 10, and 10 spaces (turn 2) along y 6..9 at x 10..19 and 26..35, all with driveway under them. With a seed it shuffles
  every `put` with `RandomNumberGenerator` first.
  - `test_lanes_are_the_driveway_left_over`: no space cell is in `lanes`; `lanes[Vector2i(15, 12)] == 6`;
    `lanes[Vector2i(22, -2)] == 6`.
  - `test_the_sample_is_all_used`: every `spaces[...].why == ""`, `usable_spaces() == 23`, `openings ==
    [{"from": 20, "to": 26, "wide": 6, "why": ""}]`; both mouth cells of each space are in `usable`.
  - `test_a_narrow_lane_says_how_wide`: the sample with the lane y 10..13 and the lower spaces at y 14..17 →
    `why_unused(space) == "Two-way needs 6 wide (this is 4)"` and `why_at[Vector2i(12, 11)]` the same.
  - `test_an_open_area_isnt_a_lane`: driveway 10×10 with no spaces, joined to the crossing → `lanes` there are
    `TOO_WIDE`, `why_at` is `OPEN_AREA`, nothing of it is `usable`.
  - `test_a_space_facing_grass`: a space whose mouth is off the driveway → `NOT_FACING`; one whose mouth would be on the
    strip → `NOT_FACING`.
  - `test_a_broken_lane_greys_what_it_cut_off`: the sample less the driveway at x 18..19, y 10..15 → the 8 spaces at
    x 10..17 give `NO_WAY_IN`, the 2 at x 18..19 give `NOT_FACING`, the rest `""`. And the sample less only (15, 12): no
    6-square fits west of it, so the spaces with a mouth cell at x 15 or less give `two_way_words(5)`, from x 16 on `""`.
  - `test_a_pinch_isnt_a_way`: lane squares x 10..15, y 10..15 and x 16..21, y 15..20 (touching only at (15, 15)–(16, 15)),
    the first joined to a crossing by driveway x 10..15, y -2..9 → every cell of both has width 6; `ways[Vector2i(15, 15)]`
    doesn't hold (16, 15); the second square isn't `usable` and its `why_at` is `NO_WAY_IN`.
  - `test_no_opening_means_no_way_in`: the sample without the crossing → `usable.is_empty()`, every space `NO_WAY_IN`.
  - `test_a_narrow_crossing`: a crossing 2 wide → `openings[0].why == TOO_NARROW`; 4 wide → `two_way_words(4)`.
  - `test_arrows_keep_left`: in column x 12 of the lane, the arrow with `way == Vector2.LEFT` is at y 14.5 and
    `Vector2.RIGHT` at y 11.5; on the way in (x 20..25) the arrow going `Vector2.DOWN` has the bigger x; centre dashes on
    the lane are centred on y 13.0; none are drawn where the two lanes meet (x 20..25, y 10..15).
  - `test_same_map_whatever_order_it_was_built`: for seeds 1, 2 and 3, `var_to_str` of `lanes`, `ways`, `usable`,
    `openings`, `spaces`, `why_at`, `centre` and `arrows` equal the unshuffled sample's.
  - `test_the_map_is_kept_until_the_layout_changes`: `LaneMap.of(state)` twice is the same object; after a crate is built,
    still the same; after a driveway tile is taken up, a different one. `preview(state, [ghost])` twice is the same object.
  - `test_the_biggest_car_park_is_quick`: back-to-back rows of spaces with 6-wide lanes between over the whole land, and as
    many 8-wide crossings as the strip rules allow → `usable_spaces() > 300`; `LaneMap.make` under 16 ms and `of` on a
    kept map under 1 ms (`Time.get_ticks_usec`, both printed).
- [ ] **Step 2: Run `car_parks`; see them fail.**
- [ ] **Step 3: Implement `rules/lane_map.gd`** and the `apply` hook. Work in `PackedInt32Array`s over `GRID` (index
  `(y + 2) * Plot.SIZE.x + x`), not dictionaries, then fill the public dictionaries in tile order. The algorithm, which the
  interfaces don't fix:
  1. Lane cells: driveway not under any space's area.
  2. Width: largest all-lane square with its bottom-right corner at each cell (`min(left, up, up-left) + 1`, capped at
     `TOO_WIDE`). A cell's width is the number of k in 1..`TOO_WIDE` for which some k-square covers it: spread the corners
     with square ≥ k left by k-1 and then up by k-1 (two running scans per k).
  3. Ways: prefix sums over the corners whose square is ≥ `TWO_WAY`. Two drivable side neighbours a and b are joined when
     some such corner lies in x `max(a.x, b.x)..min(a.x, b.x) + TWO_WAY - 1`, y `max(a.y, b.y)..min(a.y, b.y) + TWO_WAY - 1`.
  4. Openings: runs of lane cells on row -2, left to right. `why`: wide < `ONE_WAY` → `TOO_NARROW`; none of its cells
     drivable → `two_way_words` of its widest cell, or `OPEN_AREA`; else `""`.
  5. `usable`: one breadth-first search along `ways` from every drivable row -2 cell of every opening, seeded in x order.
  6. `why_at` for lane cells not usable: width < `TWO_WAY` → `two_way_words(width)`; ≥ `TOO_WIDE` → `OPEN_AREA`; else `NO_WAY_IN`.
  7. Spaces, by cell: a mouth cell not a lane or with y < 0 → `NOT_FACING`; widest mouth width < `TWO_WAY` →
     `two_way_words`; ≥ `TOO_WIDE` → `OPEN_AREA`; a mouth cell not `usable` → `NO_WAY_IN`.
  8. Marks, for usable cells: h and v are the usable runs across and down through it, w its width. Along x where
     `v <= w and h > w`, along y where `h <= w and v > w`, otherwise it's a junction and gets nothing. Once per run (at its
     first cell): a centre dash of 1 tile by `DASH_WIDE` on the run's middle line where the along-number is even, and where
     `posmod(along, ARROW_EVERY) == 0` two arrows at the tile's middle along, `w / 4` either side of the middle line, each
     on the `keep_left(way)` side of the way it points.
  If `make` can't get under 16 ms on the biggest land, say so with the number in the report; don't loosen the test.
- [ ] **Step 4: Run `car_parks homestead`** → all pass.
- [ ] **Step 5: Commit** `game/rules/lane_map.gd game/rules/lane_map.gd.uid game/sim/homestead.gd game/tests/test_car_parks.gd`,
  "Car parks: the lane map".

### Task 3: The roadside count while placing

**Files:**
- Modify: `rules/parking.gd` (`count_words`, new helpers), `view/panels/phone/parking_app.gd` (only the const)
- Test: `tests/test_car_parks.gd`

**Interfaces:**
- Consumes: Task 1's `driveway_ends`.
- Produces, on `Parking` (static):
  - `capacity(state)` stays today's count in step 1 (my call, not the owner's): no car uses a car space until step 2, so
    counting them now would promise parking that doesn't happen. Step 2 adds `LaneMap.of(state).usable_spaces()`.
    `usable(state, kind)` stays bays only, so a car park never changes the overflow rule on the strip.
  - `with_builds(state: Dictionary, builds: Array, moving := 0) -> Dictionary`: a copy with a copied `builds`, each build
    merged with `{"left": 0}`, the first under `moving` when it isn't 0, the rest under -1, -2, …
  - `count_change(was: Dictionary, now: Dictionary) -> String`: `"Parks %d"` or `"Parks %d (was %d)"`.
    `count_words(state, build, id)` becomes `count_change(state, with_builds(state, [build], id))`.
  - `const BIG_RIGS_NOWHERE := "Big rigs: nowhere to stop"`; `big_rig_words(was, now) -> String`: it when
    `has_room_for(was, "semi")` and not `has_room_for(now, "semi")`, else `""`. `ParkingApp` uses this const.
- [ ] **Step 1: Write the failing tests:**
  - `test_car_spaces_dont_count_yet`: the sample car park leaves `capacity` unchanged (step 2 changes this test).
  - `test_a_crossing_by_the_sign_costs_roadside`: `open_up` as in `test_parking.gd`; a driveway tile at (20, -2) →
    `count_words` reads `"Parks %d (was %d)"` with the first number smaller.
  - `test_big_rigs_lose_their_last_stop`: `no_parking` marks every column except one stretch, just long enough for a semi,
    where `has_room_for` looks (round `Plot.START.x` with no sign); driveway in the middle of that stretch →
    `big_rig_words(state, with)` is `BIG_RIGS_NOWHERE`; with that stretch marked too, so there was no room already, `""`.
  - `test_moving_a_crossing_counts_once`: `open_up`; driveway at (20, -2), id `d`; the same tile as if moved to (40, -2) →
    `count_words(state, moved, d)` equals `count_change(state, other)` where `other` is the land with `d` at (40, -2)
    only, so the columns it left are free again.
- [ ] **Step 2: Run; see them fail.** **Step 3: Implement.**
- [ ] **Step 4: Run `car_parks parking phone_screens`** → pass.
- [ ] **Step 5: Commit** `game/rules/parking.gd game/view/panels/phone/parking_app.gd game/tests/test_car_parks.gd`,
  "Car parks: the roadside count while placing driveway on the strip".

### Task 4: Laying a line or a rectangle of driveway, on the host

**Files:**
- Modify: `sim/homestead.gd` (`request`, new `place_these`, new static `lay_out`, `why_not_there` gains `known`)
- Modify: `rules/parking.gd` (new `laid`, `by_cell`)
- Test: `tests/test_car_parks.gd`

**Interfaces:**
- Produces:
  - `Parking.MOST_LAID := 300`; `static func laid(from: Vector2i, to: Vector2i, is_area: bool) -> Array[Vector2i]`: a line
    along whichever way is further (along x on a tie), or the whole rectangle; in tile order; cells off `LaneMap.GRID`
    dropped; `[]` when there'd be more than `MOST_LAID`.
  - `static func Parking.by_cell(state: Dictionary) -> Dictionary`: `{cell: Array[int]}`, every build's id under each of
    its `Plot.cells_of`.
  - `Homestead.why_not_there(in_state, build, spots, moving := 0, known := {})`: `known` may hold `"on"` (from `by_cell`)
    and `"strip"` (from `Parking.strip_of`). With `"on"`, only the builds on the build's own cells are looked at for
    clashes; with `"strip"`, `why_not_put` uses it. They're only for speed: the answers are the same without them.
  - `static func Homestead.lay_out(in_state: Dictionary, what: String, cells: Array, spots: Array) -> Dictionary`:
    `{"fits": Array[Vector2i], "waits": Array[Vector2i], "why": String}`. Makes `known` once, then goes through `cells` in
    tile order, adding each that fits to `known.on` and `known.strip.columns` (and to a `with_builds` copy made once), so
    later tiles are judged with earlier ones down. `waits` are those whose reason is in `Carpentry.CAN_WAIT`; `why` is the
    first other reason.
  - Request `"place_these"` with `{"what": TYPE_STRING, "cells": TYPE_ARRAY}` → `place_these(name, what, cells) -> String`:
    `NONSENSE` unless `what == "driveway"`, `cells` is 1 to `Carpentry.MOST_AT_ONCE` `Vector2i`s. In tile order: a tile in
    reach (`BUILD_REACH + REACH_SLACK`) that fits and is paid for goes up (`_pay`, then the `"build"` change and plans it
    clears, as `_put_up`); one that fits or can wait but is out of reach or past what can be paid for is planned through
    `carpentry.want`. One `"placed"` change for the last tile built, so a rectangle makes one sound. `""` if anything went
    up or was planned, else the first reason.
- [ ] **Step 1: Write the failing tests:**
  - `test_laid_cells`: `Parking.laid((1, 1), (4, 2), false)` is the 4 cells along y 1; `true` gives 8 in tile order;
    a 20×20 area gives `[]`.
  - `test_known_gives_the_same_answers`: a crossing, a bay, a crate, a car space and some wild near x 10..22 → for each
    cell of x 8..24, y -2..6, `why_not_there` of a driveway there is the same with and without `known`.
  - `test_laying_a_rectangle`: SAM with 12 gravel lays a 4×4 → 12 driveway (the first 12 in tile order), 4 in
    `state.wanted`, one `"placed"` in `land.take_changes()`.
  - `test_a_rectangle_keeps_the_strip_rules`: a rectangle x 10..19, y -2..1 → on the strip only x 10..17 are built, the
    land rows all are, and `lay_out` gave the same `fits` before it was sent.
  - `test_bad_rectangles_are_nonsense`: `what` `"crate"`, 61 cells, or a cell that's a string → `Homestead.NONSENSE`.
  - `test_a_big_drag_is_quick`: on Task 2's biggest car park, `lay_out` of 300 cells beside it takes under 16 ms (printed).
- [ ] **Step 2: Run; see them fail.** **Step 3: Implement.**
- [ ] **Step 4: Run `car_parks building homestead`** → pass.
- [ ] **Step 5: Commit** `game/sim/homestead.gd game/rules/parking.gd game/tests/test_car_parks.gd`,
  "Car parks: lay a line or a rectangle of driveway at once".

### Task 5: How a car park looks, in the world and on the maps

**Files:**
- Create: `view/car_park_look.gd`
- Modify: `view/build_look.gd` (meshes `driveway`, `car_space`), `view/builds.gd` (`_show_progress`: no mesh for either,
  as for `gravel_path`), `view/main.gd` (add the look, feed it each frame), `view/screen/map_view.gd`,
  `view/panels/phone/parking_map.gd`
- Test: `tests/test_car_parks.gd`, `tests/test_map.gd`

**Interfaces:**
- Consumes: `LaneMap` (`drive`, `lanes`, `usable`, `spaces`, `centre`, `arrows`), `LaneMap.preview`,
  `SideMarks.arrow_shape`, Task 6's `Hands.car_park_preview()` (until Task 6 lands, main uses `LaneMap.of(Session.state)`).
- Produces:
  - `class_name CarParkLook extends Node3D`: `func show_map(map: LaneMap) -> void` rebuilds only when `map` isn't the
    one shown. Draws the driveway surface (packed dark gravel in `Paint` style, a little above the strip's gravel; row -2
    reaches out to `Plot.ROAD_EDGE` so a crossing meets the tarmac), a faint grey over lane cells not in `usable`, the
    centre dashes and arrows in `BuildLook.BAY_LINE`, and each space's lines from `space_lines`. Surface in
    `Blocks.matte()`, lines and arrows in `Blocks.vivid()`, as `NoParkingLook` paints its line, so they read at night.
  - `static func CarParkLook.space_lines(space: Dictionary, is_used: bool) -> Array[Rect2]`: flat rects 0.1 wide just
    inside its two long sides and its back; when not used, each cut into 0.3 dashes with 0.2 gaps (drawn grey).
  - `BuildLook.mesh("driveway")` a flat 1×1 slab and `mesh("car_space")` its white lines: only for the placing ghost and the
    build menu's pictures.
  - Main: `_car_parks := CarParkLook.new()` among the world's parts. Right after `hands.step(...)`:
    `var p := hands.car_park_preview()` then `_car_parks.show_map(LaneMap.of(Session.state) if p.is_empty() else
    LaneMap.preview(Session.state, p.ghosts, p.moving))`. Both are kept maps unless something changed.
  - `MapView`: driveway on the land goes in the cached ground layer (`_draw_ground`, through `_draw_under`) in `DRIVEWAY`,
    as paths do, with built spaces' outlines from `LaneMap.of(state)` (cream when used, grey dashed when not) drawn there
    too. Driveway on the strip is drawn each frame right after `_draw_road`, because the road paints over the ground layer;
    it's at most a few crossings. `_draw_build` skips both builds, except plans, tinted as ground plans are.
    `ParkingMap._draw` draws the same from `_draw_ground` and after `_draw_road`. The ground layer already goes stale on
    `"build"` changes.
- [ ] **Step 1: Write the failing tests:**
  - `test_space_lines`: a space at (10, 4) turn 0 used → 3 rects, all inside its area, none along its front edge (y 4);
    unused → more than 3, all inside.
  - `test_look_follows_the_map`: `CarParkLook.new()`; `show_map(LaneMap.of(state))` makes a mesh; the same map again keeps
    the same mesh object; after a tile's taken up, `show_map(LaneMap.of(state))` makes a new one.
  - In `test_map.gd`, `test_the_map_draws_a_car_park`: the Task 2 sample on the land, the map drawn (as
    `test_map_and_ground_agree` does) with no errors.
- [ ] **Step 2: Run; see them fail.** **Step 3: Implement.** Run `godot_console --headless --path . --import`.
- [ ] **Step 4: Run `car_parks map parking phone_screens`** → pass.
- [ ] **Step 5: Commit** `game/view/car_park_look.gd game/view/car_park_look.gd.uid game/view/build_look.gd
  game/view/builds.gd game/view/main.gd game/view/screen/map_view.gd game/view/panels/phone/parking_map.gd
  game/tests/test_car_parks.gd game/tests/test_map.gd`, "Car parks: lines, arrows and grey spaces".

### Task 6: Placing: the preview, the drag, the warnings, and pointing at what's unused

**Files:**
- Modify: `view/hands.gd`, `view/side_marks.gd`, `view/drafting.gd` (only `held_shape`)
- Test: `tests/test_side_marks.gd`, `tests/test_car_parks.gd`

**Interfaces:**
- Consumes: `Parking.laid`, `with_builds`, `count_change`, `big_rig_words`, `why_not_lift`; `Homestead.lay_out`;
  `LaneMap.preview`, `of`, `layout`, `why_unused`, `why_at`, `openings`; `Things.lies_flat`.
- Produces:
  - `static func Drafting.held_shape() -> String`: Shift → `LINE`, Ctrl+Shift → `AREA`, else `PAINT`; `wants()` uses it.
  - Hands, placing `driveway`: when the button goes down with `held_shape() != PAINT`, a drag starts. While it lasts, the
    tiles of `Parking.laid` are marked: `MARK` on what goes up now, `MARK_FAR` on what would be planned, `MARK_OFF` on
    the rest, from `Homestead.lay_out` (worked out again only when the end tile changes). The note reads
    `"%d tiles of driveway, %s"` (`Things.some("gravel", n)`), then `"%d planned for later"` when any are, then the count
    and big-rig words when any of it is on the strip; `"Too big: %d tiles at most" % Parking.MOST_LAID` when `laid` is
    empty. On release it sends `place_these` in batches of `Carpentry.MOST_AT_ONCE`.
  - `func Hands.car_park_preview() -> Dictionary`: `{"ghosts": Array, "moving": int}` while placing driveway or a car space
    that can go (not a plan), dragging (the `fits`), or moving one; otherwise `{}`. No copy of the land is made here.
  - `SideMarks.words(build, state, id)` for driveway and car spaces, lines joined with `"\n"`: the warning first, from
    `LaneMap.preview(state, [build], id)` (space: `why_unused`; driveway on the strip: its opening's `why`; on the land:
    `why_at` of its cell). Driveway on the strip adds `Parking.count_change` and `big_rig_words` (against
    `with_builds(state, [build], id)`). Car spaces get no count in step 1, since they don't change it. These words are
    remembered against `[LaneMap.layout(), Plot.place_of(build), id, Hands.roadside_changes]` and `state.builds`
    (`is_same`), so the count is worked out once per tile the ghost visits, not every frame. `Hands.roadside_changes: int` is
    bumped whenever a change in `ParkingApp.COUNTS_AFTER` arrives (after review: a friend's new bay, moved sign or No parking
    mark must update the words straight away). Test: with the ghost still, a `no_parking` change arriving changes the words. `SideMarks.arrows_for` gives a car space its front arrow (`FACES`).
  - Pointing, not placing: over a car space or driveway with a reason (`why_unused`, `why_at`), the note is that reason.
    The pointer-picking code uses `Things.lies_flat` where it checks `in == "Ground"`, so a space is picked before the
    driveway under it, and `_is_marked` doesn't mark driveway. `_why_not_hold` and taking down show
    `Parking.why_not_lift` before anyone asks the host.
- [ ] **Step 1: Write the failing tests:**
  - In `test_side_marks.gd`: `test_car_space_words`: a ghost space facing grass → words are `"Doesn't face a lane"`; the
    Task 2 sample without its space at (34, 16), and a ghost space there → words are `""`. `test_car_space_arrow`:
    `arrows_for` a space at turn 0 has one `FRONT` arrow pointing `Vector2.UP` in front of it.
  - `test_driveway_on_the_strip_says_the_cost`: `open_up`; a ghost driveway at (20, -2) → words contain `"(was "`; asking
    again with nothing changed gives the same string without counting again (`Parking.capacity` isn't called: check with a
    counter the test can read, or time it under 1 ms on the biggest land).
  - `test_the_preview_is_the_map_with_the_ghost`: `LaneMap.preview(state, [space ghost])` has one more `usable_spaces()`
    than `LaneMap.of(state)`.
- [ ] **Step 2: Run; see them fail.** **Step 3: Implement.**
- [ ] **Step 4: Run `car_parks side_marks pointing building moving parking`** → pass.
- [ ] **Step 5: Commit** `game/view/hands.gd game/view/side_marks.gd game/view/drafting.gd game/tests/test_side_marks.gd
  game/tests/test_car_parks.gd`, "Car parks: live preview, drag a rectangle, and say why a space isn't used".

### Task 7: The phone's Parking app

**Files:**
- Modify: `view/panels/phone/parking_app.gd`, `view/panels/phone/parking_map.gd`
- Test: `tests/test_phone_screens.gd`

**Interfaces:**
- Consumes: `LaneMap.of`, `unused_words`, `why_unused`, `why_at`; `Parking.driveway_ends`.
- Produces:
  - `ParkingApp._recount` adds one warning line per `unused_words()` entry, after the "nowhere to stop" lines, in the
    warning colour. `NO_BAYS` becomes `NO_PARKING_YET` (words in Global Constraints), shown when there are neither bays nor
    car spaces. `HOW` ends "Nobody parks across a path or driveway to the road." The count text is unchanged.
  - `ParkingMap.driveway_ends` (set by the app with the count), tinted like `path_ends`; hovering one of those columns says
    `"Driveway, kept clear"`; hovering a usable car space says `"Car space"`, an unused one just its reason; hovering grey
    driveway says its `why_at`.
- [ ] **Step 1: Write the failing tests:**
  - `test_parking_app_lists_unused_spaces`: the Task 2 sample less the driveway at x 18..19, y 10..15 → the warnings are
    `"8 spaces unused: no way in"` and `"2 spaces unused: doesn't face a lane"`; `fits(t, phone, ...)` passes.
  - `test_parking_app_with_every_warning`: no room for the truck or big rigs (both "nowhere to stop" lines) and spaces
    unused for 4 different reasons (3 lines shown) → `fits` passes.
  - `test_the_longest_reason_fits_the_hover_line`: `Brush.words_size(LaneMap.OPEN_AREA, -1.0, <the hover label's size>).x`
    is no more than `PhonePanel.SCREEN_WIDTH`, and the same for `two_way_words(5)` and `"Driveway, kept clear"`.
  - `test_parking_app_with_nothing_built`: no bays or spaces → `NO_PARKING_YET` is shown; `fits` passes.
- [ ] **Step 2: Run; see them fail.** **Step 3: Implement.**
- [ ] **Step 4: Run `phone_screens phone car_parks`** → pass.
- [ ] **Step 5: Commit** `game/view/panels/phone/parking_app.gd game/view/panels/phone/parking_map.gd
  game/tests/test_phone_screens.gd`, "Car parks: the phone lists unused spaces".

### Task 8: See it in the game, and finish

- [ ] **Step 1: Pictures.** Write `$S/prun/car_park.gd` (copy `park_bays.gd`; set `Session.folder` before hosting) at
  1090×617, late afternoon and again at night: a sign, a sample car park of four rows of spaces and one 6-wide crossing,
  plus one space facing grass and one lane narrowed to 4 so some spaces are grey. Shots: the car park from above; pointing
  at a grey space (its reason in the note); placing a space (ghost, live lines, note); placing driveway on the strip (note
  with `"Parks N (was M)"`); a Ctrl+Shift rectangle being dragged; the M map; the build menu's Parking tab; the phone's
  Parking app. Run `T=100 bash $S/prun/playw.sh $W car_park`; the kit's `look`/`box` checks report nothing that doesn't
  fit. Look at every shot: lines meet the space edges, arrows keep left and match the dashed centre, grey dashes are
  plainly different from white at night too, every word is readable and inside the window.
- [ ] **Step 2:** Under the top "(not out yet)" heading of `CHANGELOG.md`, in its style:
  - "Car parks: paint driveway like a path (Shift drags a line, Ctrl and Shift a rectangle) and put car spaces on it. The
    game paints the lines and arrows."
  - "A space cars couldn't use stays grey and dashed. Point at it, or open Parking on the phone, to see why."
  - "Driveway across the roadside is a way in; cars don't stop on it or 2 tiles either side. Placing it shows the roadside
    count. The old parking bay is gone from the menu; built ones still work."
  - "Cars don't use car parks yet. That's next."
- [ ] **Step 3:** Run the whole suite (`-- res://tests 300`), all pass. Close any Godot left running.
- [ ] **Step 4: Commit** `game/CHANGELOG.md`, "Car parks step 1: changelog".
