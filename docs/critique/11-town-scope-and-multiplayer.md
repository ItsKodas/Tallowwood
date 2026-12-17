# The town: scope and multiplayer review

*Reviewer: multiplayer engineer and producer, 16 December 2026. Reviewing `docs/superpowers/specs/2026-12-16-town-design.md`
against the game plan and the code on `main`. Advice only: the owner decides.*

## In short

The idea is good, and the reasons for going are clear. But the hardest part is "one world, two places", and the design
leaves it to the builder in one line. Today every system assumes there is one place. The design also has a few rules that
break the game plan or the code. All of these can be fixed in the design before anything is built.

## Worth protecting

- Approach A. B is far too big, and C is the phone again.
- The non-goals (no building, selling, jobs or nightlife in town). They keep this finishable.
- Joining always at the stop; townsfolk positions not saved; big things on the existing pallet.
- The second-hand shop's "one of each, for the whole crew", the best reason to go back.
- The anti-goals, especially "the stop never empties at dusk".

## Findings, most serious first

### 1. "One world, two places" is most of the work, and it isn't designed (critical)

These all assume there is one place:

- **Session:** the host clamps every player's position to the plot (`_hear_player`, `Vector2(0, -WANDERS)` to
  `Plot.SIZE`). The places packet has no "where". Traffic goes to everyone ten times a second.
- **Homestead:** `_spots` drives reach, "someone's standing there", whether a counter is staffed, staff stepping aside,
  where pallets go, trucks avoiding people, ambulances and regrowth.
- **The view:** `Main` builds one scene: land, wild, fields, builds, houses, highway, sky, hiding, sounds, the map and
  folks. `Folks.blocked()` is `Plot.blocked(Session.state)`.
- **Saves:** `places` holds each player's last position.

**Fix:** decide the approach in the design, not during the build. My suggestion:

- Put the town far off the plot in the same coordinates (say 1,000 cells along), and work out "where" from position.
  Reach, radios, sounds and the plot's checks then keep working, because the town is simply too far away.
- Author the town as a fixed file in the stop's own format (floors, walls, builds), outside the shared state, so the
  existing buildings, indoors and walking code draw it.
- The host refuses any stop request from someone in town.

### 2. Positions get mixed up between the two places (critical)

If the town uses its own coordinates, they overlap the plot's. For example: Sam stands in Ray's shop at (12, 6), and
the stop's counter is also at (12, 6). Then:

- Drivers think the counter is staffed (`traffic.gd`, `is_served`), so the bell never rings.
- Nobody at the stop can build on that tile.
- Sam can take things out of the stop's crate from town, because reach is only a distance check.
- A pallet won't go down there.

Joining is also affected. `_let_in` puts you back at your saved position, which could be a town position, or the
host's clamp drags it to the edge of the plot. **Fix:** finding 1's far-off town removes all of these. `_let_in` must
always put you back at the stop, and the places packet needs a "where" so nobody is drawn in the wrong place.

### 3. The 10 pm last taxi lets people sit out dusk (high)

Shops shut at 5 pm, but you can stay until 10. Dusk traffic peaks between 5 and 8 pm (`Day.TRAFFIC`). This breaks the
design's own anti-goal: "The stop empties at dusk". It also means someone in town counts as awake from 8 pm, which holds
up the night (`_asleep_for` needs everyone asleep). When half the crew is asleep the clock runs six times faster
(`HURRY`), so the "15 real seconds" ride becomes about 2.5.

**Fix:** the last taxi leaves when the shops shut, at about 5:30 pm. That fixes the anti-goal, sleeping and the ride
time at once.

### 4. Friends in town still count as being at the stop (high)

`people_here()` counts everyone who is connected. `more_hands()` uses it for how many diners can park
(`Dishes.MOST_PARKED * more_hands()`) and for how much regrows overnight. If five friends are in town at 4 pm, the stop
still takes a five-player rush with nobody there. The plan says "If people leave before dusk, the rush shrinks."

The ride is a third state. If a rider is "here" but has no spot, `spot_of()` fails in `traffic.gd` and `kitchen.gd`.

**Fix:** use three states: at the stop, riding, in town. Rush size and regrowth count only people at the stop. The clock
keeps counting everyone. A rider keeps a spot off the plot.

### 5. The crowd goes over the plan's limit, and the stress test hasn't been run (high)

Part 3 says "about a dozen visible customers, or around twenty on a Big Night". The town wants 15 to 25 at all times,
each a full jointed figure (`person.gd`). Part 4's stress test (ten players, 40 customers, weakest PC) has no results in
the docs or changelog, and the town adds a second simulation on the host.

**Fix:** start with about 8 townsfolk and raise only after measuring. Simulate them only while someone is in town, and
send them in their own message to those players only. Add "five at the stop, five in town, host in town" to the stress
test.

### 6. Putting the taxi in Contacts breaks the phone's rules (medium)

Contacts are travellers' ids, at most 12 (`Phone.MOST_CONTACTS`), and you get one call a day (`RANG`). The taxi would
take up a slot, and ringing it would use up your one call. Ringing a local first would mean no taxi. **Fix:** give the
taxi its own fixed entry, outside the limit and the call rule.

### 7. "Never fails to come" goes against the parking rules (medium)

The delivery truck can fail to stop. It gets a message when the roadside is marked No parking, or when it can't stop
without blocking a path. Contacts promises "Nobody you ring comes in the dusk rush". A taxi waiting a game hour by the
road at 5 pm takes a bay a diner wanted. **Fix:** a fixed taxi stand just past the end of the plot, on road nobody can
build on. It never needs a bay and never fails.

### 8. Town deliveries don't fit Orders (medium)

`Orders.drop_bad_orders` throws away any order whose shop isn't in `Pages.BUSINESSES`. A sign writer's order would vanish
on the next load. Only six orders can be on their way at once (`MOST_ORDERS`). Four friends each buying a big thing would
block everyone's phone orders. **Fix:** add the town shops to `BUSINESSES`, hidden from the Delivery app. Make one order
per shop per day, and add each purchase to it.

### 9. The true size, and how to stage it (medium)

This is a Large step, the size of the Café: the place work above, a taxi, a new map, five exteriors and interiors, about
20 second-hand items plus each shop's items (each needs a model), a buying screen, a crowd with new behaviour,
shopkeepers, and "livelier people" in front of it all.

The suggested order starts with Ray's, which mostly sells what the phone does, so the first playtest can't test the main
goal: finding things you can't order. **Fix:**

1. **First:** the taxi, a bare street, the sign writer and the second-hand shop.
2. **Then:** Ray's, Col's and Dot's.
3. **Last:** the crowd.

The first slice can use today's people, so it needn't wait for livelier people. The ride can be a pixel-text card over a
still picture if time is short.

### 10. Smaller points (low)

- **Disconnecting in town:** at day's end, `_look_after_the_absent` puts an absent player's things into storage, so "with
  whatever you were carrying" only holds until then. Fine, but say so.
- **Spending:** keep town prices under the noticeboard's "big spending" line, since whoever is on spends shared money.
- **"Let's go"** can strand a friend a step from the taxi. Give a 10-second warning.
- **Ten in town:** at most two staff (`Staff.MOST`), counter and prep only. "Staff mind the stop" is thin.
- **Old saves:** fine, filled in on load as `Homestead._init` already does.
