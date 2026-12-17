# Parking bays and driveways

*Design, 16 December 2026. The owner asked for it, and the parts marked "owner" are the owner's decisions. Anything marked "my
call" was decided by Claude and can be changed. This is the second of three projects, in the owner's chosen order: the map,
then parking and driveways, then a phone that replaces the Yellow Pages. Reviewed by a builder check, a player-experience and
balance reviewer, and a multiplayer and engineering reviewer; their fixes are folded in (see "What the reviewers changed").*

## Why

Drivers today stop anywhere on the gravel strip beside the highway, near the road sign, including right in front of a nice
spot the crew has made. The owner wants to **send drivers to the best places to park and keep them out of the wrong ones**
(owner), and to use **the same system to say where deliveries are dropped off** (owner).

The owner's words: "manage where people are allowed to park. should add new blocks you can place that are car parking space
and roads/gravel used to get to them, it should show when placing parking spots which way the car would face in the spot as
well as access points to park, it should automatically know if to parallel park or do forwards/reverse parking side by side".

The game plan already leans on parking: a quiet night "fits the parking you have", deliveries "always need a person and a bay",
and on a big rush there's "the last space". Bays make that real.

## Goals

- **Parking bays and driveways you can build (owner).** Driveways lead from the highway to the bays.
- **While placing a bay, it shows which way the car will face and where cars get in (owner).**
- **The game works out by itself how a bay is used (owner):** parallel, side by side driving in forwards, or side by side
  backing in.
- **Long bays for big rigs (owner):** caravans, semis and the delivery truck.
- **Each bay says who it's for (owner),** with a simple control of its own that the phone's Business app takes over later.
  This includes **delivery bays** (owner).
- **Bays take over from the roadside once you build one, and the roadside is overflow (owner).** See "Where drivers park".
- **Cars follow the driveways (owner, approach A).** They drive the route, turn, and reverse where they need to.

## Non-goals

- The phone, or its Business app. This builds the rules on the host and a small control on the bay that the phone can host
  later.
- Nose-in bays straight off the highway (owner: "not now, keep it smaller"). A bay can't sit half on the strip and half on
  the land; placing one there says "Bays go on the roadside or the land, not both". A short driveway gives the same result.
- Choosing who gets the last space at dusk (the Yard Boss's job in the game plan). Not now, but the design leaves room: the
  bay settings live on the host and go through `Session.ask`, so a later "hold this bay for that driver" fits on top.
- Cars on the map screen. The map shows bays and driveways, but not the vehicles (my call; it can come later).
- Charging for parking, time limits, or tow trucks.
- Vehicles from the far lane turning across traffic. Only near-lane traffic stops, as now (my call).
- Footpaths changing. Paths stay for walking; driveways are a separate block (my call).

## Anti-goals: it has failed if

- Cars get stuck forever: two cars waiting for each other, or a car that can never leave.
- Cars drive through buildings, walls, fences, crops, parked cars or people.
- Friends see different cars in different places, or someone joining midway sees cars in the wrong spot or facing the wrong way.
- The first dusk changes: a new game, with no bays, must play exactly as it does now.
- Laying out parking feels fiddly, so one person builds the car park while everyone else watches.
- Building your first bay makes tonight worse without the game telling you.
- A semi jackknifes, spins on the spot, or slides sideways into a bay.

## Constraints

- The owner's standing rules: all words are pixel text, nothing overflows at 1090x617, and no he, she, they or them for a person.
- Works for 4 to 6 players, up to 10. People join midway. Old saves load and play as before until someone builds a bay.
- The host (`Homestead`) runs the world, and only the host moves vehicles (`Traffic`). Requests go through
  `Session.ask(action, args)`, and state changes go through `change()`, so `apply` runs on every PC.
- Vehicle news is sent a few times a second on the "latest only" channel (`Traffic.packed()`), so it has to stay small, and
  it can arrive before or after reliable changes.
- Vehicles aren't saved. They "just drive on", so no save changes are needed for cars. Bays and driveways are builds and save
  like any other.
- Saved names never change. "bay" is already the Stone bay (storage), so parking needs new names: `parking_bay`, `long_bay`,
  `gravel_drive` and `sealed_drive` (my call).
- Vehicle sizes, in tiles (`Traffic.LENGTHS`): car 3.0, ute 3.2, ambulance 4.0, delivery truck 4.8, caravan 6.4, semi 8.0. All
  are 1.5 wide.

## Approaches considered

| | Picked | Trade-off |
|---|---|---|
| How cars reach bays | **A. Cars follow the driveways (owner, on Claude's suggestion)** | The most work, mostly in the traffic code. B, a fixed turn-in shape per bay, was half the work, but cars would cut across grass and gardens and driveways would only be decoration, which defeats the point. Fading cars in and out of bays was dropped: you'd lose the headlights rolling in at dusk. |
| The roadside strip | **Bays first, then the strip as overflow (owner, A and B together)** | Fewer drivers turned away than bays-only. Overflow cars keep away from nice spots (below). Painting "no parking" on the strip was turned down as a second tool to learn. |
| Big rigs | **A long bay (owner)** | One bay size that big rigs can't use was simpler, but it would lose the truckers the game plan is built around. |
| How a bay is used | **Worked out from what the bay touches and which way it's turned (my call, shown to the owner)** | Nothing extra to learn: R turns the bay, as it turns everything. A separate "parallel or not" switch was not needed. |
| Keeping PCs in step | **The host sends where each car in the car park is and which way it faces (my call, after review)** | A few more numbers per car in the car park. The first idea, sharing each car's route and sending how far along it is, broke for people joining midway (parked cars drawn sideways) and when news arrived before its route. Cars on the highway stay exactly as they are. |

## The new blocks

All four go in a new **Parking** group of the build menu (my call; the builder checks the menu still fits at 1090x617). Like
paths, they take no hammering and go down at once (my call).

| Block | Size, before turning | Cost (my call) | For |
|---|---|---|---|
| Gravel driveway | 1 x 1 | 1 gravel | Cars drive on it |
| Sealed driveway | 1 x 1 | 1 stone, 1 gravel | The same, looking tarred |
| Parking bay | 2 wide, 7 long | 6 gravel | One car, ute or delivery truck |
| Long bay | 2 wide, 12 long | 12 gravel | One of anything, including caravans and semis |

*Sizes changed after the step 1 plan review (my call; they were 5 and 9): a car couldn't pull smoothly into a 5-long roadside
bay beside a parked car without sliding sideways. While building step 1 the parking bay went from 6 to 7 long (my call): at 6,
a car pulling out of a bay counts the next bay along as blocked, so only every other bay would ever fill. Caravans and semis
use long bays only, even though a caravan could squeeze into a 7-long bay.*

- **Laying them out is quick (my call, after review).** Holding the button paints driveways tile after tile, the way paths go
  down now. Holding it with a bay places a row of bays side by side as you drag.
- People can walk on all four. Nothing else can be built on them, paths can't share a tile with them, and no wall or fence can
  go on an edge between two parking tiles (my call, after review). Cars only ever drive on parking tiles, so nothing can be
  built later in a car's way.
- A bay holds one vehicle. Bays side by side make a car park.
- Driveways join up with each other and with the road like paths do, so they look like one surface.
- **A driveway reaches the road** when it touches the land's front row (row 0, next to the gravel strip), and the strip in front
  of it is clear of bays. Cars cross the strip to get onto it.
- **Bays may also go on the roadside strip itself** (the two rows of cells between the land and the tarmac), as roadside
  parallel bays that need no driveway. Only bays can go there (my call). Everything else still has to be on the land. A roadside
  bay can't go in a driveway's **entrance zone** ("This would block a driveway"). The entrance zone is the strip in front of
  a driveway's entrance plus room to turn in; the builder sets its size from the turn, and the same zone is used everywhere.

## How a bay is used

Each bay is worked out from what its edges touch: a driveway that reaches the road, or, for a bay on the strip, the road itself.

- **Long side touching a driveway or the road: parallel.** The car drives along beside it and pulls in sideways, the way cars
  pull onto the strip today.
- **Short end touching a driveway: side by side.**
  - R turns the bay, and the **nose arrow** shows where the car's nose will point.
  - Nose pointing **away** from the driveway: the car **drives in forwards** and later reverses out.
  - Nose pointing **at** the driveway: the car pulls past, **backs in**, and later drives out forwards.
- **Both short ends touching driveways: drive-through.** The car drives in one end and out the other, the way the nose points.
  This is how a long bay suits a semi, which then never reverses.
- If more than one edge could work, a short end wins over a long side (my call), because that's almost always what a car park
  of side-by-side bays means.
- **Anything towing reverses in a straight line** (my call). Caravans and semis line up first, then reverse straight back,
  so they never jackknife. Cars, utes, the ambulance and the delivery truck may reverse on a curve, as real drivers do when
  backing out of a bay (changed after review: straight-only reversing for cars needed far wider driveways).
- **Parallel bays and R (my call).** On the roadside strip the nose always follows the traffic (towards x 0), whichever way
  the bay is turned, and the arrow shows that. Beside a driveway, the nose decides which way along the driveway cars come
  to it.
- **Room to get in (my call, after review).** A car's body stays on driveways, bays and the strip the whole way, turning
  included, and never swings over a neighbouring bay, as if every bay beside it were full. In the car park cars turn tighter
  than on the highway, as you would at walking pace, but never spin on the spot. Side by side bays therefore need a wider
  driveway in front of them than parallel ones, about 4 tiles for a car (the builder settles the exact number from the turn).
  On the way in and out, cars may also cross the near lane of the highway.
- A bay that nothing reaches says **"No way in"**, and nobody uses it. A bay the car can't turn into says **"Needs a wider
  driveway"**. A long bay a semi can't get into, including the turn off the highway, says **"Too tight for big rigs"**, and
  caravans and semis leave it alone.
- The way out is worked out when the car leaves, not when it arrives, so a driveway added in the meantime can turn a bay into
  a drive-through.

## Who a bay is for

Each bay has a setting, stored on the build on the host (my call: a field such as `for`). Clicking a bay opens a small panel to
change it, like the menu board's. Anyone who works here can change it.

- **Anyone** (the default). Customers, people stopping to rest, hungry drivers, staff and, if there's no delivery bay free,
  the delivery truck.
- **Big rigs** (long bays only, my call, after review). Only caravans and semis, so cars can't take the truckers' bays on a
  busy night.
- **Deliveries.** Only the delivery truck.
- **Closed.** Nobody. For keeping a bay free without taking it up.

The setting goes through `Session.ask` like everything else, so the phone's Business app can later send the same request.

## Where drivers park

- **No bays this driver could use** (for them, their vehicle fits, and reachable): exactly as today, on the strip near the
  sign. This keeps a new game, the first dusk and old saves the same. Building one Deliveries or Closed bay doesn't change
  where customers park (my call).
- **Once at least one bay this driver could use exists:**
  1. A driver looks for a free bay that's for them, that their vehicle fits, and that they can reach. **They take the
     smallest kind that fits** (my call, after review), so cars leave long bays for the truckers while any parking bay is
     free. Among those, they pick the one **nearest what they came for** (my call): the storage with what they want, the
     counter if they're hungry, a free seat if they're resting, or the middle of the bays for staff.
  2. If none is free, they use **the strip as overflow**, but **only stretches with nothing you've built right behind them**
     (owner, on Claude's suggestion). My call: nothing built on the land's first 3 rows behind where the car would stand,
     ground blocks such as paths and driveways not counting. Nice spots stay clear even on a busy night.
  3. If there's nowhere at all, they drive on. That's already counted (`no_space`) and seen as brake lights.
- **Nobody ever parks across a driveway's entrance** (my call, after review), with or without bays: nobody stops in an
  entrance zone.
- Until there's a long bay, caravans and semis have no bay they could use, so they park on the strip as today. That's
  expected: building a long bay is how you move them.
- The limits that already exist stay as they are: at most so many resting (`RESTING`) and at most three hungry drivers parked
  at once. The resting rule that keeps room for a semi gets a version for bays.
- A bay that a car is heading for counts as taken, so two cars never go for the same one.
- The ambulance, and whoever drops a player off when they join, keep stopping on the road as now (my call). An emergency
  doesn't hunt for a bay.
- **The count while placing (my call, after review).** Because the first bay switches the strip to overflow rules, placing a
  bay shows how many vehicles will fit tonight, before and after, such as "Parks 6 (was 10)". Once there are bays, placing
  anything in the land's first 3 rows shows the count too, since that can close overflow spots. Nobody gets a surprise.

## Deliveries

- The delivery truck goes to a free **Deliveries** bay. If there's none, it takes an **Anyone** bay it fits. With no bay it
  could use, it stops by the sign as today.
- Its pallet goes down **beside the bay it parked in** (my call), on the nearest clear pair of tiles, wherever on the land the
  bay is, not on a driveway or bay.
- If the bay has no room beside it for a pallet, the order is put off as today, with words that say so ("There was nowhere
  beside the delivery bay to put a pallet down...", in place of today's "near the sign" words). A Deliveries bay with no room beside it says **"No room for a pallet"**
  while it's being placed, and in its panel.
- The delivery truck only fits a Parking bay or a Long bay. A Deliveries setting on a bay is fine either way.

## Driving

- **The route.** The host works out how to reach each bay once whenever builds change, not once per car (my call, after
  review). Ties are broken the same way every time.
- **Turning in.** Cars come along the near lane, slow down, and turn onto the driveway that leads best to their bay. They leave
  the same way and head off in the near lane, away along the highway as now (my call).
- **Booking the whole way (my call, after review).** A car only leaves the highway once it can book every bit of driveway on
  its way to the bay, including the parking move. A car leaving books its way out before it moves. If a car can't book, the
  bay counts as taken for now. Two cars can then never block each other. Bits of driveway are let go as soon as the car's
  body has passed them, so one car doesn't hold the entrance while it parks (still safe, because each car books its whole
  way at once).
- **Moving.** The host steers the car along the route with the existing steering (front wheels go where they're steered,
  back wheels and trailers follow), so it turns as it rolls. Reversing legs are straight.
- **Same on every PC (my call, after review).** For cars off the highway, the host sends where each car is, which way it
  faces, and its trailer's angle, and each PC smooths between news. Cars on the highway are sent and drawn exactly as now.
  Someone joining midway sees parked cars where they are, facing the right way.
- **People in the way (my call, after review).** A car waits if someone is standing in its way. After a few seconds it creeps
  forward at walking pace, and people are pushed aside across the car's path, not along it, so one person standing in a
  driveway can't block every car for good, and nobody gets herded up the driveway. If there's nowhere to push them, the car
  stops and waits. Someone brushing a parked car is pushed away from its middle, not inland, so nobody is shoved into the
  next bay. Visitors and staff, who the host runs, step aside for cars, and counter queues never stand on parking tiles.
- **Getting out (my call, after review).** Drivers get out at the bay's open end, on the driveway, or for a parallel bay on its
  land side, and walk from there. Bays with a car in them count as blocked when anyone works out a walking route, so nobody
  walks through the car in the next bay.
- **Taking up a bay or driveway** that a car is parked in, heading for or driving on isn't allowed until it's gone ("Someone's
  parked there"). Moving a bay works the same way. Nor can anyone take up a driveway that's the only way out for a parked
  car, so no car is ever stranded. The host shares which bays and driveways are in use, so the placing preview
  shows this before anyone asks.

## Placing

While a bay or driveway is being placed, or moved, it shows what it will do, like the seat arrows show which way you'll face:

- **The nose arrow** in the bay, pointing where the car's nose will point.
- **Green marks on the edges where cars get in.** On a drive-through bay, the way out is marked too.
- **Words under it,** in pixel text: "Parallel", "Side by side, drives in", "Side by side, backs in" or "Drive-through"; who it's
  for ("Anyone", "Big rigs", "Deliveries", "Closed"); and the count, such as "Parks 6 (was 10)".
- **Warnings** in grey: "No way in", "Needs a wider driveway", "Too tight for big rigs", "No room for a pallet". The bay can
  still be built, so you can lay the car park out first and join it up after (my call).
- The map shows bays and driveways, with each bay's nose arrow and a mark for who it's for.

## Multiplayer and saves

- The bay setting and the new blocks travel the same way all builds do.
- Old saves have no bays, so they play as before. Nothing in a save changes shape. Cars and their bookings aren't saved.
- Up to 10 players can stand on driveways. Cars wait for them a few seconds, then creep and push them aside.

## Build order (my call, after review)

The engineering reviewers judged the whole thing too much to build in one go, so it's built in four steps. Each step is
committed, tested and playable on its own:

1. **Roadside bays.** Parking bays and long bays on the strip only (parallel), the nose arrow, the bay panel, the overflow
   rule, the count while placing, and the delivery pallet beside its bay. Cars still move along the road as now. This already
   does what the owner asked for most: steering drivers, keeping nice spots clear, and choosing where deliveries go.
2. **Driveways, and backing in.** Driveways and their entrance zones, routes, booking, the new way of sending cars to every
   PC, people in the way, getting out, side-by-side bays that cars back into, and the map.
3. **Driving in forwards and parallel bays inland,** for cars, utes and the delivery truck.
4. **Long bays inland for big rigs:** drive-through and parallel long bays for semis and caravans, and "Too tight for big rigs".

The owner can play after each step.

## Too close to another game

Car parks are a common tycoon idea (Cities: Skylines, Planet Coaster, Parkitect). A delivery truck dropping its load at a
delivery zone is close to Prison Architect's deliveries, but that's a shared genre idea too. Ours is different in what it's
for: a small co-op roadside stop where you place each bay by hand, it shows the car's nose and way in, the game works out how
to park in it, and where you put the bays decides which of your friends' work the drivers walk past first.

## What the reviewers changed

- **Builder check:** turning room, which bays count, R on parallel bays, people in the way, and nose-in bays off the highway
  (owner: not now).
- **Player experience and balance:** wider driveways in front of side-by-side bays, the count while placing, cars taking the
  smallest bay that fits, no parking across a driveway's entrance, drag to lay out, "No room for a pallet", room left for the
  Yard Boss's last space later.
- **Multiplayer and engineering:** the host sends car positions instead of routes, booking the whole way, cars only on parking
  tiles, the push direction and waiting, pallets anywhere on the land, getting out at the open end, routes worked out once per
  change, in-use bays shared for previews, the build order.
- **Check of the fixes:** cars (not trailers) may reverse on a curve, so side-by-side bays need about 4 tiles of driveway, not
  5 or 6; the count also shows when building near the road; a "Big rigs" bay setting; booked driveway let go once passed; no
  taking up a car's only way out; parked cars push people away from their middle; occupied bays block walking routes; one
  entrance zone used everywhere; the build order split into four steps.

## Left to the builder

- How routes are found and smoothed, and how "nearest what they came for" is measured.
- Exactly how wide a driveway side-by-side bays need, from the turn.
- How bays and driveways look, within the dithered pixel dusk look: gravel with painted lines for bays, gravel and tar for
  driveways.
- The bay's little panel, within the existing panel style.
- Exact numbers: speeds in the car park, how long a car waits before it creeps, how far the strip check looks, and any limits
  needed to keep the host fast.
- Tests, and short focused checks in the game. The owner said "dont spend ages testing, let me".
