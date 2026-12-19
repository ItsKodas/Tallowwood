# Deeper cooking: hot food, stations, and food that keeps

**Status:** talked through with the owner on 19 December 2026. Not yet approved by them, and not yet reviewed. The parts marked
*(owner)* are what the owner chose. The parts marked *(my call)* are mine, for the owner to change.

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
That change belongs to the quality design, not this one. This design only **records how well each thing was made**, so
quality has something to use later. Nothing here shows it or pays for it.

The game plan brings the stove, hot food and the hotbox with the café (Part 4, step 5). This is that kitchen arriving
early, as the owner asked. The café building, the Baker and the servo's overnight hotbox are not part of it.

**Ordering is another design's.** A design being written at the same time, `2026-12-19-business-management-design.md`,
covers counters, the Y screen and the Orders list, where order-only counters list orders as Ready, Needs making or Can't
make. This design doesn't change ordering. It gives each dish a route (which stations, in which order), so the Orders list
can say what's next for any order.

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
- **Every food shows where it should be kept and how long it has left.** *(owner)*
- **How well you play each minigame is recorded**, for quality later. *(owner: the order of the four designs)*

## Goals

- A night at dusk feels like a kitchen: the fryer's going, a steak's on, someone yells "who's on the toasties?"
- Each station has its own feel and its own little thing to get good at.
- Juggling is the skill: one practised cook can run the pan and the fryer at once.
- Content and depth without clutter: a handful of new dishes, each built from a few clear steps.
- The Grower still matters: potatoes feed the fryer, and tomatoes go in the toastie.
- Food that keeps makes the fridge, the freezer and the hotbox real choices, not just boxes.
- Dishes are data, so the next dish is a few lines and some pictures, and the Orders list can read any dish's route.

## Not doing

- Quality, trade levels and reputation. This design only records how well things are made.
- Any change to ordering, counters, the menu board's place or the Y screen. Those are the business-management design's.
- Fire. Nothing catches alight, and no station is ruined. *(my call: fire spreading across a kitchen is Overcooked's thing,
  and it would punish the whole crew for one slip)*
- The café building, the Baker, baking, the servo's overnight hotbox, and the Cow Cocky's own meat.
- Compost. Rotten food could one day feed the garden. That's for later.
- More dishes than the ones below, until these have been played.

## Anti-goals: what would make it a failure even if it works

- **Clutter.** The build menu, the phone and every shelf fill with near-identical things, and nobody can find anything.
- **Chores.** Throwing out rotten food becomes the main job of the day.
- **Chained to the stove.** The cook can't leave the pan, can't hear the bell, and plays nothing but the kitchen.
- **Burning feels like a trap.** Food burns while you're doing something reasonable, like serving one customer.
- **Solo can't cope.** One player can't run a menu with a cooked-to-order dish on it.
- **The Overcooked or PlateUp loop.** A progress bar over every station, a countdown on every order, food that turns to
  nothing, and frantic shouting as the whole point.
- **One dish wins.** Putting steak on the menu is always right.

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
   data. Each station has its own short strip on top. Slower to start, but cheap to extend, and the Orders list has one
   thing to read.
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

**Foods** *(my call, the owner agreed to the set)*:

| What | Where it comes from | Buy price |
|---|---|---|
| Potatoes | A new crop: seed potatoes from Dot's, 5 days, 4 a plant. $3 at the sign | $6 at Kerr's |
| Steak | Hollis Butchery & Deli, a new business in the phone book | $12 each |
| Chicken wings | Hollis's, a pack is 4 serves | $20 a pack |
| Ham | Hollis's, a pack is one lot of sandwiches | $8 a pack |
| Cheese | Hollis's, a block is one lot of sandwiches | $6 a block |
| Frozen chips | Snowy's Frozen Foods, a new business, a bag is 4 serves | $10 a bag |
| Frozen meat pies | Snowy's | $3 each |
| Frozen lasagne | Snowy's | $7 each |
| Rotten food, burnt food | What food turns into. Worth nothing | – |

Both new businesses deliver the next morning, like Kerr's. The butcher stands in for the Cow Cocky until the paddock
arrives. The names are made up. *(my call)*

**Dishes:**

| Dish | Route | Served | Sells for |
|---|---|---|---|
| Cut chips (not sold) | Prep table: 4 potatoes make 4 portions | – | – |
| Hot chips | Fryer: cut chips or frozen chips, up to 4 portions a basket | Kept warm in the hotbox | $6 |
| Chicken wings | Fryer: a pack of wings, 4 serves a basket | Kept warm in the hotbox | $8 |
| Ham, cheese and tomato sandwich | Prep table: 1 loaf, 1 ham, 1 cheese, 2 tomatoes make 6 | Cold, from the fridge | $7 |
| Toastie | Oven: one ham, cheese and tomato sandwich | Cooked to order | $9 |
| Steak and chips | Stove: a steak. Then the prep table: the cooked steak and a serve of hot chips, on a plate | Cooked to order | $20 |
| Meat pie | Oven or microwave: a frozen pie | Kept warm in the hotbox | $6 |
| Lasagne | Oven or microwave: a frozen lasagne | Cooked to order | $11 |

So the four cold dishes become eight dishes, plus the sandwich that's sold cold or toasted. *(my call)*

**What the prices aim at** *(my call, for the balance reviewer to check)*: made from bought ingredients, a hot dish earns about
$3 to $5 a plate over what went in, for the cook's work. Made from what you grow, it earns more, as the cold dishes do. A
cooked-to-order meal earns the most for each customer, but takes a cook's attention for each plate, so it can't feed a rush.
A hotbox snack earns less a plate, but one basket feeds four. Cold food still feeds a rush fastest. That's "different, not
better": hot meals are for a quiet table, snacks and cold food for a crowd.

**Builds** *(my call)*:

| Build | How you get it | Size | What it holds |
|---|---|---|---|
| Stove | Built: 4 bricks, 2 planks | 1 tile | A pan with room for 2 steaks |
| Oven | Built: 6 bricks, 1 glass | 1 tile | 4 things on a tray |
| Freezer | Built: 8 planks, 2 bricks, 1 glass | 2 tiles | 4 stacks of raw meat and frozen food |
| Bin | Built: 3 planks | 1 tile | Takes rotten and burnt food, and it's gone |
| Deep fryer | Ordered: $60 from Hillcrest Catering, a new business. Set down from your hands, like the radio | 1 tile | One basket of up to 4 portions |
| Microwave | Ordered: $40 from Hillcrest. Set down on a table, counter or prep table, like the bell | – | One thing |
| Hotbox | Ordered: $80 from Hillcrest. Set down from your hands | 1 tile | 8 stacks of hot snacks |

The stove and oven are built, because the Sheddie makes ovens (the trades page: "Gives: ovens"). The fryer, microwave and
hotbox are machines you'd buy, so they're ordered, and the money spent on them is a real choice. *(my call)*

### Cooking at a station

- **Putting food in.** With raw food in your hands or bag, click the station (or press F at it) to put one in. A steak goes on
  the pan, chips go in the basket, a sandwich goes on the oven tray. If you hold none, the station's strip opens.
- **It cooks right there.** The food sits on the station in the world and changes as it cooks: a steak browns up its edge,
  chips turn from pale to gold, the toastie's top colours. The station sizzles, bubbles or hums. There is **no progress bar
  over the station**: you read the food. *(my call: this keeps us off Overcooked and PlateUp)*
- **The moments.** Each station has one or two moments when you're needed. Click the station to open its **strip** along the
  bottom of the screen, in the same place as the prep strip, and do the moment there. The strip shows the food close up, so
  you can see its colour properly.
- **Closing the strip doesn't stop the cooking.** Walking away doesn't either. That's the point: you put the steak on, go and
  drop the chips, and come back.
- **Taking it out** puts the cooked food in your hands, as plates are now, two at most. A batch from the fryer goes straight
  into the hotbox if one is within reach, or into your hands one serve at a time.
- **Anyone can step in.** Anyone can put food in, flip it or take it out. Only one person at a time has a station's strip
  open, as with the prep table. If you walk away, a friend can open it. *(my call: saving a friend's steak is the kind of help
  the game is about)*

**The stages.** Everything on a station goes from raw to cooked, then overcooked, then burnt.

| Stage | What it looks like | Can it be served? |
|---|---|---|
| Raw | Pale | No: leave it on, or take it off and it waits in your hands, still raw |
| Cooked | The right colour. This window is generous | Yes |
| Overcooked | Darker, with smoke rising | Yes. It's dry or dark, which will matter once quality exists |
| Burnt | Black | No. It turns into burnt food, and goes in the bin |

- **The warning.** Once food is overcooked, smoke rises from the station. Shortly before it burns, **a smoke alarm beeps**,
  heard by everyone nearby and anyone in the same zone. A friend can shout "something's burning!" and save it. *(my call)*
- **The gap is generous.** From cooked to burnt is about 40 seconds on the fryer and the pan, and longer in the oven. That's
  enough to serve one customer and come back. It's not enough to go and water the garden. *(my call, to tune by playing)*
- **Burning loses the food, nothing more.** The station is fine, nothing spreads, and nobody is told off. The morning card
  counts what burnt.
- **The prep table stays forgiving.** Its rule, that a slip never costs food, stays. Only the hot stations can burn.

### Each station's moment

Each station has its own small thing to get right. Times are in real seconds, and are my first guesses to tune by playing.

**The stove: flip it.** A steak cooks one side at a time, about 40 seconds a side. In the strip, you see the steak side-on,
with the brown creeping up from the pan. **Click the steak (or drag the tongs) to flip it** when the brown reaches halfway.
A knob on the stove sets the heat, low, medium or high: higher is quicker, with a shorter gap before it burns. **Take it off**
when both sides are done. How even the two sides are is what's recorded.

**The fryer: lower, shake and lift.** **Drag the basket down** into the oil to start, or click it. About halfway, the chips
start to clump, shown in the strip: **shake the basket** with a few quick clicks or a wiggle, and they separate. Unshaken
chips cook unevenly, which is recorded. **Lift the basket** when they're golden, and it hangs to drain for a moment, then tips
into the hotbox. Wings are the same, with no clumping, but they take longer and need to be turned once.

**The oven: turn the tray.** Put things on the tray and close the door. Through the glass, in the world, you can see them
colour. The back of an oven runs hotter, so things at the back colour first: **open the strip and turn the tray** about
halfway through, so everything colours evenly. **Pull it out** when it's golden. Toasties take about 50 seconds, pies about
90, and a lasagne about 3 minutes.

**The microwave: no moment.** Put a frozen meal in, click, and it hums. It **dings** when it's done and waits. It never
burns anything. It's quicker than the oven (a lasagne in about a minute) and needs no attention, and the record notes it was
microwaved. It also **reheats** hot food that's gone cold, once. *(owner: frozen meals heat in the oven or microwave; my call:
no strip, so one station is plain on purpose)*

**The prep table: plating.** Steak and chips is put together at the prep table, as a one-serving build on the prep board: the
plate, the steak, the chips, done. It's quick, a few clicks. *(my call: the owner's "put them together" happens where
food is already put together)* The ham, cheese and tomato sandwich and the cut chips are new prep-table lots, made the way
the cold dishes are now.

**The hotbox: no moment.** Load it from your hands or straight from the fryer. Anyone takes from it, players and staff, as
from a fridge. It shows its trays through the glass.

### Cooked to order, and kept warm

- **Kept-warm dishes** (hot chips, wings, meat pies) are cooked in batches and loaded into the hotbox. They sell from there,
  as cold dishes sell from the fridge.
- **Cooked-to-order dishes** (steak and chips, toastie, lasagne) are cooked when ordered. The hotbox won't take them.
- **Ordering them is the business-management design's.** What this design needs from it: a driver who orders a cooked-to-order
  dish waits longer for it, about **4 minutes** *(my call)*, and the Orders list can ask any dish what's next (below). If this
  is built before the business-management design, those dishes are ordered at today's counters, and the driver waits there with
  that longer patience.
- **Cooking ahead doesn't break anything.** You can cook a steak before anyone orders it. It goes cold in an hour, so it's a
  gamble, not an exploit.

### Who wants what

Each hungry driver still wants two dishes, and stops if either is on an open menu. Which two now depends on the time of day
*(my call, for the balance reviewer)*:

| Time | More likely to want |
|---|---|
| Breakfast | Toasties, meat pies, hot chips |
| Lunch | Cold dishes, sandwiches, toasties, snacks |
| Tea | Steak and chips, lasagne, wings, hot chips |
| Other times | Anything, evenly |

Any dish can still come up at any time. So a menu that suits the hour draws more people, and nobody needs every dish.

## Food that keeps

### Age

- **Every food has an age,** kept by the host: produce, bought ingredients, cut chips, dishes, everything with the Food or
  Meal tag. *(owner)*
- **Where it sits changes how fast it ages.** Each food has a life for each place it can be:

| Food | On a shelf, in a crate or in hand | In a fridge | In a freezer |
|---|---|---|---|
| Lettuces, radishes, strawberries | 3 days | 6 days | – |
| Tomatoes, loaves, wraps | 4 days | 8 days | – |
| Pumpkins, pineapples, potatoes | 10 days | 10 days | – |
| Cold dishes, the sandwich, cut chips | goes off overnight | to tomorrow night *(today's rule, kept)* | – |
| Steak, wings, ham, cheese | 1 day | 3 days | 30 days |
| Frozen chips, pies, lasagne | thaws, then 1 day | 2 days | 30 days |
| Rotten food, burnt food | forever | forever | – |

  *(my call, agreed by the owner. "Days" are game days, about 24 real minutes each, and the night counts too.)*
- **The age is a share of its life used up.** Each game hour, food uses up a share of its life according to where it is now.
  So a tomato that spends a day on a shelf and then goes in the fridge has a quarter of its life gone, and the rest goes half
  as fast. *(my call)*
- **When its life runs out, it turns into rotten food,** in the same slot, the same count. *(owner)*

### Staying hot

Hot food has a second clock: how long it stays hot.

| Where | How long it stays hot |
|---|---|
| In your hands, on a plate, on a bench | About 1 game hour (a real minute): plenty to plate it and carry it out |
| In the hotbox (chips, wings, pies only) | About 6 game hours |
| Back on the station | It's cooking again, so it'll overcook |

- **Gone cold, it can't be served.** Reheat it once in the microwave and it's hot again, or bin it. *(my call)*
- **It also ages** like any food, and goes off overnight unless it's in a fridge.
- **A hot snack left in the hotbox past its time** has dried out, and turns into rotten food. *(my call: one kind of waste,
  not three)*

### Stacks

- **Food stacks with the same food made or picked on the same day.** Today's tomatoes stack together; yesterday's sit beside
  them. When two stacks of the same day meet, the stack takes the older share used, so nothing gets fresher by stacking.
  *(my call, agreed by the owner)*
- **Hot food stacks only in the hotbox,** with the same food that went in within the same game hour. *(my call)*
- **Rotten food and burnt food stack with any rotten or burnt food.**
- **Taking food takes the oldest first,** everywhere: the prep table, the stations, staff, serving. That's today's fridge rule,
  "yesterday's plates go first", made general. *(my call)*
- Rotten food can't be sold, cooked, or put on the sign, and drivers never buy it.

### The bin

- **A wheelie bin** you build. Click it with rotten or burnt food in your hands or hotbar, or drag it there from a storage
  panel, and it's gone. *(my call)*
- **The Stocker throws it out:** when there's rotten food in storage they look after, they carry it to the nearest bin
  between other jobs. Counter and prep staff do the same in quiet moments. *(my call: so the bin isn't a chore)*
- **The morning card** says how much went rotten and how much burnt, instead of today's "thrown out".

### Where food can go

- **Fridges take any food,** not only dishes. *(my call: otherwise the fridge can't keep your tomatoes)*
- **Freezers take raw meat, cheese and frozen food.**
- **The hotbox takes hot chips, wings and meat pies,** hot.
- Storage that's set up by tag (the Storage app) keeps working: the new foods have the Food or Meal tag, and frozen food has a
  new Frozen tag.

### What you see on a food

*(owner: "food should have indicators as to where they should be kept, how long it has left, etc"; my calls for how)*

- **A small mark in the corner of its slot** says where it should be kept: a fridge, a snowflake for the freezer, or a flame for
  the hotbox. No mark means a shelf is fine. The mark is bright when it isn't where it should be, and faint when it is.
- **A thin line along the bottom of the slot** shows how much life is left, going from green through yellow to red. For hot
  food, a second line shows how long it stays hot.
- **Hover over it** for pixel words: "Keep it in a fridge. Good for about 2 more days." "Hot for about 3 more hours." "Rotten.
  Throw it in a bin."
- **It's drawn the same everywhere a food is shown:** the hotbar, the backpack, storage panels, the prep strip, and in your hands.
- **The Storage app** marks storage holding food that will go off before tomorrow. *(my call)*
- **On the station itself, in the world,** there's no line or number: you read the food. *(my call)*

## Staff

*(my calls)*

- **A new job, Cook,** at a chosen station: a fryer keeps its hotbox topped up; a stove or oven cooks what's been ordered.
- Staff are slower, as at the prep table: they wait out a bar for each thing, half again as long as a practised player.
- **Staff never burn food and never overcook it.** They take it out on time. They're slow, not careless. *(my call: staff
  repeat, and a staff burn would be a punishment nobody chose)*
- Staff never change the menu, as now. A player stepping up to a station comes first, as at the prep table.
- The staff cap of two hires stays.

## Playing together

- **Everything is on the host,** as the kitchen is now: what's on each station, how cooked it is, who put it in, every food's
  age. Every PC draws the cooking from what the host sends, and runs it on between messages, the way a workbench's bar does now.
- **Four to ten friends.** A busy kitchen has one person on the fryer, one on the stove, one plating, one carrying, and someone
  growing the potatoes. A big crew builds a second stove. Each station's strip is one person at a time, but anyone can put food
  in or take it out.
- **Solo.** One cook can run the fryer and the pan together, and the microwave and hotbox take the strain. A solo player can
  leave cooked-to-order dishes off the menu, or hire a Cook.
- **Joining midway:** you see what's on every station, as it is, and hear the alarm if it's going.
- **Leaving midway:** what you put on a station stays there and keeps cooking. A friend can save it. If nobody does, it burns,
  and the morning card says so.
- **Old saves:** everything already stored starts fresh on the day the save is opened. A fridge's old "yesterday's" count
  becomes half its life used. No stations exist yet, so there's nothing else to carry over.

## What's recorded for quality later

Every minigame records **how well it went**, as a number from 0 to 1, on what it makes: the prep table's cut ratings, how
even a steak's sides are, whether chips were shaken, whether the tray was turned, whether it overcooked, whether it was
microwaved or reheated. When stacks merge, the number is averaged by count. Nothing shows it or uses it. The quality design
decides what it means and how it's kept. *(my call: a placeholder, so the quality design starts with real numbers)*

## For the Orders list

Each dish has a route, as data: the steps, each at a kind of station, taking some things and making one. For example:

```
steak_and_chips: [
  {at: "stove", takes: {steak: 1}, makes: "cooked_steak"},
  {at: "prep_table", takes: {cooked_steak: 1, hot_chips: 1}, makes: "steak_and_chips"},
]
toastie: [{at: "oven", takes: {ham_sandwich: 1}, makes: "toastie"}]
```

From that, one shared rule answers "for this order, what's next?": **Ready** if a plate exists (in the hotbox, a fridge or
someone's hands), **Needs making** with the next station and what it needs, or **Can't make** with what's missing. The
business-management design's Orders list reads that rule. It doesn't need to know about stations.

## Building it in steps

Each step can be played and reviewed on its own. *(my call)*

1. **Food that keeps.** Ages on every food, stacks by day, rotten food, the bin, fridges taking any food, the freezer, the marks
   and lines on every food slot, the morning card, staff throwing out, old saves.
2. **The station system, with the fryer and the hotbox.** Potatoes as a crop, cut chips at the prep table, hot chips, wings,
   Hollis's and Hillcrest on the phone, the stages and burning, the smoke alarm, staying hot, the Cook staff job at the fryer,
   dish routes and the "what's next" rule, who wants what by time of day.
3. **The stove and the oven.** Steak and chips plated at the prep table, the ham, cheese and tomato sandwich, toasties,
   cooked-to-order patience, the Cook job at the stove and oven.
4. **Frozen meals and the microwave.** Snowy's on the phone, frozen chips, pies and lasagne, reheating.

## Left to the builder

- Exact pixel looks for the stations, foods, marks and lines, all in the game's pixel style and pixel text.
- The sounds: start from what exists (`sizzle`, `chop`, the prep sounds). The smoke alarm and the microwave's ding are new.
- How the host sends ages without sending every slot every hour: for example, only when a food crosses a step the lines show,
  with each PC running it on between.
- Exact cooking times, the heat knob's speeds and the stages' edges, tuned by playing within the gaps above.
- How the night's skipped hours count for ages: as the hours from when the day ends to the morning.
- Where the new builds sit in the build tray's Kitchen category.

## Stay clear of

- Counters, queues, tickets, the menu board's place, and the Y screen: the business-management design is changing them.
