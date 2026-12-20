# Town step 1 plan: the builder's review

Reviewed: `docs/superpowers/plans/2026-12-19-town-step-1-taxi-and-finds.md`. I checked it against the code at 263f704 (worktree steam-store-9b3aac, `game/`), the town spec's "Settled on 19 December 2026" section, and the Business Management spec. Paths below are relative to `game/` unless they say otherwise. Line numbers are current.

Most of the plan's citations are right: homestead.gd:2296 (clock gate), :659 `spots_here`, :2503 `more_hands`, :2304-2308 `crowd.players_at`, traffic.gd:526 `_listeners`, traffic.gd:404-405 (the bell's "someone behind it"), houses.gd:103-106, things.gd:171/216 (`"item"` on the bell and radio), rescue.gd:89-101 (`_send_for`). The problems are in what the plan leaves out or assumes.

---

## Critical

### C1. Task 4 breaks the suite, and the game, until Task 8 lands
The plan adds `"taxi"` only to `Traffic.LENGTHS` and `AT_WORK` (Task 4). It leaves out the other tables that are keyed by vehicle kind:
- `Traffic.TURNS_IN`, `ROLLS_ON`, `TURNS_OUT` (traffic.gd:21-23) and `DOORS` (traffic.gd:54).
  - `across()` (traffic.gd:732-743) calls `rolls_on`/`turns_in` for the cab while it pulls in.
  - `_leaves_room` (traffic.gd:1174-1186) calls `turns_out(other.kind)` for every vehicle parked on the strip.
  - So once the cab is parked, the next car that looks for a spot (`spots_for`, traffic.gd:1158) hits a missing dictionary key.
- `VehicleLook.LONG`, `FRONT_WHEELS`, `BACK_WHEELS` (vehicle_look.gd:9-11).
  - `_init` reads `LONG[kind]` (vehicle_look.gd:66), and highway.gd:196/252/327 read these tables too.
  - The plan adds them in Task 8, but the taxi kind exists from Task 4.
- Existing tests that walk every kind:
  - `test_highway.test_they_turn_smoothly` (tests/test_highway.gd:9) loops over `Traffic.LENGTHS` and drives each kind through a `Highway`.
  - `test_the_first_look_traffic_is_whole` (test_highway.gd:64) uses `FirstLook._traffic`, which makes one vehicle of every LENGTHS kind (first_look.gd:141).
  - Both crash in Task 4. Task 4 Step 4 ("whole suite PASS") can't pass.
- **Fix:** in Task 4, add `"taxi"` to all seven tables (traffic: LENGTHS, TURNS_IN, ROLLS_ON, TURNS_OUT, DOORS; VehicleLook: LONG, FRONT_WHEELS, BACK_WHEELS) and give VehicleLook a placeholder `_taxi` (the `_car` body). Task 8 only redraws the look. Also correct the Global Constraints line about "tests that assert the full list of LENGTHS keys": `test_highway` and `test_parking.gd:58` loop over the keys rather than assert the list, and they'll run the taxi through `Parking.is_for` and the turning check.

### C2. The cab's times mix two clocks
- Task 4 says a cab's `at` "is `Pages.now()`" (day × 24 + hour). `until` is set from `now + WAITS`.
- But `coming` sets `until = min(max(until, now + HOLDS), at + HOLDS_AT_MOST, LEAVES_BY)`, and `LEAVES_BY` (16.25) and `LAST_HOME` (17.0) are hours of the day.
- Day 1 gives `Pages.now()` ≈ 33. So `min(…, 16.25)` is already past, and the first "Coming!" makes the cab leave at once, on every day.
- Task 8's test does the same thing the other way round: `TaxiApp.status({"out": {"until": 9.5}}, 9.0 + 8/60)` and "worked out from `state.hour` and `until`". It treats `until` as an hour of the day.
- **Fix:** pick `Pages.now()` everywhere. Compare with `state.day * 24 + LEAVES_BY` (and the same for `LAST_HOME`), and have TaxiApp and CabPanel work out the countdown from `Pages.now(state)`. Then fix Task 8's test numbers to match.

---

## High

### H1. The stand at x 89 does take roadside spots, and the stand test can't catch it
- The plan says the cab "never takes a diner's spot, a bay or the truck's place".
- But `spots_for` refuses any spot where `_leaves_room` fails for a vehicle parked on the strip (traffic.gd:1159, 1174-1186). With the cab parked at spot 89 (3 long) and a new vehicle at spot s < 89:
  - needs = max(0.5 + TURNS_OUT[taxi] × 0.62, ROLLS_ON + TURNS_IN × 0.62 of the newcomer)
  - between = 89 − s − (3 + L) / 2
  - A **car** (6.5 turn-in) needs s ≤ 80.5, so spots 81-84 are gone while the cab waits.
  - A **semi** (12 turn-in, 8 long) needs s ≤ 72, so x 72-84 is closed to semis and caravans.
- This geometry is real: a car pulling in to 84 starts across the lane at about x 92 and drives through the cab.
  - `_room_ahead` ignores parked vehicles for anyone `PULLING_IN` (traffic.gd:773), so where the spot does get used (a bay), the two clip.
- Bays and driveways can run right up to x 88 (`Parking.why_not_put`). A long bay at x 76-88 with a semi in it overlaps a cab at 87.5-90.5, and a car-park driveway at x 86-88 sends turning cars through it.
- `test_taxi_stand_never_takes_a_spot` only checks that spots clamp to 84, so it passes however many spots the cab blocks.
- **Fix (my suggestion):** put the stand at the downstream end, past spot 4. Near-side traffic drives towards x 0 (plot.gd:9), so a cab parked at x ≈ −3 is in front of every spot and blocks none.
  - Measure hop-in reach to the cab's box, not its middle, because players can't go below x 0 (`Plot.can_wander_to`).
  - Rewrite the test: park the cab, then assert `spots_for(car, 84)` and `spots_for(semi, 76)` match what they are with no cab.

### H2. The new build and piece kinds don't fit `Things` as the plan describes them
- **"With no `in`"** (Task 1 Step 3) crashes in several places.
  - Many paths read `Things.BUILDS[what].in` directly: plot.gd:205 (`Plot.blocked`, which `Town.blocked()` itself calls on non-solid builds), homestead.gd:1158 and :1199 (`why_not_there`, which runs when a find is set down at the stop), things.gd:338/340/362/371, shifting.gd:166/268, carpentry.gd:324/341/476, map_view.gd:433/488.
  - The pattern that works is the pallet's: `"in": ""` (things.gd:139-140), plus every field the code reads: `cost`, `hits`, `size`, `name`, `about`.
- **Free one-offs.**
  - `_place` (homestead.gd:1468) refuses only loose builds and strings. A `place` request for `find_bowser` with `cost: {}` puts one up free, and `take_down` hands back the item (Task 2 sets `"item"`). The same goes for `want` → `start`.
  - That breaks "one of a kind" and lets anyone make Lorna's neon for nothing.
  - Add a check (for example `Things.is_town(what)`) so `place`, `place_these`, `want` and `plan_these` refuse town kinds. Only `set_down` may put them up. Add a test.
- **Existing tests that loop over these lists will fail:**
  - `test_homestead.test_taking_down_gives_it_all_back` (test_homestead.gd:332) places every non-loose kind with `place`. With the check above it fails; without it, it passes only because of the free-one-offs hole.
  - `test_build_tray.test_every_piece_has_a_shape` (test_build_tray.gd:305) fails for `footpath`/`bitumen`, which have no `PieceKinds` shape.
  - `test_pieces`/`test_building` loop over every piece (test_pieces.gd:72, test_building.gd:365).
  - `FirstLook._house` draws every floor piece (first_look.gd:104) and needs `PieceLook` entries.
  - `test_storing.test_every_storable_item_and_dish_has_known_tags` (test_storing.gd:6) fails on the `"Town"` tag unless it's added to `Storing.TAGS` (storing.gd:7). That also puts a Town tag in every storage panel.
- **Fix:**
  - Draw the bitumen and footpaths in `TownGround` (Task 9 makes it anyway), not as `Things.PIECES`.
  - Give town builds `"in": ""` and full fields.
  - Use one flag. The plan has both `"town_only"` (Task 1) and `"town"` (Task 2).
  - Name the tests that legitimately gain a filter, and drop "every existing test passes unchanged".
- Smaller points in Task 1 Step 3:
  - "Use `Pieces.goes_at` rules, but not `Plot.is_land`" contradicts itself: `goes_at` calls `is_on_land` → `Plot.is_land` (pieces.gd:7-15).
  - It also isn't needed. The town's local cells (64×40) are inside `Plot.SIZE`, so `goes_at` already holds there.

### H3. A stale place message the other way round: coming home
- Review Focus 1 and `test_stale_place_is_dropped` cover only stop → cab.
- Coming home is the reverse. The host calls `send_to(JO, STOP, home_spot)`, and JO's client keeps sending town places (x ≈ 1040) until it hears the change.
- The plan's rule "At the stop: clamp as now" runs `position.clamp(Vector2(0, -WANDERS), Vector2(Plot.SIZE))` (session.gd:888). That turns (1040, 20) into (88, 20).
  - JO's `_spots` and `_places` jump to the land's east edge, and friends see JO flash there.
  - The plan's own test `test_cab_home_from_the_rank` ("both are at the stop on the verge") could fail on a two-session run.
- **Fix:** at the stop, drop (don't clamp) any place outside the wanderable rect with some slack, such as `Rect2(0, -WANDERS, SIZE.x, SIZE.y + WANDERS).grow(4)`. Add the mirror test. A per-person "place epoch" number in `person` that the client echoes in `place` would settle every ordering at once, if you'd rather.

### H4. A second `Houses`/`Builds` in TownView fights the stop's over globals Main keeps setting
The plan gives TownView its own `Houses`, `Builds` and `Hiding` and hides the stop's nodes. But Main still pokes at globals every frame and on every change:
- **The roof map.** `Main._process` runs `if _walls_are_old: _houses.change()` (main.gd:328-331) before the paused/branch checks. `change()` → `_show_roofed()` → `global_shader_parameter_set("roofed", …)` (houses.gd:140).
  - So any wall or roof change a friend makes at the stop while you're in town swaps the town's roof map for the stop's.
  - `show_place(STOP)` putting it back doesn't help in the other direction.
- **Lights.** `_show_night()` runs every frame, outside the branch (main.gd:2174-2177). It takes `_builds.lights()`/`_strings` near `_middle()`, which is a town-frame point while you're in town.
  - So a stop lantern at (20,17) lights Lorna's front window at local (20,17).
  - The plan says TownView "sets" `LampList`/`StringList`, but Main overwrites them the same frame.
- **The cut-away and see-through.** `Blocks.cut_away` sets "room" on shared static materials (blocks.gd:171-180). `screen.show_through(_houses.seen_through, …)` and `screen.keep_rain_out(_houses.inside_picture, …)` (main.gd:400-402) are wired to the stop's Houses. TownView's Houses needs those calls redirected to it, which the plan doesn't say.
- **Builds reads `Session.state`.** `Builds._make`/`step` use `Tops.high_of(Session.state, build, lowered)` (builds.gd:314, 431). A town build riding a window ledge or a table (Task 2's neon, "copy wireless's rides rules") looks up the *stop's* walls and builds by id, so it's drawn at the wrong height.
- **Stop events drawn over the town.** `_on_changed` keeps applying stop changes (as intended), but:
  - `_overlay.float_up` for every sale (main.gd:830 "+$N" at `change.at`), the ambulance, made goods and donations
  - `_overlay.say_over` for driver lines (main.gd:833, 852, the latter gated only by distance from `folks.spot`, which is now local)
  - …all project stop positions through the same camera. They float up inside the town at the same local cells.
- **Fix:**
  - Give Main one "current world" object, the stop's or TownView's, that supplies `houses`, `builds`, `hiding`, `lights()`, `strings()`, `seen_through`, `inside_picture`, and do every global write through it.
  - Gate `_houses.change()`, overlay float-ups and `say_over` on `place == STOP`.
  - Give `Builds` a state source (a Callable or a dictionary) in place of `Session.state`.
  - Name these in Task 9, because an implementer reading "hide `_stop_world()`, stop stepping them" won't find them.

---

## Medium

### M1. The Delivery app needs more than "skips hidden"
- `DeliveryApp.why_not` counts every order (delivery_app.gd:174). With a town pallet coming, the phone greys out a 6th order that the host would accept, so the town order counts against `MOST_ORDERS` after all.
- The town order shows in "On its way" with a **Cancel** button and "All $N comes back" (delivery_app.gd:207-216). The host refuses it with "That didn't work."
- `test_phone_screens.test_every_screen_fits` calls `show_one(who)` for every key in `Pages.BUSINESSES` (test_phone_screens.gd:66). `show_one` reads `kind.about` (delivery_app.gd:69), so the hidden "town" entry needs `about`, `phone` and `icon`, or the test needs a filter.
- main.gd:714/720/738 read `.name`/`.righto` for `ordered`/`called_off`/`delivered`. Task 7 handles `delivered`. Make sure TownTrade never sends `ordered`.
- **Fix:** add a `Pages.counts_towards_most(order)` helper used by Orders and DeliveryApp. Hide Cancel and say "From town, free" on town cards. List these in Task 5.

### M2. Stop-side things that keep running while you're in town
Task 9 says Hands "stands down". But Main `_process` also runs these, all against stop state with a town-frame `folks.spot`:
- `worker.step` (the Builder walks you to your jobs, main.gd ~352)
- `hands.step` (hover outlines and cursors over invisible stop builds)
- `_walk_to_bed`, `_chop_while_prepping`, `_keep_holding_f`, `_keep_storage_map`, `_show_selection_card`
- the F key's `hands.seat_beside()`/`usable()` (main.gd:1850-1870)

Folks itself:
- `Folks.vehicles` (Highway's) still feeds `Walking.round_vehicles` and `hit_by` (folks.gd:414-421).
- Walking is bounded by `Plot.can_wander_to` (walking.gd:201: x 0-88, y −8-68), not by the town rect. A client can walk off the 64×40 town into the undrawn space while the host clamps to `Town.clamp_town`, so the two disagree.

**Fix:** put a `place == STOP` branch in Main `_process` and in the key handler. Pause and empty the worker on leaving. Have Folks return `[]` vehicles and clamp to `Town.SIZE` in town.

### M3. "Gives no praise" isn't true of the code as it is
- `_set_down` sets `build.by = name` (homestead.gd:1535). So a neon star set down by Sam is "built by Sam".
- When the counted town build is the best in `Rest.around`:
  - `Rest.remark` may say "{by} hung those lights?" (rest.gd:132-134, `PRAISE_BY.string_lights`).
  - `Traffic._get_up` adds to `today.praised[by]` (traffic.gd:1478-1481).
- **Fix:** tag the town entry in `around` (for example `"town": true`) and skip PRAISE/PRAISE_BY and the praised count for it. Test it.
- `test_only_one_town_thing_counts_near_a_seat` (drum planter + kero lamp **by day**) passes with or without the rule (0.6 + 0.0 < GOOD). Use a neon star + kero lamp **at night**: without the rule that's 0.6 + 0.6 ≥ GOOD, with it 0.6.

### M4. Riders who drop out
- `go_away` (homestead.gd:616) is told only to set `where = STOP`.
- A rider who drops out while the cab waits stays in `state.taxi.*.riders` and may stay `by`. So:
  - the cab can leave with nobody in it and charge the fare;
  - `send_to(IN_TOWN)` and `trips[name]` are written for someone away;
  - nobody can say "Let's go".
- **Fix:** `go_away` takes them out of `riders` and passes `by` on. Add it to `test_leaving_in_town`.

### M5. Cab timing and money edges
- `until` is clamped to `LEAVES_BY` only in `coming`. A ring at 15:59 arrives about 16:04 and waits to 16:34 (`now + WAITS`), and `go` sets `now + WARNS` without the clamp. Both break "nobody arrives after 4:35". Clamp at pull-up and at `go` too.
- The out fare is paid when the cab leaves, but money is only checked at `ring`. If it's spent in the meantime, money goes negative. Charge at ring, or take `mini(FARE, money)` as the home cab does, or refuse to leave.
- Fares and town purchases go through `Orders._pay`. That's an instance method (orders.gd:90) writing `today.spent`, which the morning card shows as the **Orders** line (morning_card.gd:27). Name the line or add `today.town`.

### M6. "The neon goes on a wall" has no mechanism behind it
- `Tops` supports only table tops and window ledges (tops.gd:4-20). Riders must be in `Tops.RIDERS`, and `where()` needs `Things.can_go_anywhere`, i.e. a `"foot"` (homestead.gd:1329-1334, things.gd:328).
- **Fix:** scope neon and lamps to tables, ledges and the ground as riders: add them to `RIDERS` and give each a `foot`. Drop "on a wall", or make wall-mounting its own task.

### M7. Interfaces that don't line up between tasks
- **Task 7 reads `change.buyers`** on `delivered`, but `Orders.unload` sends `{from, by, id}` (orders.gd:256). Task 5 only copies buyers onto the pallet build. Say in Task 5 that `delivered` carries `buyers`.
- **Task 3's `test_saved_in_town_loads_at_stop`** needs "the cab waiting", which is Task 4's. Move that half of the test to Task 4.
- **Task 6's "longest-shown finds go first"** needs per-slot put-up days, but `state.town.shown` is a plain array of item ids. Add `shown_since: Array[int]` (or say "slot order"). Also say whether `changes_on` is compared with `state.day` or `state.day + 1` inside `end_day`. The test wants the change "at the end of day 3" with `changes_on = 1 + 3 = 4`.
- **Task 2's `ABOUT[item].the`** has no column in the table, and Task 7 also needs "a/an" ("an old bowser") for all 23 items. Add both columns.

### M8. Unowned visuals
- No task draws the street furniture (`town_table`, `town_shelf`, `verandah_post`, the TALLOWWOOD sign, the closed facades' signage). Task 9's TownView `Builds.show_all(Town.layout().builds)` calls `BuildLook` for them, which has no arm. Put these in Task 9 and say so.
- The spec's "corrugated iron" roofs aren't in `Roofs.COVERS` (roofs.gd:14), which has only planks and bricks.
- A verandah roof with the same `{what, of}` as the shop roof behind it will `Roofs.spread` into one roof group with it (roofs.gd:69, houses.gd:572-579). Give it a different design or cover, or use the prop fallback.

### M9. Stop-side "[F] Hop in" belongs to no file
- At the stop, F goes through `hands.usable()`, which returns build ids only (main.gd:1850-1870). The cab is a traffic vehicle.
- Task 8's Modify list has no hands.gd, and "the usual hold-F hint" is the wrong model: hold-F is store-everything (main.gd:1947).
- **Fix:** say that Main checks the highway's taxi within `REACH` before `hands.usable()`, and that the hint is a tap.

---

## Low

- **Tests that can't pass as written:**
  - `helper.start()` leaves `money` at 0 (homestead.gd:149, helper.gd:17-30). So `test_ring_and_ride_to_town` gets `TOO_DEAR` at ring, and `test_town_refuses_stop_actions` expects `""` from an `order` that returns `TOO_DEAR`. Set money first.
  - `test_every_display_and_counter_can_be_walked_to` uses `Walking.step` "towards it", which is greedy and gets stuck on the front wall away from the door. Use `Plot.way(cell, goals, Town.blocked())`.
  - `IconPictures.has(item)` doesn't exist. Use `IconPictures.PICTURES.has(item)`.
- **Tests that prove nothing:**
  - `test_no_counter_is_served_from_town` and `test_pallet_drops_where_a_town_friend_would_be` pass before Task 3: a town spot is 1000 tiles away, so every distance check already fails. Keep them as guards if you like, but the real Task 3 test is `more_hands`.
- **Names.** A pallet build's `from_town` (Task 5) holds player names and isn't in the plan's `People.rename` list.
- **Wording.** "%s is shut. Opens at 9." with the keeper's name reads "Lorna is shut." Use "Lorna's".
- **Two places, one rule.** Hop-out "sends them back to the stop beside the stand". For the home cab at the rank it should be the town footpath; say so.
- **Carrying.** `held` must be in `Session._IN_HAND` or it's sent as "" (session.gd:889). So friends never see you carrying a neon star. That's cosmetic, but cheap to add.
- **Arrival spots.** `Town.ARRIVES` (ten spots beside the rank at (12,19) on the 2-row north footpath) has to miss the bank's `verandah_post`s on y 17. Lay them out in the layout test.
- **Sliding.** Folks' `SmoothWalk` will slide a friend across the map when their `where` flips and they reappear. Reset `_walks[player]` on a place change.

---

## Task order and size

- **Task 9 is several tasks.** It holds: Folks' frame and placement, Main's `show_place` and its ~20 per-frame systems (H4, M2), Hands standing down, radios, TownView (its own Houses/Builds/Hiding, ground, prices, keepers), RideCard with music, and a window check. Split it:
  - **9a:** headless Folks frame, `show_place`, Main's stop/town branch, the global switching (H4, M2), with tests.
  - **9b:** TownView, TownGround and Keepers, with the look in a window.
  - **9c:** RideCard.
- **Task 4** is big but hangs together. Move the vehicle tables and the placeholder look into it (C1).
- **Task 1** adds data plus art-level layout. It's fine once the floors go to TownGround (H2).
- **Task 3** includes Session's place rules. Put H3's mirror test there.
- **Tasks 5-7** are sized well. Add M1 to Task 5 and M3 to Task 2.
- Business Management: its "someone could serve = a player within 6 tiles of the till" (BM spec, around lines 243-250) is distance-based, so town players drop out of it naturally. The plan's "after BM" checks are enough.

---

## Worth protecting

- **Town players far off in the host's frame.** Reach, serving, pallets and blocking all fail on distance with no special cases. Keep `OFFSET` and the frame tests.
- **Drawing the town in local cells inside `Plot.SIZE`.** It reuses Houses, Walking, Roofs and the R8 indoor maps unchanged. That's the right call. It just needs the global switching in H4.
- **The town as fixed data, never in state.** Only `state.town` and `state.taxi` change. That keeps saves, welcome size and `SAVE_FORMAT` 4 safe.
- **Dropping late place messages, not clamping them.** It's the right principle; apply it both ways (H3).
- **The `ANYWHERE` gate and the two refusal words.** They're clear, testable and phone-shaped.
- **Town items as ordinary set-down items** with no price and outside `GOODS`. Once `_place` refuses them (H2), they can't be sold or duplicated.
- **Adding `"taxi"` at the end of `LENGTHS`** keeps `packed()`'s kind index stable for older clients.
- **The Review Focus list and named tests.** They point at the real risks. They just need the mirror cases above.
