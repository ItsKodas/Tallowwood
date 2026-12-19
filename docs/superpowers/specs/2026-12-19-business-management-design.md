# Business Management: serving at counters, the Y screen, and signs that promote

Status: **talked through with the owner on 19 December 2026, not yet approved.** The parts the owner chose are marked
*(owner)*. Parts marked *(my call)* are mine, for the owner to change. Review findings will be added at the end.

## The owner's request

In their words, lightly tidied:

> Instead of managing if a store is open/closed, what is being sold, reserves, menu items for food: when inside a zone,
> you can press Y to manage that zone (key hint somewhere when in a zone). This opens a UI that shows you each counter.
> From now on, instead of customers just grabbing items and buying them, they'll go to a counter/bell after grabbing their
> item, and an employee or player serves them. In the zone management UI you set what is being served in that zone; there
> should be no limit to how many different things can be sold. Maybe the current Business app could be replaced with Y
> having a full UI for this, and maybe instead of zone management we call it Business Management. This UI can also include
> employees, when they work, all that stuff, and I should be able to assign an employee to a zone or a specific job. So
> during quiet times an employee just does what's needed: if a customer is there they serve them; once it's quiet they
> restock shelves, prep food, etc.
>
> The signs and menus become more of a promotional thing. On the main sign next to the highway you pick up to 3 things
> you're selling to advertise, which makes people more likely to buy them. The normal menu board promotes 1 meal as an
> image, like the main sign, and raises the odds of it being bought. Menu signs could also persuade customers who came
> just for materials or the rest area to go and order a meal afterwards.
>
> When serving customers, they should have little timers above their heads, so you can see how long before they get
> impatient and leave.

Later in the conversation they added counters that only take orders (a restaurant), an Orders list, table service, a
way to tell a customer something has run out, and markers over customers and over where to get their order.

## Why

Running the place is spread across a road sign panel, menu boards, storage panels and the phone's Business app, and goods
sell with nobody there: a driver walks to a crate and money appears. The owner wants running a shop to be hands-on (someone
at the till, serving the person in front of them) and wants every business decision in one place. *(My reading of the
why; the owner agreed with the summary of the idea and didn't correct it.)*

## Goals

- **One place to run the business:** Y opens Business Management, with every counter, what each sells, staff and the sign.
- **People are served.** Drivers pick up goods and pay at a counter, served by a player or staff, or pay at an honesty box.
- **You can see who's waiting and for how long:** what they want and a timer over their heads.
- **A restaurant mode:** counters that only take orders, a shared Orders list, food carried to the table.
- **Signs promote rather than gate.** One road sign opens and closes the place and shows its name; it and the menu
  boards push chosen things.

## Non-goals

- New foods, stoves, ovens, fryers, burning or shelf life. A separate design, being brainstormed in its own session,
  covers those. This design treats dishes as data: a dish says where its plate
  is or which station makes it, so the Orders list can say what's next.
- Prices you set. Prices stay fixed.
- Quality, trade levels or reputation.
- Beds. The staff cap is meant to grow with beds, but beds aren't built here.
- Changing how storage, zones, tags or the Storage app work, apart from what's listed below.

## Anti-goals (it fails if this happens, even if it works)

- **A solo player can't earn while out in the garden.** The honesty box exists for this.
- **The first ten minutes stop working.** A new crew with a road sign, an honesty box and a crate sells straight away.
- **The till becomes a chore one friend is stuck with.** Serving is quick, staff take it over, and the honesty box covers
  quiet shops.
- **It looks like PlateUp or Overcooked.** Timers over heads and an Orders list are close to their look. We stay our own by
  keeping the orders in plain words, never a strip of tickets across the screen, and by the place around the kitchen
  (see "Games close to this").
- **Y becomes a screen someone has to live in.** It's a few clicks; defaults work without opening it.

## What the owner decided

1. **Y opens Business Management** for the zone you're standing in, with a key hint while you're in a zone. *(owner)*
2. **Every sale in a zone with a counter or bell is served.** Drivers pick up their goods first, then queue at a counter
   or bell and are served by a player or staff. *(owner)*
3. **A zone with no counter or bell sells through an honesty box.** Drivers pick up their goods, walk to the box, drop in
   their cash, and leave. *(owner)*
4. **What's sold is set in Y, with no limit** to how many different things. *(owner)*
5. **The road sign is required**, and nothing has to be on it for drivers to stop. **Only one** can be built. **It opens
   and closes the whole plot.** It shows the business's name, and **REST AREA by itself** when there's a rest area.
   *(owner)*
6. **Each counter has a switch: Take and serve, or Take orders only.** Take and serve works as counters do today. Take
   orders only puts the order on a shared **Orders list** at the bottom left, oldest first, showing everyone whether the
   meal is ready or needs making; someone makes it, and someone carries it to the customer. *(owner)*
7. **Where the customer waits:** ordered outside, they sit at the closest seating area or stand nearby. Ordered inside a
   building, they take a seat in that building, and fall back to elsewhere if there's none. *(owner)*
8. **Running out:** you can tell a customer you can't make what they ordered, and they choose something else. *(owner)*
9. **Timers over customers**, plus **markers** showing what they want and where to get or make it. *(owner)*
10. **The Y screen is a panel in the middle of the screen with tabs** (mock-up A), and the **timer is a ring** (mock-up
    A). *(owner)*
11. **Staff: three to four at most for now, growing with beds later.** Staff can be put on a zone or a specific job.
    *(owner)*
12. **The road sign promotes up to three things; a menu board promotes one meal with its picture**, and can tempt people
    who came for goods or a rest into ordering a meal. *(owner)*
13. **It comes in three steps**, each played and reviewed before the next: Business Management, restaurant service,
    promotion. *(owner)*

## Approaches

1. **Use the meal queue for everything (chosen).** Counters and bells already have a queue of five, patience, the ding, a
   ticket, and counter staff who serve and help in quiet moments. Goods buyers join the same queue and pay when served;
   the honesty box is a till nobody stands at. Take orders only adds an Orders list kept in the saved world. One set of
   rules, and the tests the kitchen already has keep holding.
2. **Pay at the shelf, with the counter only for show.** Cheapest, but it drops the serving the owner asked for.
3. **A new shop system beside the kitchen's.** It would copy the queue, patience and staff code, and the two would drift
   apart.

The owner said to write it up this way after seeing these.

---

## Step 1: Business Management

### Words used here

- A **till** is anything people pay at: a **counter**, a **service bell** or an **honesty box**.
- A **zone** is a shop zone as today (`state.zones`). The **back store** is storage outside every zone, and never sells.

### The road sign

- **One per plot.** *(owner)* The build menu refuses a second one, planned or built: "There's already a road sign." It
  still goes by the road, as today.
- **Required for anyone to stop and buy.** With no finished road sign, drivers drive past. Nothing has to be listed on it.
  *(owner)* That includes hungry drivers, who today decide at a counter without any sign: they now decide at the road
  sign, as goods drivers do. *(my call, after the builder check: one rule for everyone)*
- **Open and closed for the whole plot.** *(owner)* `state.is_closed` stays one switch, set from Y's Sign tab or by
  clicking the sign (F), which opens Y on the Sign tab. *(my call)* While closed:
  - nobody stops to buy: no goods drivers, no hungry drivers, and no rung contacts, as today;
  - people already queueing or waiting for food are still served; nobody new joins a queue *(my call)*;
  - **resting drivers still stop**, as the rest area works while the shop is closed today. They only give through the
    donation box. *(my call)*
- **What it shows:** the business's name, which is the save's place name (`state.place_name`), so there's nothing new to
  type *(my call)*; **REST AREA** underneath, by itself, whenever the plot has a rest area *(owner)*; and, from step 3, up
  to three promoted things. With no place name it shows "OPEN" or "CLOSED" only.
- **When REST AREA shows:** by the rule the REST AREA board uses today, a free seat at a good spot (`rules/rest.gd`), but
  with no switch: it's on whenever that's true. *(my call)* The board's switch and the sign's `rests` field go.
- **The sign no longer sells.** Zones no longer grow from it (they grow from tills, below), and it may stand outside every
  zone.
- **Keep back** moves to Y (below). The sign's own panel goes; F on the sign opens Y.

### Tills

**Counters and service bells** work as today (`rules/dishes.gd`): a front, a queue of up to five, the spot behind where
the server stands.

- **No menu board is needed.** A till sells what its list in Y says. *(my call: Y holds what's sold now, so the four-tile
  menu board rule goes.)*
- **Each till has its own list** of what it sells: goods and dishes, any number. *(owner: no limit)* The zone sells
  everything on its tills' lists. *(my call: per till, so a café counter and a produce bell in one zone can differ, as in
  the mock-up the owner chose)*
- **Each counter and bell has an Open switch** in Y, on by default. *(my call: today a menu board can close one counter
  while the rest stay open, so a solo cook can stop taking orders without closing the whole plot. The road sign still
  closes everything.)*
- **What a new till starts with** *(my call, after the builder check)*, so a crew that never opens Y still sells:
  - an **honesty box** starts on **Everything here**: every good in its zone's storage that's to spare (keep back still
    counts). It works like a storage's "Anything" chip: picking any single thing turns it off, and turning it back on
    clears the single things;
  - a **counter or bell** starts with **every dish**, and no goods, so a café counter never sells its own ingredients by
    surprise. Goods are added in Y.
  - A till whose list is empty says so in Y ("Sells nothing yet").

**The honesty box** is new:

- A small build in the B menu's Selling tab, **4 wood**, like the donation box. One tile, no front or queue. *(my call)*
- It sells **goods only**, never dishes, from its own list in Y. *(my call: meals need someone to hand them over)*
- It holds the cash until someone empties it (F on it, as the donation box), and it then goes into the shared wallet.
  **At the end of each day, whatever is still in it goes into the wallet** and counts in the morning's profit, so a missing
  friend's shop still pays. *(my call)* Staff never empty it.
- **Not everyone pays in full.** Most do, some pay half, and a few pay nothing. *(my call; starting figures for the
  reviewers: 80% full, 15% half, 5% nothing, about 87% on average)* That's the cost of not serving; drivers buy at the
  same pace as at a counter.
- Drivers sometimes leave a note in it, as in the donation box, from the same kind of lines. *(my call)*

**Zones grow from tills.** Everywhere the zones rules (`rules/zones.gd`, `sim/zoning.gd`) say "a sign, counter or bell",
read **"a counter, bell or honesty box"**. A zone with no till sells nothing; Y and the Storage app's zone panel say
"Nothing sells here: add a counter, bell or honesty box".

### How a goods driver buys

1. They stop as today, if the road sign is up, the place is open, there's parking, and something they want is **on
   offer**: on an open till's list in some zone, with stock to spare in that zone (keep back counts, as today).
2. They walk to storage in that zone holding it, stand a moment, and pick it up: you see them carrying it, as shoppers
   already do (`carries`). How many stays as today.
3. They take it to a till in the same zone whose list has it: the nearest open counter or bell with room in its queue,
   else an honesty box. *(my call: a counter first if there is one, since that's why it was built)*
4. **At a counter or bell** they queue. At the front, a player behind it presses F (no plate needed for goods), or counter
   staff serve them after the usual moment. They pay, the ca-ching plays, and they head back to their car (or sit a while,
   as today).
5. **At an honesty box** they stand a moment, drop the cash in, and go.
6. **If they give up** (the ring runs out, as patience does now), they put the goods back and leave with a giving-up line,
   counted as today (`today.gave_up`).

**When goods leave storage:** at payment, not when they're picked up. *(my call)* The shopper carries a look-alike. That
way a save, a host crash or a giving-up driver never loses goods, and no "put back" is needed. If, by payment, the zone
can no longer spare them (a friend took the last of it), they buy what's left and pay for that, or leave politely with
"Oh, you're out", not counted as giving up.

**Patience** for goods buyers is the same as for meals today: 90 seconds at the front, longer further back. *(my call)*

### How a hungry driver buys (Take and serve)

As today, except that what they can order comes from the counter's list rather than a menu board. They stop if a
dish they want is on an open counter's list. The ticket, the bell's ding when nobody's behind it, serving with the plate,
paying, then eating at the best seat: all unchanged.

### Timers and markers over customers

- **Over everyone in a queue**: what they want (the item's or dish's icon *(my call: icons are small and read at a
  distance, where pixel words over heads would crowd the view)*) and a **ring** beside it that empties as patience runs
  out, yellow then red at the end. *(owner: ring)*
- Only while they're queueing or waiting for food, never while they shop or eat. *(my call)*
- Everyone sees them. They're drawn from what each PC is already sent about people, plus how much patience is left.
- Hidden in build mode and while a panel is open, as storage markers are. *(my call)*

### The Y screen

A panel in the middle of the screen, as the backpack screen is. *(owner: mock-up A)*

```
┌──────────────────────────────────────────────────────────┐
│ < Cafe >   zone 2 of 3                   OPEN    $1,240  │
│ [Counters] [Staff] [Sign] [Today]                        │
│ ┌──────────────────────────────────────────────────────┐ │
│ │ Counter by the window          2 waiting     [Open]  │ │
│ │ Sells: [Garden salad] [Fruit cup] [Tomatoes] [+ Add] │ │
│ └──────────────────────────────────────────────────────┘ │
│ ┌──────────────────────────────────────────────────────┐ │
│ │ Honesty box                                          │ │
│ │ Sells: [Pumpkins] [Lettuces] [+ Add]                 │ │
│ └──────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────┘
```

- **Y** opens and closes it. It's a new rebindable action, "Business", in the Panels group (`view/keys.gd`), heard on
  foot. Esc closes it too. On your own, it pauses the game like the other menus. *(my call)*
- **Which zone:** it opens on the zone you're standing in. Outside every zone it opens on the zone nearest you, or with no
  zones at all, on the Sign tab. The arrows beside the name go through the zones. *(my call)*
- **The hint:** while you stand in a zone with nothing else open, a small line at the bottom says "[Y] Cafe", using the
  key's cap from `Keys.cap`. *(my call)*
- **Counters tab:** one card per till in the zone, named by kind and where it is ("Counter by the window", "Service
  bell", "Honesty box"):
  - how many are waiting;
  - the **Open** switch (counters and bells);
  - **Sells:** chips for each thing on its list; clicking a chip takes it off. **+ Add** opens a grid of icons for
    everything that till can sell (goods for an honesty box; goods and dishes for counters and bells), as the Storage
    app's item grid does. *(my call)*
  - Clicking an item on a list also shows its **Keep back** amount with - and + (Shift for 10, Ctrl + Shift for 100).
    Keep back works exactly as today (`state.keeps`, the same for every zone). *(my call: it's about what's sold, so it
    lives beside it)*
  - From step 2, the **Take and serve / Take orders only** switch.
- **Staff tab:** one row per person, everyone on staff, whichever zone is showing:
  - face, name, hours and what they cost a day, as the Business app shows today;
  - **Works in:** a zone, or **Anywhere** *(owner: assign to a zone)*;
  - **Job:** **Whatever's needed**, Counter, Prep or Stocker *(owner: assign a job, and do what's needed in quiet
    times)*;
  - **Show me where** for a Counter or Prep job, as today;
  - From and For, with - and +, as today; **Let go**.
  - Below the rows, the line about Help Wanted and wages that the Business app shows when nobody works here.
- **Sign tab:** **Open / Closed** for the whole plot, the name it shows (the place name; renaming stays where it is),
  and whether REST AREA is showing and why not ("No free seat at a good spot"). From step 3, the three promoted things.
- **Today tab:** money, taken today, yesterday's profit, and today's wages so far. *(my call: what the Business app
  shows now)*
- Anyone in the crew can change anything, as with the Business app and the Storage app. Changing a till's list or Open
  switch shows a line to everyone: "Sam changed the Cafe". *(my call, as zones do)*

**The phone's Business app goes.** *(my call; the owner suggested it)* The phone keeps Delivery, Contacts, Parking and
Storage. Clicking a Help Wanted sign opens Y on the Staff tab.

### Staff

- **At most four for now.** *(owner: three to four; four is my call, for the reviewers to check against wages)*
  `Staff.MOST` goes from 2 to 4. Beds will raise it later.
- **Hiring, pay and hours stay as today:** Help Wanted applicants, offering work to a contact, $6 an hour from the shared
  wallet at the end of the day, eight hours at most, leaving if they can't be paid.
- **Works in** a zone means they only serve, stock and prep for that zone. **Anywhere** means any zone, nearest first.
  New hires start on Anywhere. *(my call)*
- **Jobs:**
  - **Whatever's needed** *(new; my name for the owner's "just does what's needed")*: serves anyone waiting at a till in
    their zone with nobody behind it; when nobody's waiting, restocks (as the Stocker does); when there's nothing to
    carry, preps what's wanted. Called back to a till the moment someone queues, as counter staff are now. New hires
    start on it. *(my call)*
  - **Counter:** stands at their till (Show me where) and serves; helps carry in quiet moments, as today. Serves goods
    and dishes alike.
  - **Prep:** makes what their zone's tills sell, as today (`wanted_dish`, now from tills' lists).
  - **Stocker:** carries goods into their zone, as today.
- **A player always comes first**, as today: staff step aside from a till or table a player is at.
- Staff never change what's sold, open or close anything, or empty the honesty box.

### What happens to old saves

Old saves load and keep selling what they sold. *(my calls throughout)*

- **No road sign** (a café-only plot can have none today): nobody would stop, so the save gets the sign's materials (5
  wood, 2 sticks) on a pallet by the road, and the morning card says once: "Drivers need a road sign now. Put one up by
  the road." *(my call, after the builder check: placing a sign for the crew could land somewhere they don't want it)*
- **Several road signs:** the oldest stays the road sign. The others are taken down, and their wood and sticks go to the
  back store (as a pallet beside the road sign if there's no room). The morning card says so once.
- **What signs sold:** each zone that had a selling sign gets a **free honesty box**, placed on a free tile next to where
  the sign stood (or anywhere free in the zone), with the sign's goods on its list. So goods that sold self-serve still
  do. A zone with a counter as well gets the box too: its counter starts with only its dishes.
- **Menu boards:** each board's dishes go onto the list of the counter or bell it served, and its OPEN or CLOSED becomes
  that till's Open switch. The board stays, as decoration until step 3.
- **The sign's REST AREA switch** goes; REST AREA now shows by itself.
- **Staff** keep their jobs and posts and start on Anywhere.
- A zone that grew from a sign and now has no till keeps its tiles, sells nothing, and says so.

### Playing together

- Everything runs on the host, as now: tills' lists, Open switches, queues, payment, the honesty box's cash.
- Y sends one change at a time (one item on or off one till), so two friends changing different things never undo each
  other, and every request stays small.
- **Joining midway:** tills' lists and switches are part of the world sent on joining; the queues and rings show as they
  are.
- With four to ten players there are more hands to serve: two counters mean two queues, and anyone behind a counter
  serves it. Nobody has to be the till person, because staff and the honesty box cover.

---

## Step 2: Restaurant service

**When it's built** *(my call, after the builder check)*: step 2 is planned once the hot food design is approved, because
hot dishes may wait somewhere other than a fridge (a warmer, the stove) and be made somewhere other than a prep table.
Step 2 reads both through one small question each dish answers: **where are its ready plates, and which station makes
it.** Today that's "a fridge" and "the prep table". Step 1 doesn't depend on the hot food design and goes first.

### Take orders only

- A switch on each counter and bell in Y: **Take and serve** (today's behaviour) or **Take orders only**. *(owner)*
- **At a Take orders only till**, the customer at the front orders one dish. The server (a player pressing F, or counter
  staff) takes it, and it goes on the **Orders list**. They don't pay yet. *(my call: they pay when the food reaches
  them, as today, so a meal that never comes costs them nothing)*
- **Goods at a Take orders only till** are served and paid at the till as usual; only dishes go on the Orders list.
  *(my call, after the builder check)*
- They then go and wait *(owner)*:
  - **ordered inside a building** (the till's queue is on a building's floor): the best free seat in that building, or,
    with none, elsewhere as below;
  - **ordered outside:** the best free seat nearest the till *(owner: the closest seating area)*, by the rest area's
    rules;
  - **no seat at all:** they stand near the till, out of the queue.
- **Patience while waiting for food** is longer than in a queue (starting figure 150 seconds, longer at a good seat),
  shown with the same ring. *(my call, for the reviewers)* At the end they leave with a giving-up line, and their order
  comes off the list.

### The Orders list

- **Bottom left of everyone's screen**, while there are any orders. Oldest first. *(owner)*
- Each line: the dish, **where the customer is** ("Table by the fire", "Inside", "Standing by the counter"), and its
  state *(owner: whether it's made or needs making; the three states are my call)*:
  - **Ready:** a plate of it is in a fridge the till can fetch from, and no earlier order has claimed it;
  - **Make it:** no plate, but a prep table in the zone has what it takes;
  - **Out of it:** neither.
- At most six lines show, then "+3 more". *(my call)* Words only, in pixel letters; no strip of ticket cards and no
  timers on the list (the timers are over the customers). *(my call, to stay away from PlateUp and Overcooked)*
- It's part of the saved world (a new field; `state.orders` is already taken by phone deliveries), so friends joining midway see it. Orders come off when served, given
  up on, or when the day ends.

### Markers for orders

- **Over the customer:** the dish's icon and the ring, as in step 1. *(owner)*
- **Over where to get it:** while an order is Ready, a small "dish" tag over the fridge holding its plate; while it's
  Make it, a "Make: Garden salad" tag over the prep table that can make it (later, whatever station the hot food design
  names). Everyone sees them, hidden in build mode, as storage markers are. *(owner: indicators on the storage; the look
  is my call)*

### Carrying it over

- Pick up the plate from the fridge as today, walk to the customer, and press F facing them. They pay, the ca-ching
  plays, the order comes off the list, and they eat where they are. *(my call)*
- Only the customer whose order it is takes it: F on someone else says "That's not theirs". *(my call)*

### Running out *(owner: a way to say we can't do that)*

- **At the till:** if the customer at the front wants something that's **Out of it**, the server sees "Out of that" on the
  ticket and presses F to tell them. They pick another dish from the till's list that isn't out; if every dish they'd
  have is out, they leave politely ("No worries, another time"), **not** counted as giving up. *(my call)*
- **After ordering:** if an order turns to Out of it, anyone can go to that customer and press F to tell them. They choose
  again, and the new order keeps their old place in the list, or they leave politely. *(my call)*
- Staff do both by themselves. *(my call)*

### Staff in a restaurant

- **Counter** staff at a Take orders only till take orders; when nobody's queueing, they carry Ready orders to tables
  before helping with stock. *(my call)*
- **Prep** staff make what's on the Orders list first, oldest first, then stock up the fridge. *(my call)*
- **Whatever's needed:** take an order, then carry a Ready one, then make one, then restock. *(my call)*

### Old saves and playing together

- Old saves have no Take orders only tills and no orders; nothing changes for them.
- Orders, their states and who's carrying what run on the host and are sent to everyone, as tickets and plates in hands
  are now.

---

## Step 3: Promotion

### The road sign's three things

- In Y's Sign tab, pick **up to three things** to promote, goods or dishes, from what any till sells. *(owner)* They show
  on the sign under its name, as its three lines do today, in pixel letters.
- A promoted thing only lights up while it's on offer (on an open till's list with stock), as the sign's lines light up
  today. *(my call)*
- **What it does** *(owner: more likely to buy)*. Today a passing driver always stops if any of their wants is on offer,
  so there's no stop chance to raise. Instead *(my call, after the builder check, so no save earns less than now)*:
  - a passing driver who reads the sign may **add a promoted thing to their wants** (starting figure: 1 in 4 for each
    lit promoted thing), so more of them stop;
  - a driver who stops buys a promoted thing **first** if it's among their wants.
  - Hungry drivers work the same way with a promoted dish.
  The balance reviewers set the final figure.

### The menu board

- A menu board shows **one meal, as its picture**, chosen in Y on the counter card it serves (the counter or bell nearest
  its front, as today's four-tile rule). *(owner)*
- **What it does:** hungry drivers at its till are more likely to order that meal (starting figure: twice as likely).
  *(owner, figure my call)*
- **Tempting others:** a driver who stopped for goods or a rest and walks within a few tiles of a menu board may decide to
  order its meal after their errand (starting figure: 1 in 5), if its till is open and the meal isn't out. They join the
  queue like a hungry driver. *(owner, figures my call)*
- A board with no meal picked, or whose meal isn't on its till's list, shows blank and does nothing.

### Old saves

Old menu boards start with the first dish on their till's list. The road sign starts with no promoted things.

---

## Part 1 of the game plan

These lines change, with the owner's approval of this design, and are dated 19 December 2026 in `docs/game-plan.md`:

- *"Drivers only stop once a sign advertises what you're selling."* becomes: **One road sign, required for anyone to stop,
  opens and closes the whole place. It shows the place's name and REST AREA when there is one, and promotes up to three
  things. What's sold is set per counter in Business Management (Y).**
- *Part 1, 18 December, shop zones:* "storage outside every zone is the back store, which never sells" stays. Add:
  **A zone sells through its counters and bells, served by players or staff, or through an honesty box.**
- *Part 2 lines this replaces* (the owner's to change without a dated Part 1 entry, but noted): the Sign's three lines
  that "decide who stops" and repainting only at the Last Table; "We keep pictures of the dish and draining timers off
  the order tickets" (PlateUp row in "Games close to ours"), now: timers over customers, not on tickets; the honesty box
  "at about half speed", now: full speed, with some drivers paying short; and the kitchen design's "at most two" staff.

## Games close to this

| Game | What's similar | What keeps us different |
|---|---|---|
| **PlateUp!**, **Overcooked** | Patience timers over customers, orders to make and carry to tables | Our orders are a plain list in words, with no ticket strip and no timers on it; the restaurant is one shop on a plot with a road, a garden and goods counters; staff and the honesty box mean nobody is stuck at the pass |
| **Supermarket Simulator**, **Highway Station Simulator** | Customers carry goods to a till and you serve them | We never scan items one by one: one press serves a whole basket. Shelves stock themselves through staff and zones |
| **Travellers Rest** | Take orders, carry drinks to tables | Fantasy tavern; ours mixes goods, meals and a rest area on one plot |

## Left to the builder

- Where each till's list lives (`build.sells` on counters, bells and honesty boxes is the obvious place, as the sign
  used it), and the names of new requests (`till_sells`, `till_open`, `till_mode`).
- How patience left reaches clients for the ring (adding it to the packed people data is the obvious way).
- The honesty box's model and the sign's new lettering, in the game's pixel look.
- How Y's card list scrolls when a zone has many tills.
- Tests: each rule above, old-save conversion, and playing together with two PCs.
