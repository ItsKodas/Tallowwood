# Cut quality at the prep table: a first taste of trade levels

*Since 26 December 2026 the trial's over: the rated cuts are in the game for everyone, and its make-believe level bar became the real
Cook level ([plan](../plans/2026-12-26-cooks-learn.md)).*

**Status:** approved by the owner on 18 December 2026 ("Approve and build"), after a builder check and three critics, whose
fixes are in, and the owner answered the four questions the reviews raised. Their choices are
marked *(owner)*; the rest are mine, marked *(my call)*, for them to change. It builds on the hands-on prep design,
`2026-12-18-hands-on-prep-design.md`, and changes only its first step, Chop.

## Why

The owner: "in the future I have plans to add actual levels to each trade that will level up when you do work in them and
stuff. How about on this prep table, you have to try and cut each food into the perfect slices, when you make each cut, get
like a little (poor, good, perfect!) sorta thing and get XP from it, but for now it can be fake xp just for the concept?"

The game plan already has trade levels in its direction (Part 2, "The trades"): you become your trade by doing it, you
never lose a skill, only one trade can be at the top level at a time, and the top level comes after the first year. How
levels really work isn't designed yet. This is a trial: something the owner can play to feel what doing a trade well and
levelling up might be like, before the real thing is designed.

**This trial is not a proposal for how real levels should be earned.** Here, better aim earns more XP. Real levels follow
"you become your trade by doing it", and a friend on a trackpad doing the same work mustn't fall far behind. That's for the
real levels design to weigh. *(from the fun critic)*

## What the owner decided

- **Each cut is rated on three steps**, with a little pop-up. *(owner, who first said "poor, good, perfect!"; the words were
  then changed, below)*
- **A cut is rated by how close it lands to a mark** on the food, not by timing. *(owner, choosing "Aim at the mark" over a
  bobbing knife)*
- **It gives XP that's only for show**, kept nowhere. *(owner: "for now it can be fake xp just for the concept")*
- **A small level bar** shows the XP filling up and a fake level going up. *(owner, choosing it over pop-ups alone)*
- **It's built inside the prep strip**, as a trial that's easy to take out, not as the start of a shared levels system.
  *(owner, choosing it over a shared XP keeper or real saved XP)*

This overrides one line of the hands-on prep design, whose "Not doing" listed "Grades, stars, scores or a countdown". The
owner's new idea brings in grades for cuts. There's still no countdown and no overall score for a lot.

## The owner's answers to the reviewers' questions

1. **Each whole food is drawn twice as big** while it waits to be chopped, so the marks are about 18 to 33 screen pixels
   apart at 1080p. It still falls into the same small pieces, and the three foods still fit side by side. *(owner)* Each
   food picture is 11 pixels across (13 with its dark edge), and a radish is about 6 of those, so at the old size three
   marks were only 9 to 16 screen pixels apart.
2. **Only the owner gets it for now.** *(owner)* It's on when the game runs from the project folder, as the owner runs it,
   and off in exported builds, so the Steam build and the release zip don't have it, and nothing goes in the changelog.
   *(my call, for how)*
3. **The words are "Spot on", "Near enough" and "Bit off"**, in the game's plainer voice, rather than "Perfect!", "Good"
   and "Poor". *(owner, taking the closeness critic's suggestion)*
4. **The bar says "Cook".** *(owner)* The game plan's trades table gives "preps fresh plates" to the Grower; a trial label
   sets no rule for the real levels.

## Goals

- Chopping has something to get good at: a practised hand gets mostly the top rating, and it feels good when it does.
- The owner feels a level go up in their first lot.
- A lot is no slower than now for a practised hand.
- It's obviously a trial: easy to change, easy to take out.

## Not doing

- A poor cut doesn't change anything else: the lot makes the same plates, at the same price, in the same time. *(my call)*
- No XP or level is saved, sent to the host, or seen by friends. *(owner: fake XP)*
- Staff get no ratings and no XP. They still use their 45-second bar. *(my call)*
- No XP for the other steps (putting together, stacking) or for other trades.
- No overall grade for a lot, no stars, no countdown.
- No new sounds in this first version. *(my call, from the scope critic: the pop-up and the bar carry it, and a level-up
  chime is easily confused with the customer bell)*
- No real level rules: what levels unlock, how fast they come, the top level, ten friends at different levels. Those come
  with the real trade levels, and their own design and review.

## Anti-goals

- Chopping becomes slow and fiddly: you squint at tiny marks on the 300th lot. (The first prep reviewers took "aiming at
  small marks" out for exactly this.)
- A poor cut feels like a telling-off, so a friend dreads the prep table.
- The pop-ups or the bar cover the board, or hold up the next cut.
- It looks like the real levels system, so friends expect their XP to be kept.

## The approaches we considered

**What makes a cut good:**
1. **Aim at the mark** *(chosen)*: a faint pencil mark shows where each slice goes, and the closer your click, the better
   the cut. Uneven slices really look uneven, and you never wait for anything.
2. Timing: the knife bobs up and down and you click as it lines up. More of a rhythm, but you wait on the knife for every
   cut, which slows down a practised lot.

**Where the XP goes:**
1. Pop-ups only.
2. **Pop-ups and a level bar** *(chosen)*: a fake level that goes up, so the owner can feel a level-up.

**How it's built:**
1. **All inside the prep strip** *(chosen)*: the rules judge each cut, the board draws it, and one small trial file keeps
   the XP and draws the bar. Clearly a trial, and easy to take out.
2. A small shared "trade XP" keeper that other trades' minigames could use. It starts to look like the real levels system
   before that's been designed.
3. Real XP in the save and on the host. That needs every hard question about levels answered first.

## How it works

### The marks

Each whole food is drawn **twice as big** as now while it waits to be chopped, and shows **three short pencil ticks**, at its top and bottom edges, like a carpenter marking timber, rather than
a line across it. They're spaced evenly across the **part of the picture you can see**, not the whole square it sits in, so
a radish gets its marks on the radish. Each tick sits on a whole pixel column. *(my call, from the closeness critic and the
builder check)*

The ticks stay after a cut, so you can see how far off you landed.

### A cut

A click on a food still cuts it, anywhere on its slot, and a cut is never refused. What's new:

- The cut lands **where you clicked across the food**, snapped to a whole pixel column and kept on the food: a click past
  its edge cuts at the edge. The knife can reach the whole food, with its blade at the mouse. *(my call, from the critics)*
- It's rated against **the nearest mark not yet cut**, so you can halve a food first and still do well. *(my call, from the
  fun critic)*
- How far off it is counts in shares of the gap between two marks: *(my call, to tune by playing)*

| Rating | How far from the mark | XP |
|---|---|---|
| **Spot on** | within a quarter of the gap between marks | 10 |
| **Near enough** | within half the gap | 7 |
| **Bit off** | further off (past the outer marks, or off the food) | 4 |

Most clicks near the food score Near enough or better, so Spot on is something to get good at without Bit off being common.
Bit off still gives a fair share of XP, so it never reads as nothing. *(my call, from the fun
critic: 10, 5 and 1 made a poor cut feel like near zero)*

The gap is drawn where the cut really landed, so an off cut leaves a slice that's visibly too thin or too fat. Once a food
has its three cuts it falls into its pile of pieces as now, the same number of pieces whatever the cuts were.

The rules keep the number of cuts as now, and where each cut landed separately. *(my call: tests and the drawing rely on
the count)*

### The pop-up

Each cut shows its rating in pixel letters above the food. "Spot on" in warm yellow, "Near enough" in white, "Bit off" in a soft grey, with
no "+XP" numbers: "+5" and "+6" already mean plates in the strip. *(my call, from the closeness critic)* The next cut on the
same food replaces it, so three quick cuts don't pile up. It floats up and fades over about half a second, drawn over the
board so it's never cut off at the board's edge, and never blocks a click.

### The level bar

A slim pencil-on-paper bar in the strip shows the trade name, the level and how full it is, such as "Cook 2" with the bar a
third full, and a small "trial" mark. It goes somewhere the strip already has room, so the strip doesn't get taller.
*(my call: the builder measures; the right-hand column or the title row)*

- The fake levels start at **1**. Level 2 takes **50 XP**, and each level after takes **25 more** than the last (50, 75,
  100 and so on). *(my call, from the fun critic: a first level-up in the first lot)*
- A lot gives about 40 to 90 XP (6 to 9 cuts), so the first level-up comes in the first lot. A two-hour solo session of
  about 20 lots reaches roughly level 9.
- On a level-up, the bar shows "Cook 3" with a short plain line, "Getting the hang of it", for about a second. *(my call,
  from the closeness critic)*
- The XP is kept in this copy of the game until it closes. It outlives the strip, which is rebuilt each time it opens, but
  leaving to the menu or joining another game doesn't reset it. It's never saved, never sent to the host, and friends never
  see it. *(owner: fake XP)*

## Multiplayer, saves and staff

- Everything here happens on the player's own screen. Nothing new is sent to the host or saved, so it works the same for
  one player or ten, a client or the host, someone who joined midway, and old saves. The six-second floor on a lot is
  untouched.
- Friends still see the character chopping and hear the knife, as now. They don't see ratings or levels.
- Staff don't chop on the board, so they get no ratings and no XP.
- Click-to-send doesn't touch chopping, so it's unchanged.

## Left to the builder

- Exact pixel spots for the ticks, the pop-ups and the bar, as long as nothing covers the board's working area and the strip
  stays 190 high.
- How the rules learn each food's drawn width and visible part: the board tells them, the way it already tells them the
  board's shape.
- Rating words added to what each cut says (beside "cut"), so a sound can be added later without touching the rules.
- The demo's click-only run aims at the marks, so it doesn't score low on purpose.
- Tests: each rating by distance, the nearest-uncut-mark rule, cuts landing where clicked and kept on the food, XP and level
  sums, a level-up, XP surviving the strip being closed and opened (with a reset between tests), and nothing new reaching
  the host.

## What the reviewers found

A builder check and three critics (fun and balance, multiplayer and scope, closeness to other games) read the first draft.
I checked their claims against the code before acting.

| Found | Fix |
|---|---|
| The XP would reset every visit: the strip is freed when it closes | Kept in one small trial file that outlives the strip |
| The food is 13 pixels wide, not 18, so the zones were far tighter than "a fingertip" | Zones measured in shares of the gap between marks, and the owner chose foods drawn twice as big |
| Marks on a 13-pixel picture fall between pixels, and on a radish the outer ones miss the radish | Ticks on whole columns, across the visible part |
| A cut off the food would draw its gap on bare wood | A cut past the edge cuts at the edge |
| The knife can't reach the outer marks | It reaches the whole food, blade at the mouse |
| Strict left-to-right order marks a natural "halve it first" cut as poor | Rated against the nearest uncut mark |
| An all-Perfect lot gave 60 to 90 XP, so no level-up in the first lot | Level 2 at 50 XP |
| 10, 5 and 1 XP made a poor cut feel like nothing | 10, 7 and 4 |
| Three quick pop-ups stack over the next food | One per food, replaced by the next cut |
| Pop-ups rising from the board get clipped at its edge | Drawn over the board |
| A bar under the dish list would make the 190-high strip taller | Placed where there's room |
| "+10 XP" floating up is RuneScape's XP drops, and clashes with "+5" plates | No numbers in the pop-up |
| "Cook 3!" with a chime is RuneScape's level-up | A plain line, no chime, no "!" |
| A line across the food is Cooking Mama's dotted guide | Carpenter's ticks at the edges, kept after the cut |
| "Poor / Good / Perfect!" is the rhythm-game judgement line | The owner chose "Spot on / Near enough / Bit off" |
| The trades table gives prep to the Grower, not the Cook | The owner kept "Cook" |
| It isn't clear whether friends and Steam players get it | The owner only, for now: off in exported builds |
| Aiming may slow a practised lot | Bigger zones, the nearest-mark rule and foods twice as big |
| The trial teaches that levels reward aim | Said plainly above that it isn't a proposal for real levels |

What the reviewers said is worth protecting: a poor cut costs nothing and makes no bad sound; the cut lands where you click,
so the slices really are uneven; there's no grade for a lot, no medals and no timer; nothing reaches the host or the save;
staff are left alone; aiming beats timing; and it's all in the strip, easy to take out.

### Building it

Seen in the demo while building: marks rounded to columns came out unevenly spaced, so a sloppy middle cut could claim the
last mark and a later cut right on its tick read Bit off. Marks are now evenly apart, and a Bit off cut uses up no mark.

A fresh reviewer then checked the build:

| Found | Fix |
|---|---|
| (Important) A Near enough cut uses up a tick that still looks untouched, so a click right on it reads Bit off | A used-up tick fades |
| The level-up line ran past the bar into the fridge column | The bar is wider |
| Big foods weren't whole screen pixels, and could poke over the board's top on a short board | Whole screen pixels, capped to fit the slot and under the top |
| The trial would be on in a debug export | Off in any exported build, tested |
| Nothing tested that the board does nothing extra with the trial off | Tested |
| Test settings could leak from one test to the next | Reset at the start of each |
| The note on taking it out was incomplete | It lists everything |

The full suite passed, 1734 tests.

## After the first try (18 Dec)

The owner tried it and asked for three things: clicks should move things with "a cute satisfying animation", it should be
more obvious where the knife cuts ("maybe the mouse can be the knife? and a clear line on the blade"), and the rolled wrap
showed above the flat one. The owner chose "Slide across above" for the knife.

- **Rolled wrap:** only once rolling starts, on the flat wrap's top edge, never above it. (A plain bug, fixed.)
- **Clicks glide:** what a click sends hops in a quick arc to where it goes and lands with a squash and a bounce: a piece
  into the bowl, the finished one onto the pile. Where it lands shows it only once it's there: the bowl gets its lid and the
  pile grows on landing. The drop, lid, stack and finished sounds play on landing. The last serving lands before the lot is
  sent off to the fridge; closing the strip or Stop mid-hop lands it at once, so nothing is lost. Clicks on a wrap roll it
  smoothly. Drags don't glide: the thing is already where it was let go. This is in the real game, not only the trial.
- **Knife as the pointer** (cook trial only, chop step): over a food the mouse arrow hides and the knife slides across
  above it. A bright line on the blade's edge, carried down through the food as a dotted guide, is exactly where the cut
  lands. The cut snaps to the food's pixel columns, so the line, the gap the cut leaves and the rating agree: on a tick is
  Spot on, one column off Near enough, further Bit off. With the trial off, cuts land evenly whatever, so the knife and
  pointer stay as they were.

My calls: the hop's length (about a quarter of a second) and size, the bounce, the guide's look, and snapping cuts to
columns.

A fresh reviewer checked it. Fixed: the last serving's hop wasn't drawn; a change elsewhere in the game during the hop
could send the lot off early and cut the hop short; the arrow could stay hidden after the window lost focus (now the board
asks for a see-through cursor of its own instead of hiding the mouse for the whole window). Also fixed: picking up the
bowl lands what's going into it, and what's carried is drawn on the board. Left as is: when clicks roll a wrap, its
wrapping sound comes a moment before the bag shows. With the board no longer clipped, the raised knife's handle pokes a
little past the top of the strip.
