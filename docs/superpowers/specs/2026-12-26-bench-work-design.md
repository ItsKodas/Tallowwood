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
- **Holding the button still works too,** at three quarters of today's speed: the saw goes back and forth by itself, slowly. It's for a sore hand, or a natter. Moving it is always quicker.
- **Faster is quicker up to the top, and then no quicker.** The host counts it. It lets each person land the top speed's worth and forgets the rest, so a fast mouse or an auto-clicker gets the top speed and no more. Up to three seconds' worth can arrive late and still count, for a slow line. Past that they're forgotten.
- Anything new that's made at a bench is hammered unless its recipe says otherwise.

## How fast

| | Times today's speed | |
|---|---|---|
| Flat out | 3 | hard to keep up for long |
| A steady pace | about 1.75 | |
| Taking it easy | 1 | a stroke a second at the saw |
| Staff | 1 | as fast as a bench is today |
| Holding the button still | 0.75 | |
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

The faster you go, the more each bit of work takes out of you:

| | Energy a second | A timber room, out of 100 | From full to worn out |
|---|---|---|---|
| Flat out | 0.96 | 25 | a minute and a quarter |
| Steady | 0.24 | 11 | eleven minutes |
| Easy | 0.055 | 4 | never |

Chopping is 0.40, and you get 0.15 a second back just standing. So flat out is a sprint, for when somebody's waiting on a wall. Counting the sit-down to get it back, it's hardly quicker than a steady pace over a whole room (44 seconds against 49).

- Worn out, groggy or both, your top speed drops the way your swing does, to 70% at the very worst. It never stops you.
- Standing there costs nothing. With tiredness turned off for the save, none of it does.

## Being at a bench

- **Click a bench with something queued and the strip opens** along the bottom, like the mill's and the anvil's. With nothing queued, or when it's full or both places at it are taken, the crafting menu opens as it does now. The menu stays open while you queue things, with a **Work at the workbench** button over the queue. The strip has a button back to the menu, and the crafting key always opens the menu.
- **The strip shows** what's being made and how many are to come, the board with the motion on it, how fast you're going, and what comes out hopping onto a pile. It has a Take button when something's waiting. Done, Esc or walking off closes it, and it closes itself a moment after the last one.
- **Just being there:** anyone up and about within reach of a bench that has work keeps it ticking over, whatever else they're doing. Sharpening at the anvil keeps the charcoal going in the forge beside it. One person minds one bench, the nearest that has something to do. More people standing there doesn't make it quicker, and it never adds to real work: a bench goes at the strokes and the staff added up, or at a quarter, whichever's more.
- **Two can work one bench** (the other end of the saw), and their strokes add up. A third is told it's taken. It's the same as having a bench each, so nobody's better off, but it means one friend can give another a hand. Ten seconds without a stroke gives up your place, and the next stroke takes it back.
- **An anvil fits one:** while someone's sharpening a tool on it, nobody makes anything there, and the other way round.
- **A full bench.** What's made goes into storage by the bench, as now. With nowhere to put it, it piles up to 40, and then into the bag of whoever's working. When that's full too it stops and says so.
- **An anvil with a rough tool about:** the tool in your hand means sharpening. Otherwise what's queued comes first.
- **Nobody can pick up, move or take down a bench** someone else is working at.
- **Friends see it.** Whoever's working swings away, everyone hears the saw at the speed it's going, and the bar over the bench says if it's waiting for someone.

## Staff

- **No new job.** There's only room for one to four staff, and a day's sawing would keep one busy for an hour or two, so a job for it would be one nobody picks.
- **Whatever's needed** does it, after tills, orders, restocking and prep. It takes turns with the garden, 45 seconds each. After the garden they'd hardly ever get to it, because there's nearly always something to water, and before it a long queue would leave the beds dry. It's only ever what you queued.
- **A Stocker** with nothing to carry does it too, instead of standing about.
- They work at 1, at the nearest bench with something to do in the zone they work in, one of them to a bench. They drop it the moment they're wanted at a till, an order or for a restock.
- They'll share a bench with you, so turning up to help makes it quicker. They only step aside when two of you are at it.

## What's made by hand

- **Sticks and mine lanterns stay as they are,** made in your hands wherever you are. They're small, sticks are what you're short of out in the bush, and a lantern's needed down the mine, where there's no bench.
- **Gravel moves to the workbench,** because that's where the owner put it. If it stayed in your hands as well, free gravel while you walk about would beat hitting the rock every time. Rocks and boulders still give gravel when they're broken. Any gravel an old save has in someone's hands carries on.

## Overnight, joining, leaving and old saves

- **Benches don't work overnight any more.** Otherwise queueing 100 lots at bedtime would be the best way to do all of it. What's in your hands still gets finished. A bench with nowhere to put things used to go past 40 at night, which is why there's more ways to empty it now.
- **Stopping, walking off, or dropping out** loses nothing. Every stroke that's landed has been counted, the queue and what went in it stay in the bench, and anyone can pick it up. The one thing that starts a lot again is moving another in front of it, as now.
- **Joining midway:** the queue, how far it's got and who's at it are all in what a joiner's sent.
- **Old saves** open with the same queue and the same progress. It waits for somebody. The format doesn't change.

## The guide

Making the shack's planks is where people meet it, and it's 23 strokes. The step's words say to saw them, the help no longer says to go and gather while it works, and if they wander off the marker leads back to the bench with the work in it. If they never touch the saw, standing there for a minute and a half does it, so it can't get stuck.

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
- `Making` keeps the queue. `Benchwork` (`sim/benchwork.gd`), on the host, is the only thing that takes work off a bench's `left`, from strokes, staff and whoever's standing there. Lots are finished four times a second at most, in one go, so two people flat out don't flood anyone.
- `state.work[bench]` gets `pace` and `staff`, for show: everyone else's PC runs the bar down at `pace` between messages, and each small `bench` change puts `left` right again. The host drops `pace` within a second or so of the last stroke. Neither is saved, and neither is trusted from a save.
- "Has something to do" and "is going" become two questions, and everything that asked the old one is looked at again: the bars over benches, the sounds, the forge's glow, the guide and its marker.
- Who's working is `state.hands_on`, which already lets go of anyone who walks off, sits down, sleeps or leaves. Making something is a different piece number from sharpening, so neither passes for the other, and it carries a number that's new each time they take hold.
- `bench_work {id, go, strokes}` is how many strokes since they took hold, with that number. The count only goes up, so a message told twice counts once, and an old one counts for nothing. How many can land is counted for the person, so opening the strip again doesn't fill it up.
- Energy goes by their speed evened out over a second or so, so strokes that arrive in a bunch don't cost like a sprint. The strip slows with them when they're worn out, so no stroke is quietly thrown away.
- `BenchStrip` and `BenchBoard` in `view/panels/`.
- `Staff`: one function that both jobs use.

## What the critics found

Two fresh critics went over it on 26 December 2026, one on play, balance and scope and one on multiplayer, saves and the code. Both said the shape's right. What they found, checked against the code:

| Found | What was done |
|---|---|
| Flat out was the best way every time: a room cost 13 energy out of 100, and it only counts below 40 | It costs about twice as much flat out, so it's a sprint and steady is as good overall |
| Going easy took as many drags, so a sore wrist had no way out | Holding the button still works, slowly |
| Making one thing threw you out of the menu before you could queue the next | The menu stays, with a button to go and work at the bench |
| A full bench had no way to empty it from the strip | A Take button, and what won't fit goes to whoever's working |
| A Bench hand would stand idle most days, and Whatever's needed would never get past the garden | No new job. Whatever's needed does it before the garden, and Stockers when there's nothing to carry |
| Staff left when you arrived, which could make it slower | They share the bench |
| Charcoal stopped while you sharpened at the anvil next to it | Being there counts whatever you're doing |
| The time left was taken off twice, once by strokes and once by the pace | Only the host's count moves it. The pace is for show |
| The pace would've been saved, and a bench opened from a save would saw by itself | Never saved or trusted |
| The bar over a bench would've crashed with a queue and nobody there | "Has work" and "is going" are two questions now |
| Sharpening and making couldn't be told apart, nor two people at one bench | A piece number of its own, and a list of who's there |
| A rough tool in your bag stopped you getting to what's queued on an anvil | Queued work comes first unless the tool's in your hand |
| The count of strokes could land twice, or not at all, after letting go and taking hold | Each hold has its own number |
| Strokes arriving late in a bunch cost as much as a sprint | Speed's evened out first |
| Someone could hold a place for two minutes from the kitchen | Ten seconds |
| Two people flat out would've sent 16 messages a second | Lots are finished in batches |
| A friend could pack up the bench under you | Refused |

Not taken: nobody's lot keeps its progress when another's moved in front (it's at most a few seconds, and it's how it works now). The bellows stay, though one critic would cut them first, because hammering a charcoal pit makes no sense. Holding the button was suggested at today's full speed; it's three quarters, so moving your hand is always worth it.

## What the reviewers of the build found

Two fresh reviewers went over it once it was built, one on the code and one on how it plays.

| Found | What was done |
|---|---|
| On a fast monitor, slow sawing was taken for holding the button still, and the saw stopped following the mouse | How far the mouse has gone is measured from where it last stopped, whatever the frame rate |
| A friend could still move a bench out from under you with build mode's Move | Refused, as picking it up is |
| A finished bench with goods still on it sent a message four times a second | Nothing's carried over once the queue's empty |
| Strokes that arrive in a bunch still cost more than a sprint | They're spread over as long as they'd have taken |
| Holding the button, your character stopped and started | They keep swinging |
| A long queue would keep a Whatever's needed hand off the garden all day | They take turns |
| Staff could work a bench through a wall | Not any more |
| The guide's line went away as soon as anyone stood nearby, and other steps said to make planks already queued | It stays till somebody's really working, and those steps send you to the bench |
| "+2" over and over hid whoever was working | They add up into one, and your own strip shows yours |
| Holding the button was hard to read about, and the line went when a friend joined | Reworded, and always there |

A third reviewer checked the fixes and found three small leftovers, all fixed: a bench could count as worked long after everyone stopped, the shack's steps still said to make planks already queued, and a friend's screen could show a lot finishing twice.

Not done: there are no new automated tests, as the owner asks for those when they want them. Staff don't learn anything from bench work yet, because none of their four skills is about making things.
