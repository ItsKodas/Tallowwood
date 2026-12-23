# Ore deposits and caverns

Not approved yet. It builds on [A mine with no edge](2026-12-23-endless-mine-design.md), and replaces "Finding copper" and "Finds" in
[Dig your own mine](2026-12-22-dig-your-own-mine-design.md) and "Splitting a slab" in
[The mine and metal](2026-12-22-mine-and-metal-design.md).

## What the owner asked for

23 December 2026:

> with mining, I want to change the current walls that you hammer into with actual nodes taking up multiple tiles. Every one of these
> ore deposits will be crackable, but if you dont hit all the wedge things in perfectly and evenly, you will lose some yield, say if you
> hit only 1 pin in super hard and it cracks the rock, you will get a very low yields, but all hit in to being gold would be high yield,
> anywhere inbetween you get about somewhere in between as expected.
>
> I think there should be different nodes you can come accross, and it should be pretty common when mining to come across caverns and
> interesting little things.
>
> You may wipe any cave data on old saves to regenerate

## The idea

The six fixed slabs go. Copper sits in the rock as **deposits**: big lumps two or three tiles across, in their own colour. You dig until
you hit one, find its crack with your light, set wedges along it and split it. How evenly you drive the wedges decides how much comes
out. On the way you keep breaking into caverns and odd little places.

## A deposit

| Size | Tiles | Wedges | Blows it takes | Most lumps |
|---|---|---|---|---|
| Small | 2 by 2 | 3 | 9 | 3 |
| Medium | 3 by 2 | 4 | 12 | 5 |
| Large | 3 by 3 | 5 | 15 | 8 |

- As soon as you dig beside one, the whole lump shows: a boulder a bit under waist high, whichever way the camera's turned, with any rock
  that would hide it cut low. Until then it's plain rock with a few flecks.
- A pickaxe won't dig it. It says so, and says what to do.
- **The crack runs over the top.** You can work it from any side that's open, and one open tile is enough, so a tunnel one tile wide will
  do. No loose rock to clear, no "Open up both sides", no "Turn the view".
- **Your light finds the crack:** sweep the beam along it from one end to the other, and it stays marked for everyone. A friend's light
  counts too, and lanterns don't. This replaces lighting it from both sides and chalking it.
- Then **F** opens the wedge strip, much as now: slide along the crack to hear which spots are solid, set the wedges, strike them.
- Once it splits, it falls open to show its inside, and a few swings of the pickaxe collect what's there. Its tiles are then floor.

### Striking the wedges

As now, a light blow drives a wedge 1 and a heavy one 3. Each needs 4 to 7, shows gold lines for its last three, and turns gold when it's in.

- **The rock takes only so many blows: three for each wedge**, counted down on the strip. When they're used up it cracks as it stands.
  Every wedge can be turned gold inside that, but not by gentle taps alone. You have to judge which ones want a heavy blow.
- **It groans** when a wedge gets four or more ahead of the next one along, or when a blow drives one past gold. On the second groan it
  cracks there and then. Whoever made it groan can't strike again for three seconds.
- With every wedge gold it splits clean.

### How much you get

**The average of the wedges.** A gold one counts in full, one half in counts half, one never hit counts nothing, and one driven past gold
counts half. It's rounded to the nearest lump, and never less than one.

- All gold gives everything in it. One pin smashed in with heavy blows till it cracks gives one lump, whatever the size.
- A critic worked it out with the game's own numbers: careless play gets about half, gentle taps only about 60%, one heavy blow each and
  then taps a bit over 90%, and reading the lines gets it all. Every rock there can be is possible to do perfectly.
- The strip shows what it would give if it cracked now, filling up lump by lump.
- What you miss crumbles away and is gone. Nobody's hurt.

Everyone who set or struck a wedge or lit the crack gets the same in full, as now. Two can strike at once, or three on a large one.

### The 12 a day

It stays at 12 lumps of copper a day each, as copper already runs out of uses for a big crew. But **you always get all of the deposit
you're on**. Anything over 12 comes off tomorrow's. Once you've had your 12 you can help a friend with theirs, but not split one
nobody would be paid for, so none is ever wasted. It's still there tomorrow.

## Different kinds

| Kind | How often | Looks like | Gives |
|---|---|---|---|
| **Copper** | Most of them | Brown rock with green patches | Copper ore |
| **Thunder egg** | Now and then, small only | A round knobbly ball | All gold: a whole pair, banded inside. Most of the way: one good half. Smashed: gravel |
| **Quartz with gold in it** | Rarer, small or medium | White, with a yellow thread | Gold flecks, for gilding the letters on your signs |

- Thunder eggs are **for showing off or selling:** put one on the ground or a table at the stop, or sell it to drivers from any counter or
  honesty box. A good half is $15, a whole pair $40, and a pair in the rarest colouring $60. The dearest thing gathered now is a
  pineapple at $20, but there are only about three eggs in each block, so one turns up every few minutes of digging: a nice find, not a
  living. Five colourings. Nothing else needs them, and there's no daily limit. Prices are first guesses.
- Quartz comes with gold letters in the second step. Its places are kept in the rock from the start, looking like plain rock until then, so
  nobody's mine has to be made again.
- Large deposits and the rarer egg colourings are more common further from the mouth, which is the reason to go deep.
- **Signs:** flecks of its colour show in the rock within two tiles, and twinkle only in your own light.

## Caverns and little things

In each block of 64 by 64 tiles: about 14 copper deposits, 5 caverns, 3 old workings and 8 small pockets, with about 3 eggs and 2 places
for quartz on top. Digging straight, that's something to
break into about every 25 tiles, which is under a minute, a cavern about every 50, and a deposit's flecks about every 25.

- **Caverns:** rounded and uneven, 15 tiles to about 150, some with pillars of rock left standing. Many have a deposit showing in the wall.
  They have their own look and words, and nothing left by miners.
- **Old workings,** as now.
- **The rock changes slowly as you go:** its colour, and how wide the crumbly bands are, drift over hundreds of tiles, so far out doesn't look
  like the first minute.
- **Little things:** a seep that drips, tree roots, a pocket of loose stones.
- In the second step some caverns nobody's found yet turn out special: a **still black pool** that throws your light back, a **crystal
  hollow**, a **bat roost** where small bats flutter off when your light finds them, and, rarely, the **glow-worm hall**, which shows only
  with every light off. Old workings get a tipped ore cart and a crib table to sit at.
- Nothing attacks, falls in or hurts. No bones, artefacts, art, stories or legends.

## A fresh mine

On loading an older save the mine is made again from new. The lease, today's lumps, any ore owed and everything outside the mine stay,
and lanterns people had hung are given back. The two old chambers by the mouth are still there, each with a small copper deposit in its
wall, so a first trip always has something to split.

Deposits don't grow back. There's no edge to run out at, so the plan for new copper forming overnight goes.

## Multiplayer

- Deposits and caverns are made with the 64 by 64 blocks by the host, from the save's number. The host makes them in the background,
  so nobody's game stutters.
- Friends can work different deposits at the same time, dig, light or hang lanterns.
- Leaving halfway loses nothing: whoever helped is still paid.

## How it's kept

For whoever builds it, from the engineer's review:

- A deposit is in the block's own bytes: one tile says its kind, size and turn, and the rest say they're part of one. Only what's been done
  to it is kept beside the hill, by that first tile. So neighbours can't merge, and later versions change nothing.
- Caverns are their own kind of hollow, apart from old workings. What one's like is worked out and saved as it's broken into.
- Light, sight and reaching a deposit pass over deposits. Walking doesn't, nor does the way-out arrow, so it never points at a boulder.
  How far off you are is measured to its nearest side. No lantern hangs on one.
- The sweep wants a narrow beam, about 10 degrees, and marks the crack in thirds.
- Until step 2, a place kept for quartz turns to ordinary rock, all of it, as soon as anyone digs into it or hangs a lantern on it.
- What's over 12 is written against the new day as the old one ends. Only someone with lumps left is paid, and the last collecting swing
  is refused, as the first wedge is, if nobody would be. So one split and left waits for tomorrow.
- Today no hollow comes within three tiles of a block's edge, which leaves an empty strip every 64 tiles. Pockets and deposits go across the
  edges too, worked out from the edge's own number so both blocks agree.
- What's special about a cavern is only ever things placed in it, never a change to the rock.
- A large deposit always has seven spots, no more than two of them hollow. Deposits and hollows keep 3 tiles apart, not 5.
- The save format goes up once more, and lanterns are given back from both older kinds of mine.
- **First thing to build:** one large deposit beside a one-tile tunnel, looked at from all eight camera angles, lit only by a flashlight.
  If that doesn't look right, the rest waits.

## How it differs from other games

Core Keeper has big ore boulders you find in the dark and leave a drill on. Here a deposit is a small job done by hand, and how well
you do it is what you get. There's no fighting, no drill and no better pickaxe. Deep Rock Galactic has bright nodes to swing at in
caves. Ours are never swung at until they're split. Stardew Valley has thunder eggs with a legend. Ours are only the real stones, which
are found around here.

## Build order

1. **Deposits, caverns and thunder eggs together,** with the new way of counting what you get and the fresh mine. The owner tries it
   once both halves are in, as finding things is half the point. About 2,000 lines, on top of the endless mine.
2. **Quartz and gold letters,** the special caverns, the bats, and more in the old workings. About 1,000 lines.
3. Then rubble and panning, as already planned.

## Calls made here, for the owner to change

- **Three blows for each wedge.** Without it, tapping gently in turn always gives everything and takes no skill.
- The 12 a day stays, with anything over it coming off tomorrow's.
- Finding the crack is one sweep of a light, not two sides and chalk.
- Deposits don't grow back.
- What thunder eggs sell for. The owner liked them being sold to drivers, 23 December 2026.

## What the critics changed

- Gentle taps in turn were always perfect, so skill only saved a few seconds.
- "You get all of the last one" let people save a large one for last and beat the limit every day by more than half.
- Someone who'd had their 12 could split a deposit for nothing, and it was gone for good.
- A crack on top of the rock would have been black and often hidden behind other rock.
- Caverns would have come out full of rails and sleepers, as old shafts.
- What came in later steps would never have turned up in ground already made.
- Six wedges didn't fit the strip.
- **Not taken up:** topping up small deposits near the mouth each morning for friends who join late. The rock past the last tunnel is a
  short walk, and big ones are further out anyway.
- **For the owner:** the earlier plan had glow-worms in a chamber miners cut, not a natural cave, out of respect for the Jinibara and Kabi
  Kabi peoples, whose country this is. Natural caverns change that. It's worth adding to what the owner asks them.
