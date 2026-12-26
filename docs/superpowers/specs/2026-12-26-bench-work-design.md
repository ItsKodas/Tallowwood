# Working at the benches

*Asked for by the owner on 26 December 2026, who said to make it. This is the design it's built from. Parts marked (owner) are in their words. The rest are my calls, for the owner to change. What the critics found is at the end.*

## What the owner asked for

> I think crafting things at the workbench or any bench for that matter should consist of a simple looping minigame, faster you go, quicker you get work done (but you will likely tire your real life self out and your character a lot faster), essentially you will need to stay at the bench to get the work done (by simply being by the bench, it should slowly do the work, but way way slower than actually doing it). For example, making planks could be a simple sawing game where you move your mouse left and right and left clicking to drag a saw back and forth, gravel could be just hitting a big rock with a hammer which constantly crumbles away (players should not be able to exceed a certain max work speed) and as usual, you can just have your staff doing the work at these tables too.

## How it works today

You queue lots at a bench and walk off. It works through them by itself, one lot at a time, and overnight it finishes the lot. Sticks, gravel and mine lanterns are made in your hands wherever you are. Nobody's ever *at* a bench.

## In one line

**A bench only gets on with it while somebody's there, and how fast is up to them.**

## The approaches

1. **The motion drives the queue (picked).** The queue, what goes in and where it comes out stay as they are. Each stroke takes a bit off what's left of the lot being made. Standing there does the same, slowly. It's the smallest change that does what was asked, one motion works for every recipe, and nothing's lost when anyone stops, because all there ever is to lose is part of one lot.
2. **A minigame for each thing made, with a start and an end, like prep.** Richer, but a wall takes dozens of planks. Doing steps for every pair of planks would be a chore by the second building, and stopping halfway needs rules of its own.
3. **Benches carry on alone and the motion only speeds them up.** Kindest, but it isn't what was asked: you'd still queue it and walk off, and nobody would touch the saw.

## The motions

Work is counted in seconds of what a bench does now, so a pair of planks still "takes 1.5".

| Motion | What you do | For | Top |
|---|---|---|---|
| **Saw** (owner) | Hold the left button and drag left and right. Each pull one way is a stroke | Planks, and wood from planks | 3 strokes a second |
| **Hammer** (owner) | Click. Each click's a blow | Gravel: a big rock that crumbles. Bricks: a block of stone. Metal things and the flashlight: on the bench or anvil | 4.5 blows a second |
| **Bellows** | Hold and drag up and down | Charcoal, at the forge | 2.5 pumps a second |

- They're all worth the same at their top: **three times** what a bench does by itself today.
- **It loops.** The log goes through, the next one's there. No start, no end, no score, no timer, and nothing to miss. A stroke that's too short doesn't count and costs nothing.
- **Faster is quicker up to the top, and then no quicker.** The host counts it. It lets each person land the top speed's worth and forgets the rest, so a fast mouse or an auto-clicker gets the top speed and no more. A slow line gets two seconds' grace, so nobody loses strokes to lag.
- Anything new that's made at a bench is hammered unless its recipe says otherwise.

## How fast

| | Times today's speed | |
|---|---|---|
| Flat out | 3 | hard to keep up for long |
| A steady pace | about 1.75 | |
| Taking it easy | 1 | a stroke a second at the saw |
| Staff | 1 | as fast as a bench is today |
| Just standing there | 0.25 | twelve times slower than flat out |
| Nobody there | 0 | it waits, with nothing lost |

What the usual jobs take, in real seconds. A minute is an hour in the game.

| | Strokes of the saw's worth | Today, by itself | Flat out | Steady | Easy, or staff | Standing there |
|---|---|---|---|---|---|---|
| Mending the shack, 29 planks | 23 | 22 | 8 | 13 | 22 | 90 |
| A first kitchen: prep table, bell, fridge, two counters | 18 | 18 | 6 | 10 | 18 | 72 |
| Oven, furnace and forge, 30 bricks | 20 | 20 | 7 | 11 | 20 | 80 |
| A timber room, 6 by 5 with a roof, 106 planks | 80 | 80 | 26 | 45 | 80 | 5 minutes |
| The same in stone, 76 bricks and 30 planks | 75 | 74 | 25 | 43 | 74 | 5 minutes |
| A big shop, 10 by 8 with a roof, 236 planks | 177 | 177 | 59 | 101 | 177 | 12 minutes |
| 40 tiles of gravel road and 6 car spaces | 36 | 36 | 12 | 21 | 36 | 2.4 minutes |
| 5 lumps of charcoal | 30 | 30 | 10 | 17 | 30 | 2 minutes |

So a room is about 45 seconds of steady sawing, for wood that took about two and a half minutes to chop. It was free before, so everything built costs a bit more of someone's time now. It's a short burst before you build, not the day.

## Getting tired

Each second costs energy by the square of how fast you're going: **0.055 at an easy pace, 0.17 at a steady one, and half a point flat out.** Chopping is 0.40. You get 0.15 a second back just standing, so easy is free, steady is about even, and flat out empties you to worn out in about three minutes.

- For the same planks, flat out costs three times the energy of taking it easy. A timber room is 13, 8 or 4 out of 100.
- Worn out, groggy or both, your top speed drops the way your swing does, to 70% at the very worst. It never stops you.
- Standing there costs nothing. With tiredness turned off for the save, none of it does.

## Being at a bench

- **Click a bench with something queued and the strip opens** along the bottom, like the mill's and the anvil's. With nothing queued, the crafting menu opens as it does now. Making something in that menu takes you straight to the strip, and the strip has a button back to the menu to add more. The crafting key always opens the menu.
- **The strip shows** what's being made and how many are to come, the board with the motion on it, how fast you're going, and what comes out hopping onto a pile. Done, Esc or walking off closes it.
- **Just being there:** anyone up and about within reach of a bench that has work, with their hands free, keeps it ticking over. One person minds one bench, the nearest. More people standing there doesn't make it quicker.
- **Two can work one bench** (the other end of the saw), and their strokes add up. A third is told it's taken. It's the same as having a bench each, so nobody's better off, but it means one friend can give another a hand.
- **An anvil fits one:** while someone's sharpening a tool on it, nobody makes anything there, and the other way round.
- **A full bench** with nowhere to put what's made stops at 40, as now, and says so.
- **Friends see it.** Whoever's working swings away, everyone hears the saw at the speed it's going, and the bar over the bench says if it's waiting for someone.

## Staff

- A new job, **Bench hand**. They go to whichever bench in the zone they work in has something queued, nearest first, and work at 1. They only make what you queued.
- **Whatever's needed** does it too, last of all, after the garden.
- They step aside for someone who's come to do it themselves, and stop when they're called to a till.
- No job that exists fits. A Stocker carries and a Farmhand's always got something to water, so benches would hardly get a look in. It takes one of the few staff places, so it's a real choice.

## What's made by hand

- **Sticks and mine lanterns stay as they are,** made in your hands wherever you are. They're small, sticks are what you're short of out in the bush, and a lantern's needed down the mine, where there's no bench.
- **Gravel moves to the workbench,** because that's where the owner put it. If it stayed in your hands as well, free gravel while you walk about would beat hitting the rock every time. Rocks and boulders still give gravel when they're broken. Any gravel an old save has in someone's hands carries on.

## Overnight, joining, leaving and old saves

- **Benches don't work overnight any more.** Otherwise queueing 100 lots at bedtime would be the best way to do all of it. What's in your hands still gets finished.
- **Stopping, walking off, or dropping out** loses nothing. Every stroke's been counted, the queue and what went in it stay in the bench, and anyone can pick it up.
- **Joining midway:** the queue, how far it's got and who's at it are all in what a joiner's sent.
- **Old saves** open with the same queue and the same progress. It waits for somebody. The format doesn't change.

## The guide

Making the shack's planks is where people meet it, and it's 23 strokes. The step gets a tick box of its own words: make the planks, then saw them. If they wander off, the marker leads back to the bench. If they never touch the saw, standing there for a minute and a half does it, so it can't get stuck.

## Not doing

- Quality. How well you saw never changes the plank, and no trade learns from it.
- Different motions for each recipe, combos, timing or a sweet spot.
- Any change to what things cost, or to prep, the mill, scrap, the furnace, sharpening or the oven.

## What would make it a failure

- Someone says "I'll do the planks" as if it's a punishment.
- A stroke that isn't counted, or a sore wrist from having to go flat out. An easy pace has to be a perfectly good way to do it.
- Building feels held up by it.

## What it's like, and what's ours

Schedule I and the cooking games have hands-on steps, and My Time at Portia and Medieval Dynasty have benches that take time. The nearest are the smithing and sawmill simulators, where the motion's a test you're scored on. Ours has no score and no end: it's how hard you feel like working, it's one bench two friends can share, and lunch is what lets you go flat out again.

## How it's built

- `Benches` (`rules/benches.gd`): the motions, the speeds and the energy, the same on every PC.
- `Making` keeps the queue. `state.work[bench]` gets `pace`, how fast it's going now, so every PC runs it down between messages. The host sends a small `bench` change, at most four a second a bench, when it alters.
- `bench_work {id, strokes}` is how many strokes have landed since the strip opened, a few times a second. The count only goes up, so a message told twice counts once.
- Who's working is `state.hands_on`, which already lets go of anyone who walks off, sits down, sleeps or leaves.
- `BenchStrip` and `BenchBoard` in `view/panels/`.
- `Staff`: the job, and one function that both jobs use.
