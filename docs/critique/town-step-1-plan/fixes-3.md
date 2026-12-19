# Town step 1 plan: third check of the fixes (2c70ea0)

*Fresh reviewer, 19 December 2026. Advice only; the owner decides. I checked only the corrections in
`git diff e7ce2d9 2c70ea0 -- docs/` against the code. Paths are relative to `game/`; "plan" is
`docs/superpowers/plans/2026-12-19-town-step-1-taxi-and-finds.md`. For the traffic geometry I re-ran the second
reviewer's script (a geometry script kept outside the repo, a copy of
`Traffic.across` plus Highway's steering and pulled-back wheels).*

## In short

- **The reach fix works.** `Taxi.at_the_stand` makes "[F] Hop in" possible from where walking stops (0.28, −0.45).
  The zone isn't too generous. But it needs two guards (finding 3) and an F priority (finding 4).
- **The stand still misses the plan's own margin.** A semi leaving spot 4 clears the cab by 0.27. The plan's test asks
  for at least 0.3 (finding 1).
- **The `moves` fixes close all four freeze cases** from the second check. Two small wording problems are left
  (finding 5).
- **`_draw_stop()` is the right list,** and it matches main.gd:656-672. But calling it on every move to `STOP` redraws
  the stop when someone just hops out of a waiting cab (finding 2).
- **One contradiction:** the town's build ids (finding 6).

---

## 1. Medium: at x −5.5 a semi leaving spot 4 misses the cab by 0.27, and the plan's test asks for 0.3

**Evidence.** I ran `stand_sim.js` with STAND (−5.5, −0.45). Both bodies are 1.5 wide, the width Highway uses
(`Traffic.HALF_WIDE` 0.75).

| Leaving spot 4 | gap |
|---|---|
| semi | **0.27** |
| caravan | 0.71 |
| truck | 1.21 |
| car, ute, ambulance | 1.7 or more |

- The tightest point hasn't moved: it's the land-side front corner of the semi as it starts to angle out, near x 0.4
  (its middle).
- So moving the stand 1 tile west gains only 0.20. The plan's note at line 97 is true ("further out than at −4.5"), but
  that doesn't make the margin safe.
- `test_the_stand_is_clear_of_traffic` (plan 866-869) requires "misses the box by at least 0.3". The plan never says how
  wide the box is (line 95 gives only x −7 to −4).
  - With a 1.5-wide box the test **fails** at the plan's own STAND.
  - With the drawn car's width (0.76 × 1.6 = 1.22, vehicle_look.gd:356) the gap is 0.39, and the test passes.

**Fix (pick one, and write it in the plan):**
- **Preferred: move STAND to (−6.5, −0.45).** The semi gap becomes 0.50 (0.38 at −6.0).
  - The box becomes x −8 to −5. The pull-up starts from x −12 (line 928). The `grow_around` cells move with it.
  - Moving it costs nothing, because `at_the_stand` no longer depends on the stand's x.
- **Or** keep −5.5 and say the box is 1.22 wide in y (the drawn mesh), so the test measures 0.39.

Either way, keep the plan's warning that STAND.y must not move towards the road. At y −0.3 the gap would be 0.40, but
the cab's back half would sit further onto the grass (second check, finding 4).

## 2. Medium: hopping out of a waiting cab redraws the whole stop, and blanks the road for a moment

**Evidence.**
- The trigger (plan 585-587) calls `show_place(where)` for any bump to `moves` unless `where` is `RIDING`.
- `hop_out` at the stop is `send_to(STOP, home_spot)` (plan 750), which bumps `moves`. So it runs `show_place(STOP)` →
  `_draw_stop()`.
- That happens on a screen that never left the stop: riding keeps the place and the camera (plan 566-567). So it costs a
  full redraw: houses, builds, wild, fields and strings `show_all`, `_land_sounds.clear()`, and `_highway.clear()`.
- `_highway.clear()` (highway.gd:67-77) throws away every vehicle and shopper on the road.
  - `show_parked` puts back only the cars in car parks.
  - The rest come back at the next `traffic` snapshot (session.gd:389-394, every `PLACE_SECONDS`).
  - So cars on the strip and road vanish and pop back, and shoppers mid-walk are re-made.
- The same happens in town: hopping out of the waiting home cab runs `show_place(IN_TOWN)` again.

**Fix.** In `_on_changed`, read `folks.place` before `go_to_place`. Call `show_place(where)` only when `where` isn't
`RIDING` and differs from that old place. `go_to_place` still snaps the figure to `landed`. Add to
`test_town_view.gd`: hop in and out at the stop, and `_draw_stop` isn't called (count the calls, or check that a
road vehicle's look is the same node).

## 3. Medium: `at_the_stand` is true for the riding spot and for town spots, so the hint and F need two guards

**Evidence.**
- `at_the_stand(spot)` is `x <= 1.0 and -2.0 <= y and y <= 1.5`, with no lower bound on x.
  - `Town.RIDING_SPOT` (−500, 0) passes.
  - At the host, `hop_in` from a rider is refused only because the rider gate runs first (plan 458). That works, but
    it's fragile.
- **On my own PC,** Hands works from `_folks.spot`.
  - While riding, `go_to_place(RIDING)` keeps place and camera (plan 566), so `_folks.spot` stays where I hopped in,
    right inside the zone. With the out cab still waiting, "[F] Hop in" would show while I'm already in it.
  - In town, `_folks.spot` is in town-local cells (0..64). Any town spot with x ≤ 1 and y between −2 and 1.5 passes too.
    Whether the town's edge is walkable there depends on `Town.can_walk`, which is the whole `SIZE` rectangle (plan 193).
  - The plan says F still works in town and while riding is off (plan 609-610). But it doesn't say the stop's F-at-cab
    check needs my `where`.

**Fix.**
- Make the rule `-1.0 <= spot.x and spot.x <= 1.0 and …`.
- In Hands and the `_what_now` hint, show "[F] Hop in" only when `Homestead.where_of(Session.state, Session.me) ==
  Town.STOP` and `state.taxi.out.doing == "waiting"`. Don't use `folks.place`, which stays `STOP` while riding.

**Not too generous.** The standable part of the zone is x 0.28 to 1.0 by y −2 to 1.5, a strip 0.72 tiles wide along the
land's west edge. Hopping in from a car park or a bay there is about 5 tiles from the cab, which reads fine. Hands
*can* show the hint now. The second check's `usable()`-from-ahead problem (hands.gd:689-694) doesn't apply, provided
the cab check uses `at_the_stand(_folks.spot)` rather than `REACH`.

**Small extra.** `home_spot(i)` starts at (1.5, 0.5) (plan 728), outside the zone. Someone who hops out has to step half
a tile west to hop back in. That's fine, or start the home spots at x 0.6 if you want them inside.

## 4. Low-medium: what F does at the west end, cab or build, is not decided

**Evidence.** F's order is fixed in main.gd:1850-1870:
1. an open storage panel
2. `seat_beside`
3. roofs
4. close the panel
5. `usable()`
6. `point_out_front`

The hint (main.gd:1452-1500) follows the same order. Builds sit in the zone:
- crates, seats or a bed in cells x 0 to 1;
- a parking bay on the strip (`Parking.is_on_strip`, parking.gd:471), which `can_use` counts (hands.gd:765).

So depending on where the cab check goes:
- **Before `usable()`:** F at a crate at the land's west edge hops you in while a cab waits.
- **After `usable()`:** a bay at x 0..2 on the verge takes F from someone standing at (0.3, −0.45), and they can't
  hop in at all.

**Fix.** Say where the cab goes in both lists. Suggestion: the cab wins only while I face west
(`cos(_folks.facing) < 0`); otherwise `usable()` keeps its place. Add a line to `test_the_cab_can_be_reached_on_foot`:
with a crate at cell (0, 0), facing west gives "[F] Hop in" and facing east opens the crate.

## 5. Low: two wording gaps in the `moves` fix (otherwise sound)

**What's now right.** I traced each of the second check's four cases against the code:
- **Rejoin from a fresh client.**
  - `_let_in` → `arrive` keeps the person, `moves` included (session.gd:523).
  - The welcome carries that state (session.gd:910-915). `folks.enter` reads it, so the host and the client agree.
- **The host loads another save.**
  - `_init` resets `moves` to 0. `take_changes()` (session.gd:186) discards the arrival news.
  - `joined` → `folks.enter` reads 0. The two agree.
- **The first change after a rejoin.** Folks' value equals the state's, so a `bar` change isn't a bump.
- **Leaving while in town.** `folks.enter` resets the place to `STOP` and Main shows the stop.

Session steps before Main (autoload), so a host's stale `move()` in the same frame as `send_to` carries the old count
and is dropped, as intended. A place dropped for `where` (riding) also isn't written to `_places` (plan 465). I found
no case left where a legitimate place is dropped for good, or a stale one gets through.

**Gaps:**
- **"`Session.move`'s `moves` argument defaults to Folks' value" (plan 463-464)** can't be written as stated.
  - Session is an autoload with no Folks.
  - `test_session.gd` (lines 11, 61, 96, 191, 192) has no Folks at all.
  - `Session.move`'s only real caller is folks.gd:424.
  - *Fix:* `func move(position, facing, held, work, moves := 0)`, and folks.gd:424 passes `moves`. Tests stay at 0,
    which matches people with no `moves` key.
- **Order inside `folks.enter`.** `enter` runs `change(player)` for everyone (folks.gd:140-141). If `change` gains the
  "snap when `where` changed" logic (plan 568), set `place = STOP` and `moves` *before* that loop.
  - Also say that `_on_joined` un-hides the stop and hides the town directly, not through `show_place(STOP)`.
    Otherwise `_draw_stop()` runs twice on every join.

## 6. Low: the town's build ids are described two ways

- Task 1, plan 187: "Builds are keyed from 1, their own numbering, never the stop's."
- Task 4, plan 595: "Town build ids start at 1,000,000 in `Town.layout()`."

An implementer doing Task 1 first will key from 1. Then `_builds.carried`, `tucked_in` and `cooking` (main.gd:377-379)
collide with stop ids.

**Fix:** change line 187 to "keyed from 1,000,000", and test it in `test_town_layout.gd`.

## 7. Low: `_draw_stop()` and what's drawn every frame

**The list is right.**
- main.gd:656-672 is: `show_parked`, `grow_around` (only on a new number), wild, fields, builds, strings,
  `_signs_are_old`, `_land_sounds.clear()`, houses, `pieces_changed`, wishes, move looks, no-parking.
- With `_highway.clear()` first, that's everything `_on_joined` draws from state.
- Lights aren't drawn there. `_show_night()` sets `LampList`/`StringList` every frame (main.gd:2174-2176), so they come
  back by themselves.
- The plan's list in words (line 590-591) leaves out parked cars (`show_parked`) and `_land_sounds.clear()`.
  *Fix:* say "lines 656-672, all of them", so nobody trims the extract to the named list.

**Per frame, from `Session.state`, while away.** These are drawn without `_on_joined`, so `_draw_stop` can't miss them.
They only need the away gate:
- **Kept maps, harmless once their nodes are hidden as the plan says.**
  - `_move_looks.redraw(state)` at main.gd:336 still rebuilds while hidden. Worth gating for cost only.
  - Also `_car_parks.show_map(LaneMap.of(state))` (:346) and `_crosses.show_all(state)` (:382).
- **`_houses.mark_jobs(job_spots)` (:379)** reads `_state.plans`, which is `{}` in the town's layout (plan 186), so
  it's harmless.
- **`_what_now()` and F (main.gd:1440-1500, 1850-1870) need the gate.** They read `hands.usable()`, `seat_beside()`
  and `bell_behind()`, which walk `Session.state.builds` against `_folks.spot`. In town that spot is in local cells,
  which overlap the stop's cells. So a stop crate at the same cells would show "Open", and F would open it from town.
  - The plan's "Hands stands down … storage panels off" covers the intent. Name these three functions so the gate goes
    in the right place.
- **The host's own road.** On the host, traffic reaches Main through `traffic_moved.emit` (session.gd:394) and
  main.gd:266, not through a message.
  - "Traffic messages go only to players at the stop" (plan 483) therefore doesn't stop the host's hidden `_highway`
    from making `VehicleLook`s and shoppers while the host is in town. `_draw_stop` clears them, so this costs time
    only.
  - *Fix:* connect through a small Main function that skips while `not is_at_stop()`. That covers the host and clients
    alike.

## Worth keeping

- **`at_the_stand`:** a rule, not a distance. It's simple, doesn't depend on the stand's x, and both the host and Hands
  can use it.
- **`HANDS_HAVE_PLATES` on `hop_in`.** It's honest and one line, and plates never leave the stop.
- **`moves` in `folks.enter` plus the reset to `STOP` on joining.** That closes every freeze case found before.
- **One `_draw_stop()`** shared by joining and coming home, starting with `_highway.clear()`.
- **The traffic rule** "only players at the stop and riders of the out cab while it waits".
- **The new tests:** the rejoin/reload freeze, the cab home after 4:15, nothing growing under the cab, and leaving in
  town.
- **The spec's "Changed" list** now records Let's go leaving at once, and the plates rule.
