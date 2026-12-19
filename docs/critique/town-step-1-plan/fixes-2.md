# Town step 1 plan: second check of the fixes (e7ce2d9)

*Fresh reviewer, 19 December 2026. Advice only; the owner decides. I checked only the corrections in
`git diff bab8430 e7ce2d9 -- docs/` against the code at e7ce2d9. Paths are relative to `game/`. For the traffic geometry
I copied `Traffic.across` and `Highway._steer`/`_pulled` into a small script (back wheels pulled behind, trailers on
their hitch, Highway's 1.5-wide boxes):
a geometry script kept outside the repo. Its arguments are STAND x, STAND y and
the cab's half-width. Note: `0` for y is read as the default, so don't pass it.*

## In short

- **The stand works, but only just.**
  - Reach from where walking stops is 3.26. That fits inside `REACH + REACH_SLACK` (3.5) only because of the slack the
    game keeps for late positions. Hands uses plain `REACH`, so "[F] Hop in" would never show.
  - A semi leaving spot 4 misses the cab by 0.07 of a tile.
  - Trees and rocks can stand under the cab's back half.
- **The `go` rule and the caps are now consistent** with each other and with their tests.
- **`moves` from Folks works on both the host and a client in the middle of a session.** But nothing sets Folks' value
  when someone joins. Main and Folks live on between games, so a rejoin, or a second game in the same run, can drop every
  place for good.
- **The `people_here()` list is complete and right.**
- **The "away from the stop" list still has holes,** and its two descriptions of the way home disagree.

---

## 1. High: Folks' `moves` is never set when someone joins, so a fresh, legitimate place can be dropped forever

**Evidence.**
- Main is never reloaded between games: there's no `change_scene` or `reload_current_scene` anywhere in `view/` or `net/`.
- `_on_joined` (main.gd:653-675) reuses the same Folks, through `empty()` → `folks.clear()` and then `folks.enter()`.
- `arrive()` keeps the old person, `moves` included (homestead.gd:603-606: `state.people.get(name)…duplicate()` then
  `merge`).
- The plan resets `moves` to 0 only on load (plan line 473).
- Nothing in the plan sets Folks' "last applied" value on join (grep for `_on_joined`, `enter`, `rejoin`: only line 1279's
  `test_rejoining_mid_ride`, which is a sim test).

**Cases where every place is dropped for good** (`_hear_player` drops on any mismatch, plan line 461):
1. **A friend comes back after a ride.** Jo rides to town (`moves` 2), drops out and comes back after restarting the
   game. The host has 2 and Jo's new Folks has 0, so every place is dropped. Jo is frozen at the start spot on the host,
   and every reach check fails.
2. **The host plays a second game in the same run.** The host rides (Folks applied 4), quits to the title and loads
   another save. Load sets `moves` to 0, and Folks still says 4. The host's own `move()` is dropped forever, so
   `_spots[me]` never changes.
3. **The first change after a rejoin looks like a bump.** The trigger is "a `person` change for me that bumps my
   `moves`" (plan 573). After a rejoin, the first `person` change for me (any `bar` change) differs from Folks' stale or
   zero value. That snaps me to an old `landed`, or crashes on a missing one, since load erases `landed`.
4. **Someone leaves while in town.** They quit, or the host goes, while Main is showing the town. No rule turns the
   screen back:
   - `_on_joined` doesn't call `show_place(STOP)`.
   - The stop's nodes stay hidden.
   - `Folks.place` stays `IN_TOWN`, so the next game's places go out with `Town.OFFSET` added.
   - The host has the player at `STOP`, so it drops them.

   The first fix check suggested "`_on_joined` always resets to `STOP`" (its finding J), but the plan never took it up.

**Fix.**
- `folks.enter()` (or `_on_joined`, after `empty()`) sets `Folks.place = STOP` and Folks' applied
  `moves = Session.state.people[me].get("moves", 0)`.
- `_on_joined` then shows the stop: `show_place(STOP)`, or at least un-hides the stop's nodes and sets
  `shown = Session.state`.
- The welcome handler (session.gd:915) and the host's start (session.gd:189) put that same `moves` in `_places[me]`.
- Read `moves` everywhere with `get("moves", 0)`. People made by `arrive()` on a new game have no such key.
- **Tests:**
  - Jo rides, drops out and rejoins from a fresh session: Jo's first place is stood.
  - The host loads a second save after riding: the host's `move()` is stood.
  - Leave while in town, then host a new game: `Folks.place == STOP` and the stop's nodes are visible.

## 2. High: reaching the cab relies on the late-position slack; the F hint can't show, and one test can't pass

**Evidence.**
- **Where walking stops.**
  - `Walking._up_against` stops a walker heading west at `floor(x − ELBOW + CLOSE) + ELBOW` = 0.28 (walking.gd:117).
  - `_is_free_of_tiles` checks corners at ±0.279 against `Plot.can_wander_to` (walking.gd:197-202, plot.gd:43-44).
  - At y −0.45 the corners are in row −1, which you can wander to (y ≥ −8) and walk on (y ≥ −2).
  - So (0.28, −0.45) is a real standing spot.
- **The distance.** The cab's box is car length 1.9 × 1.6 = 3.04, so x runs −6.02..−2.98. From the standing spot that's
  3.26, inside 3.5 by 0.24. The host clamps places to x ≥ 0 (session.gd:888), so its `_spots` agree. **The plan's sum is
  right.**
- **The slack isn't meant for this.** `REACH_SLACK` is documented as "Where people are gets here a moment late"
  (homestead.gd:10-11). Hands picks targets with plain `REACH`: `usable()` measures from a point 0.6 ahead of me and
  requires less than `REACH` 2.6 (hands.gd:689-694, also 755). From the standing spot, facing west, that point is 2.66
  from the box. So F at the cab, written the way every other F target is, never shows "[F] Hop in". The plan doesn't
  say which distance Hands uses (plan 887-888). Its `TownHands` uses `REACH` (plan 1205), so the stop's F would most
  likely be written the same way.
- **One test can't pass.** `test_ring_and_ride_to_town` (plan 767) stands SAM at `Taxi.home_spot(0)`. That spot is "from
  (1.5, 0.5)" (plan 703), 4.48 from the box, so `taxi_hop_in` gives `TOO_FAR`.

**Fix.** Give the cab its own reach rule and use it in both places:
- Either `Taxi.HOPS_IN_FROM := 3.5`, measured from my spot (not the "ahead" point) to the box, in both `Taxi.hop_in` and
  Hands.
- Or the first fix check's fallback: standing at x ≤ 1.0 with −2 ≤ y ≤ 1.5. That doesn't depend on the stand's exact x
  and keeps working if the stand moves.

Then change `test_ring_and_ride_to_town` to stand SAM at (0.3, −0.45), or to use the walker from
`test_the_cab_can_be_reached_on_foot`.

## 3. Medium: the traffic claim holds, but by 0.07 of a tile, and the test must use the drawn body

Results from my script (smallest gap between drawn bodies and the cab's box, both 1.5 wide, STAND (−4.5, −0.45)):

| Leaving | spot 4 | 5 | 6 | 7 |
|---|---|---|---|---|
| semi | **0.07** | 0.27 | 0.50 | 0.76 |
| caravan | 0.41 | 0.71 | 1.04 | 1.39 |
| truck | 0.83 | 1.21 | 1.60 | 1.73 |
| car, ute, ambulance | ≥ 1.29 | | | |

- **Bays clear easily.** Long bays have spot ≥ 6 and `BAY_TURNS_OUT` 5.3, giving a semi 1.45. The retired parking bay at
  spot 3.5 still gives 0.38 or more.
- **Nothing pulling in or driving through gets near.**
  - Vehicles pulling in keep x ≥ spot ≥ 4 (traffic.gd:1151, highway.gd:285-287), and a semi's nose reaches only x 0.
  - The ambulance also stops at ≥ 4 (rescue.gd:108).
  - Through traffic's near edge is at y −3.2, 2.0 from the cab.
- **The plan's claim (line 97) is true.** But the binding point is the semi's front corner on the land side as it starts
  to angle out. If the stand moves 0.15 towards the road (y −0.6), it overlaps (−0.06).
- **What the test must model.** It says "`Traffic.across`, with highway.gd's front offset" (plan 839-840). Highway's body
  angle comes from back wheels pulled behind the front, and depends on the path so far (highway.gd:326-346). A test that
  only puts a straight box at `across(x)` doesn't check what's drawn. Drive `Highway._steer` with a real `VehicleLook`
  (it's static), or copy the pull as my script does.
- **Margin.** The drawn car is 0.76 × 1.6 = 1.22 wide (vehicle_look.gd:356), so measuring the cab by its mesh gives 0.20
  against the semi. y −0.3 would give 0.33, but see finding 4.

**Fix.** Say in the plan that STAND.y must not move towards the road, and why. Make the test step `_steer` down x from
each spot 4.0 to 8.0 for every kind. Keep the window check with a semi at spot 4.

**Also loose: the cab's own pull-up.** "Rolls the last 12 tiles along the road and onto the verge over its final 2 s"
(plan 895-896) starts at x 7.5, above parked spots 4 to 8.
- If it angles across the whole 12 tiles, it's drawn through anything parked at the layby there.
- At 6 tiles a second, through traffic at 8.5 (traffic.gd:12) drives through it. Nothing brakes for a car that exists
  only on screen.

Say that it stays in the near lane until x ≤ −0.5 and swings onto the verge after that. Or fade it in on the verge.

## 4. Medium (looks): trees and rocks can stand under the cab's back half

- **The ground is right.** `Land` draws ground 50 cells past the land on every side (land.gd:8, 33-41). The ground shader
  makes gravel from the road's edge to about y −0.35 (± noise), then grass (ground.gdshader:25, 146-155). So the cab sits
  on gravel with its back on the grass, which reads as "on the verge".
- **The scenery isn't kept clear.**
  - `WildLand.grow_around` fills every cell round the land (34 out) except the land and the road band −8 ≤ y < 0
    (wild_land.gd:51-63).
  - Row y = 0 west of the land gets a gum or wattle 20% of the time, bush 8% and a boulder 2%.
  - The cab's box reaches y +0.3, and its mesh +0.16, across cells x −7..−3.
  - Each save's seed decides, so in most saves at least one of those cells holds something, and the cab is drawn into a
    trunk, a bush or a boulder.

**Fix.** Have `grow_around` skip the cells round the stand (for example `Rect2i(-8, 0, 7, 2)`). It only removes scenery,
so old saves are fine. Check two or three seeds in a window. Don't move STAND further from the road to dodge this
(finding 3).

## 5. Medium: "away from the stop" and "the way home" still leave things out

**Holes in the `is_at_stop()` list.**
- **Wishes and planned moves come back.** `_wishes.visible = _houses.shut < 1.0` and
  `_move_looks.visible = _wishes.visible` run every frame (main.gd:380-381). Hiding them in `show_place(IN_TOWN)` is
  undone the next frame, so the stop's wishes and planned moves are drawn inside the town.
- **Stop shoppers can still be pointed at.** `folks.point_at(hands.person_at_pointer(folks.everyone() + _highway.everyone()))`
  (main.gd:347) checks only `person.visible` (hands.gd:661), not whether the person is visible in the tree. The highway's
  stale shoppers can be hovered in town.
- **Smaller ones:**
  - `please_near(change.at)` on `sale` (main.gd:836, folks.gd:265-268) makes my town figure smile at a sale at the stop.
  - `_thin_spots()` thins the town's gums over the stop's plans and wishes (main.gd:406-414, 384).
  - `_builds.show_signs(Session.state)` (main.gd:374-376) is harmless, because the town has no `sells`. Moving the
    `_builds.*` calls to the town's ids at 1,000,000 deals with the id collisions.
- **The wording invites a list.** "One check … blanks everything from the stop" (plan 585) is right, but the examples
  that follow read as the whole of it.

  *Fix:* say the per-frame block at main.gd:331-386 is split. Stop-only lines run only when `is_at_stop()`, and the town
  gets its own short block. Name `_wishes`/`_move_looks` visibility, the pointer's people and `please_near`.

**The way home is described twice, differently.**
- Line 572: "redraw the stop in full the way `_on_joined` does".
- Line 576: "redraws only what `_on_joined` draws (houses, builds, strings, lights, wild, fields, highway)".
- `_on_joined` also draws `_wishes.show_all`, `_move_looks.show_all`, `_no_parking.show_marks`, `_signs_are_old`,
  `hands.pieces_changed()` and `_land_sounds.clear()` (main.gd:666-672).
- Its highway line relies on `empty()` having cleared the road (comment at main.gd:657; `_highway.clear()` at 638).
  Without that, `show_parked` over vehicles left from before the trip marks a car that left its space meanwhile as
  `BACKING_OUT`, and it backs out again (highway.gd:221-223).

*Fix:* take `_draw_stop()` out of main.gd:656-672, with `_highway.clear()` first. `_on_joined` becomes `empty()` +
`_draw_stop()` + `folks.enter` + `around.arrive()`, and the way home is `_draw_stop()` plus un-hiding the stop's nodes.
That's one list, and it can't drift.

## 6. Medium-low: Task 3's files and interfaces don't carry `moves`

- **Missing files.** Task 3's Files (plan 419-420) still lack `net/messages.gd` and `view/folks.gd`, yet its rules now
  change `Messages.KINDS.place` and take the value from Folks.
- **No interface for it.** `go_to_place(where, landed)` (Task 4, plan 559) has no `moves` parameter. "The value Folks
  last applied with `go_to_place`" therefore has no defined source. On a client, reading state inside `go_to_place`
  works, because changes are applied one at a time before `changed` (session.gd:925-929). On the host it also works,
  because `_tell_changes` runs after the tick (session.gd:420-427). But the plan should say so, or pass it:
  `go_to_place(where, landed, moves)`.
- **The welcome's place would be refused.** Once `moves` is a declared field, `_is_whole` refuses any place without it
  (messages.gd:90-94). `_places[me]` from the welcome (session.gd:915) has no `moves`, so the first place after joining
  is refused. That's harmless once finding 1's fix sets it.
- **`Session.move`'s new argument.** `Session.move` is called with four arguments in test_session.gd (lines 11, 61, 96,
  191, 192). A required `moves` breaks those tests, which goes against "the only expected edits to existing tests"
  (plan 141). Either give it a default of 0 or add test_session.gd to that list.
- **What "dropped" means on the host.** Today `move()` writes `_places[me]` before standing (session.gd:354-358). If a
  dropped host move still writes `_places[me]`, the next `places` broadcast flashes the host back for a frame, which is
  what the change is meant to stop. Say that a dropped move updates neither.
- **`RIDING` versus the interface.** "`RIDING` keeps the current place and camera, and hides my figure" (plan 574-575)
  contradicts Task 4's interface, "switches `place` and puts my figure at `landed`" (plan 559). Here `landed` is
  `RIDING_SPOT`.
  - Say that `go_to_place` with `RIDING` records `moves` and hides me, and nothing else.
  - The `where` check then drops the old stop spot sent with the new `moves` (plan 463), so this is safe.

## 7. Medium-low: traffic still goes to riders whose screen is the town

"Skipped for players in town, and for riders whose cab is `going`" (plan 567-568) still sends traffic to riders of a home
cab waiting at the rank. Their screen is the town. `Highway.hear` would then:
- build `VehicleLook`s and dress shoppers on a hidden highway (highway.gd:80-127);
- add to the stale-pointer problem in finding 5.

**Fix:** send traffic only to players at the stop and to riders of the *out* cab while it waits.

## 8. Medium-low: "plates put back as the end of the day puts them back" isn't what the end of the day does

- `end_day` calls `staff.put_plates_back()`, which is for staff walkers only (staff.gd:476-477).
- Players' plates are thrown away in `kitchen.spoil()` and counted as spoiled (kitchen.gd:389-393).
- So following the plan literally, hopping in bins the dishes in your hands.

**Fix:** `hop_in` refuses with the existing `HANDS_HAVE_PLATES` (homestead.gd:84). It's one line and it's honest.

## 9. Low: tests round the `go` rule and the caps

**What's now consistent:**
- **The rule matches its tests.** "Leaves now when everyone in the cab's place is a rider; otherwise warn, under `cap`"
  agrees with:
  - `test_lets_go_warns_when_someone_could_still_come` (Jo at the stop, no hold → it waits `WARNS`);
  - `test_lets_go_never_cuts_a_hold_short` (`max(now + WARNS, hold)`);
  - `test_ring_and_ride_to_town` (SAM alone: `helper.start()` defaults to `[SAM]`, helper.gd:16, so it leaves at once).
- **The two caps fit the rules round them.**
  - `LEAVES_BY` caps the out cab, both at pull-up and in `coming`/`go`.
  - `LAST_HOME` caps a cab home, and the `LAST_HOME` tick rule ("a waiting home cab leaves now") matches it.
- **The spec.** It says Let's go always gives "a 10-second warning first" (spec line 93-94). Leaving at once when nobody
  could be left behind is in its spirit, but record the change in the spec's "Changed" list.

**Still missing:**
- **No test for the home cab's cap.** The fix check's `test_coming_holds_the_cab_home_after_four` wasn't added.
  `test_coming_holds_it_but_not_forever` covers only the out cab, and `test_last_cab_home_takes_everyone` starts at
  16:59. A slip back to `LEAVES_BY` for the cab home wouldn't fail any test. Add: "16:30, Sam in the home cab at the
  rank, Jo presses Coming!: it waits for Jo's hold."
- **A test's wording is still wrong.** `test_whoever_is_in_the_cab_says_go` still says "SAM's go is NOT_YOURS until SAM
  hops in" (plan 812). By the rule, `by` stays JO while JO rides. This was left over from the first fix check (its N).

## 10. The `people_here()` call list: complete and right

**`Homestead.people_here()` has eight call sites, and the plan names all of them.**

| Call | What it does | Plan's choice |
|---|---|---|
| homestead.gd:660 | `spots_here` | keep (the stop) |
| :2296 | clock gate | `connected()` |
| :2305 | the crowd's players | keep |
| :2317 | night skip | `connected()` |
| :2411, :2431 | `end_day` | keep, after `bring_everyone_home()` |
| :2504 | `more_hands` | keep |
| rescue.gd:80 | `_lands_by` | keep |

**`Session.people_here()` has seven call sites, all listed, and all should keep meaning everyone:** session.gd:539,
around.gd:362/689/725, main.gd:1401/2184, overlay.gd:143.

**Why the choices are right:**
- `is_fast_forward` and `is_hurrying` read `.here` directly (homestead.gd:2322-2336), which already means "connected".
  That's right: a friend in town is awake, so an early nap at the stop doesn't fast-forward them. The plan was right to
  drop "fast-forward" from the list.
- Calling `bring_everyone_home()` first in `end_day` makes :2411 and :2431 correct. `send_to` from town doesn't run
  `_let_go`, which is right.
- **One dependency:** Task 3 relies on Task 6's `bring_everyone_home()`. That's fine, because before Task 6 only tests
  put anyone in town.

## Worth keeping

- **The stand.**
  - It's off the layby and past the land's west end.
  - Nothing pulling in, driving through, in a bay, an ambulance or a car-park exit gets near it. Only strip spots 4 to 5
    are tight.
  - The verge there is drawn ground.
  - (0.28, −0.45) is a real standing spot.
  - Don't move it towards the road.
- **`moves` taken from Folks, never from state.** The ordering is sound:
  - Session is an autoload, so it steps before Main each frame (project.godot:25, session.gd:126).
  - A host request's `send_to` runs inside `ask`, so that frame's stale `move()` carries the old count and is dropped.
  - `go_to_place` then runs at the next `_tell_changes`.
  - It only needs setting on join (finding 1).
- **The split caps and the corrected `go` rule.**
- **Town build ids from 1,000,000.** They close every id collision through `_builds.carried`, `tucked_in` and `cooking`.
- **The `people_here()` list.**
