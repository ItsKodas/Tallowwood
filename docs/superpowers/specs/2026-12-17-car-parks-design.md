# Car parks: driveways, car spaces, and lanes the game works out

*Design, 17 December 2026. Parts marked "owner" are the owner's decisions. Anything marked "my call" was decided by Claude and
can be changed. Reviewed by a builder check, a player and balance critic, and a multiplayer and engineering critic; their
fixes are folded in (see "What the reviewers changed"). **Approved by the owner on 17 December 2026, with one-way lanes
added later (owner).** This replaces steps 2 to 4 of [the parking design of 16 December](2026-12-16-parking-design.md) (driveways,
backing in, inland bays). Its step 1, roadside bays, is built and stays, with the changes under "The old bays".*

## Why

The owner: "Currently parking is a broken mess, the current carparking blocks are terrible." The parking bay is one block 2
tiles wide and 7 long that only goes beside the road. The owner wants car parks you lay out yourself, the way a real one
looks:

- "I should be able to place a bunch of driveway down, then place space ontop of that, which will then create the white
  lines, math and rules dictate where the cars drive, could have it automatically figure out 1 way and 2 way areas and where
  to lead to eventually get out, marked with white arrows on the ground."
- "Will likely need some path finding for the cars so they can drive onto the plot, find a space and park in cleanly."
- "We can add truck parking another time, for now they can only be placed along side the road."

The game plan leans on parking: a quiet night "fits the parking you have", and on a big rush there's "the last space". Car
parks make that something you build and grow.

## Goals

- **Driveway you paint (owner).** Laid tile by tile like paths, as big an area as you like. Cars drive only on driveway.
- **Car spaces placed on top of driveway (owner).** Placing one paints its white lines. One car or ute per space.
- **The game works out the car park (owner):** which parts are lanes, which lanes are one-way or two-way, and the way from
  every space to a way out. It paints white arrows on the lanes to show it.
- **Cars drive in, find a free space and park cleanly (owner),** nose first, then reverse out when they leave *(my call)*.
- **Cars keep their direction of travel (owner).** A car leaving for the far lane waits for a gap in the near lane, cuts
  across and drives off. Inside the car park, after reversing out it keeps left, facing the way out.
- **Cars in the far lane turn in too (owner),** across the near lane when there's a gap. **The number of customers stays the
  same as today (owner);** they just come from both directions.
- **Trucks, caravans and semis park only beside the road for now (owner),** in the long bays that exist today.

## Non-goals

- Truck, caravan, semi or delivery-truck parking inland. That's a later project (owner).
- Angled or parallel spaces inland. Straight spaces only, at right angles to their lane *(my call)*.
- More customers than today. Car parks change where people park, not how many come.
- Paying for parking, timers, tickets.

## Anti-goals: it has failed if

- Cars drive through each other, through buildings, or off the driveway.
- A car park looks fine but cars never use it, and nothing says why.
- Cars lock up in a jam that never clears.
- The arrows say one thing and the cars do another.
- It slows the game down on a big land with a big car park, or with ten players.

## Constraints

- The host decides everything; every PC must show the same cars in the same places.
- Up to ten players, joining partway through. Old saves must load and play as before.
- Land tiles are 1 unit. A car is 3.0 long, a ute 3.2. The land is 88 by 68. The roadside strip is the two rows of cells
  between the land and the tarmac (`Parking.STRIP`). Today only near-lane traffic ever stops.
- Pixel text, no real brand names, nothing overflowing at a 1090×617 window.

## Approaches considered

1. **Lanes worked out on the tile grid (chosen, my call; the owner left the how to me).** From the driveway and spaces the
   game derives a lane map: lane tiles, their direction, and routes from each opening to each space and from each space to an
   exit. Cars follow it with smooth turns, and the arrows are drawn from the same map, so what's painted is what cars do.
   Predictable, cheap, the same on every PC.
2. **Free steering across the surface.** Lifelike, but cars bump and stall, the arrows would only be a hint, and it's hard to
   keep identical on every PC.
3. **Ready-made car park pieces placed whole.** Simple, but not what the owner asked for: they want to lay their own.

## The pieces

- **Driveway (owner).** A ground piece, laid like paths: holding the button paints tile after tile, and Ctrl and Shift drag
  out a whole rectangle, as walls and floors already do. It goes on the land and across the roadside strip. Nothing else can be built on it, as with parking today. People can walk on it. Cost: about what a
  gravel path costs, left to the builder.
- **Car space (owner).** Placed only fully on driveway. About 2 tiles wide and 4 deep *(my call; the builder may tune it so a
  car and a ute fit with room to open doors)*. R turns it. Its open end must face a lane. It paints white lines on its two
  long sides and its back. It can't go on the roadside strip.
- **Ways in and out.** There's no separate entrance piece *(my call)*. Driveway painted right across the roadside strip, from
  the land to the tarmac, is an opening. Each unbroken run of driveway touching the tarmac is one opening, however wide.
  Nobody parks across an opening on the roadside.
- **Driveway on the strip only crosses it (my call, after the builder check).** On the strip, driveway goes straight across,
  at most 8 tiles wide per opening, never along it. That keeps the strip free for long bays and roadside stopping, so a car
  park can never take the whole strip. An opening narrower than a lane gets the warning "Too narrow to drive through".
- **Room to turn (after review).** A car turning in sweeps wider than the opening, so about 2 tiles of strip either side of
  each opening are kept clear of roadside stopping.
- **The cost to the roadside is shown (after review).** Placing driveway on the strip shows the roadside count as it will be,
  "Parks 6 (was 10)", and "Big rigs: nowhere to stop" if it leaves no room for a semi or caravan, using the count and checks
  roadside bays already have.

## How the game works out the car park

This is worked out on every PC from the builds alone, so it never needs saving or sending. It's redone only when driveway or
spaces change, never every frame.

- **Lanes** are the driveway tiles that aren't under a space.
- **A lane one car wide is one-way, and two cars wide or more is two-way (owner's idea; widths my call).** Starting guesses
  are 3 tiles and 6 tiles; a car backing out of a space needs room to swing, so the builder tunes these. The warnings say the
  numbers, e.g. "Two-way needs 6 wide (this is 4)".
- **Open areas (after review).** Driveway wider than a two-way lane with no spaces in it isn't a lane. It's left grey with the
  warning "Too wide for a lane: add spaces or narrow it", and nothing routes across it.
- **The same on every PC (after review).** The map is worked out only from whole tile numbers, always in tile order, never the
  order builds were placed in, so every PC gets the same arrows. One search from each opening and one back from each way out,
  not a route per space, so it's quick enough for the live preview on the biggest land.
- **Two-way first, one-way later (owner).** Until the one-way step, every lane is two-way and every opening is both a way in
  and a way out, whatever the layout. A lane narrower than two-way gets "Two-way needs 6 wide (this is 4)" and isn't used.
  The rules below for one-way lanes and openings come in step 5.
- **One opening (owner question, my call):** it's both the way in and out, and every lane must be two-way. A lane too narrow
  for two-way gets a warning, "Too narrow for two-way: make it wider or add a way out", and the spaces that need it aren't
  used until it's fixed.
- **Two or more openings:** the game makes a one-way flow, in at the opening the near lane reaches first (the one furthest
  along the near lane's way) and out at the other(s), wherever lanes are one car wide. Wide lanes may stay two-way. The builder picks the rule for choosing in and out, as long as
  it's stable (a small change doesn't flip the whole car park) and every space has a way in and a way out.
- **Arrows (owner).** White arrows painted on the lanes, spaced along them, pointing the way traffic goes. Two-way lanes get
  a dashed centre line and an arrow each side. Cars keep left.
- **Warnings while placing (my call):** grey pixel text under the piece, and the piece is still allowed: "No way in", "No way
  out", "Doesn't face a lane", "Too narrow for two-way: make it wider or add a way out". A space with a warning isn't used.
- **Unused spaces stay visible (after review).** A space that can't be used keeps grey dashed lines instead of white for as
  long as it's unusable, so if a friend takes up a tile and breaks a route, everyone can see it. Pointing at one says why.
  The phone's Parking app lists it too: "3 spaces unused: no way out".
- **The preview** of lines and arrows updates live while you place driveway or a space.

## Where drivers park

- A driver who wants to stop turns in only if a car space is free and reachable, and **books it before leaving the road**
  *(my call, from the earlier design's review)*. So a car never enters a full car park, and never has to turn round at a dead
  end.
- **Which space (after review).** The driver picks the free space nearest by walking to what they came for, and takes the car
  park only when it isn't much further to walk than the best spot by the road. So a car park at one end doesn't empty the
  roadside at the other.
- **Car park full, or no car parks:** they park beside the road exactly as now, including the overflow rule from roadside
  bays. Car spaces don't count as roadside bays: building a car park never changes where cars may stop on the strip
  *(my call, after the builder check)*.
- **The "Parks N tonight" count** adds the car spaces that have a way in and a way out *(my call)*.
- **Trucks, caravans, semis and the delivery truck** never use car spaces. They use long bays and the strip as now.
- Both lanes of traffic can turn in. A far-lane car waits for a gap in the near lane, crosses and turns in. Leaving, a car
  heading for the far lane waits for a gap in the near lane and crosses.
- **How the numbers stay the same (my call, after the builder check).** Visitors come exactly as often as today. When one
  arrives in a car or ute and a car space is free and reachable, it comes from either lane, half and half; otherwise it comes
  in the near lane as now. A far-lane car books its space the moment it appears, far up the road, so it always has somewhere
  to go when it arrives. So a land without a car park plays exactly as before, and the far lane never stops on the
  roadside strip. Customers, resting travellers and hungry diners can come from the far lane. People you ring, staff,
  applicants and the delivery truck keep coming in the near lane.
- **Staff don't use car spaces (my call, after review).** Their cars stay all day and would fill the spaces; they park by the
  road as now.

## Driving

- **The route** comes from the lane map: from the opening to the space, and from the space to the way out. Turns are smooth
  curves. Reversing out of a space is a short straight-then-curve back into the lane, keeping left, facing the way out.
- **Booking.** A car books the stretch of lane ahead of it so two cars never meet head on in a one-way lane or overlap; it
  waits if the stretch is booked. The builder chooses how, as long as it can't deadlock (after review):
  - **A whole move is booked at once or not at all:** reversing out and swinging round, or crossing the road and turning in.
    A car never holds half a move while waiting for the rest.
  - **The near lane has priority.** A car waiting to cross never stops near-lane cars from reaching the opening.
  - **A backstop:** a car stuck for more than about 10 seconds quietly drives through whatever's in its way, so a jam always
    clears.
- **People in the way.** A car waits for someone standing in its way; after a few seconds it creeps forward and they step
  aside (from the earlier design).
- **Getting out.** The driver gets out beside the car and walks to where they're going; they come back to the car to leave.
  Where shoppers get out, and the check for someone standing in a spot, work from the car's real place, not a spot along the
  road.
- **Parked cars are in the way of walkers (after review),** now they stand on land people walk across.
- **Same on every PC (after review).** Off the road, the host sends each moving car's place and the way it faces, and every PC
  smooths it the way it smooths people walking. The road's bicycle-style steering isn't used off the road, because it can't
  reverse. Parked cars aren't sent ten times a second: which car is in which space is sent once, when it changes. The
  traffic message has a size cap that freezes every other PC if it's ever passed, so the cap is raised to fit the biggest car
  park plus the road, and a test fills the biggest car park to prove it fits. That's enough for joining partway through too.
- **The car park changing while cars are in it (after review).** A car already on its way keeps the route it started with
  until it has parked or left. New cars use the new map. Driveway or a space that a car is on, booked or heading for can't be
  taken up until it's gone ("Someone's parked there"), as with bays today.

## The old bays

- **The parking bay (2 by 7) leaves the build menu (my call, from "the current carparking blocks are terrible").** Bays
  already built keep working, so old saves play as before.
- **The long bay stays,** beside the road only, for trucks, caravans and semis, with its who-parks-here setting (Anyone, Big
  rigs, Deliveries, Closed) and the delivery pallet beside it.
- **Car spaces have no setting for now (my call).** Every space is for anyone in a car or ute. A "Closed" setting can come
  later if wanted.

## Multiplayer and saves

- Driveway and car spaces are builds like any other and travel the same way.
- The lane map is derived from builds, so nothing new is saved and joiners work it out themselves.
- Cars, bookings and positions aren't saved, as today.
- Ten players standing about a car park: cars wait, creep and push through as above.

## Build order (my call, after review)

Each step is committed, tested, reviewed and playable on its own.

1. **Lay it out.** Driveway and car spaces, the lane map, painted lines, arrows and warnings, unused spaces shown, the live
   preview, the roadside count while placing, and the parking bay leaving the menu. No cars use it yet; you can see exactly
   how it'll work.
2. **One car at a time.** Near-lane cars turn in, drive the lanes, park nose first, get out, come back, reverse out and leave.
   Cars move in two dimensions, the new way of sending them to every PC, drawing them on every PC, and joining partway
   through. Only one car in a car park at once.
3. **Many cars.** Booking, several cars at once, people in the way, and the backstop.
4. **Both directions.** Far-lane cars turn in across the near lane, and leaving cars cross to the far lane, waiting for gaps.
   The road code today assumes only near-lane cars ever stop (which lane a car is in, where it stops, and when it may pull
   out), so this step reworks those for both lanes.
5. **One-way lanes (owner: later).** Lanes one car wide become one-way, two or more openings make a one-way loop, and the
   arrows follow.

## Too close to another game

Car parks are a common management-game idea. Airport CEO has player-built car parks, Parking Tycoon is about laying out lots,
and Cities: Skylines has fixed parking-lot pieces. Lane markings and one-way flow are everyday road rules, not anyone's design. What's ours: you paint the surface by hand on a
small co-op roadside stop, drop spaces onto it, and the game reads your layout and paints the arrows to match, so the car park
is something the crew designs together rather than a fixed piece.

## Left to the builder

- Exact sizes: the space, the lane widths for one-way and two-way, turning room.
- How the lane map and routes are worked out, and the booking scheme, within the rules above.
- Costs of driveway and spaces.
- The look of the driveway surface, the lines and the arrows, in the One Dusk pixel style.
- How far-lane turning fits into the existing traffic code.

## What the reviewers changed

- **Builder check:** what counts as an opening, driveway on the strip only crossing it, how customer numbers stay the same,
  car spaces never changing roadside stopping, and the "Parks N tonight" count.
- **Player and balance:** open areas that aren't lanes, the roadside count and big-rig warning while placing driveway on the
  strip, choosing a space by walking distance so the roadside still matters, unused spaces staying visible and listed,
  changes while cars are inside, numbers in the warnings, dragging a rectangle of driveway, no spaces on the strip, which
  opening is the way in, and the right games to compare with.
- **Multiplayer and engineering:** sending place and facing for cars off the road and smoothing them like people instead of
  the road's steering, sending parked cars only when they change and raising the message size cap with a test, booking whole
  moves, near-lane priority and a backstop so jams always clear, far-lane cars booking when they appear, room to turn beside
  openings, staff keeping to the roadside, walkers and parked cars, a map that's the same on every PC, and splitting the
  cars step in two.
