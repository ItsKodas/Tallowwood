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
- **Players always make food by hand.** The bar is only for staff, who keep their 12 seconds. *(owner)*
- **It sits in a strip along the bottom of the screen**, so the world, the queue and the road stay in view. *(owner)*
- **One person at a table**, as now. A busy kitchen builds a second table. *(owner, agreeing to my suggestion)*

## Goals

- Making a lot feels like making food: chop, put it together, pack it up.
- It stays short. When you're practised, a lot takes about 4 to 5 seconds, against the bar's 8.
- It's still fun, or at least never a drag, on day 100.
- Friends can see who's making what.

## Not doing

- How well you do it doesn't change the food. The same lot makes the same plates every time. ("Your hands shape the dish",
  where cuts change how it tastes, is left for later, when the plan's tastes arrive.)
- Two people at one table.
- Grades, stars, scores or a countdown.
- Any change to staff, fridges, plates, serving, prices or recipes.

## Anti-goals: what would make it a failure even if it works

- A friend dreads making food, or hands it all to staff to get out of it.
- A slip loses food or money, so it feels like a test.
- It's longer than the bar was, so "faster by hand" isn't true for someone who knows it.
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
Every dish has the same three steps, shown as **1 Chop · 2 Put together · 3 Pack** along the top of the strip. The step
you're on is lit. Each step is one click, one hold or one drag with the mouse, with no aiming at small things and no shaking,
so it stays easy on a trackpad or a sore wrist on the 300th go. *(my call, after the reviewers)*

**1. Chop.** The produce sits on the board with pencil ticks across it where the cuts go. **Click anywhere on the board** and
the knife comes down on the next tick. It's four cuts for every dish, whatever's in it. It's a rhythm, not aiming, so there
are no slips. The cut pieces slide to the side.

**2. Put together.** Each dish does this its own way, so the four feel different:

| Dish | Put together | Pack |
|---|---|---|
| Garden salad | **Toss:** hold the button down on the bowl and it tosses, about a second | Lids on the bowls |
| Salad sandwich | **Stack:** each click drops the next layer: bread, lettuce, tomato, bread. The order is on a docket clipped to the board | Wrap each in white paper |
| Pumpkin and tomato wrap | **Roll:** drag up the wrap from bottom to top | Into paper bags |
| Fruit cup | **Spoon:** drag along the row of cups to fill them | Lids on the cups |

Nothing in step 2 can go wrong, either. Letting go of the toss early or stopping a drag partway just leaves it where it got to,
and you carry on.

**3. Pack.** The lot's plates sit in a row, one for each plate the lot makes (5 to 8). **Drag across the row** to pack them:
each closes with a click or a crinkle as the pointer passes over it, and gets a small sticker with your name on it. When the
last one is packed, the row slides into the fridge at the right-hand end, and the plates go into the real fridge. "+6" floats
up from the table as it does today.

- **The next step listens straight away.** Pieces sliding aside take a quarter of a second at most, and a click during the
  slide already counts for the next step. *(my call, after the reviewers)*
- **Practised, a lot takes about 4 to 5 seconds:** about 1.2 for the chop, about 1 to put it together and about 1 to pack. A
  first try takes longer, maybe 10 seconds, and that's fine. *(my call)*
- A line of words under the board says what to do on each step, such as "Click to chop". It's always there, because it's
  short. *(my call)*
- **Keep going:** when a lot is packed, the same dish starts again by itself if there's enough for another, so three lots in
  a row is three runs of the board with no trips through the list. Stop goes back to the list, and Done or walking away ends
  it. If there isn't enough for another, it quietly goes back to the list. *(my call)*
- **Doing it well feels good, but isn't scored.** No grades, stars or timers. A clean, quick run just sounds and looks
  satisfying: each cut lands, each pack clicks shut. *(my call; the owner may want more here)*

### Slips never cost food
- Nothing is taken from storage until the last plate is packed, the same as today, when the bar's end takes it. *(my call)*
- If something runs out partway through, such as a friend taking the tomatoes or filling the fridge, you find out when you
  finish packing, with the same messages as today. You lose the time you spent, never the food. *(my call: checking
  mid-run isn't worth the extra work)*
- A lot left sitting for a minute without being finished ends by itself, so nobody can hold a table, and the staff who work
  it, for the whole day by wandering off with the strip open. *(my call, after the reviewers)*

### What friends see
- **Your character works at the table** while you're making food: their arms move as if chopping, with a soft knock of the
  knife now and then. Today they stand still. *(my call: one working movement for all three steps, sent the way other work
  movements are sent today)*
- **Staff stay as they are for now.** Giving staff the same movement needs extra details sent to every PC, so it waits for a
  later step. *(my call, after the reviewers)*
- The sounds of your own board (chops, rustles, paper, lids) only play for you. Friends nearby hear the knife knocks from
  your character, as with any other work.

### Staff
- Staff work the table exactly as now: a 12-second bar they wait out, making what's on the menu and running low. *(owner)*
- A player still comes first: if you pick a dish at a table where staff are working, they stop and step aside, as now.
- When it keeps going, the next lot starts in the same message that finishes the last one, so staff don't walk back in between
  lots and get bumped again. *(my call, after the reviewers)*

## Playing together

- **The host keeps the world, as for everything else.** It records that you've started a lot at a table and checks your
  finish. The board itself runs on your own PC, because the host doesn't need to know where each slice went.
- **Finishing a lot** sends one message to the host, naming the table and the dish, so a late message can't finish a
  different lot. The host checks you're still at the table, and that the ingredients and fridge room are still there.
- **Never refused for being quick.** Each lot takes at least **2.5 seconds** on the host. That's faster than anyone really
  plays, so it only stops a broken or altered game from filling fridges instantly. If a finish arrives sooner, the host holds
  it and finishes the lot the moment 2.5 seconds are up. Lag only ever makes the host's count longer. *(my call, after the
  reviewers)*
- **Four to ten friends:** one person per table, as now. Whoever wants to make food takes a table, and a big crew builds a
  second one. The strip is yours alone, so nobody else's screen changes.
- **Joining midway:** a friend who joins sees whoever's at a table working at it, as they see everything else.
- **Leaving midway:** if you drop out mid-lot, the run stops, the table is free, and nothing is used.
- **Old saves:** nothing new is kept between sessions. A half-made lot is already dropped when a game is opened, and nothing
  was taken for it, so old saves need nothing.

## Does it get old over a 100-day save?

- A game hour is a real minute. Solo, at most about 25 hungry drivers come in a day, each wanting one plate. That's about four
  lots, or about 20 seconds of making food a day. With six on, about three times as many come, so it's about 75 plates, 12 lots
  and a minute of making food, shared between whoever's cooking. With ten, it's about 18 lots.
- **Being quicker is about feel, not money.** Even the 8-second bar made food far faster than drivers arrive. Serving, one
  ticket and two plates at a time, is what holds things up. So making food by hand changes no earnings, doesn't make staff
  more or less worth hiring, and makes nothing win every time. Nobody should tune numbers around it later.
- **It's not a big job.** A friend who wants to be the cook gets about a dozen short goes a day, not hours of bagging. That's
  right for a crew game, where the cook also carries, serves and grows, but the owner shouldn't expect Schedule I's volume.
- What keeps it fresh: each lot is short, the four dishes feel different, there's no failing and no aiming, and the sounds land
  well.
- Whoever doesn't want to make food doesn't have to: anyone can hire staff for the table, and the bar is theirs. Nobody needs
  to be the one who makes the food.
- If testing shows it dragging, the first fixes are fewer cut marks and a shorter pack row, not more steps.

## Not in this step
Tastes that depend on your cuts, two at a table, new dishes, hot food, the hotbox, and keyboard-only play.

## For the builder

- **Host (sim):** `Kitchen.prep` starts a player's lot with no timer: `{id, dish, by_hand: true, took: 0.0}`. `Kitchen.step`
  adds to `took` for by-hand lots and counts down the others (staff) as now. A by-hand lot whose `took` passes
  `Dishes.HAND_LONGEST` (60 s) stops quietly. A new request, `prep_done {id, dish, again}`, must match the job's table and
  dish. Once `took >= Dishes.HAND_SECONDS` (2.5), it finishes through the existing `_finish`, called unchanged so the storage
  session's change to it merges cleanly. Before then, it's marked `done: true` and `step` finishes it at 2.5. With `again`,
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
  - an early finish is held until 2.5 seconds;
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
