# Too long in the dark

*Asked for by the owner 25 December 2026; the numbers are mine, first guesses for playtesting. Not reviewed yet.*

## What the owner asked for

> lets make it so lanterns actually give a real benefit being placed. when you're in the dark with no lantern, you'll become fatigued, get a
> similar affect to when you're about to pass out, character is slower and stumbles around, placing the lanterns down will improve symptoms.
> Maybe have a small bar above the hotbar to display the effects strength (growing worse over time, eventually pass out). Then it will
> drop/imporve quickly as you stand around lanterns

## The rule

Underground, out of the light, **the dark gets to you**. It builds from nothing to full, slowly. Standing in light clears it in seconds.
It's only in the mine's tunnels: never the farm at night, the town, the cab or the mine's yard.

**Light is the light that's drawn:** a lit lantern (4.5 tiles), a landing's lamp (5.5), the winding house's lamps, and the first 5 tiles in from the
mouth. All of it's stopped by rock, as on screen. The mine's music goes by the same rule. An old lantern nobody's lit is not light.

**A flashlight that's on, or a mine lantern in your hands, halves how fast it builds,** and so does a friend's within 4 tiles. Neither clears it, so
hanging lanterns is still the point. A lantern in your hands gave off nothing before this, so now it glows a little there.

| | Flashlight on | No light at all |
|---|---|---|
| Bar shows (10%) | 48 s | 24 s |
| First symptoms, and the first-time tip (30%) | 2 min 24 s | 1 min 12 s |
| Stumbling (50%) | 4 min | 2 min |
| Last warning (85%) | 6 min 48 s | 3 min 24 s |
| Pass out (100%) | 8 min | 4 min |
| Full to clear, in the light | 8 s | 8 s |

**Why 8 minutes:** that's about how long a day at the mine is (55 to 75 tiles and four lumps). So somebody who never hangs a lantern feels it before
halfway and is in trouble by the end, and nobody's hurried on their first look around. Everyone's flashlight comes on by itself as they step in.

## What it does to you

- **From 30%** you slow, evenly, to 65% of a walk at the very worst. That's still faster than a stroll. Digging and splitting aren't slowed.
- **From 50%** you stumble as you walk: for under half a second you veer a little and drop to half pace, every 7 seconds at first and every 3 at worst.
  Never while you're digging, and never into or through anything. You always have the keys.
- **From 30%** the edges of the screen get heavy, as they do before 3 am, with a slow blink from 85%. It's only the top and bottom. If it's late as well,
  whichever's heavier shows: the two don't add up. Down there they're a dark violet, as the usual colour can't be seen on black,
  and they go under the arrow to the way out, never over it.
- **Friends see it:** a tired face, a swaying walk, the veering, and "Passed out" beside your name.

At 50% with a flashlight there are 4 minutes left, which is over 600 tiles of walking, so there's always time to get back to a light.

**The bar** sits right over the hotbar, only while there's something to show: a heavy eye and twelve blocks, violet, then orange from stumbling, then red. It's
lantern gold while a light clears it. The tip at 30% is said once each time you play, and the last warning again only after you've been back under 60%.

## Lanterns a trip needs

One costs a wood and a $8 pane of glass, made by hand down there. They go 3 tiles apart or more, and one lights 9 tiles of a straight tunnel.

| Trip | Lanterns to never feel it | Costs |
|---|---|---|
| First visit | None to buy. The five old ones only want lighting | $0 |
| A day alone, 55 to 75 tiles and four lumps | 2 to 4: one at each lump, or one every 2 minutes or so of digging on | $16 to $32 |
| The Rust, past a landing | The same. The walk or the cart ride in costs next to nothing (200 tiles is 12%) | $16 to $32 |
| Four to six friends in one tunnel | 2 to 4 between everyone, as one clears whoever's by it | $16 to $32 |
| Four to six friends, each their own way | 2 to 4 each, or meet up at one | $16 to $32 each |

They stay for good, so the next trip starts from them. Lighting every tile is never needed, so it isn't a chore. A straight dig of 60 tiles past the last one is
where you'd first feel anything.

## Passing out

You drop where you are and the screen goes black, as when a car hits you.

- **A friend can wake you:** anyone standing by you (2 tiles) for 2.5 seconds, or a lantern hung in reach. Everyone in the mine is told. You get up where you lay, at
  50%, so the next thing you both do is hang a light. They've 20 seconds, about 70 tiles of running.
- **Otherwise Glenys from next door walks you out,** after those 20 seconds, or after 5 if nobody else is up in the mine. You wake up in the yard with a clear head.
  She's already who finds people at the mine at 3 am.
- **It costs the walk back in, and that's all.** No money, no items, nothing you've dug, and not the day. The ambulance after a car hits you does take money. This doesn't.

## The awkward cases

| When | What happens |
|---|---|
| 3 am, someone passed out in the dark | They're found with everyone else, as at any 3 am |
| Out in the yard, in the cab, home, in town | It clears, as in light |
| At a landing waiting for the ore cart, or stepping out | Landings are lit, so it clears |
| Splitting a lump or reading a menu in the dark | It builds, slowly. Passing out closes the panel and frees the lump |
| Alone behind the Esc menu | Everything waits, this too |
| A bad line | The host goes by where it last heard you, so it's only ever a moment out |
| Joining midway | You arrive at the stop, clear. You're sent how everyone else is |
| Leaving while passed out | You're back at the stop next time, clear |
| Everyone passed out at once | 5 seconds, then the yard for all of them |

## How it's built

- The host counts (`sim/fading.gd`), and sends each person's level only as it moves by a twentieth: `state.gloom`, `{name: 0 to 1}`. Each PC eases between.
- Nothing's saved, and old saves need nothing.
- There's no world setting: the game has no list of such things. There's no setting for screen movement either, and this never moves the camera.

## What's close to it

*Don't Starve* and *Darkwood* punish the dark with harm, and *Core Keeper* only hides things in it. This hurts nobody and takes nothing: it makes you slow and silly in front of
your friends, and gives them a reason to come and find you.

## For the owner

- Late nights at the stop only close the screen's edges. They never slowed anyone or made them stumble, so those are new, and only for the mine.
- Whether being walked out should cost anything.
- Whether 8 minutes is right once friends have played it.
