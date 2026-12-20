# Town step 1 plan: multiplayer and saves review

*Fresh reviewer, 19 December 2026. Reviewed `docs/superpowers/plans/2026-12-19-town-step-1-taxi-and-finds.md` against the
town spec (including "Settled on 19 December 2026"), critique 11, and the code at 263f704 (`net/session.gd`,
`net/messages.gd`, `net/enet_route.gd`, `net/steam_route.gd`, `sim/homestead.gd`, `sim/traffic.gd`, `sim/rescue.gd`,
`sim/kitchen.gd`, `sim/orders.gd`, `rules/people.gd`, `view/main.gd`, `view/folks.gd`, `view/houses.gd`,
`tests/playing_together.gd`). This is advice only. The owner decides.*

## In short

The plan's core choices are right for 4 to 10 players, and they answer most of critique 11. These are the far-off
offset, the three places with a riding state in between, the host deciding everything, and nobody being saved in town.
Four problems would show up in the first co-op playtest and should be fixed in the plan before building:

- stale places on the way **home**;
- riders who drop out staying in the cab;
- the last cab at 5 pm when a cab home is already on the road;
- the hidden stop overwriting the town's shader globals whenever a friend builds.

## Worth protecting

- **The far-off offset (1,000 cells).** Reach, serving, pallets, building and "someone's standing there" are all
  distance checks on `_spots`, so a player in town is simply too far away. Kitchen prep even stops by itself
  (`kitchen.gd:36`, `Plot.far_from(at, …) > Dishes.STAYS_WITHIN`). Most of the "one world, two places" risk goes away
  without touching each system.
- **The riding state between the two places.** Places and traffic go on the unreliable "latest only" channel. Changes go
  on the reliable one (`enet_route.gd:76-79`, `steam_route.gd:121-122`), so a `places` packet can arrive before or after
  the `person` change that moved someone. The ten seconds in the cab hide that from people watching. When someone goes
  from the stop to riding to town, nobody watching sees a jump. Keep the ride, and never move anyone straight from the
  stop to town or back.
- **`people_here()` for the clock and sleep, `at_stop()` for the stop.** The clock keeps running with everyone in town,
  and friends in town hold up an early night (`homestead.gd:2296`, `:2317`, `:2323-2335`). Both are right.
- **The host settles every race,** for example `test_one_find_two_buyers`.
- **Saves.** Nobody is saved in town, `state.taxi` is emptied on load, and `state.town` is small. A full `found` list
  plus `shown` and `trips` for ten names is well under 1 KB of the 1 MB welcome.
- **The cab's limits.** It costs $10 a cab, "Let's go" gives a 10-second warning, and holds are capped at
  `HOLDS_AT_MOST`. Nobody can hold the cab forever.
- **Joining always lands you at the stop,** with the waiting cab read from state rather than from news you missed.

## Findings, most serious first

### 1. A stale town place is clamped into the stop on every trip home (high)

**Where.** Task 3's rule in `_hear_player` is "At the stop: clamp as now". The client keeps sending its last position
15 times a second:

- `Folks.step` calls `Session.move` every frame (`folks.gd:424`);
- `_step_player` resends `_places[me]` (`session.gd:821-822`).

So the client keeps sending its town position until it has heard that it's home and moved its own figure.

**What goes wrong.**

1. At the end of the ride home (or at the last cab, `end_day` or a reload), the host runs `send_to(STOP, home_spot)`.
2. The places already on their way, such as (1012, 20), now pass the "at the stop" rule.
3. They are clamped to `Vector2(Plot.SIZE)`: x = 88, y = the town row (16 to 25). See `session.gd:890`.
4. `_places[player]` and `world.stand` are set there, and the place goes to everyone.
5. Every friend at the stop sees the rider pop up about 20 tiles south of the stand on the east edge, then jump back. For
   at least one round trip, the host has their `_spots` there.

This happens on every trip home for every player who isn't the host, not just rarely. `test_stale_place_is_dropped`
covers only the other direction: a stop place after hopping in.

**A second way in, inside the client.** Folks adds or takes away `Town.OFFSET` depending on `Folks.place`. If
`show_place` flips `Folks.place` before moving my figure to `landed`, one frame sends a stop position plus the offset.

- Stop spot (30, 10) becomes (1030, 10).
- That is inside the town rect, and inside Bert's (`Rect2i(28, 7, 10, 9)`).
- The host accepts it as a town spot, and everyone in town sees me appear in Bert's for a frame.

**Fix.**

- **Preferred:** add a `moved` counter to each person. `send_to` raises it. The client puts it in its `place` message, a
  new int field in `Messages.KINDS.place` (old clients are already turned away by the version check). The host drops any
  place whose counter is older than the person's. This covers both directions, the client's flip order, and the host's
  own `move()`.
- **Without a message change:** at the stop, drop any place with `Town.is_town_spot(pos)`, or x more than
  `Plot.SIZE.x + 2`, or near `RIDING_SPOT`. Clamp only the rest.
- **Either way:** make `show_place` move my figure to `to_drawn(landed)` and flip `Folks.place` in one call, before the
  next `Session.move`.
- **Tests:** `test_stale_town_place_after_home_is_dropped` (two sessions) and a Folks test that the first `to_sent` after
  `show_place` equals `landed`.

### 2. Someone who drops out of the cab stays in it (high)

**Where.** Task 3 has `go_away` set `where = STOP` and nothing else. Task 4's cab keeps `riders` and `by`. At the end of
a ride, "Each rider is sent to IN_TOWN … in rider order".

**What goes wrong.**

- **Kim drops out during the ride to town.** At the end of the ride, `send_to` sets Kim's `where = town` and puts Kim in
  `_spots` while Kim is away (`homestead.gd:625` had just removed it).
  - `Taxi.who_is_in_town` is static, works on state and isn't said to check `here`. The Taxi app on every PC then says
    "In town: Kim", and a joiner is told "Kim is in town" while Kim is offline.
- **Kim rejoins within the 10-second ride.**
  - `arrive` puts Kim at a `START_SPOT` with `where = stop`.
  - The cab still lists Kim, so `CabPanel` (which goes by `riders`) may show the cab panel at the stop.
  - At the end of the ride Kim is sent to town mid-play, from wherever they've walked.
- **`by` drops out while the cab waits.** `by` passes on only when `by` hops out, so nobody else can press "Let's go".
  Everyone waits out the full timer.
- **The same happens with `_let_in`'s "still here on a connection that's going" path** (`session.gd:492-495`).

**Fix.**

- `go_away` (and `arrive`, to be safe) remove the name from both cabs' `riders`. If they were `by`, `by` passes to the
  first rider left.
- `send_to` skips anyone not `here`.
- `who_is_in_town` and `in_town()` filter on `here`.
- **Tests:** a rider drops out in each phase (waiting, going out, in town, waiting home, going home), with and without
  rejoining before the ride ends.

### 3. The last cab at 5 pm has no room when a cab home is already on the road (high)

**Where.** `state.taxi.home` holds one cab. Task 4: "At `LAST_HOME`: Everyone in town who isn't riding goes into a home
cab that leaves at once … A home cab already waiting leaves now."

**What goes wrong.**

1. With six friends, it's likely that someone heads home at about 4:55 pm, so a home cab is `going` at 17:00.
2. The plan doesn't say where everyone still in town goes, because the one home slot is taken.
3. If "at LAST_HOME" is written as a one-off (crossing 17.0), those players are stranded in town until `end_day`.
   - They can't lie down: `lie_down` isn't in `ANYWHERE`.
   - So they're awake in town through dusk, which is the anti-goal.
   - Their friends can't fast-forward the night (`_asleep_for` needs everyone here asleep, `homestead.gd:2317`).
   - They meet nobody until the 27:00 pass-out.
4. Hurrying (`HURRY` 6×) after 8 pm also makes any hour-based check jump.

**Fix.**

- Make the last cab level-triggered: every tick from `LAST_HOME`, anyone in town and not riding is gathered.
- If the home slot is busy, either make `home` a list of cabs or gather them as soon as it's free.
- Also make `end_day` and load the backstop the plan already says they are.
- **Tests:** `test_last_cab_while_one_is_going_home`, and one with the clock jumping past 17.0 in one tick.

### 4. The hidden stop overwrites the town's shader globals whenever a friend builds (medium-high, only with friends)

**Where.** The plan keeps applying every change to the hidden stop (`Main._on_changed`). Two things write to the same
globals the town needs:

- **The roof map.** `Main._on_changed` calls `_houses.change()` on every `piece`, `roof` and `plans` change, and through
  `_walls_are_old` each frame (`main.gd:331-333`, `:759-793`). `Houses.change()` then calls `_show_roofed()`, which sets
  the global `roofed` (`houses.gd:134-140`). TownView's own `Houses` writes the same global.
- **The lights.** `Main._show_night` sets `LampList`/`StringList` from the stop's builds (`main.gd:2174-2176`). The plan
  has TownView set those same globals.

**What goes wrong.**

1. Jo is in Bert's.
2. Sam at the stop plans a wall or puts on a roof.
3. Jo's town is now shaded with the stop's roof map.
   - Verandahs and shop roofs dither or open in the wrong places.
   - The see-inside view breaks until Jo walks into another room.

Solo and two-player tests where nobody builds won't catch this. Four to six players always have someone building.

**Fix.**

- While the town shows, the stop's `Houses` only marks itself old. Its `change()` and `_show_roofed()` wait until
  `show_place(STOP)`.
- `_show_night` and any other global writer in `Main._process` are skipped, not just their nodes hidden.
- Name the globals TownView owns in Task 9.
- **Test:** apply a `roof` change while `Main` shows the town, and check that the global `roofed` texture is still the
  town's.

### 5. Getting in the cab doesn't let go of what you hold at the stop (medium)

`go_away` lets go of things: `_put_back` (a build carried in build mode), `heading`, `making.put_away`, seat and bed
(`homestead.gd:616-625`). `send_to` only sets `where`, `landed` and `_spots`.

So a friend carrying a build in build mode who hops in keeps it out of everyone's reach for the whole trip, and
`carried_by` blocks it. A seat recorded in `person.seat` stays taken, since `_sit`'s taken list reads every person's
seat (`homestead.gd:2360`). Plates in hand go to town too.

**Fix:** one `_leave_the_stop(name)` used by `go_away` and by `send_to` when leaving the stop. It does `_put_back`,
clears `heading`, clears `seat`/`bed`, runs `making.put_away`, and either puts plates back (as staff do) or refuses
hopping in while holding plates. Add a test.

### 6. The fare to town can push the shared money below zero (medium)

`ring` checks that there's at least $10, but the fare is paid when the cab leaves, "as `Orders._pay`". `_pay` adds with
no floor (`orders.gd:90-93`). Friends at the stop spending during the 30 to 90 seconds the cab waits (a phone order, a
hire) can leave money at $4, and the cab then takes it to −$6. With six players someone is always ordering.

**Fix:** pay `mini(FARE, money)` both ways, as the cab home already does, or take the fare when ringing. Add it to
`test_home_fare_never_strands`, or add a test of its own.

### 7. Friends elsewhere in town aren't told the cab home is leaving (medium)

`TaxiPrompt` is "for players at the stop while the out cab waits", and taxi news shows "to players at the stop". In
town, Sam hops in at the rank and Jo, inside Bert's, hears nothing. The cab leaves 30 seconds later and Jo pays a second
$10 and rides home alone. That is the "left behind" case the spec warns about, and it happens easily with friends split
between two shops.

Also, `by` must be in the cab to say go. If whoever rang never gets in, the riders can only wait.

**Fix:**

- Show `TaxiPrompt` (with "Coming!") to everyone in the same place as the waiting cab: the stop for the cab to town, town
  for the cab home.
- Send taxi lines to that place.
- Pass `by` to the first rider whenever `by` isn't in the cab.
- **Test:** `test_prompt_shows_in_town_for_the_cab_home`.

### 8. Riders aren't stood down (medium)

The plan stands Hands down in town only. While riding (waiting in the cab at the stand, or during the ride under the
card), the rider's PC:

- still walks their figure around the stop;
- still sends places 15 times a second;
- still hit-tests the road (`folks.gd:415-421`, so it sends `knocked`);
- still lets Hands act.

Every action comes back "You're in the cab." The figure the rider sees walking about is invisible to everyone else, and
`hop_out` snaps them back. Ten riders waiting by the layby while the cab pulls out also means ten `knocked` checks
against it.

**Fix:**

- While `where == RIDING`, hide and freeze my figure and stand Hands down, as in town.
- Have Folks send `landed`, or send nothing.
- Return no vehicles to `Walking.hit_by` and `round_vehicles` while riding or in town.

### 9. Network and host cost (medium-low)

- **Traffic goes to players who can't see it.** The host sends traffic to every peer ten times a second (`session.gd:391-393`,
  up to 16 KB a packet). Five friends in town get it for nothing. The host's upload is the bottleneck for nine peers.
  **Fix:** in `_tell_everyone("traffic", …)`, leave out peers whose player's `where` isn't `STOP`. The next packet,
  0.1 seconds after they're home, puts the road back. Places and changes still go to everyone.
- **A pause on the host's PC pauses the game for everyone.** The host simulates on the same thread it draws on. Building
  TownView (its `Houses`, `Builds` and `Hiding` for the whole street) on `show_place(IN_TOWN)`, and
  `_houses.show_all(Session.state)` on the way back, could stall a frame for every PC. **Fix:** build TownView once,
  hidden, when Main starts or when the town is first needed. Measure the switch on the host in Task 11's two-window
  check, with the host as the one who rides.
- **"Coming!" presses resend the whole cab.** Each press sends a `taxi_cab` change, at up to 30 requests a second, even
  when `until` hardly moves. **Fix:** change it only when `until` moves by more than a second, or count one press per
  person per cab.

### 10. Ten names don't fit (medium-low, only with a big crew)

These lines can hold up to ten names of up to 16 letters each (`Looks.NAME_LETTERS`):

- CabPanel's "In Wal's cab: …";
- the Taxi app's "In town: …";
- the joiner's "… are in town. Ring Wal's Cabs …";
- "%s rang / went to town".

That's over 190 characters on one line at 1090×617.

`test_every_town_line_fits` checks only one name, and with `Homestead.PLACE_LETTERS` (24), which is the place name's
limit, not a player's.

**Fix:** shorten after three names ("Sam, Jo, Kim and 7 more"), and test each line with ten names of 16 letters.

### 11. A cab can be rung again and again for free (low)

An empty cab costs nothing, and ringing has no cool-down. Each ring puts "Taxi's here for town. Hop in?" over everyone's
hotbar at the stop for 30 to 90 seconds. That is noise for the four or five who don't want to go, and a way to annoy
friends.

**Fix:** let each player dismiss the strip for that cab, or after an empty cab leaves, stop the same person ringing again
for a few minutes.

### 12. Smaller points (low)

- **The rename list is missing the town pallet.** `Orders.unload` copies `buyers` onto the pallet build as `from_town`,
  a new field holding names. It isn't in the plan's rename list, so add it to `People.rename` and the sweep.
- **Old trips are never cleared.** `state.town.trips` is only written over at the next ride's end, so a crash or drop-out
  leaves old trips, and their "coming" items, in every save and welcome. Clear trips in `end_day` and on load.
- **Friends glide across the screen when they come back.** Folks keeps each friend's `SmoothWalk`
  (`folks.gd:223-226`, `404-407`). If a friend who changes place is hidden rather than removed, they slide across from
  the last place heard. Reset their walk when their `where` changes.
- **Saves made with people in town.**
  - Do the town or riding to `START_SPOTS` change in `_let_in` before the road check and `Walking.way_out`
    (`session.gd:517-522`). `way_out` with x = 1012 uses a plot-sized grid.
  - Use the player's own index, or five friends saved in town all come back on one spot.
- **`SAVE_FORMAT` stays 4.** That follows how earlier new items were added. An older game finding town builds treats the
  save as broken and carries on from an earlier morning, which is acceptable. Mention it in the changelog only if the
  owner ever rolls back.
- **One keen friend could take every find in one solo evening.** Step 1 has 12 finds, six on show and two changing every
  three days. One friend's trip can buy all six on show, about $500 at the table's prices, and the pool is gone in about
  nine game days. The spec says this is watched in playtests, not blocked, and that's the owner's call. Put it on step
  1's playtest checklist so it's actually watched.
- **What step 1's two-window check covers.** Task 11's check puts one window on this PC and one on the side monitor. Say
  that the **host** rides to town while the joiner serves. That's the case most likely to show findings 4 and 9.

## Tests to add (summary)

- `test_stale_town_place_after_home_is_dropped`, and the Folks flip-order test (finding 1).
- A rider drops out or rejoins in each cab phase, and `who_is_in_town` ignores absent players (2).
- `test_last_cab_while_one_is_going_home`, and the clock jumping past 17:00 (3).
- The town's `roofed` global survives a roof change at the stop (4).
- Hopping in lets go of a carried build, a seat and plates (5).
- The fare to town never takes money below 0 (6).
- The cab-home prompt shows to friends in town (7).
- Ten 16-letter names fit every line (10).
- A town pallet's `from_town` is renamed (12).
