# Making food by hand at the prep table

**Status:** talked through with the owner on 18 December 2026, not yet approved by them. They chose the parts marked *(owner)*. Before going to sleep
they said: "just go with what you think, I'll tweak anything I want to change later", and asked for a demo by morning. Parts
marked *(my call)* are mine, for the owner to change. Reviewers' findings are in the last section.

## Why

The owner: "When it comes to prepping meals, would it be possible to have a bit of an interactive minigame of actually
prepping the food? Kinda like Schedule I, instead of just loading bars, you actually prep the food, bag them up, etc."

Today a player at the prep table picks a dish and watches an 8-second bar while their character stands still. Making food
should feel like work you do with your hands, and friends should see you doing it.

## What the owner decided

- **Doing it well makes it quicker.** Doing it by hand beats the old bar. *(owner)*
- **Players always make food by hand.** The bar is only for staff. *(owner)*
- **The minigame really makes the food (18 December, after playing the first version):** click each food to cut it into
  pieces, drag the pieces into a bowl to put the meal together, then move the finished bowl to the side and stack them in a
  pile. *(owner)*
- **Staff are slowed down** so doing it by hand stays quicker. *(owner)*
- **It sits in a strip along the bottom of the screen**, so the world, the queue and the road stay in view. *(owner)*
- **One person at a table**, as now. A busy kitchen builds a second table. *(owner, agreeing to my suggestion)*

## Goals

- Making a lot feels like making food: chop each food, build each serving, stack them up.
- It stays quicker than staff. When you're practised, a lot takes about 25 to 35 seconds, against the staff's 45.
- It's still fun, or at least never a drag, on day 100.
- Friends can see who's making what.

## Not doing

- How well you do it doesn't change the food. The same lot makes the same plates every time. ("Your hands shape the dish",
  where cuts change how it tastes, is left for later, when the plan's tastes arrive.)
- Two people at one table.
- Grades, stars, scores or a countdown.
- Any change to fridges, plates, serving, prices or recipes. Staff change only in how long their bar is.

## Anti-goals: what would make it a failure even if it works

- A friend dreads making food, or hands it all to staff to get out of it.
- A slip loses food or money, so it feels like a test.
- It's longer than the staff's bar, so "faster by hand" isn't true for someone who knows it.
- It hides the counter, so whoever's making food misses the bell.

## The approaches we considered

**What doing it well should change:**
1. Just the feel: the same plates either way. It's cheap, but it could feel like a slower bar after a few weeks.
2. **Faster by hand** *(chosen)*: the steps beat the bar, and staff keep the bar. It's simple to balance and leaves room for
   tastes later.
3. Your hands shape the dish: cuts and dressing change the taste words. It's the deepest option and the biggest, and the
   tastes it needs don't exist yet.

**Where it sits on screen:**
1. A close-up of the table in the middle of the screen. It's the easiest to see, but it covers the world.
2. **A strip along the bottom** *(chosen)*: the world stays in view, and the steps stay simple.
3. On the table in the world, with no screen. At this zoom a tomato is a few pixels, so it can only be timed prompts.

## How it plays

### Opening the strip
- Clicking the prep table (or pressing F at it) opens the **prep strip** along the bottom of the screen, just above the hotbar,
  covering the "what I can do" line while it's open. It replaces today's prep panel. *(my call)*
- The strip's left end lists the four dishes, with what each takes and how many plates it makes, like today. The ones you
  have everything for are bright, and the rest are faint. *(my call; the counts are worked out once when the strip opens and
  again after each lot, not on every change)*
- Pick one and the board fills with that dish's ingredients straight away, while your PC asks the host to start. The host
  checks what it checks today: that you can reach the table, have the ingredients in your hands, bag or storage it can use,
  room in a fridge, and that nobody else is at the table. If it says no, the board empties and the reason shows, as now.
- Picking a dish is what makes staff at that table step aside, as now. Just opening the strip doesn't. *(my call)*
- While a lot's under way, the dish list is greyed out and a **Stop** button ends the lot. Esc, Done, walking away and closing
  the strip all stop the lot and free the table. *(my call)*
- The rest of the screen still works: clicks above the strip reach the world, and hotbar keys still work. Walking away from
  the table stops the lot and closes the strip, as panels do now.

### The three steps
*(Reworked on 18 December 2026 after the owner played the first version: "it feels way too simple … i can basically do
everything by just clicking or holding in the same spot". The owner set the three steps below.)*

Every dish has the same three steps, shown as **1 Chop · 2 Put together · 3 Stack** along the top of the strip. The step
you're on is lit. The board has three places, left to right: the **food** to chop, the **bowl** (or plate, wrap or cup) you
build in, and the **pile** of finished ones. *(owner: the three steps; my call: the layout)*

```
 food on the board           bowl           pile
 [lettuce] [tomato] [radish]   ( )            ▭▭
  3 clicks on each one       drag pieces in   drag it over
```

**1. Chop.** Each kind of food in the dish sits whole on the board. **Click on each one** three times and it falls into a
little pile of pieces. A click has to land on the food, but each food is a big target, so it's quick on a trackpad. Bread
cuts into slices. The flat wraps for the wrap aren't cut: they're what you build on. *(owner: click each food; my call: 3
cuts each, big targets)*

**2. Put together.** One empty bowl, plate, wrap or cup sits in the middle. **Drag a piece from a pile into it**, and it
shows in the bowl as it goes in. Each serving takes one piece of each kind, so the meal builds up in front of you:

| Dish | What goes in | Finishing it | Packed as |
|---|---|---|---|
| Garden salad | lettuce, tomato, radish, any order, into a bowl | the lid goes on when the last piece is in | a lidded bowl |
| Salad sandwich | bread, then lettuce and tomato in either order, then bread on top, stacked on a plate | wrapped in paper when the top slice is on | paper-wrapped |
| Pumpkin and tomato wrap | pumpkin and tomato onto a flat wrap | **drag across the wrap** to roll it | a paper bag |
| Fruit cup | strawberry and pineapple, into a cup | the lid goes on | a lidded cup |

A piece dropped anywhere but the bowl, or one the bowl doesn't take yet (a second tomato in a salad, the top slice before
the filling), slides back to its pile. That costs a moment, never food. **What the bowl still takes shows faintly above it**,
so nobody has to guess the order. A drag works, and so does **a single click on a pile, which sends a piece straight into
the bowl**. A click on a piece the bowl can't take yet leaves it on its pile, which gives a little shake, and the words
under the board say what goes in next. Clicks on a filled wrap roll it, three to a wrap. If the window loses the mouse
mid-drag, the piece goes back. *(owner, 18 December: "can you make it so you can just click the ingredient or thing to do
to move it to where it needs to go?" This replaced the first click-to-pick-up, click-to-put-down way for trackpads, since
one click now does the whole move.)* Chopping makes just what's needed, so nothing is
left over. *(my call, after the reviewers)*

**Each pile shows one piece for every piece left** (8 slices for a sandwich lot, 4 of everything else), going down as they
go into the bowl and back up when one slides back. *(owner, 18 December)*

**3. Stack.** When a serving is finished, **drag it to the pile** at the right, **or click it**. It lands on top with a small sticker with your
name on it, and a fresh empty bowl appears in the middle. Steps 2 and 3 repeat until the lot's 5 to 8 servings are on the
pile. **A lot is built in at most 4 servings**, each a bowl's worth, so a fruit cup lot (8 cups) is 4 cups to build, not 8.
Then, once the host has put the plates in the real fridge, **each serving flies off the pile into the fridge beside the
board** one after another, the fridge bumps as each lands, and "+5" shows on its door for a moment. *(owner, 18 December:
"it doesn't look like it's putting into the fridge")* "+6" floats up from the table as it does
today. *(owner: stack them into a pile; my call: the sticker carries over from the first version)*

- **Practised, a lot takes about 15 to 25 seconds:** 6 to 9 cuts, then 3 to 5 drags for each of 4 servings. A first try
  takes longer, maybe a minute, and that's fine. *(my call, after the reviewers: building all 8 fruit cups one by one made a
  dozen lots a day about 300 drags for the cook)*
- A line of words under the board says what to do on each step, such as "Click each one to chop it". *(my call)*
- **Keep going:** when a lot is stacked, the same dish starts again by itself if there's enough for another. Stop goes back
  to the list, and Done or walking away ends it. If there isn't enough for another, it quietly goes back to the list.
- **Doing it well feels good, but isn't scored.** No grades, stars or timers.

### Slips never cost food
- Nothing is taken from storage until the last plate is packed, the same as today, when the bar's end takes it. *(my call)*
- If something runs out partway through, such as a friend taking the tomatoes or filling the fridge, you find out when you
  finish packing, with the same messages as today. You lose the time you spent, never the food. *(my call: checking
  mid-run isn't worth the extra work)*
- A lot not finished within **two minutes** of starting ends by itself, so nobody can hold a table, and the staff who
  work it, for the whole day by wandering off with the strip open. A first, slow sandwich lot fits well inside it.
  *(my call, after the reviewers; it was one minute when a lot took 5 seconds)*

### What friends see
- **Your character works at the table** while you're making food: their arms move as if chopping, with a soft knock of the
  knife now and then. Today they stand still. *(my call: one working movement for all three steps, sent the way other work
  movements are sent today)*
- **Staff stay as they are for now.** Giving staff the same movement needs extra details sent to every PC, so it waits for a
  later step. *(my call, after the reviewers)*
- The sounds of your own board (chops, rustles, paper, lids) only play for you. Friends nearby hear the knife knocks from
  your character, as with any other work.

### Staff
- Staff work the table as now, waiting out a bar, making what's on the menu and running low. *(owner)*
- **Staff are slowed down so your hands stay quicker:** their bar goes from 12 seconds to **45 seconds** a lot. *(owner, 18
  December: "slow the staff down"; my call: 45 seconds, a little slower than a practised player)*
- **Staff start a lot sooner:** when the fridge has less than a whole lot of a dish, not half a lot, so a 45-second lot is
  ready before the last plates go in a busy hour. *(my call, after the balance reviewer)*
- A player still comes first: if you pick a dish at a table where staff are working, they stop and step aside, as now.
- When it keeps going, the next lot starts in the same message that finishes the last one, so staff don't walk back in between
  lots and get bumped again. *(my call, after the reviewers)*

## Playing together

- **The host keeps the world, as for everything else.** It records that you've started a lot at a table and checks your
  finish. The board itself runs on your own PC, because the host doesn't need to know where each slice went.
- **Finishing a lot** sends one message to the host, naming the table and the dish, so a late message can't finish a
  different lot. The host checks you're still at the table, and that the ingredients and fridge room are still there.
- **Never refused for being quick.** Each lot takes at least **6 seconds** on the host. That's faster than anyone really
  plays (the shortest lot is about 30 actions), so it only stops a broken or altered game from filling fridges instantly. If
  a finish arrives sooner, the host holds it and finishes the lot the moment 6 seconds are up. Lag only ever makes the host's count longer. *(my call, after the
  reviewers)*
- **Four to ten friends:** one person per table, as now. Whoever wants to make food takes a table, and a big crew builds a
  second one. The strip is yours alone, so nobody else's screen changes.
- **Joining midway:** a friend who joins sees whoever's at a table working at it, as they see everything else.
- **Leaving midway:** if you drop out mid-lot, the run stops, the table is free, and nothing is used.
- **Old saves:** nothing new is kept between sessions. A half-made lot is already dropped when a game is opened, and nothing
  was taken for it, so old saves need nothing.

## Does it get old over a 100-day save?

- A game hour is a real minute. Solo, at most about 25 hungry drivers come in a day, each wanting one plate. That's about four
  lots, or about two minutes of making food a day. With six on, about three times as many come, so it's about 75 plates, 12
  lots and four minutes of making food, shared between whoever's cooking. With ten, it's about 18 lots.
- **Staff at 45 seconds keep up, mostly.** A table with staff makes about 8 plates a game hour. A meal hour wants 3 solo, 9
  with six and about 14 with ten (the balance reviewer's sums from the code). Solo is easy; with six, what's in the fridge
  covers the gap; **with ten, one table can't keep up and a second table is needed.** Staff at the table were never the
  money-maker (counter staff earn more), and that doesn't change. If it hurts, the first number to change is the staff bar,
  not the player's steps.
- **It's a real job now.** A friend who wants to be the cook gets a dozen half-minute goes a day. That's closer to Schedule I's
  bagging, which the owner pointed to, but still short, because the cook also carries, serves and grows.
- What keeps it fresh: the four dishes build differently, a lot is short, there's no failing, and the sounds land well.
- Whoever doesn't want to make food doesn't have to: anyone can hire staff for the table, and the bar is theirs.
- If testing shows it dragging, the first fixes are fewer servings to build by hand in each lot, or two cuts instead of three,
  not more steps.

## Not in this step
Tastes that depend on your cuts, two at a table, new dishes, hot food, the hotbox, and keyboard-only play.

## For the builder

- **Host (sim):** `Kitchen.prep` starts a player's lot with no timer: `{id, dish, by_hand: true, took: 0.0}`. `Kitchen.step`
  adds to `took` for by-hand lots and counts down the others (staff) as now. A by-hand lot whose `took` passes
  `Dishes.HAND_LONGEST` (120 s) stops quietly. A new request, `prep_done {id, dish, again}`, must match the job's table and
  dish. Once `took >= Dishes.HAND_SECONDS` (6), it finishes through the existing `_finish`, called unchanged so the storage
  session's change to it merges cleanly. Before then, it's marked `done: true` and `step` finishes it at 6. The staff bar is `Dishes.PREP_SECONDS * Dishes.STAFF_SLOWER`, now 30 × 1.5 = 45 s. With `again`,
  the host starts the same dish again straight after finishing, if it can. `Kitchen.prep` returns quietly for a player
  already making that dish at that table. Half-made lots are already cleared when a game opens (`state.prepping = {}` in
  `Homestead`).
- **View:** a new strip panel replaces `view/panels/prep_panel.gd`, placed along the bottom above the hotbar in its own branch
  of `Main._place_panel`, not in the middle like other panels. Main calls `refresh()` on every change, so it must never
  rebuild the board. Closing the strip sends `stop_prep`. The board's rules (steps, cuts, gestures, packing) go in a plain
  class with no drawing, so a test can drive all four dishes with fake clicks. The board, produce, plates and packing are
  drawn as chunky pixel pictures, in the same text-picture way as `IconPictures`. The existing 11-by-11 produce icons can stand
  in for whole produce. All words are pixel letters.
- **Character:** players only, through the work movement each PC already sends for itself (`place.work`), as a new chopping
  swing in `Moves`, with knife knocks from the existing `chop` sounds played quieter, or a softer new set.
- **Sounds:** start from what exists (`chop`, `put_leafy`, `cloth`, `press`, `tick`, `stacked`, `finished`). New ones are
  optional.
- **Tests:** existing kitchen tests that wait out a player's 8 seconds change to finishing by hand. New host tests cover:
  - a player's lot needs `prep_done`;
  - an early finish is held until 6 seconds;
  - a mismatched finish is refused;
  - a lot left alone for a minute ends;
  - walking away mid-lot loses nothing;
  - `again` starts the next lot;
  - staff are still timed, and a player bumps them.
  
  A board test drives all four dishes through every step with fake clicks, holds and drags.
- **Stay clear of** the phone and storage code, which another session is changing. Expect small merge conflicts in
  `Kitchen._finish` and `Main._place_panel`, and keep changes there small.

## What the reviewers found

Three fresh reviewers read the first draft: one on scope, multiplayer and the code, one on fun, chores and balance, and one on
closeness to other games.

| Found | Changed |
|---|---|
| A by-hand lot never ends, so a friend who wanders off with the strip open keeps the table's staff idle all day | A lot left for a minute ends by itself |
| Between lots, staff walked back in and were bumped every time | Keep going starts the next lot in the same message that finishes the last |
| The 2.5-second floor could refuse a fast player, which reads as "I did it and nothing happened" | Never refused: an early finish is held until 2.5 seconds |
| "Someone taking the ingredients stops the run" isn't how the code works | Reworded: you find out at the end, and lose only time |
| Staff working movement needs new details sent to every PC | Staff stay as they are for now; players only |
| Main refreshes panels on every change, which would wipe the board | Noted for the builder |
| The crew numbers were wrong: six bring three times the drivers, not twice | Corrected, with ten too |
| Being quicker changes no money, staff value or winning strategy, because the bar never held anything up | Said plainly: it's about feel |
| Chop needed aiming at small marks, which would be slow and fiddly on the 300th go, and fruit cup had ten cuts | Click anywhere for the next cut, four cuts for every dish |
| Shaking the mouse to toss strains wrists and depends on mouse speed | Hold to toss |
| Stack's "wrong layer" only existed to make you fail | Each click drops the next layer |
| Slides between steps could push a lot past 5 seconds | A quarter-second at most, and clicks during them count |
| Cooking Mama is the closest game, with its dotted cut guides | Pencil ticks on our own board, no grades, no timer, no failing |
| Names on the receipt could start here | A small sticker with your name on each packed plate |

**After the owner played it (18 December).** The owner set new steps: chop each food, build each serving, stack the pile,
with staff slowed down. Two fresh reviewers read the rework, one on balance and one on fun, holes and closeness.

| Found | Changed |
|---|---|
| Building all 5 to 8 servings one by one is about 300 drags a day for a cook with six friends | At most 4 servings to build a lot |
| Click, hold and move is hard on a trackpad | A click picks a piece up and the next puts it down |
| Newcomers can't see why a piece slides back | What the bowl still takes shows faintly above it |
| A drag outside the window could leave a piece stuck | It goes back when the window loses the mouse |
| At 45 s, a dish's lot started at half a lot left runs out before it's made in a busy hour | Staff start at less than a whole lot |
| Three minutes lets an idle player hold a table through a meal rush | Two minutes |
| Tests that wait out the old times | They use the constants |
| Ten players outrun one staffed table | Said plainly: a big crew needs a second table |
| (Code review) Dragging a piece back onto its pile, or clicking its pile again, left it stuck to the mouse | It goes back |
| (Code review) Carrying by click, then moving onto the world, froze the piece at the board's edge | It goes back when the mouse leaves the board |
| (Code review) A click's wobble was measured in fractions of the board, so 4 px up and down counted as a drag | Measured the same up and down as across |
| (Code review) Rolling a wrap needed a drag | Three clicks roll it too |
| (Owner, after playing) Every piece and serving had to be dragged, or picked up and put down with two clicks | One click sends it where it goes |
| (Code review) The pile flew into the fridge with "+5" even when the host turned the lot away | It flies only when the host says it made it, with the host's count |

**Not changed:** the fun reviewer suggested letting you drag from what's chopped before everything is; with only 6 to 9 cuts,
I kept chopping first. It suggested cutting the roll and the four kinds of packing; the roll is what makes the wrap its own,
and the pictures were already drawn. Esc during a drag still ends the lot, not just the drag, and changing the hotbar mid-lot
can still make the lot fail at the end, as before. Ending a lot a minute after the last serving instead of two minutes after
the start needs a new message, so it waits.

**Games it resembles, after the rework:** Schedule I's packaging (filling containers by dragging, then setting them aside) is
now the closest, which is what the owner asked for. Ours is a flat strip under the world, with food. The sandwich is close to
the Papa's games' build station, so there's no ticket of the order and no score. Cooking Mama is still close for chopping.
What's ours: no grades or failing, nothing taken till the end, your name on the pile, friends hearing your knife, and staff
keeping the bar.

**Games it resembles:** Cooking Mama (separate gestures for each step of a recipe), the Papa's games (stacking in an order on
a ticket), Schedule I (filling containers by hand), and Good Pizza, Great Pizza and Unpacking (satisfying drags and sounds).
Overcooked and PlateUp! hold to chop while a bar fills, which is what this replaces, so it moves us away from PlateUp!, the
game the plan names as closest. What's ours: no grades or failing, the strip keeps the road and the bell in view, friends see
and hear you at the knife, staff keep the bar, and your name goes on what you pack.

**Not changed:** the scope reviewer thought the strip is two to three days of work and suggested only the garden salad in full
for the demo, with simpler steps for the rest. The reviewers' simplifications make every step one click, hold or drag, so I've
kept all four dishes and will cut back if it runs long. The balance reviewer noted that the reward for doing it well is small.
The owner chose "faster by hand", and the design now says that's about feel. Whether doing it well should show more is the
owner's call.
