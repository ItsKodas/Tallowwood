# Rubble, crushing and gold

*A proposal. Not approved yet, and nothing is built. One critic has read it, and this is the version after their changes, which haven't been rechecked. Numbers are first guesses for playtesting.*

It takes the place of "Rubble and panning" in [Dig your own mine](2026-12-22-dig-your-own-mine-design.md) and of quartz giving flecks straight away in
[Ore deposits and caverns](2026-12-23-ore-deposits-and-caverns-design.md), and works with [Roads](2026-12-25-roads-design.md) and
[The mine in layers](2026-12-25-mine-layers-design.md).

## What the owner asked for

25 December 2026:

> i still think we should get something from the other rock mined in the cave, we should be able to make the asphalt roads using it, and we
> should also have it as the stuff used to be crushed into finer bits to pan/sift for things like gold if that was still a good idea as the
> only way to get gold, not exactly sure where we would want to tie in gold though

## The chain

| | You do | You get | About how long |
|---|---|---|---|
| Dig | Any plain rock in the mine | 1 **rubble** a tile | 2 seconds a tile |
| Crush | Tip in up to 20 rubble and turn the **crusher's** handle | The same amount of **crushed rock** | 15 seconds, half that with two |
| Pan | Swirl 20 crushed rock in water | Now and then a **gold fleck** | 20 seconds |

- **Rubble** has no daily limit and can't be sold. It never takes the last two free slots in your bag. With no room for it, it's left as dust and digging carries on. You can also turn picking it up off.
- A bag holds roughly 200 to 360, depending on your backpack.
- **The crusher** is a big iron-jawed thing with a handle. **There's an old one in the mine's yard, beside a free water trough,** so you can crush and pan there and only carry gold home. You can build your own at the stop, with a panning tub that
  uses a little of the tank's water. It takes stone too, so somebody who never mines can still use it.
- One crushing is enough for both asphalt and panning. A second, finer one would be twice the work for the same thing.

## Asphalt

- **60 crushed rock and three tins of bitumen, cooked together in the furnace, makes 60 asphalt.** Bitumen's $30 a tin from the phone.
- Ready-made drums stay on the phone at $90 for 20, so a stop that never mines can still have asphalt.
- A car park for eight cars is 124 to 180 tiles. That's 4 to 6 minutes of digging, up to three goes in the furnace, and $210 to $270, against $630 to $810 bought.

## Gold

**Panning is the only way to get it, and quartz is where most of it is.** The white quartz with a yellow thread, planned for the mine, isn't gold when you split it: it goes through the crusher and the pan like anything else, and
is far richer. Quartz was crushed for its gold in Queensland too, with big machines called stamp batteries.

| What you pan | Flecks |
|---|---|
| 20 crushed rock from plain rubble | 1, one time in five. A bonus, not a job |
| One lump of quartz, crushed | 1 to 3, every time |

- You swirl with the mouse to wash the light stuff out. Too fast and a fleck can go with it. Two can share a tub.
- A **sluice box**, filled by bucket, washes a whole crate at once. It comes with the gold step in The General Store, when jewellery needs more gold.

## What gold's for

**Never needed for anything. It's for showing off, then for one good trade.**

1. **From the start: gold letters.** Two flecks gild one letter of the stop's name on the road sign, so it slowly turns gold where the whole highway can see it. A ten-letter name takes about ten lumps of quartz, and then it's finished. Take the
   sign down or change the name and the flecks come back.
2. **The General Store: jewellery.** This is where gold earns money. Melted into a bar, then rings and settings for thunder eggs, sold made and never raw.
3. **Later, if gold letters turn out to be fun:** gold leaf on shop windows, the old bar's trim, and a gold sticker on award-winning tins.

It isn't a pickaxe or a building material, as it's soft, and it would make panning a chore everybody had to do.

## With friends

Somebody new, with no bronze pickaxe, can crush and pan in the yard while the others dig, or hold a light in the tunnel. With the crusher in the yard, they're with everyone, not back at the stop alone.

## What this must not do

- Digging must stay about digging. If rubble fills bags so fast that people spend the trip walking, it's too much.
- Rubble and crushed rock are never sold, and rubble doesn't turn into gravel, as gravel sells and digging anywhere would then pay.
- Nothing already in the game starts needing any of it.

## For whoever builds it

- The furnace's pot only takes bars or a tool, four bars at most. Asphalt needs its own way in, with no cooling, so it doesn't hold up a friend's bronze.
- `Things.given_back` gives a fixed cost, so gilded letters need their own way of giving flecks back.
- Six people can bring home over 1,200 rubble a trip. Rubble and crushed rock need their own stockpiles, and go in `BULKY`.
- The research page has the gold pan in chapter 4. It moves to the mine's opening.

## Build order

1. **Rubble, the crusher and asphalt,** after the roads and the mine's iron layer are in, as it touches both.
2. **Quartz, the pan and gold letters.**
3. The sluice and jewellery with The General Store.

## What the critic changed

- Gilding a ten-letter name would have taken 75 pans, 1,500 rubble and hours of turning a handle. Now quartz does most of it.
- Crushing twice is gone, and it's 20 at a time.
- The sluice came two chapters after the gold it was for.
- Everyone would have carried rubble home to crush it.
