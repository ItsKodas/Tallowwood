# One water tank, gutters and pipes

*The owner said to build it, 25 December 2026: "looks good, build it in another worktree". Two reviewers finished reading it after that, and this is the version with their corrections, which haven't been rechecked. Numbers are first guesses for playtesting.*

## What the owner asked for

25 December 2026:

> I was thinking, what if we replaced the water tank with 1 permenant mandatory but moveable water tank, which you can create underground
> pipes (don't need materials) to hook up gutter drainage (perhaps add gutters to roofs, animate the rain flowing down the roof, into
> gutter, then down into a pipe) which will then lead underground into the tank (drawn pipes in build mode with a new pipes button
> somewhere) you can then draw pipes to all your sprinklers and anything else that needs water etc.
>
> This water tank should supply enough water for the player, the tank should be upgradeable down the line with resources and money

## How it works now

Any number of tanks, 100 tiles of water each. Rain off a roof fills one if it's within 2 tiles, and a sprinkler draws from one within 8 tiles, both as if there were a pipe. So gardens fill up with tanks, and
none of it can be seen working.

## The tank

- **Every stop has one, from the first minute.** It can't be taken down. It can be moved in build mode, with its water in it.
- It takes 2 by 2 tiles at every size, as now, so an upgrade always fits and nobody's first tank has to move. It gets taller and changes its look.
- Walking up to it shows how full it is, and **what comes in against what goes out: "Your roofs bring about 90 a day. The garden uses 56."** That says whether to join up another roof or get a bigger tank. A gauge on its side shows how full it is from a
  distance, and it climbs while it rains.

| | Holds | Costs | When |
|---|---|---|---|
| Old timber tank | 500 | Yours to start with, full | The Stall |
| Corrugated tank | 1,500 | $300, 20 planks, 10 bricks | The Stall |
| Concrete tank | 4,000 | $3,000 and materials from its chapter | The Servo |
| Steel tower | 10,000 | $12,000 and materials from its chapter | The Garage |

One unit waters one garden tile for a day. A wide sprinkler uses up to 40 a day.

## Enough water

- **It rains about one day in five.** Over a long time, **a tile of roof catches enough to water about one garden tile a day.** One dry spell in twelve lasts 11 days or more, so the tank has to hold a good week or two of it. Counted over
  10,000 made-up days with the game's own weather, and again by a reviewer over 200,000.
- **You can always fill a watering can,** even when the tank's dry. It's only the sprinklers and other piped things that stop. So nobody's garden is ever out of their hands. A can takes from the tank as now, but what it gets from a dry one can't be
  poured back in, as with a pond's, or anyone could fill the tank from nothing.
- **Dry spell?** Ring the **water carter** from the phone: a truck brings it by the hundred, for $1 a unit. Cheaper than that, nobody would ever buy a bigger tank.
- **The windmill** in The Paddock pumps up bore water, a steady 60 a day whatever the weather. A big farm runs short of roof before
  it runs short of tank (400 tiles of roof can't keep up with 600 of garden), so The Garage's pump brings several hundred a day.

## Gutters and rain

- **You can see where the water goes.** Rain runs down the roof in little streaks to the edge. With no pipe, it drips off all along the eaves and splashes on the ground.
- **Bring a pipe to a building's outside wall and its roof gets gutters** and a downpipe there. The rain runs into them and gurgles down the pipe. One downpipe does the whole roof.
- When the tank's full it spills from its overflow.

## Pipes

- **A Pipes button in build mode.** The ground fades, everything above it goes see-through, and you see the pipes underneath, with the tank, roofs, sprinklers and taps glowing.
- **Open from the first day,** as the shack's roof fills the tank from the start. Only the sprinkler needs its Research step.
- **Drag to draw.** Pipes are free, take no work and go under anything: buildings, roads, gardens. A **Rub out** button takes them away, as right drag already moves the view.
- **Anything joined to the tank by pipe works.** There's no pressure, no slope, no direction and no limit on length. Pipes that touch are joined.
- What's joined shows blue, with dashes running the way the water goes. What isn't shows grey, with a word on it: "Not joined to the tank."
- **Putting down a sprinkler or tap offers Join it up,** which draws the shortest way for you, so nobody has to open the pipes for each one. **Join everything** does the lot.
- The morning card says so if anything's been cut off: "3 sprinklers aren't joined to the tank."
- Only on your own land.

## What can be joined

| Now | Later, as its chapter comes |
|---|---|
| Sprinklers and wide sprinklers | Water troughs, the coffee machine, the servo's taps, the car wash, showers and toilets, motel bathrooms, the pool |
| **A garden tap,** new: fill your can anywhere there's a pipe. 2 planks and 1 stone | Fountains |
| **A sink,** added on 26 December: [its own design](2026-12-26-sink-and-bottle-design.md) | |
| Farmhands use taps too | |

**Nothing in the game today that works without water starts needing it.** Kitchens stay as they are.

## Older saves

- Tanks become one, where the first one was, so it always has a place. All their water goes in. Ones not finished, only planned, being moved or under a roof are all covered too, and a save with no tank gets one.
- **It's never smaller than what they had:** somebody with six tanks gets the size that holds 600 or more, free. What the others cost comes back to them, and is kept owing if there's no room for it.
- **Every sprinkler and roof that worked gets joined by pipe,** so the garden's watered the next morning just as before.

## In the chapters

- The Stall's Water step gives the sprinkler, as now, and the corrugated tank. Pipes and taps need no step. The guide gets "Join the shack to the tank" after its roof.
- The Servo's "Big tanks" has the concrete tank, and The Garage's "Pump" the steel tower and bore water. Its "Water pipes" goes.
- The Motel's "Pipes" becomes hot and cold for every room, as cold water pipes are there from the start.

## How it differs from other games

Drawing pipes under the ground in their own view is in **Cities: Skylines** and **Oxygen Not Included**, and pipes that feed things in **Factorio** and **Satisfactory**. Those are puzzles about flow. Ours is about seeing rain off your own roof end up on your
own lettuces, with nothing to work out.

## For whoever builds it

- `Water.catches`, `catches_off`, `tanks_for`, `HOSE` and `CATCHES_WITHIN` go. In their place: what's joined to the tank, worked out from `state.pipes` (a set of tiles), and forgotten when a pipe, roof or build changes.
- `Watering.morning` settles any rain still to count, then waters from the sprinklers. One level to keep instead of many.
- The tank can't be taken down the way the mailbox can't: `Things.stays`. Not `why_not_lift`, which stops it being moved as well.
- **Rain is settled by the host as it falls,** say each game hour, not all in the morning as now. Otherwise the gauge stands still in a downpour, and a pipe drawn at night earns the whole day's rain.
- Pipes are kept as `{cell: true}` in the state, so a joiner has them. A drag sends up to 60 tiles, as roads do. Check them when a save's opened. The save format goes up by one: look at what main has first, as the mine may raise it too.
- What's joined is worked out once and kept until a pipe, roof or build changes, not on every change.
- For the view under the ground, draw as `XrayLook` does over a dark sheet, with no change to every shader. Roofs are hidden in build mode, so outline them.
- Farmhands fill the nearest tank or pond now, and top tanks back up. Both need taps.
- The guide, the starter shack, test stops, `Unlocks` ("Build a rainwater tank" counts towards something), field notes and the Farming app all speak of tanks. So do `seed_orders.gd`, `doings.gd`, `hands.gd`, `main.gd`, `guide_marks.gd`, `build_look.gd`, `land_sounds.gd`, `item_words.gd`, `stocking.gd`, `old_land.gd`, the tests' helper and the website's `research.ts`.
- The streaks on roofs belong in `roof.gdshader`, by which way each slope falls. Gutters are drawn along the eaves by `RoofLook`. The look of today's buildings is being redone in its own chat, so agree it with that first.
- A flat roof has no low edge, so it gets a spout. A roof of two materials is drawn as several but catches as one.
- Later chapters' roofs need a low edge for gutters. The butterfly has one down its middle.

## Build order

1. The one tank in all its sizes (an old save may need a big one on the first day), pipes, the Pipes button, the tap, older saves. All in one go, as none of it works without the rest.
2. Gutters and rain on roofs, once the new building look is in.
3. Buying the corrugated tank, and the water carter. The windmill comes with The Paddock.

## Calls made here, for the owner to change

- A can always fills, even from a dry tank.
- Sizes and prices.
- One downpipe does a whole roof.
- No limit on how far a pipe goes.
- Ponds stay as somewhere to fill a can, mostly for looks now that a tank does too.
