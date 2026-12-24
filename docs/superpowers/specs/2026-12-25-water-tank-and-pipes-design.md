# One water tank, gutters and pipes

*The owner said to build it, 25 December 2026: "looks good, build it in another worktree". Two reviewers were still reading it then, so expect corrections. Numbers are first guesses for playtesting.*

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
- It takes 3 by 3 tiles at every size, so an upgrade always fits. It gets taller and changes its look.
- Walking up to it shows how full it is and how many days that'll last at the rate you're using it. A gauge on its side shows it from a distance.

| | Holds | Costs | When |
|---|---|---|---|
| Old timber tank | 500 | Yours to start with, full | The Stall |
| Corrugated tank | 1,500 | $600, 20 planks, 10 bricks | The Stall |
| Concrete tank | 4,000 | $3,000 and materials from its chapter | The Servo |
| Steel tower | 10,000 | $12,000 and materials from its chapter | The Garage |

One unit waters one garden tile for a day. A wide sprinkler uses up to 40 a day.

## Enough water

- **It rains about one day in five.** Over a long time, **a tile of roof catches enough to water about one garden tile a day.** One dry spell in twenty lasts 11 days or more, so the tank has to hold a good week or two of it. Counted over
  10,000 made-up days with the game's own weather.
- **You can always fill a watering can,** even when the tank's dry. It's only the sprinklers and other piped things that stop. So nobody's garden is ever out of their hands.
- **Dry spell?** Ring the **water carter** from the phone: a truck comes and fills it, for about $1 for every 5 units.
- **The windmill** in The Paddock pumps up bore water, a steady 60 a day whatever the weather.

## Gutters and rain

- **You can see where the water goes.** Rain runs down the roof in little streaks to the edge. With no pipe, it drips off all along the eaves and splashes on the ground.
- **Bring a pipe to a building's outside wall and its roof gets gutters** and a downpipe there. The rain runs into them and gurgles down the pipe. One downpipe does the whole roof.
- When the tank's full it spills from its overflow.

## Pipes

- **A Pipes button in build mode.** The ground fades, everything above it goes see-through, and you see the pipes underneath, with the tank, roofs, sprinklers and taps glowing.
- **Drag to draw.** Pipes are free, take no work and go under anything: buildings, roads, gardens. Right drag rubs them out.
- **Anything joined to the tank by pipe works.** There's no pressure, no slope, no direction and no limit on length. Pipes that touch are joined.
- What's joined shows blue, with dashes running the way the water goes. What isn't shows grey, with a word on it: "Not joined to the tank."
- Pointing from a sprinkler offers **Join it up**, which draws the shortest way for you.
- Only on your own land.

## What can be joined

| Now | Later, as its chapter comes |
|---|---|
| Sprinklers and wide sprinklers | Water troughs, the coffee machine, the servo's taps, the car wash, showers and toilets, motel bathrooms, the pool |
| **A garden tap,** new: fill your can anywhere there's a pipe. 2 planks and 1 stone | Fountains |
| Farmhands use taps too | |

**Nothing in the game today that works without water starts needing it.** Kitchens stay as they are.

## Older saves

- Tanks become one, where the first one was if 3 by 3 fits there, or the nearest place it does. All their water goes in.
- **It's never smaller than what they had:** somebody with six tanks gets the size that holds 600 or more, free. What the others cost comes back to them.
- **Every sprinkler and roof that worked gets joined by pipe,** so the garden's watered the next morning just as before.

## In the chapters

- The Stall's Water step gives pipes, the tap and the sprinkler, and a second step or the same one the corrugated tank.
- The Servo's "Big tanks" has the concrete tank, and The Garage's "Pump" the steel tower. Its "Water pipes" goes.
- The Motel's "Pipes" becomes hot and cold for every room, as cold water pipes are there from the start.

## How it differs from other games

Drawing pipes under the ground in their own view is in **Cities: Skylines** and **Oxygen Not Included**, and pipes that feed things in **Factorio** and **Satisfactory**. Those are puzzles about flow. Ours is about seeing rain off your own roof end up on your
own lettuces, with nothing to work out.

## For whoever builds it

- `Water.catches`, `catches_off`, `tanks_for`, `HOSE` and `CATCHES_WITHIN` go. In their place: what's joined to the tank, worked out from `state.pipes` (a set of tiles), and forgotten when a pipe, roof or build changes.
- `Watering.morning` keeps its order: rain in, then sprinklers out. One level to keep instead of many.
- The tank's a build with a flag so it can't be taken down, as the mailbox has. `why_not_lift` is the place.
- Farmhands fill the nearest tank or pond now, and top tanks back up. Both need taps.
- The guide, the starter shack, test stops, `Unlocks` ("Build a rainwater tank" counts towards something), field notes and the Farming app all speak of tanks.
- The streaks on roofs belong in `roof.gdshader`, by which way each slope falls. Gutters are drawn along the eaves by `RoofLook`. The look of today's buildings is being redone in its own chat, so agree it with that first.
- Later chapters' roofs need a low edge for gutters. The butterfly has one down its middle.

## Build order

1. The one tank, pipes, the Pipes button, the tap, older saves.
2. Gutters and rain on roofs, once the new building look is in.
3. The bigger tanks and the water carter. The windmill comes with The Paddock.

## Calls made here, for the owner to change

- A can always fills, even from a dry tank.
- Sizes and prices.
- One downpipe does a whole roof.
- No limit on how far a pipe goes.
