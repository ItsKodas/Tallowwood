# Town step 1 plan: review of the fixes

*Fresh reviewer, 19 December 2026. I read the five earlier reports, the revised plan
(`docs/superpowers/plans/2026-12-19-town-step-1-taxi-and-finds.md` at bab8430), the spec's "Changed when the step 1 plan was
reviewed" section, and the code at bab8430 (paths are relative to `game/`). This is advice only. The owner decides.*

## In short

Most findings are fixed, and fixed well:
- One renderer.
- The cab as state, not a traffic vehicle.
- `people_here()` meaning the stop.
- The `moves` counter.
- `_let_go`.
- Fares that never go below zero.
- Town things counting after what friends made.
- Townsfolk on the street.
- The task reorder.

But five of the fixes don't work as written:

1. **Nobody can reach the cab at `Taxi.STAND` on foot.** The plan's reason ("within `Plot.WANDERS`") misreads `Plot`, and its
   own stand test can't pass.
2. **Semis and caravans leaving spots 4 to 7 are drawn driving through the waiting cab.**
3. **The new `go` rule contradicts its own test,** and leaves behind a friend who hasn't pressed Coming!.
4. **The cab home inherits the out cab's `LEAVES_BY` cap,** so after 4:15 pm a Coming! or Let's go in town sends it off at
   once.
5. **The `moves` counter still lets a stale place through on the host** if it's read from state, which the wording
   invites.

---

## 1. Each earlier finding: fixed, partly fixed, or left

### Builder

| # | Finding | Status |
|---|---|---|
| C1 | Taxi kind missing from traffic/VehicleLook tables | **Fixed.** The cab is no longer a traffic vehicle. |
| C2 | Two clocks | **Fixed.** One clock and `Taxi.today_at`. The Task 7 test numbers are consistent: 0:22 and 0:06 check out. |
| H1 | The stand takes roadside spots | **Partly.** It moved west and is view-only, so it takes no spots. But it's unreachable, and long vehicles are drawn through it (findings A and B below). |
| H2 | Town kinds don't fit `Things`, free one-offs | **Fixed.** `"in": "Town"` with every field, one flag, `_place`/`want` refuse them (`place_these` is driveway-only and `plan_these` is pieces-only, homestead.gd:1290, carpentry.gd:55), and the floors move to TownGround. *Left:* Task 1 Step 3 still says "use `Pieces.goes_at` rules, but not `Plot.is_land`", which contradicts itself (not recorded). |
| H3 | Stale place on the way home | **Fixed** by `moves`, with the host caveat in finding E. |
| H4 | A second Houses/Builds fights over globals | **Fixed** by one renderer. Leaks remain (finding I). |
| M1 | Delivery app | **Mostly fixed.** Hidden business, skips, no Cancel. *Left:* `test_phone_screens.test_every_screen_fits` calls `show_one` for every `Pages.BUSINESSES` key. The hidden entry has no `phone`/`icon`/`righto`, and the "only expected test edits" list doesn't name this test. |
| M2 | Stop systems running in town | **Mostly fixed** (Hands, worker, radios and nodes stand down). See finding I for the rest. |
| M3 | Town things take praise | **Fixed** (`by: ""`, remark/praise skip, the night-time test). See finding K for an id ambiguity. |
| M4 | Riders who drop out | **Fixed** (`Taxi.forget`, `by` passes on, `send_to` skips anyone away). |
| M5 | Cab timing and money edges | **Partly.** `LEAVES_BY` at pull-up and `go` is fixed, and so is `mini(FARE, money)`. *Left:* fares still land in `today.spent`, which the morning card shows as "Orders" (orders.gd:92). Not recorded. |
| M6 | Neon on a wall | **Fixed:** tables and ledges only. |
| M7 | Interfaces between tasks | **Mostly fixed** (`delivered.buyers`, `since`, `the`/`a`). *Left:* whether `changes_on` is compared with `state.day` or `state.day + 1` inside `end_day` (finding N). |
| M8 | Unowned visuals | **Fixed:** TownGround, Task 5 families, verandahs as props. Shop roofs stay planks or bricks, with no corrugated iron. That's acceptable. |
| M9 | "[F] Hop in" belongs to no file | **Fixed:** hands.gd is in Task 7. *Left:* it still says "the usual hold-F hint", and hold-F is store-everything (main.gd:1947). |
| Low | Test money, `Route.find`, `IconPictures.PICTURES`, vacuous tests | **Fixed.** |
| Low | `from_town` rename | **Fixed.** |
| Low | "Lorna is shut." wording | **Left:** Task 8 still uses the keeper's name. |
| Low | Hop-out at the rank goes to the stop | **Left**, and it's worse than Low (finding G). |
| Low | `held` in `_IN_HAND` | **Fixed by itself:** `_IN_HAND` is `Things.ITEMS.keys()` (session.gd:44). |
| Low | Sliding friends | **Fixed** (snap in `go_to_place`). |
| Low | Task 9 is several tasks | **Partly.** The town on screen is now Task 4, early. It's still one big task. |

### Scope

| # | Finding | Status |
|---|---|---|
| 1 | One renderer | **Fixed.** |
| 2 | Riskiest unknown proved last | **Fixed:** the town on screen is Task 4. |
| 3 | Invert `people_here()` | **Fixed.** "Re-list after BM" is there, but the count (13) is wrong (see section 2). *Left:* the honesty-box routing test (not recorded). |
| 4 | Taxi rules and traffic hooks | **Fixed:** view-only cab, CabStrip merge, no dead warning, car parks named. |
| 5 | Models | **Fixed:** their own task (5), in families. *Left:* ordinary pieces stay at 3, not cut to 1 (not recorded; minor). |
| 6 | BM 1a/1b | **Fixed.** |
| 7 | Cuts | **Fixed** (keeper F gone, still ride card, one flag). |
| 8 | Telling old crews | **Fixed** (`town_news`). *Left:* the new-game guide check isn't mentioned. |
| 9 | Remembering orders → step 2 | **Fixed.** |

### Balance

| # | Finding | Status |
|---|---|---|
| 1 | Fare below zero | **Fixed.** |
| 2 | Nearest-thing rule | **Fixed:** worth most, and seats have no `counts_as`. |
| 3 | Town things take a friend's credit | **Fixed**, and more strictly than suggested (a made build of the same kind blocks the town one). |
| 4 | Money alone makes a good spot | **Fixed as wording:** recorded in the spec, and the night test is fixed. The planter + bench + wild gum test wasn't added (minor). |
| 5 | Wages on the BuyCard | **Partly.** The money and wages line is there. The red warning line isn't. |
| 6 | Step 2 claim; `deliver` only for town items | **Fixed.** |
| 7 | Free `place` of town kinds | **Fixed.** |
| 8a | Late ring | **Fixed.** |
| 8b | OPEN sign | **Fixed.** |
| 8c | Is a ledge outdoors? | **Left** (finding K). |
| 8d | Pool runs out | **Fixed** by not releasing step 1 alone. |

### Multiplayer

| # | Finding | Status |
|---|---|---|
| 1 | Stale place home | **Fixed**, with the host caveat in finding E. |
| 2 | Drop-outs | **Fixed.** |
| 3 | Last cab while one is going | **Fixed:** its own `last` slot, level-triggered. |
| 4 | Shader globals | **Fixed.** |
| 5 | Let go when hopping in | **Partly.** `_let_go` frees seat, bed, carry, heading and making. *Left:* plates (`person.plates`) still ride to town. Not recorded. |
| 6 | Fare | **Fixed.** |
| 7 | Prompt in town | **Fixed.** |
| 8 | Riders stood down | **Fixed.** Road hit-tests are harmless in town because town y ≥ 0 > `ROAD_EDGE`. But see finding H for the rider's camera. |
| 9 | Network cost | **Partly.** Traffic to stop-only peers is done but over-applied (finding F), and the switch is timed. *Left:* every Coming! press resends the whole cab (not recorded). |
| 10 | Ten names | **Fixed.** |
| 11 | Ringing for free | **Fixed** (`AFTER_EMPTY`). |
| 12 | Rename, trips, snap, `START_SPOTS` before `way_out`, `SAVE_FORMAT`, checklist, host rides | **Fixed.** |

### Friends

| # | Finding | Status |
|---|---|---|
| 1 | Let's go leaves a Coming! friend | **Fixed** in the test and intent. The rule text is broken (finding C). |
| 2 | Finds gone in 1.5 evenings | **Fixed** by not releasing alone. The one-per-person rule is left to the owner, and the playtest checklist watches for it. |
| 3 | Credit | **Fixed.** |
| 4 | Empty street | **Fixed** (three locals, two benches). |
| 5 | Late ring | **Fixed** ("about 40 minutes", the 4:45 warning). |
| 6 | Dead 10 s warning | **Fixed in intent**, but the rule text makes the warning almost never happen (finding C). |
| 7 | Town not told | **Fixed** (`left` to everyone, names on the ride card). Heads in the cab windows were dropped; minor. |
| 8 | Esky | **Fixed**, and door.gd is recorded as a follow-up. |
| 9 | Keepers' lines | **Fixed.** |
| 10 | Words | **Mostly fixed.** *Left:* "Dug up when the road went metric" (suggested "Pulled out"), and `coming`/`leaving` still in News for big crews. Both minor. |

---

## 2. Do the fixes work? Most serious first

### A. Critical: nobody can walk to the cab at `Taxi.STAND = (-6, Plot.LAYBY)`, and the plan's stand test can't pass

**The evidence.**
- `Plot.WANDERS` only extends **y**. `can_wander_to` is `Rect2i(0, -WANDERS, SIZE.x, SIZE.y + WANDERS)` (plot.gd:43-44), so
  x never goes below 0.
- `Walking._is_free_of_tiles` checks the four corners at ±(ELBOW − CLOSE) = ±0.279 against `can_wander_to` (walking.gd:196-202).
  So the furthest west anyone can stand is x ≈ 0.28.
- A sedan the size of a car is 3.04 cells long (`VehicleLook.LONG.car` 1.9 × `Highway.SCALE` 1.6). Its box ends at x ≈ −4.48.
- That's 4.76 cells from the nearest standable spot. `REACH + REACH_SLACK` is 2.6 + 0.9 = 3.5 (homestead.gd:9, 11).

So `hop_in` at the stop is always too far.

**Where the plan relies on it.**
- The Architecture line "It's within `Plot.WANDERS` (8), so players can walk to it" is wrong.
- `test_the_stand_is_clear_of_traffic` asserts "STAND is within reach of the land (`Plot.can_wander_to`)". But
  `can_wander_to(Vector2i(-6, -2))` is false.
- Task 7 Step 5, "walk to it and hop in", can't be done.

**Fix.** Move the stand a little east and off the road, and measure reach from a real standing spot to the cab's box:
- For example, `STAND := Vector2(-4.5, -0.45)`. The box is then x −6..−3, so it's 3.3 from x 0.28 and within 3.5.
- y −0.45 also clears the long-vehicle problem in finding B.
- Rewrite the test:
  1. Take the nearest free spot on the land (`Walking.way_out(Vector2(0.3, STAND.y), …)`).
  2. Check that `Taxi.hop_in` accepts it.
- Confirm in a window that the ground west of x 0 looks right with a car on it.

If the cab must stay at x −6, give `hop_in` its own rule instead: standing within 1.5 of the land's west edge and with
y < 1. Make the F hint use the same rule.

### B. High (looks): semis and caravans leaving roadside spots 4 to 7 are drawn through the waiting cab

**The evidence.**
- `spots_for` clamps every strip spot to x ≥ 4.0 (traffic.gd:1151).
- Leaving, a vehicle's y is `lerp(LAYBY, NEAR_LANE, smoothstep(0.5, 0.5 + TURNS_OUT, spot − x))` (traffic.gd:742).
- Highway draws the front wheels at that y, `FRONT_WHEELS × SCALE` ahead of the middle (highway.gd:327-329).
- A semi leaving spot 4:
  - Its front bumper is 4.0 ahead of its middle.
  - It reaches the cab's east end (x −4.48) when the middle is at x ≈ −0.5.
  - At that moment y ≈ −2.32, only 0.57 from the layby. The two need 1.5 between them (0.75 half-width each).
  - So it overlaps by about 0.9 of a tile.
- A caravan leaving spot 4 overlaps by about 0.4. A semi at spot 6 overlaps by about 0.4.
- Cars, utes, trucks and the ambulance clear it.

**What doesn't help.** The host's traffic doesn't know about the cab, which is by design, so nothing steers round it. Only
strip spots are affected. Bays use `BAY_TURNS_OUT` 5.3 and clear it.

**The plan's claim and test.**
- "no car turns in or out across it" is false for semis and caravans.
- The test as worded ("its turn-out ends before `STAND.x + 1.5`") fails for the semi whichever end of the turn-out it
  measures.

**Fix.**
- Put the cab off the road, at y ≈ −0.45 (finding A). The drawn semi's bumper is then at y ≈ −2.0 at x −3, which is 1.5
  away.
- Write the test as: for each `LENGTHS` kind leaving spot 4.0, at every x across the cab's box, the gap
  `across(kind, −1, LEAVING, 4.0, x + front) − STAND.y` is at least `HALF_WIDE × 2`.
- Check it in a window with a semi parked at the west end.
- Fallback: raise the lowest strip spot to 8 for semis and caravans only. That changes traffic slightly, so only do it if
  the owner accepts it.
- Smaller (low): the cab's 2-second pull-in "along the road" goes through the near lane, and real traffic doesn't brake
  for a view-only car. Keep the pull-in path in the lane only west of x −1.5, or fade it in on the verge.

### C. High: the `go` rule contradicts the plan's own test and reopens "Let's go leaves a friend behind"

The plan says (Task 6, "While it waits", `go`):

> "If everyone `people_here()` is a rider, **or nobody holds it**, the cab leaves now."

`test_lets_go_warns_when_someone_could_still_come` expects the opposite: "SAM in the cab, JO at the stop, no hold: go
leaves WARNS later."

With the rule as written, the 10-second warning only happens when someone has already pressed Coming!. That's exactly the
case where the hold protects them anyway. A friend walking over who hasn't pressed yet is left behind.

**Fix.** Drop "or nobody holds it". The rule becomes:
- Leaves now when nobody in the cab's place is left out of it.
- Otherwise `until = max(now + WARNS, latest running hold)`, capped.

Also say what "everyone in the cab's place" is, because `people_here()` now excludes riders and town players:
- Out cab: `people_here().is_empty()`.
- Home cab: no one with `where == IN_TOWN` who isn't a rider. `in_town()` includes riders, so filter by `where`.

### D. High: the cab home is capped by `LEAVES_BY`, so after 4:15 pm Coming! or Let's go in town sends it off at once

The plan says:
- `coming` sets `until = min(max(until, holds[name]), at + HOLDS_AT_MOST, today_at(LEAVES_BY))`.
- `go` is "still capped as above".
- "The same `hop_in`, `hop_out`, `go` and `coming` rules apply, for players in town."

**What goes wrong.** At 16:40, Sam hops in at the rank and Jo, inside Bert's, presses Coming!. `until` becomes
`today_at(16.25)`, which is already past, so the cab leaves on the next tick without Jo. Jo then waits for the last cab
alone. That's the left-behind case again, and it's in the busiest hour for the cab home.

**Fix.**
- Cap the out cab by `LEAVES_BY` and the home cab by `today_at(LAST_HOME)`.
- Add `test_coming_holds_the_cab_home_after_four`.

### E. High: the `moves` counter still lets a stale place through on the host, and in Task 3 if it's read from state

**The current code.**
- The client's place is `_places[me]`, set by `Session.move()` from `Folks.step` every frame (folks.gd:424, session.gd:354-358).
- The client sends it in `_step_player` (session.gd:821-822).
- On the host, `Session.ask` runs `world.request` at once (session.gd:340ff). `send_to` then bumps
  `state.people[me].moves` in that same call.
- The `changed` signal, and with it Main's `go_to_place`, only fires at the next `_tell_changes` (session.gd:409-416).
- In between, the same frame's `Folks.step` calls `move(old position)`.

**What goes wrong.** The plan says the place carries "its own person's moves as it last saw them". If that's read from
`Session.state.people[me].moves` (the obvious reading, and the only one available in Task 3, whose Files list has no
folks.gd), the host's stale position carries the *new* `moves` and passes.

The plan's "riding → dropped" rule hides this for hopping in. It doesn't hide it for:
- `taxi_hop_out` (riding → stop): the stale spot is accepted and clamped;
- a host-driven `send_to(STOP)` reached by a host request.

Clients are safe only if `go_to_place` runs synchronously inside `_on_changed` before the next `move()`.

**Fix.**
- Say that `moves` in a place message is the value Folks last *applied*, set by `Folks.go_to_place`, never read from state.
  `Session.move` takes it as a parameter.
- Add `"moves": TYPE_INT` to `Messages.KINDS.place.fields`. `_is_whole` ignores unlisted fields (messages.gd:90-94), so
  without this a missing or bad `moves` would arrive as null.
- Put `net/messages.gd` and `view/folks.gd` (or a stub `moves` field) in Task 3's Files.
- Add a host-side test: the host's own `move()` with the old `moves`, after its own `taxi_hop_out`, is dropped.

### F. Medium: riders waiting in the cab at the stand stop getting traffic, so the road freezes on their screen

**Where.** Task 3 says traffic goes only to peers "whose `where` isn't `STOP`" are skipped. Riders are `RIDING` while the
cab waits at the stand for up to 90 s (`HOLDS_AT_MOST`). Their screen still shows the stop: the RideCard only covers
`going`. So their highway gets no news, and vehicles stall or snap.

**Fix.**
- Skip only peers whose `where == IN_TOWN`, and riders whose cab is `going`.
- Say so in Task 3's rule and in `test_no_traffic_for_town_players`, adding "a rider waiting at the stand still hears
  traffic".

### G. Medium: hopping out of the cab home sends you to the stop, free

The plan says `hop_out` "sends them back to the stop at a `home_spot`", and "The same … `hop_out` … rules apply, for
players in town."

**What goes wrong.** Read literally, hopping out of the waiting home cab at the rank teleports you home, with no fare and
no ride. The builder flagged this as Low, and it's still there.

**Fix.**
- From the home cab, `hop_out` sends the player to `IN_TOWN` at a free spot beside `Town.RANK` (`Town.ARRIVES[i]`).
- Add a test.

### H. Medium (ambiguous): the rider's figure and camera while the cab waits at the stand

`send_to(name, RIDING, RIDING_SPOT)` sets `landed = (-500, 0)`. `Folks.go_to_place(where, landed)` "puts my figure at
`landed`", and Main's camera follows `folks.spot` (`_middle()`, main.gd:2123-2127).

**What goes wrong.** Read literally, every rider's screen jumps to an empty spot 500 cells west for up to 90 s while the cab
waits. "Riding … my figure doesn't move" says the opposite.

**Fix.**
- While riding, `go_to_place` hides my figure where it is, and the camera looks at the cab (STAND or RANK).
- Only `IN_TOWN` and `STOP` move the figure to `landed`.

### I. Medium: one renderer still has leaks

The approach is right: `Houses._state` and `Builds._builds` are just references, so stray `change()` calls redraw the town,
not the stop (houses.gd:120-140, builds.gd:90-108). But the town builds are numbered from 1, the same ids the stop uses,
and several of Main's per-frame feeds are keyed by stop ids or stop positions.

**Build-id collisions.**
- `_builds.carried = _carried_spots()` (main.gd:392, 460-467) maps the stop's `state.carrying` ids to `folks.spot_of(name)`.
- A friend at the stop carrying build #5 in build mode then makes the town's build #5 (a counter or display) ride along
  (`Builds._ride`, builds.gd:237-246). That happens if Folks keeps hidden friends' spots.
- `tucked_in` and `cooking` are keyed the same way, though only beds and barbecues react to them.

**Stop events drawn in town.** The plan's skip list names only "sale coins and drivers' words over heads". These also float
up at stop positions in the town frame:
- `came_round` (main.gd:733);
- `made` (`_show_made`, 936-939);
- `made_dish` (871);
- `emptied` (874-877);
- `_float_goods` for `roof`/`piece_removed`/`removed` (790, 793, 880);
- `chat_line` (854, gated only on distance from `folks.spot`, which is local in town).

**Strings.**
- `_show_night()` runs every frame (main.gd:418) and calls `strings_shown()` → `_strings.lit_strings()`.
- `lit_strings()` ignores visibility and keeps the last `_lit` (strings_look.gd:146-155).
- `_sky.lamps()` is non-zero by day in a storm (`STORM_LAMPS × storm`, sky.gd:162-163).
- So on a stormy afternoon the stop's string lights cast pools inside Lorna's at the same local cells.

**Doors.**
- `_houses.step(..., folks.spots() + _highway.spots(), ...)` (main.gd:396) opens doors for people near them
  (houses.gd:176-186).
- The highway's stale shopper spots, and any hidden friends in `folks.spots()`, open town doors for nobody.

**Fix: one gate, not a list.**
- Away from the stop, Main sets `_builds.carried`, `cooking` and `tucked_in` to empty.
- `strings_shown()` returns [] and only town people are passed to Houses.
- Every `_overlay.float_up`/`say_over` for a stop event goes through one helper that drops it unless `folks.place == STOP`.
- Add this to Task 4's `test_stop_changes_wait_while_in_town`: a friend's carried build id that matches a town display
  leaves the display where it is.

### J. Medium (ambiguous): what "redraw the stop the way `_on_joined` does" and "show_place" run

**The way home.** `_on_joined` (main.gd:653-675) starts with `empty()` and ends with `folks.enter()` and `around.arrive()`.
- `empty()` closes the phone, forgets the worker's jobs, clears the overlay and folks, and snaps sky and weather.
- `folks.enter` clears every figure.
- Task 12 puts the join note into `around.arrive()`. If coming home reuses `_on_joined`, the "Sam and Jo are in town" note
  repeats on every trip home.
- Separately, `arrive()` returns early for anyone who isn't the host (around.gd:603). The joiner's note must go before that
  guard.

**The trigger.** Nothing says what calls `show_place`. Proposed:
- `_on_changed`'s `"person"` case, for `Session.me`, when `where` differs from `folks.place`.
- `_on_joined` always resets to `STOP`.

**Fix.** Name a `_draw_stop()` taken from `_on_joined`:
- `_highway.clear()` then `show_parked`;
- `_wild`, `_fields`, `_builds`, `_strings`, `_houses` and `_wishes` `.show_all`;
- `_move_looks`, `_no_parking`, `_signs_are_old`.

Leave out `empty()`, `folks.enter` and `around.arrive`. Name the trigger as above.

### K. Medium-low: the `Rest` rule against rest.gd as it is

What already works:
- `around()` only gathers builds whose `what` is in `WORTH` (rest.gd:49). Town kinds aren't, so step 1 ("taken out")
  needs no code.
- `remark` and `_get_up` both use `found[0]`/`best[0].id` with `Homestead.by_of` (rest.gd:120-126, traffic.gd:1478-1481).

What's ambiguous:
- **The entry's id.** Step 3 adds the town entry back "with no `by`".
  - If its id is −1 (as wild things are), `remark` can't tell it's a town build, so step 4 ("skip any build with
    `"in": "Town"`") can't be done.
  - If it keeps the build's id, `by_of` gives "" anyway, because `_set_down` sets `by: ""`.
  - *Fix:* keep the real id and add `"town": true` to the entry.
  - `remark` picks the first non-town entry as `best`. `_get_up` must use the same entry, or the friend `remark` names
    won't get the `praised` count.
- **Outdoors.** `around()` requires `is_outdoors(build.cell)` (rest.gd:49). Say whether `town_counts` does too, and where a
  ledge rider's cell is (inside or out). That's balance 8c, still open.
- **Unlit neon by day.** Neon is "lit at night, as the lantern does", but `WORTH.string_lights` is 0.1 by day. Say whether
  unlit neon counts 0 or 0.1 by day.
- **The test.** `test_a_friends_flowers_come_first` says "praise still names JO". JO's flower box alone is 0.6, below
  `GOOD`, so `remark` gives a hint, not praise. Add shade or a birdbath to make the spot good.

### L. Medium-low: `people_here()` calls, and which need `connected()`

There are **15** call sites outside tests, not 13. `Session.people_here()` (session.gd:148) is a separate function. The
plan should say it keeps its meaning (everyone here), because all its callers want that.

**`Homestead.people_here()`**

| Call | What it does | Should use |
|---|---|---|
| homestead.gd:660 | `spots_here` | at the stop |
| :2296 | clock gate | **connected()** |
| :2305 | crowd players | at the stop |
| :2317 | `_asleep_for` (night skip) | **connected()** |
| :2411 | `end_day` per-person reset (asleep, sore, passed out) | **connected()**, or send everyone home *first* in `end_day`. The plan doesn't fix the order. |
| :2431 | `today.been_here` | **connected()** (harmless once everyone's sent home first) |
| :2504 | `more_hands` | at the stop |
| rescue.gd:80 | `_lands_by` | at the stop |

**`Session.people_here()`: all keep "everyone here"**

| Call | What it does |
|---|---|
| session.gd:539 | `_free_color`. Counting a friend in town as gone would let a joiner take their colour. |
| around.gd:362 | asleep news |
| around.gd:689 | Discord "here" count |
| around.gd:725 | "closes for all" |
| main.gd:1401 | "N of M asleep" |
| main.gd:2184 | `_darken` |
| overlay.gd:143 | name tags |

**Already "everyone" and left alone:** `is_fast_forward` and `is_hurrying` read `person.here` directly (homestead.gd:2324,
2331).

**Direct `.here` checks the plan says use `people_here()`:** traffic.gd:404 (the bell), :528 (`_listeners`) and :542
(seated remarks). All three are distance-gated, so they're safe either way. Converting them is fine.

### M. Low-medium: `_let_go` shared by `go_away` and `send_to`

This works. `go_away` today (homestead.gd:616-625) does `_put_back` and `heading` always, and `making.put_away`,
`rescue.forget` and the seat/bed/out reset only when they're here.

Notes:
- `send_to` should call `_let_go` before changing `where`. Otherwise `making.put_away` and `_put_back` run against a
  far-off spot.
- In `go_away`, keep `here: false` in its own `set_person`. Two person changes are fine.
- Clearing `out` can't cure a knocked-out player for free: `_request` refuses everything while `Rescue.is_out`
  (homestead.gd:717), so nobody out can hop in.
- **Plates are still missing** (multiplayer 5). A player holding plates takes them to town, and a waiting driver's dish
  can't be served. Either `_let_go` puts plates back (as `staff.put_plates_back` does) or `hop_in` refuses with
  `HANDS_HAVE_PLATES`.

### N. Low-medium: smaller ambiguities

- **The home cab's drop-off has no state.**
  - "The cab stays drawn at the stand for `DROPS_OFF`" doesn't say whether `state.taxi.home` stays set.
  - If it does, a town player hopping in during those 3 s joins a cab that has already arrived.
  - `test_cab_home_from_the_rank` expects `home` empty right after the ride.
  - *Fix:* add `doing: "dropping"`, which `hop_in` treats as "no cab", or a separate `state.taxi.dropping`.
- **`changes_on`.** Inside `end_day`, compare `changes_on` with `state.day + 1` (the morning being made) or with
  `state.day`, and make `test_a_couple_change_every_three_days` agree. This was builder M7, and it's still open.
- **`test_whoever_is_in_the_cab_says_go`** says "SAM's go is NOT_YOURS until SAM hops in". By the rule, `by` stays JO while
  JO rides, so SAM's go is NOT_YOURS after hopping in too. Reword the test.
- **The TALLOWWOOD sign** at local (2, 21) is on the bitumen (rows 18..23), in the cab's path. Put it on the south
  footpath (y 24..25) or at x 0..1.
- **"Every Coming! press resends the cab"** (multiplayer 9) is still there. Change `holds` only when the hold moves by
  more than a second.
- **`Orders._pay`** writes `today.spent`, so fares and town buys show as the morning card's Orders line (morning_card.gd:27).
  Say whether that's intended.
- **`Things.STORABLE` and `_IN_HAND` gain 23 items.** `test_piles` builds a handful for every item (test_piles.gd:111) and
  `test_sounds` checks every storable's sound (test_sounds.gd:21). Both have defaults, so they should pass, but a carried
  neon star is drawn by `PersonLook._make_handful`'s default box. Say whether Task 5 gives it a held look.
- **A friend glides off-screen when hopping in.** Places go on the unreliable channel and changes on the reliable one. The
  host sets `_places[name]` to −500 at once, so a friend's `places` update can arrive before the `person` change. My Folks
  then glides that friend west for a few frames before hiding them. *Fix:* Folks ignores a place more than a few cells from
  the friend's drawn spot unless their `where` or `moves` changed.

---

## 3. Still ambiguous enough for two reasonable implementations

1. Where the cab stands and how reach is measured (A, B).
2. The `go` rule (C), and which hour caps the cab home (D).
3. Where `moves` comes from: Folks' applied value or state (E). Whether it's a declared message field.
4. Who gets traffic while riding (F).
5. Where hop-out from the cab home lands (G).
6. The rider's figure and camera at the stand (H).
7. What `show_place(STOP)` runs, and what triggers it (J).
8. The town entry's id in `Rest`, `_get_up`'s `best`, outdoors for ledge riders, and unlit neon by day (K).
9. The order in `end_day`: send home before the per-person loop? Also `Session.people_here` keeps its meaning (L).
10. The drop-off state (N), and the `changes_on` comparison day (N).

## Worth protecting

- **One renderer fed `Town.layout()`.** It works with today's Houses and Builds, because both hold their world by reference.
  The stray `_houses.change()` calls then redraw the town, not the stop.
- **The cab as state drawn on each PC.** It removes every traffic-table and booking risk. Only its spot needs moving.
- **`people_here()` meaning the stop.** New Business Management checks are safe by default.
- **The `moves` counter.** It's the right tool for both directions, once it's taken from Folks.
- **`_let_go` shared by both paths,** the `last` cab slot, `AFTER_EMPTY`, fares as `mini(FARE, money)`, the Rest rule
  "made things first, then the best single town thing", and not releasing step 1 alone.
