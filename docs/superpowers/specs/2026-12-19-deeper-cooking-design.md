# Deeper cooking: hot food, stations, and food that keeps

**Status:** talked through with the owner on 19 December 2026. The owner has not approved this document themselves. **Call
made for the owner:** the coordinator passed on the owner's instruction that every session keep going until completely
finished, so this design is being built without waiting for that approval. (Why: the owner asked for no waiting. How to
undo: anything marked *(my call)* can be changed, and each build step is its own commit.) A builder check and three reviewers
(scope and multiplayer, balance and fun, closeness to other games) read the first draft. Their fixes are in, and the last
section lists them. The parts marked *(owner)* are what the owner chose. The parts marked *(my call)* are mine, for the owner
to change.

## Why

The owner: "Add some more kinds of foods for some detail: some meats, hot meals, cold frozen meals, lots of different cooking
processes, the use of a stove, oven and all that. For example I could make a sandwich at the prep table, then put it in the
oven to get a toasted sandwich. Maybe a deep fryer too, to make fries, and a steak in a pan, then put them together to get
steak and chips. Not sure of the best process for all this; we don't want to clutter things badly, but the content and depth
is wanted. There should also be unique minigames, like the prep table's."

Today the kitchen has four cold dishes, made in lots at the prep table and kept in a fridge. The owner wants the kitchen to
have depth: hot food, real stations, food that moves from one station to the next, and something to do with your hands at
each one.

## Where this sits

The owner asked for four things that are bigger than cooking, and agreed to take them in this order *(owner)*:

1. **This design: cooking, with food that keeps.** Stations, new foods, dishes cooked to order or kept warm, and food that
   ages and rots.
2. **Quality and trade levels**, each its own design. How well you play a minigame and how good you are at a trade make
   food better.
3. **Reputation**, once quality exists to feed it.

Quality changes a line of the game plan (Part 2, "The craft: different, not better": "Ingredients have no star rating").
That change belongs to the quality design, not this one. This design only **records how well each dish was made, and who
made it**, so quality has something to use later. Nothing here shows it or pays for it.

The game plan brings the stove, hot food and the hotbox with the café (Part 4, step 5). This is that kitchen arriving
early, as the owner asked. The café building, the Baker and the servo's overnight hotbox are not part of it.

**Ordering is another design's.** A design being written at the same time, `2026-12-19-business-management-design.md`,
covers counters, the Y screen and the Orders list, where order-only counters list orders as Ready, Needs making or Can't
make. This design doesn't change ordering. It gives each dish a route (which stations, in which order), so the Orders list
can work out what's next for any order. **Cooked-to-order dishes wait for that design** (see "Building it in steps"), because
today's counters can't hold an order while it's cooked.

## What the owner decided

- **Some dishes are cooked to order, and some are kept warm.** A toastie or a steak meal is cooked when someone orders it.
  Chips, chicken wings and that kind of food are cooked in batches and kept in a **hotbox**, where they stay good for longer.
  *(owner)*
- **Food cooks in the world, and you step in at the key moments.** Put a steak on the pan and it cooks there, where friends
  can see and hear it. You come back to flip it, shake the basket or pull the toastie out. In between, your hands are free.
  *(owner, choosing this over a strip you're stuck in the whole time)*
- **Food burns if you don't pay attention.** *(owner)*
- **Frozen meals are bought in, and heated in the oven or a microwave.** *(owner)*
- **All food has an age, produce included.** It expires over time and **turns into rotten food** instead of vanishing.
  Fridges make food last longer, and the hotbox keeps hot food good for longer. *(owner)*
- **Every food shows where it should be kept and how long it has left.** *(owner)* How it shows is in "What you see on a
  food": stages on the food's own picture, the owner's choice.

## Goals

- A night at dusk feels like a kitchen: the fryer's going, a steak's on, someone yells "who's on the toasties?"
- Each station has its own feel, its own sound and its own little thing to get good at.
- Juggling is the skill: one practised cook can run the pan and the fryer at once.
- Content and depth without clutter: a handful of new dishes, each built from a few clear steps.
- **Growing still beats buying.** Potatoes feed the fryer, tomatoes go in the toastie, and food you grew earns more a plate
  than food you bought.
- Food that keeps makes the fridge, the freezer and the hotbox real choices, not just boxes.
- Dishes are data, so the next dish is a few lines and some pictures, and the Orders list can read any dish's route.

## Not doing

- Quality, trade levels and reputation. This design only records how well things are made, and by whom.
- Any change to ordering, counters, the menu board's place or the Y screen. Those are the business-management design's.
- Fire. Nothing catches alight, and no station is ruined. *(my call: fire spreading across a kitchen is Overcooked's thing,
  and it would punish the whole crew for one slip)*
- A heat knob. *(my call, after the reviewers: on the hundredth go it's set once and forgotten, and "high" only shortens the
  gap before burning, a trap for new players)*
- The café building, the Baker, baking, the servo's overnight hotbox, and the Cow Cocky's own meat.
- Compost. Rotten food could one day feed the garden. That's for later.
- More dishes than the ones below, until these have been played.

## Anti-goals: what would make it a failure even if it works

- **Clutter.** The build menu, the phone and every shelf fill with near-identical things, and nobody can find anything.
- **Chores.** Throwing out rotten food becomes the main job of the day.
- **Chained to the stove.** The cook can't leave the pan, can't hear the bell, and plays nothing but the kitchen.
- **Burning feels like a trap.** Food burns while you're doing something reasonable, like serving one customer.
- **Solo can't cope.** One player can't run a menu with hot food on it.
- **The Overcooked or PlateUp loop.** A progress bar over every station, a countdown on every order, food that turns to
  nothing, and frantic shouting as the whole point.
- **One dish or one supplier wins.** Steak on the menu is always right, or phoning in frozen food beats the garden.

## The approaches we considered

**When hot food is cooked:**
1. Ahead, in batches, like the cold food. Calm, but a steak sitting in a warmer is odd.
2. When ordered. Exciting, but it's the whole Overcooked loop, and hard solo.
3. **Each dish says which** *(owner)*: snacks that keep warm are batched for the hotbox, and meals are cooked to order.

**What your hands do while it cooks:**
1. A strip the whole time, like the prep table. One thing at a time.
2. **It cooks in the world, and you step in at the moments** *(owner)*. You can juggle, friends see it, and staff use the
   same stations.

**How the stations are built:**
1. **One shared station system** *(my call, the owner agreed to my picks)*. Every station runs on the same machinery: slots
   for food, food passing through raw, cooked, overcooked and burnt, and the moments you're needed. Dishes say their route as
   data. Each station has its own moments on top. Cheap to extend, and the Orders list has one thing to read. *The scope
   reviewer's warning is taken: the fryer is built first as a real station sharing only the stages and burning, and the shared
   machinery is drawn out of it when the stove arrives, so it's shaped by two examples, not guessed from one.*
2. Each station hand-built, as the prep board is. The first station comes soonest, but every new one costs as much again,
   and burning and staff are built five times.
3. Extending the workbench's queue. It reuses code, but a workbench carries on alone and puts what it makes away, the
   opposite of food that burns if you leave it.

**How food ages in storage:**
1. **Stacks merge when the food was made or picked the same day** *(my call, the owner agreed)*. A few more stacks, not
   dozens.
2. Every stack keeps its own exact age and never merges. Precise, but shelves fill with near-identical stacks.
3. Stacks merge and average their age. No extra stacks, but topping up an old stack quietly refreshes it.

## How it plays

### The new things

**Foods** *(my call, the owner agreed to the set; prices raised after the balance reviewer)*:

| What | Where it comes from | Buy price |
|---|---|---|
| Potatoes | A new crop: seed potatoes from Dot's ($2), 5 days, 4 a plant. $3 each at the sign | $6 at Kerr's |
| Steak | Hollis Butchery & Deli, a new business in the phone book | $16 each |
| Chicken wings | Hollis's. One is a serve, and they come in fours | $26 for 4 |
| Ham | Hollis's. One pack makes one lot of sandwiches | $8 a pack |
| Cheese | Hollis's. One block makes one lot of sandwiches | $6 a block |
| Frozen chips | Snowy's Frozen Foods, a new business. One is a serve, and they come in fours | $18 for 4 |
| Frozen meat pies | Snowy's | $5 each |
| Frozen lasagne | Snowy's | $10 each |
| Rotten food, burnt food | What food turns into. Worth nothing | – |

Both new businesses deliver the next morning, like Kerr's, and Snowy's food arrives frozen. The butcher stands in for the Cow
Cocky until the paddock arrives. The names are made up. *(my call)*

**Dishes:** eleven to sell, up from four, plus cut chips, which aren't sold.

| Dish | Route | Served | Sells for |
|---|---|---|---|
| Cut chips (not sold) | Prep table: 4 potatoes make 4 portions | – | – |
| Hot chips | Fryer: 1 to 4 portions of cut chips or frozen chips | Kept warm in the hotbox | $6 |
| Chicken wings | Fryer: 1 to 4 serves | Kept warm in the hotbox | $8 |
| Meat pie | Oven or microwave: a frozen pie | Kept warm in the hotbox | $6 |
| Ham, cheese and tomato sandwich | Prep table: 1 loaf, 1 ham, 1 cheese, 2 tomatoes make 6 | Cold, from the fridge | $7 |
| Toastie | Oven: one ham, cheese and tomato sandwich | Cooked to order | $9 |
| Steak and chips | Stove: a steak. Then plated at the prep table with a serve of hot chips | Cooked to order | $24 |
| Lasagne | Oven or microwave: a frozen lasagne | Cooked to order | $12 |
| The four cold dishes | As now | Cold, from the fridge | As now |

**What each plate earns over what went in** *(the balance reviewer's sums, after the price change)*:

| Made from | Example | Earns a plate |
|---|---|---|
| What you grew, cold | Garden salad, over selling the crops at the sign | $3 to $4.50 (as now) |
| What you grew, hot | Hot chips from your potatoes, over selling them at the sign | $3 |
| Part grown | Steak and your own chips | $5: $2 more than selling the chips alone, for the stove work |
| Part grown | Ham, cheese and your own tomatoes, toasted | $4.33 ($2.33 cold, and $2 more for the oven trip) |
| Bought | Ham, cheese and Kerr's tomatoes, toasted | $2.67 ($0.67 cold) |
| Bought | Frozen chips, wings, a pie | $1 to $1.50 |
| Bought | Lasagne, steak with frozen chips | $2 to $3.50 |
| Bought from Kerr's | Chips from a bought potato | $0, as bought produce is today |

So growing still wins, the toastie pays for the oven trip, and bought food earns a little for the cook's work. Frozen chips
($4.50 a serve) are still cheaper than chips from a Kerr's potato ($6), as frozen chips are in real life, but chips from your
own potatoes beat both. A cooked-to-order meal brings the most money in for each customer, and steak and chips is there more
for drawing tea drivers than for its margin. It takes a cook's attention for each plate, so it can't feed a rush. A hotbox snack earns less, but one basket feeds four. Cold food still feeds a rush fastest. That's "different, not
better": hot meals are for a quiet table, snacks and cold food for a crowd.

**Builds** *(my call)*:

| Build | How you get it | Size | What it holds |
|---|---|---|---|
| Stove | Built: 4 bricks, 2 planks | 1 tile | A pan with room for 2 steaks |
| Oven | Built: 6 bricks, 1 glass | 1 tile | A tray of 4 things |
| Freezer | Built: 8 planks, 2 bricks, 1 glass | 2 tiles | 8 stacks of meat (steak, wings, ham), cheese and frozen food |
| Bin | Built: 3 planks. A wheelie bin | 1 tile | Takes any food you throw out, rotten, burnt or gone cold, and it's gone |
| Deep fryer | Ordered: $60 from Hillcrest Catering, a new business. Set down from your hands, like the radio | 1 tile | One basket of 1 to 4 portions |
| Microwave | Ordered: $40 from Hillcrest. Set down on a counter, table or prep table, like the bell | – | One thing |
| Hotbox | Ordered: $80 from Hillcrest. Set down from your hands | 1 tile | 8 stacks of hot snacks |

- The stove and oven are built, because the Sheddie makes ovens (the trades page: "Gives: ovens"). The fryer, microwave and
  hotbox are machines you'd buy, so they're ordered, and the money is a real choice.
- **The fryer and hotbox go together.** Without a hotbox, fried food comes out into your hands, two at a time, and goes cold
  in a real minute. Hillcrest's phone page says so, and sells them as a pair as well as alone. *(my call, after the balance
  reviewer: together they're $140, paid back in about 7 days solo or 3 to 4 days with four players)*
- **The fridge grows from 4 stacks to 8,** old fridges included, now that it takes any food. *(my call, after the scope
  reviewer: with stacks split by day, 4 stacks of produce would leave no room for what the prep table makes)*

### Cooking at a station

- **Putting food in.** With raw food in your hands, hotbar or bag, click the station (or press F at it) and one goes in. A
  steak goes on the pan, chips go in the basket, a sandwich goes on the oven tray. Shift puts in as many as fit.
- **It cooks right there.** The food sits on the station in the world and changes as it cooks. There is **no progress bar
  over the station**. Each station has a cue you can **hear** and a cue you can **see** at the normal zoom, two or three
  pixels big, both from real cooking: *(my call, after the closeness reviewer: at the far zoom, colour alone is a blob, and
  players would wait for the smoke)*

| Station | Time to act | What you hear | What you see |
|---|---|---|---|
| Stove | Flip the steak | The sizzle steadies | Beads of juice glint on top |
| Stove | Take it off | The sizzle drops in pitch | Both sides brown at the edge |
| Fryer | Shake the basket | The oil goes quiet and thick | The chips bunch in the basket |
| Fryer | Lift the basket | The bubbling calms, as the water cooks out | Gold in the oil |
| Oven | Take it out | The wind-up timer rings | The food browns through the oven's window |
| Microwave | Take it out | The ding | The light goes off |

- **Every moment is one click, or F, at the station.** Flip, shake, lift and take out all work in the world without opening
  anything. So anyone standing at a station can save the food on it, and a solo cook can juggle. *(my call, after the
  closeness reviewer: with a strip only one person can open, a friend at the stove could stop you flipping your own steak)*
- **One click, one thing.** A click (or F) at a station does whichever comes first: put in the food you're holding, do the
  moment that's due, or take out what's done. *(my call, after the fix check: a click never opens anything)*
- **The strip is the close-up.** Click and hold, only, to open its strip along the
  bottom of the screen, in the same place as the prep strip. It shows the food close up and side-on, so you can see its colour
  properly and do the moment exactly. It's the way to do it well, never the only way to do it. One person at a time has a
  station's strip open; the clicks in the world still work for everyone else.
- **Closing the strip doesn't stop the cooking.** Walking away doesn't either. That's the point: you put the steak on, go and
  drop the chips, and come back.
- **Taking it out** puts the cooked food in your hands as plates, two at most, as now. A fried batch tips into the hotbox if
  one is within reach of the fryer. With no hotbox, lifting the basket stops it cooking, and the batch waits in the hanging
  basket, going cold as it would in your hands, for anyone to take two at a time.
- **Who did what goes with it.** Whoever put the food in and whoever flipped, shook or lifted it are kept on what it makes,
  the same way the prep table puts your name on each serving. A steak and chips knows who cooked the steak, who fried the chips
  and who grew the potatoes. *(my call, after the closeness reviewer: this feeds "Who grew these?", the thing the game plan
  protects first, and no other cooking game does it)*

**The stages.** Everything on a station goes from raw to cooked, then overcooked, then burnt.

| Stage | What it looks like | Can it be served? |
|---|---|---|
| Raw | Pale | No. Take it off and it waits in your hands, still raw, to go back on |
| Cooked | The right colour. This window is generous | Yes |
| Overcooked | Darker, with smoke rising | Yes. It's dry or dark, which will matter once quality exists |
| Burnt | Black | No. It turns into burnt food, and goes in the bin |

- **The warning.** Once food is overcooked, smoke rises from the station. Shortly before it burns, **the smoke alarm beeps.**
  There's one alarm for each zone (or for each station outside every zone), so two burning stoves don't make two alarms.
  Everyone in the zone or nearby hears it, and a friend can shout "something's burning!" and save it. *(my call; the closeness
  reviewer's tea towel, flapped at the alarm to quiet it without saving the food, is a nice later touch)*
- **The gap is generous.** From cooked to burnt is about 40 seconds on the fryer and the pan, and longer in the oven. That's
  enough to serve one customer and come back. It's not enough to go and water the garden. *(my call, to tune by playing)*
- **Burning loses the food, nothing more.** The station is fine, nothing spreads, and nobody is told off. The morning card
  counts what burnt.
- **At the end of the day,** anything still on a station has cooked all night: it's burnt food, left on the station for the
  bin, and counted on the morning card. Nothing vanishes. *(my call, after the scope reviewer and the fix check)*
- **The prep table stays forgiving.** Its rule, that a slip never costs food, stays. Only the hot stations can burn.

### Each station's moment

Times are real seconds, and my first guesses to tune by playing.

**The stove: flip it.** A steak cooks one side at a time, about 40 seconds a side. When the juice beads on top and the sizzle
steadies, **flip it**. When both sides are browned, **take it off**. In the strip you see it side-on, with the brown creeping
up from the pan, and the flip is with tongs. What's recorded is how close each side came to just right. *(my call. The
closeness reviewer notes that grading each side of a patty is the Papa's games' grill. The quality design should treat
doneness as a taste, rare to well done, that regulars prefer, rather than a score, and never put it on an order ticket.)*

**The fryer: lower, shake and lift.** Click the basket down into the oil. When the oil goes quiet and the chips bunch up,
**shake it**: a click in the world, or a few clicks in the strip. Unshaken chips cook unevenly, which is recorded. When the
bubbling calms and they're gold, **lift it**: it hangs to drain for a moment, then tips into the hotbox. Wings are the same,
with no bunching, but they take longer. **No mouse wiggling:** clicks or holds only. *(my call, after the closeness reviewer:
the prep table's reviewers took wiggling out for sore wrists)*

**The oven: set the timer.** Click with food in your hands to put it on the tray. With your hands empty, a click closes the
door and the oven has a **wind-up kitchen timer**: each click after that winds it on 10 seconds, or turn it to any time in
the strip. Wind it to how long you think it needs. It rings when it's done, and a click then takes everything out. Taking it
out before the ring is done in the strip. Get the timer wrong and it rings early (still raw) or late (it keeps cooking, and overcooks). A toastie
takes about 50 seconds, a pie about 90, and a lasagne about 2 and a half minutes. The tray holds 4, so the oven is the way
to heat several at once. *(my call, after both reviewers: turning the tray had no cue you could see at world scale, and by
day 20 nobody would bother. Setting a timer ahead is a guess you make and live with, which suits a game about planning
ahead)*

**The microwave: no moment.** Put one thing in and click. It hums, **dings** when it's done, and waits. It never burns
anything. A lasagne takes about 90 seconds and a pie about 40, one at a time. It also **reheats a hot snack** that's gone
cold, once. It can't reheat a cooked-to-order meal. *(owner: frozen meals heat in the oven or microwave. My calls: no strip,
so one station is plain on purpose; one at a time, so the oven is for several and the microwave is for one; no reheating
meals, after the balance reviewer, or a crew could plate ten steaks in the morning and microwave them to order)*

**The prep table: plating.** Steak and chips is put together at the prep table, from what's in your hands: the cooked steak
in one, a serve of hot chips in the other, which fills your two. Open the strip, click the steak onto the plate, then the
chips, and it's done, as one plate in your hands. There's no plate item: the plate comes with the table. It's a separate small mode of the prep board: it takes from your hands, makes one
serving, and gives it to your hands, never to a fridge. *(my call, after the builder check: today's prep lots take from
storage and need fridge room, the opposite of plating)* The ham, cheese and tomato sandwich and the cut chips are new
prep-table lots, made the way the cold dishes are now.

**The hotbox: no moment.** Load it from your hands, or it fills straight from the fryer. Anyone takes from it, players and
staff, as from a fridge. You see its trays through the glass.

**Sounds.** Each moment sounds different: the tongs' clack, the basket's rattle, the oven door's thunk and the timer's ring,
the microwave's ding. Three of the moments are "click at the right time", so the sounds are what make them feel different.

### Cooked to order, and kept warm

- **Kept-warm dishes** (hot chips, wings, meat pies) are cooked in batches and loaded into the hotbox. They sell from there,
  as cold dishes sell from the fridge, at today's counters.
- **A hot dish needs a hotbox in the till's zone.** "Every dish" offers one only with a hotbox there (an empty one counts), a
  counter with none never takes hot orders, and the hotbox isn't shop storage.
- **Cooked-to-order dishes** (steak and chips, toastie, lasagne) are cooked when ordered. The hotbox won't take them.
- **Ordering them is the business-management design's.** What this design needs from it: a driver who orders a cooked-to-order
  dish can wait somewhere other than the front of the queue, for about **4 minutes**, and the Orders list can read each dish's
  route. *(my call, after the builder and two reviewers: today a counter holds one order, for whoever is at the front, so a
  four-minute steak at the front would empty the queue behind it)*
- **Cooking ahead doesn't break anything.** You can cook a steak before anyone orders it. It goes cold in an hour and can't be
  reheated, so it's a gamble, not an exploit.

### Who wants what

*(my call, after both the scope and balance reviewers: with eleven dishes, a driver who wants 2 of them mostly misses a short
menu. A crew running today's four cold dishes would lose about 38% of its hungry drivers the day this lands.)*

- **Each hungry driver is happy with about half the dishes:** five of the eleven. They stop if any of their five is on an open
  menu, and order one of those.
- **Which five depends on the time of day:**

| Time | Three times as likely among their five |
|---|---|
| Breakfast | Toasties, meat pies, hot chips |
| Lunch | The four cold dishes, the sandwich, toasties |
| Tea | Steak and chips, lasagne, wings, hot chips |
| Other times | Nothing: every dish evenly |

- Their five are drawn from every dish in the game, whether or not anyone here can make it yet.
- Between meals, a menu of one dish catches about 45% of drivers, two dishes about 73%, and four about 95%. Today the same
  menus catch 50%, 83% and 100%. At meals, a menu that suits the hour catches more and one that doesn't catches less: a crew
  with only today's four cold dishes catches about 85% at tea and 89% at breakfast, against 100% today. That's the nudge to
  add a hot dish, not a penalty for skipping one. More on the menu still brings more people, and nobody needs every dish.
- The number five is worked out from how many dishes there are (half, rounded down), so it keeps step as dishes are added.

## Food that keeps

### Age

- **Every food has an age,** kept by the host: produce, bought ingredients, cut chips, dishes, plates in your hands,
  everything with the Food or Meal tag. *(owner)*
- **Where it sits changes how fast it ages.** Each food has a life for each place it can be:

| Food | On a shelf, in a crate, in hand or on the sign | In a fridge | In a freezer |
|---|---|---|---|
| Lettuces, radishes, strawberries | 6 days *(was 3)* | 12 days *(was 6)* | – |
| Tomatoes | 7 days *(was 4)* | 14 days *(was 8)* | – |
| Loaves, wraps | 4 days | 8 days | – |
| Pumpkins, pineapples, potatoes | 10 days | 10 days | – |
| Cold dishes, the sandwich, cut chips | 1 night | 2 nights *(today's rule, kept)* | – |
| Hot dishes and cooked food (hot chips, wings, pies, toasties, steak and chips, lasagne, a cooked steak) | 1 night | not taken: hot food doesn't go in a fridge | – |
| Steak, wings, ham, cheese | 1 day | 3 days | 30 days |
| Frozen chips, pies, lasagne | thaws, then 1 day | 2 days | 30 days |
| Rotten food, burnt food | forever | forever | – |

  *(The garden's own were made longer on 23 December 2026, at the owner's ask: what's ripe first was close to going bad by the time
  the rest was.)*
  *(my call, agreed by the owner. "Days" are game days, about 24 real minutes each, and the night counts too.)*
- **The age is a share of its life used up.** A food uses up its life at the rate of wherever it is. A tomato that spends a
  day on a shelf and then goes in the fridge has a quarter of its life gone, and the rest goes half as fast.
- **Dishes count nights, not hours,** as they do now. Each night, a cold dish in a fridge uses one of its two nights, and any
  dish anywhere else goes off. So what's made today sells tomorrow if it spends tonight in a fridge, and never the day after.
- **When its life runs out, it turns into rotten food,** in the same slot, the same count. *(owner)*

### Staying hot

Hot food has a second clock: how long it stays hot.

| Where | How long it stays hot |
|---|---|
| In your hands | About 1 game hour (a real minute): plenty to plate it and carry it out |
| In the hotbox (chips, wings, pies only) | About 10 game hours *(raised from 6 after the balance reviewer: solo, a basket of 4 mostly dried out before it sold)* |
| Back on the station | It's cooking again, so it'll overcook |

- **Gone cold, it can't be served.** A hot snack can be reheated once in the microwave. A cooked-to-order meal can't, and goes
  in the bin. *(my call)*
- **It also ages:** like any dish, it goes off overnight, and the fridge won't take it.
- **A hot snack left in the hotbox past its time** has dried out, and turns into rotten food. *(my call: one kind of waste,
  not three)*

### Stacks

- **Food stacks with the same food made or picked on the same day.** Today's tomatoes stack together; yesterday's sit beside
  them. When two stacks of the same day meet, the stack takes the older share used, so nothing gets fresher by stacking.
  *(my call, agreed by the owner)*
- **Hot food stacks only in the hotbox,** with the same food that went in within the same game hour. *(my call)*
- **Rotten food and burnt food stack with any rotten or burnt food.**
- **Taking food takes the oldest first,** everywhere: the prep table, the stations, staff, serving and the sign. That's today's
  fridge rule, "yesterday's plates go first", made general. *(my call)*
- **Moving food never makes it fresher.** Food carried anywhere, by anyone, a player, the Stocker or a pallet, keeps its age.
- Rotten food can't be sold, cooked, or put on the sign, and drivers never buy it.

### Throwing out

*(my calls. The owner's rule that food turns into rotten food stays; the balance reviewer's worry that binning becomes a daily
chore is met with these.)*

- **A wheelie bin** you build. Click it with rotten or burnt food in your hands or hotbar and it's gone.
- **"Throw out the rotten" on a storage panel:** one click empties every rotten stack in that storage, if a bin is within a
  few tiles of it.
- **Staff throw it out:** the Stocker carries rotten food from any storage to the nearest bin between other jobs, and counter
  and prep staff do the same in quiet moments.
- **Rotten food has its own tag, Waste,** not Food. Storage set up for Food doesn't take it, the Stocker never carries it into
  a shop, and tidying sends stray waste to a bin, not the back store. *(my call, after the scope reviewer)*
- **What rots on the sign** stays rotten food in its stockpile, which drivers ignore, and the Stocker carries it to a bin
  first. *(my call: the owner's rule that food rots rather than vanishing holds everywhere)*
- **Plates that go off overnight** in your hands turn into rotten food in your bag, or a pile at your feet if there's no room.
  Staff put plates back as now, so theirs rot in the fridge.
- **The morning card** says how much went rotten and how much burnt, instead of today's "thrown out".

### Where food can go

- **Fridges take any food but hot food,** not only dishes, and hold 8 stacks.
- **Freezers take meat (steak, wings, ham), cheese and frozen food.** Frozen food has a new Frozen tag, for the Storage app.
- **The hotbox takes hot chips, wings and meat pies,** hot.
- **Plates are still carried by hand, two at most.** Dishes and cooked food never go in the hotbar or bag. Ingredients do:
  cut chips, steaks, wings, ham, cheese and frozen food are carried like produce. *(my call, after the builder check: meals
  in bags would let one person carry twenty sandwiches to a counter)*

### What you see on a food

*(owner: "food should have indicators as to where they should be kept, how long it has left, etc")*

**Stages on the food's own picture, not a line on the slot** *(owner, 19 December, choosing the closeness reviewer's fix)*.
The first draft put a green-to-red line along every food slot. The closeness reviewer found that this is Don't Starve's look,
and that on hot food, whose line would empty in a real minute in your hands, it becomes the countdown on every order that the
game plan keeps out. How long food has left is still told, in words when you hover.

- **Stages, not a bar.** Food shows its stage on its own picture: fresh (as drawn), "use it today" (a little dull), "on the
  turn" (wilted, browned or spotted, as suits it), and rotten (a grey-green rotten picture). *(owner)*
- **Hot food steams.** A little wisp rises from a hot plate in your hands or the hotbox, and stops when it's gone cold. No
  line.
- **A small mark in the corner of a storage slot** says where it should be kept: a fridge, a snowflake for the freezer, or a
  flame for the hotbox. No mark means a shelf is fine. The mark is bright when the food isn't where it should be, and faint
  when it is. In your hands and hotbar, where you're only carrying it, the mark stays faint. Marks never go in the corner the
  quality design may want later. *(my call)*
- **Hover over any food** for pixel words: "Keep it in a fridge. Good for about 2 more days." "Hot for a little while yet."
  "Rotten. Throw it in a bin."
- **It's drawn in one place** (the shared slot drawing), so it's the same everywhere a food is shown: the hotbar, the backpack,
  storage panels, the prep strip and your hands.
- **The Storage app** marks storage holding food that will go off before tomorrow. *(my call)*
- **On a station, in the world,** there's no mark or number: you read the food.

## Staff

*(my calls)*

- **A new job, Cook,** at a chosen station: at a fryer, they keep its hotbox topped up; at a stove or oven, they cook what's
  been ordered, and plate it. The Cook comes with the stove and oven (step 4).
- **Prep staff cut chips** when a fryer they're near has a Cook or hot chips on the menu and the cut chips are running low,
  as they make cold dishes now. *(my call, after the builder check: otherwise solo with two staff can't keep the fryer fed)*
- Staff are slower, as at the prep table: they wait out a bar for each thing, half again as long as a practised player.
- **Staff never burn food and never overcook it.** They take it out on time. They're slow, not careless. *(my call: staff
  repeat, and a staff burn would be a punishment nobody chose)*
- Staff never change the menu, as now. A player stepping up to a station comes first, as at the prep table.
- The staff cap of two hires stays.

## Playing together

- **Everything is on the host,** as the kitchen is now: what's on each station, who put it in, every food's age.
- **Nothing ticks.** Each stack keeps its share used and the game hour it arrived where it is, and every PC works out its age
  when it's shown. A station's food keeps when it went in. How long food stays hot is an end time. So the host only sends a
  change when something moves: put in, flipped, taken out, burnt, rotted. Nothing is sent every hour. *(my call, after the
  scope reviewer: sending every stack every game hour would redraw every storage on every PC each real minute)*
- **Four to ten friends.** A busy kitchen has one person on the fryer, one on the stove, one plating, one carrying, and someone
  growing the potatoes. A big crew builds a second stove: at tea with six players, steak orders come about 1.8 a minute and
  one pan does about 1.3. Anyone can click a moment at any station; only the close-up strip is one person at a time.
- **Solo.** One cook can run the fryer and the pan together, and the microwave and hotbox take the strain. A solo player can
  leave cooked-to-order dishes off the menu, or hire a Cook.
- **Joining midway:** you see what's on every station, as it is, and hear the alarm if it's going.
- **Leaving midway:** what you put on a station stays there and keeps cooking. A friend can save it. If nobody does, it burns,
  and the morning card says so. If you had a station's strip open, it closes and frees the station. Hot plates in your hands
  go cold and age like any others, and overnight they turn into rotten food, as anyone's do.
- **Old saves:** every food already stored is stamped as made on the day the save is opened. A fridge's old "yesterday's"
  count becomes plates that have used one of their two nights. A food with no stamp is never read as fresh forever. No stations exist yet, so there's
  nothing else to carry over.

## What's recorded for quality later

*(my call, narrowed after the scope reviewer)*

- **On each dish and plate made:** who made it (and for steak and chips, who cooked each part and who grew what went in), and
  how well it went, as a number from 0 to 1: the prep table's cut ratings, how close a steak's sides came, whether chips were
  shaken, whether the timer was right, whether it overcooked, whether it was microwaved or reheated.
- **Not on ingredients.** Produce and bought food carry only their age.
- **In the day's record:** the same, by maker and dish, for the quality design to look back on.
- Nothing shows it or uses it. The quality design decides what it means.

## For the Orders list

**Agreed with the business-management session (19 December):** every dish carries two plain fields its Orders list reads.
`plates_in` is a list of storage kinds where its ready plates are found (today `["fridge"]` for every dish; `["hotbox"]` for
hot chips, wings and pies; `[]` for cooked-to-order dishes, whose plates are only ever in someone's hands). `made_at` is the
station kind that makes it last (`"prep_table"` today; `"fryer"`, `"oven"` or `"microwave"` for the new dishes; steak and
chips is `"prep_table"`, where it's plated). These go in `Dishes` with the first step that adds a dish, and the
business-management design's restaurant step builds against them. The fuller route below stays for the stove step.

Each dish has a route, as data: the steps, each at a kind of station, taking some things and making one. For example:

```
steak_and_chips: [
  {at: "stove", takes: {steak: 1}, makes: "cooked_steak"},
  {at: "prep_table", takes: {cooked_steak: 1, hot_chips: 1}, makes: "steak_and_chips"},
]
toastie: [{at: "oven", takes: {ham_sandwich: 1}, makes: "toastie"}]
```

The routes go in with the stove (step 4). The shared rule that answers "for this order, what's next?" (**Ready** if a plate
exists, **Needs making** with the next station, **Can't make** with what's missing) is written when the business-management
design's Orders list is built to read it, so it's shaped by what that list needs. *(my call, after the scope reviewer)*

## Building it in steps

Each step can be played and reviewed on its own. *(my call, split further after the scope reviewer)*

1. **Food that keeps, part one.** Ages on every food, stacks by day, oldest first, rotten food and its Waste tag, the bin and
   "throw out the rotten", the stage pictures and the hover words, fridges holding 8 stacks (stacks split by day
   would otherwise fill a 4-stack fridge with two days of dishes), the morning card, old saves. **This is the biggest and riskiest
   step,** because it changes how every storage slot works (about 500 places in the code read or write a slot, and today's
   code rebuilds a slot from just its item and count, which would drop an age without a sound). It needs one "same stack"
   rule used everywhere, slots changed by merging rather than rebuilding, and moving goods carrying their ages.
2. **Food that keeps, part two.** Fridges taking any food, the corner marks, staff throwing out,
   the Storage app warning, the sign clearing rotten stock. *(Call made for the owner, 20 December: the freezer and the
   Frozen tag move out of step 2. An empty freezer in the tray would only confuse.)*
3. **The fryer and the hotbox.** Potatoes as a crop, cut chips at the prep table, hot chips, wings, Hollis's and Hillcrest on
   the phone, the stages and burning, the smoke alarm, staying hot, Prep staff cutting chips, who wants what.
4. **The stove and the oven,** once the business-management design's ordering exists. The shared station machinery drawn out
   of the fryer, steak and chips plated at the prep table, the ham, cheese and tomato sandwich, toasties, the wind-up timer,
   dish routes, the Cook staff job. The freezer and the Frozen tag come here, with steak, ham and cheese, the foods that
   need one. *(Call made for the owner, 20 December, after the step 3 plan's design review: in step 3 a freezer would only
   hold wings, which keep 3 days in a fridge.)*
5. **Frozen meals and the microwave.** Snowy's on the phone, frozen chips, pies and lasagne, reheating snacks.

## Left to the builder

- Exact pixel looks for the stations, foods, stage pictures and marks, all in the game's pixel style and pixel text.
- The sounds: start from what exists (`sizzle`, `chop`, the prep sounds). The smoke alarm, the timer's ring and the
  microwave's ding are new.
- Exact cooking times and the stages' edges, tuned by playing within the gaps above.
- The hours of breakfast, lunch and tea for who wants what: use the meal times traffic already has.
- Where the new builds sit in the build tray's Kitchen category, and where the hotbox goes in counter staff's list of places
  to fetch from.
- How long frozen food takes to thaw before its one day starts.
- Hillcrest's delivery: like Gully Road Timber's, two days standard and one day express, with fees to match.

## Stay clear of

- Counters, queues, tickets, the menu board's place, and the Y screen: the business-management design is changing them.

## What the reviewers found

A builder check and three fresh reviewers read the first draft: one on scope, multiplayer and the code; one on balance and
fun; one on closeness to other games and the feel of the minigames. I checked their main claims against the code and the
numbers before acting: the slot code does rebuild slots from item and count, the hungry-driver odds are right, and bought
food did earn as much a plate as grown food.

| Found | Changed |
|---|---|
| Bought hot food earned $3 to $5 a plate, as much as grown cold food, and frozen chips beat chips from your own potatoes. Phoning Snowy's beat the garden | Bought ingredients cost more, so bought food earns $1 to $3.50 a plate and food with what you grew in it more |
| (Fix check) The toastie at $10 earned more from bought food than grown chips, and the steak earned nothing over the chips alone | Toastie $9; steak $16 and the meal $24, earning $2 for the stove work |
| (Fix check) Clicks meant both "do the moment" and "open the strip", and the oven's click did four things | A click does one thing in order; only click-and-hold opens the strip; the oven's clicks are spelled out |
| (Fix check) The sign, the night and stations still made food vanish | Everything becomes rotten or burnt food, as the owner asked |
| (Fix check) Hot food had no lives, "goes off overnight" wasn't a share of a life, the fridge's 8 stacks came a step late, and two step numbers were stale | All fixed |
| Eleven dishes, not eight. Each driver wanting 2 of 11 would cost a four-dish crew about 38% of its diners | Each driver is happy with half the dishes, weighted by the hour |
| A cooked-to-order meal at today's counter holds the front of the queue for 4 minutes and empties the line | Cooked-to-order dishes wait for the business-management design's ordering |
| Reheating let a crew plate ten steaks in the morning and microwave them to order | Only hot snacks reheat |
| The microwave did lasagne three times faster than the oven, with no risk, so the oven was pointless for it | The microwave does one at a time; the oven does four |
| Solo, a hotbox basket mostly dried out unsold in 6 hours, and a pack of wings had to be fried whole | The hotbox keeps them 10 hours, and the fryer takes 1 to 4 portions |
| Binning rotten food from every fridge, crate and the sign becomes a daily chore | "Throw out the rotten" on storage panels, staff throw it out, and the sign clears itself |
| Rotten food tagged Food would be carried into shops by the Stocker | A Waste tag of its own, and stray waste goes to a bin |
| The slot code rebuilds every slot from item and count, so an age would vanish without a sound; carrying food would make it fresh | Step 1 is split, and says what it has to change: one same-stack rule, merging, and moving goods keeping their ages |
| Ticking every stack every game hour would resend every storage every real minute | Stamps, worked out when shown; nothing is sent every hour |
| A 4-stack fridge that takes any food, with stacks split by day, leaves no room for dishes | 8 stacks |
| Recording quality on every stack adds a merge rule before quality's designed | Only on dishes and plates, and in the day's record |
| At the normal zoom, a steak's colour is a blob, so players would wait for the smoke | A cue you hear and one you see for each moment |
| One person's strip at a station would stop a friend flipping their own steak | Every moment is one click in the world; the strip is the close-up |
| A green-to-red line on every slot is Don't Starve's look, and a countdown on hot plates | Stages on the food's picture, and steam on hot food. The owner chose this |
| Turning the tray had no cue at world scale and nobody would bother by day 20 | A wind-up timer you set ahead |
| A heat knob is set once and forgotten, and "high" is a trap | Cut |
| Shaking with a wiggle strains wrists | Clicks or holds only |
| Two stoves could make the alarm chirp all night | One alarm per zone |
| Meals in the bag would let one person carry twenty to a counter | Plates stay in hands, two at most; ingredients go in bags |
| Plating can't use the prep lot path, which takes from storage and needs fridge room | A small plating mode of the prep board, hands to hands |
| Staff only make what's on the menu, so nobody would cut chips solo | Prep staff cut chips for a fryer |
| Food left on a station at night, a strip whose holder leaves, and hot plates in a leaver's hands weren't covered | Covered |
| Step 2 held too much, and the general station system was guessed from one example | Five steps; the fryer first, and the shared machinery drawn out when the stove comes |
| Steak and chips could carry everyone's names | It does: who cooked, who fried and who grew |

**Not changed:**
- The balance reviewer suggested that dishes going off overnight should still vanish as now, with only ingredients turning
  rotten. The owner asked for all food to turn rotten, so it stays; the throw-out button and staff carry the chore instead.
- The closeness reviewer warned that grading a steak's two sides is the Papa's games' grill. It's only recorded here; the
  advice (doneness as a taste regulars prefer, never a score or a ticket icon) is passed to the quality design.
- The scope reviewer called step 1 the riskiest part of the whole design. It stays first, because the hotbox and the freezer
  mean nothing without it, but it's split in two and its code changes are spelled out.

**Games it resembles:**
- **Overcooked 1 and 2, PlateUp!**: food cooking on stations, burning, plating, juggling. That's the genre's core loop.
  What's ours is no fire, no bar over any station, generous 40-second gaps, no order countdown, cues you read from the food,
  and the names of who cooked, fried and grew on each plate.
- **The Papa's games**: grading a patty's sides. Recorded only, never shown as a grade.
- **Cook Serve Delicious**: a holding station where batches go stale. Ours is the Australian servo hotbox, sold from its glass.
- **Cooking Simulator**, **Chef Life**: heat knobs, which are cut.
- **PlateUp!'s microwave**, which never burns. Ours reheats snacks once and is the deliberate plain station.
- **Don't Starve**, **Project Zomboid**: food that rots rather than vanishing, a fridge slowing it. A genre idea now, and the
  owner asked for it. The green-to-red slot bar was Don't Starve's look, and is replaced by stages on the food's picture.
- **Stardew Valley**: a mark in a slot's corner. Ours is where to keep it, and the quality design is warned off that corner.

**What the reviewers said is worth protecting:** no progress bar over any station, so you read the food; staff never burn;
the prep table never costs food; burning loses only the food, with no fire; the smoke alarm heard across the zone and a friend
saving your steak; the plain microwave; stacks by day with the oldest taken first; routes as data; everything on the host;
the shared slot drawing; steps that can each be played on their own.
