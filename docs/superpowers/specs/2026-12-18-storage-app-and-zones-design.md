# The Storage app, and shop zones

Status: **approved by the owner on 18 December 2026** ("Approved, plan it"). Brainstormed with the owner on 17–18 December 2026, then read by a
builder check and four reviewers (scope and multiplayer, balance and fun, other games, fit with the code); their findings
are folded in and listed at the end.

The owner's request, as relayed:

> On the phone, I want an inventory managing system. Every item should be tagged with 1 or more tags; things like
> Farming, Raw, Wood, Food, Meal, Construction, etc. This update should include the phone rotating into landscape and
> filling a bit more of the screen (clean animation), so you can see the inventory management better. It will be a
> top-down view of your plot (zoomed in on you). You'll be able to see all your different storage, and click them to see
> what's in them, but also to configure them. You should also be able to highlight-select to edit multiple at a time,
> copy and paste configurations from one to another, etc. You should be able to set what is supposed to be in each
> storage, by tag or by specific items. Then scrap the current private/public system on storage in exchange for this: you
> designate areas of tiles (zones) to specific shops. [...] All the storage in that zone is now specifically for that
> store, and employees make sure to move items from other storage to the shop storage to meet what is required to serve.

## Why

In the owner's words: "Everything just feels like a mess all the time, things never feel organized, foods may not be
within range of where they need to be made for meals being served."

Today storage is used by distance: a sign sells from storage within 10 tiles, a prep table cooks from storage within 16
(30 indoors), a counter's staff fetch plates from fridges within 14. Nobody can see at a glance what is where, nothing
says what a crate is for, and food ends up out of reach of the table that needs it. Staff never carry goods, so every
shortfall is a player's walk.

The fix has two halves:

- **Storage says what it's for**, and the phone shows all of it from above, so the place can be organised in a minute.
- **A shop is an area (a zone)**, not a distance. Everything in a shop's zone is that shop's. Staff and players carry
  goods into it. Storage outside every zone is the **back store**, and the back store never sells.

## Goals

- Every item has one or more tags.
- A Storage app on the phone: the phone turns sideways and grows, showing the plot from above, centred on me. I can see
  every storage, what is in it and what it takes, and change what it takes, for one or many at once, with copy and paste.
- Storage takes **tags or single items**, and is filled until full. Nothing more (the owner: "Just what, fill it until
  full").
- Zones: painted areas of tiles, each named after the shop it is ("Cafe", "Shop"). Storage in a zone belongs to that shop.
- The back store never sells. This replaces "Make private" on storage.
- Staff carry goods: a new **Stocker** job, and counter and prep staff helping in their quiet moments (the owner:
  "Both, a stocker and staff helping in the gaps").
- Players carry goods into zones too (the owner: "Both, staff and players carrying").

## Non-goals

- **Amounts.** No "keep 40 tomatoes here", no minimums or maximums per item, no priorities per storage. Storage is filled
  until full. (Keep back at the sign stays as it is today, below.)
- **Zones for anything but shops.** No farming zones, no "dump here" zones, no zones that limit where people walk.
- **Moving meals.** Staff never carry dishes between fridges; fridges keep their leftovers (`yesterdays`) where they are.
  Fridges are never marked or tidied.
- **Belts, carts, haulage machines.** Goods move in hands.
- **New storage builds.** The existing crate, wood rack, stone bay, shelves, stockpiles and fridge are enough.
- **Changing seats.** Seats keep their own "Keep it just for us" (G) switch. Only storage loses privacy.

## Anti-goals (it fails if this happens, even if it works)

- **Food turns into a spreadsheet** (Part 5 of the game plan). The app must be a quick look and a few clicks, not a
  screen anyone has to live in. A crew that never opens it still has working shops.
- **Shops turn into restocking chores** (Part 5: "One carry fills a shelf, staff can keep shelves full, and players make
  the choices"). Players decide what goes where; staff do the carrying.
- **Someone is left out.** Anyone in the crew can open the app and change anything, from anywhere. Nobody becomes "the
  inventory person" who has to be online for the shop to work, and what matters shows up outside the app too.
- **The first shop stops working.** A new player who builds a sign and a crate beside it, or a counter, a prep table and
  a fridge a few steps apart, and never opens the phone, sells and serves as today.

## Constraints

- Host-authoritative `Homestead`: everything goes `Session.ask` → `request()` → `change()` → `apply()` on every PC.
  Changes carry `by`. Requests are capped at 2048 bytes and 30 a second; a change message at 128 KB.
- Four to six players, up to ten; anyone joining midway gets zones and storage setups in the state they're sent.
- Old saves load and keep selling what they sold.
- All on-screen words are pixel letters: short and plain, nothing overflowing at 1090x617. No he, she, they or them for a
  person in game text.
- At most two staff (`Staff.MOST`). Beds limit staff in the long run (Part 2); this design doesn't change that.
- Part 1 of the game plan says (15 December 2026) "You can keep some of anything back from drivers, and make storage
  private." This design replaces the second half. **Part 1 is changed only with the owner's approval of this design**,
  and the new line is dated.

## Approaches

**The phone's map**

1. **A flat map drawn the way the M map draws it** (`MapView`), as the Parking app's road map (`ParkingMap`) already is.
   **Chosen** (my call, the owner said "do it"): cheap to draw, already tested, and storage, zones and what's picked are
   easy to colour and click.
2. A live camera looking straight down at the real 3D world, shown in the phone. Rejected: the whole world drawn twice
   each frame, an untried pixel look at phone size, and small crates hard to click.
3. A list with no map. Rejected: the owner asked for a top-down view.

**Zones**

1. **Painted tiles**, any shape, painted with dragged rectangles. **Chosen** (my call): matches "areas of tiles", and a
   shop round a corner is one zone. Zones also **grow from the shop by themselves** (a new sign, counter or bell makes or
   joins one), so most crews never paint at all.
2. Rectangles only, one per zone. Rejected: an L-shaped shop needs two zones.
3. Zones taken from a building's floor. Not chosen as the only way: signs and stalls stand outside. Could come later.

**Where zones live**

1. **A Zones tab in the Storage app**, on the same map. **Chosen** (my call; the owner saw both tabs in the mock-up and
   didn't object): zones and storage are set side by side, and a zone's storage is right there.
2. A Zones app of its own. Rejected: two apps showing the same map.

**Phone layout**

- **Map with a panel down the side** (layout A). **The owner's pick** ("Definitely A").

**Order**

Agreed as two steps; after review, my call is to split the second, so each step can be played before the next:

1. **Tags, the Storage app and storage setups.** Players can't put in what storage doesn't take.
2. **Zones**: the Zones tab, selling and the kitchen going by zone, zones growing from shops, old saves, and the end of
   private storage.
3. **Staff carrying**: the Stocker, then helpers, tidying and the short note.

## Tags

Fixed in `Things.ITEMS` as a `tags` list on each item. Every storable item has at least one tag (a test checks).
Players can't make tags.

| Tag | Items |
|---|---|
| **Raw** | wood, sticks, stone, gravel, grass, flowers |
| **Wood** | wood, sticks, planks |
| **Stone** | stone, gravel, bricks |
| **Building** | wood, sticks, planks, stone, gravel, bricks, glass, grass |
| **Farming** | the six seeds, hoe, watering can |
| **Produce** | radishes, lettuces, tomatoes, strawberries, pumpkins, pineapples |
| **Food** | the six produce, loaves, wraps |
| **Meal** | garden salad, salad sandwich, pumpkin wrap, fruit cup |
| **Gear** | flashlight, radio, service bell, the three packs, hoe, watering can |

*(My calls:* "Building" stands for the owner's "Construction", which doesn't fit the pixel letters; Produce, Stone and Gear
are added; grass is Building because a swag is made of it.*)* New items get tags when they're added.

## The Storage app (step 1)

### Opening it

- A fifth app on the home screen: **Storage**, with a box icon.
- Opening it **turns the phone sideways while it grows**, in about a quarter of a second (eased, no bounce). Back to the
  home screen, or Close, turns it upright again the same way. Every other app stays upright. If pixel text looks bad
  while turning, the phone turns with the screen blank and the app appears once it's sideways.
- Sideways, it fills about **85% of the window's width and 80% of its height** (about 926x494 at 1090x617), centred.
  *(My call.)*
- P closes it as today. Reopening the phone comes back to the Storage app, sideways, as it does for other apps.

### The layout (A)

```
┌──────────────────────────────────────────────────────────────┐
│ [Storage] [Zones]                         4:30pm   $1,240    │
│ ┌──────────────────────────────────────┐ ┌─────────────────┐ │
│ │                                      │ │ Shelves  (Cafe) │ │
│ │   map of the plot, from above,       │ │ ▢▢▢▢▢▢▢▢  6/8   │ │
│ │   centred on me                      │ │                 │ │
│ │   zones tinted and named             │ │ Takes:          │ │
│ │   storage coloured by how full       │ │ [Food] [Meal]   │ │
│ │   friends and staff as dots          │ │ [Raw] [Wood]... │ │
│ │   picked storage outlined            │ │ 🍅 🥬 [+ Item]  │ │
│ │                                      │ │                 │ │
│ │                                      │ │ [Copy] [Paste]  │ │
│ └──────────────────────────────────────┘ └─────────────────┘ │
│ Cafe is short: 6 tomatoes. 9 in the crate by the garden.     │
└──────────────────────────────────────────────────────────────┘
```

### The map

- Drawn by a `MapView` like the Parking map, small enough for the phone. It starts centred on me, zoomed so a crate is
  easy to click.
- The wheel zooms; WASD looks around while the app is open (as the M map does). *(My call.)*
- Storage is drawn as on the M map, with a fill showing how full it is.
- **Zones** (step 2) are tinted, one colour each, with their name across them. The back store isn't tinted.
- **Friends and staff** are dots, so whoever's on the phone still sees where everyone is. *(My call, after review.)*
- A **mark** sits on storage holding something it doesn't take.
- Picked storage gets a bright outline; the pointer's storage a faint one.

### One storage

Clicking storage on the map picks it. The side panel shows:

- Its name and where it is: the zone's name, or **Back store**.
- What's in it, as stacks with counts (the world's storage panel already draws these).
- **Takes:** chips for each tag the storage could hold. Clicking a chip turns it on or off.
  - **Anything** is on for new storage, and turning any tag on turns Anything off.
  - **Single items** show as their icons beside the chips. **+ Item** opens a grid of item icons (no tree, no tick
    boxes); clicking one adds it, clicking it again beside the chips takes it off. Clicking a stack in the storage's own
    contents also offers "Only this". *(My call, after review: a grid of labels rather than a tick list keeps it quick and
    unlike other games' filter trees.)*
  - Storage takes an item if any of its tags or single items match.
  - Storage built for one kind of thing only offers what it can hold: a wood rack offers Wood and its items, a stone
    bay Stone, a fridge Meal and the four dishes. Stockpiles hold one item and have no chips.
- **Copy** and **Paste** (below).

### Many at once

- **Dragging a box** on the map picks every storage inside it. Shift-click adds or takes one away. *(My call.)*
- The panel says how many are picked ("5 picked"), what's in them all together, and the chips: on, off, or half for a
  tag some of them take.
- Clicking a chip **adds or takes away that one tag** on each picked storage, so two friends changing different tags at
  once don't undo each other. Storage that can't hold a tag (a fridge asked to take Wood) is left out, and the panel says
  so: "2 can't take Wood".
- A box's storage goes to the host in chunks, as take-down marks do (`Selection.chunks`), to stay under the request limit.

### Copy and paste

- **Copy** takes the picked storage's setup (one storage; with several picked, Copy is greyed out).
- **Paste** replaces the setup of everything picked, with the same leave-out rule.
- What's copied stays while the game is open, and is only mine.

### What a setup changes (step 1)

- Putting things in by hand (click, "Put it all in", Hold F) won't put in what the storage doesn't take: "That doesn't
  go in here." (the existing `WONT_TAKE`). *(My call.)*
- **Automatic putting away** (what a workbench makes, what comes off a wall taken down, `Pockets.give_what_fits`,
  `Making._find_room` and `store_for`, looking after the absent) **prefers storage that takes the item, then falls back
  to any storage** as today, where it gets a mark. Nothing that works today fails with "no room". *(After review.)*
- Anything in storage that it doesn't take gets a mark on the map and in its panel. Fridges are never marked.
- Taking out is never limited.

### The world's storage panel

Clicking storage in the world still opens its own panel. It gains **"Takes: Food, Raw"**, and a **Set up** button that
opens the phone's Storage app with this storage picked. *(My calls.)* Step 2 changes the privacy switch (below).

## Zones (step 2)

### The Zones tab

- **New zone** starts one, named "Shop 1", "Shop 2" and so on. Clicking its name renames it (up to 12 letters).
- **Dragging a rectangle** paints the picked zone; **right-dragging** rubs it out. Nothing is sent until the mouse is let
  go, as the Parking map's No parking drag works, and the change carries the rectangle, not a list of tiles.
- A tile belongs to one zone at most. Painting over another zone's tile moves it to this one.
- Tiles **rubbed out by hand** are remembered as **kept out** (one set for the whole plot, so no zone grows over them), and a zone growing by itself (below) never
  takes them back. Painting them in by hand clears that. *(After the fix check: otherwise a hole made by "Not for sale"
  fills again the next time anything near it is finished.)*
- **Delete zone** asks first ("Delete Cafe? Its storage goes back to the back store.").
- At most **8 zones** a plot for new zones; an old save may start with more. *(My call.)*
- Painting, "Put in Cafe" or joining that would take a zone past 600 tiles is refused: "Cafe is full (600 tiles)". A
  zone already over 600 (from an old save) can shrink but not grow.
- A zone **reaches all of itself**: its signs, counters, bells and prep tables use anything anywhere in it. A zone is
  at most **600 tiles** (about 24 by 24), so a zone stays a shop and painting the whole plot isn't a way round carrying.
  **The owner's decision** (18 December 2026: "whole zone with the 600 tile cap").
- The panel for a zone lists what's in it: signs, counters and bells, prep tables, how many storage, and the short note.
- Making, renaming, painting or deleting a zone shows a line to everyone: "Sam changed the Cafe". Storage setups don't
  (too many). *(My call, after review.)*

### What belongs to a zone

- A storage, sign, counter, bell or prep table belongs to the zone holding **its middle tile**. *(My call: one rule, no
  half-in storage.)* A bell on a counter goes with its counter (`Dishes.spot_for`); a radio-bell on a window ledge uses the
  tile on the side its queue forms.
- **Loose piles and delivery pallets never belong to a zone.** They're always back store, so a delivery that lands by
  the sign is still stocked from, and never sold. *(After review.)*
- The host keeps a tile → zone lookup, rebuilt when zones change, so nothing scans tile lists every frame.
- A zone with no sign, counter or bell in it sells nothing and isn't stocked; its panel says "No sign or counter here".

### Zones grow from shops

When a sign, counter or bell is **finished** (not when it's planned, so free plans can't use up zones), or moved:

- Its own middle tile stops being kept out, so a sign built where a "Not for sale" crate once stood still gets a shop.
- If moving it emptied a zone that removes itself (below), that happens first.
- **Within 10 tiles of a zone's sign, counter or bell:** that zone grows (the zone of the nearest such build; a tie
  goes to the older zone). **Otherwise:** a new zone is made, named "Shop 1" and so on.
  Either way the zone takes, in this order and until it reaches 600 tiles:
  1. the build's own middle tile;
  2. for a counter or bell, the middle tiles of fridges and prep tables within 14 of it (as staff fetch now);
  3. the tiles within 3 of it, so there's room round it;
  4. the middle tiles of storage within 10.

  If even the build's own tile won't fit, it makes a new zone instead.
- When **storage** is finished or moved within 10 of a zone's sign, counter or bell, or a **fridge or prep table**
  within 14 of a zone's counter or bell, and its middle tile isn't in a zone or kept out, it joins that zone (the
  nearest such build's; a tie goes to the older zone), so "build a sign, then a crate beside it" sells. A zone already at
  600 tiles doesn't take it.
- Growing and joining never take kept-out tiles or another zone's tiles.
- `by` is whoever finished or moved it.
- A zone that was made by itself, never had tiles painted in by hand (rubbing out doesn't count), and is left with no sign, counter or bell (because the
  last one was moved away or taken down) is removed, so rearranging a shop doesn't use up zones.
- If no zone can be made (8 already), the sign's or counter's panel says "Not in a shop. Make room in Storage."

*(My calls, after review: growing an existing zone stops a counter 12 tiles from the sign becoming a second shop
that can't see the first one's fridges. Zones take what's there plus a little room, not every tile within 10, so a sign
and a counter fit well inside the size limit.)*

## What zones change (step 2)

### Selling to drivers

- A sign sells only from storage in **its own zone** (replacing "non-private storage within 10 of the sign").
  `shelves_near`, `stock_near`, `on_offer`, `can_spare` and `is_sold_out` count a zone's storage. `sell()` checks again
  that the storage is still in a selling zone, as a driver may be walking over when a zone is rubbed out.
- The back store never sells. Loose piles and pallets never sell, as now.
- **Keep back** (`state.keeps`) counts the sign's zone, as today it counts the sign's reach: drivers never take the
  last kept amount in the zone. Staff carry kept goods into the zone freely, so keeping 40 pumpkins back holds 40 in each
  zone that sells them (in the shop, unsold) and the rest sell. This is how a player holds goods back now that "Make private" is gone.
  *(My call, after review and the fix check.)*
- Open and closed (`state.is_closed`) stays one switch for the whole place.
- A sign outside every zone sells nothing, and its panel says "Not in a shop".

### Counters and the kitchen

- Counter staff fetch plates from **fridges in the counter's zone, plus back-store fridges within 14** (today's
  distance), so a fridge built later just outside the zone still serves, and plates a prep table put in a back-store
  fridge are never stranded. The bell's check for whether staff could fetch it (`Traffic._has_nearby`) uses the same
  rule. *(After the fix check.)*
- A prep table in a zone cooks from **its zone's storage, plus back store within today's reach**, and never from another
  zone's storage. Its dishes go to fridges in its zone first, then back-store fridges within its reach that are also
  within 14 of one of its zone's counters or bells, so a counter can always fetch them.
  *(My call, after review.)*
- Prep staff only make what's on **their own zone's** menus (`Staff.wanted_dish` today takes every menu on the plot).
- Players cooking at a table get the same storage as staff (both go through `Pockets` and `storage_for`).
- A counter, bell, prep table or fridge **outside every zone** keeps today's distance rules, and a prep table outside
  every zone cooks for every menu, as today.

### Building and crafting

- Building and the workbench still use storage within today's reach, but **take** from back store first, then zone
  storage. *(My call.)* Where things are put (a bench's own stockpiles first) doesn't change.

### The end of private storage

- The storage panel's "Make private / Let drivers buy" switch becomes **"Not for sale"**: one click rubs the storage's
  tiles out of its zone and keeps them out, so it's back store and stays so when the zone grows. In the back store,
  beside a zone, it offers **"Put in Cafe"**, which paints its tiles into that zone; next to a zone that's full
  it says "Cafe is full (600 tiles)" instead, so a crate that can't join never sits there silently. *(My call, after review: a friend's
  seed crate caught in a new zone can be got out without the phone.)* "Not for sale" is about the spot, not the crate:
  a crate moved into the shop is in the shop.
- The "private" request stops accepting storage; it stays for seats (`rules/rest.gd`, `sim/traffic.gd`, `view/main.gd`).
- The sign panel's "All private" stock line goes. The new-player guide's "let drivers buy" hint becomes "Put what's on
  the sign in storage near it".
- Sides: storage in the back store gets the "us" sides private storage gets today (`Things.sides_of`, side marks);
  storage in a selling zone gets the sides it's built with.
- `is_private` is dropped from storage when a save loads. Stockpiles are no longer private by default.

### Old saves

Run in `Homestead._init` after today's stockpile privacy fix-ups, before `is_private` is dropped:

- First, the tiles of every private storage are **kept out**.
- Then one zone is made for each finished sign. Each counter or bell (through `Dishes.spot_for`) joins the zone of the
  nearest sign within 10, or gets a zone of its own. Every tie in these steps goes to the sign or build with the lower
  id, so the zones don't depend on the order builds are found in.
- Then the middle tile of every storage that sells today (`shelves_near` of some sign, measured to its nearest edge)
  goes to the zone of the **nearest sign it sells at**. This comes first, so the promise below holds.
- Then each zone takes tiles by the growth rule above, for each of its builds, with no size limit, skipping tiles
  already taken. A tile two zones both want goes to the zone with the nearer build. Zones aren't merged.
- Old saves may end up with more than 8 zones; only new zones are blocked.
- The promise, which a test checks on an old save: **nothing private starts selling, and nothing that sold at its nearest
  sign stops.** Storage two signs shared may afterwards sell at only one of them. *(My call, after the builder check:
  "exactly the same" can't hold once storage belongs to one zone.)*

**"Within 14"** everywhere in this design (growing, joining, counters fetching, where prep puts plates, the bell's check)
is one test: `Staff.LOOKS_WITHIN`, middle to middle, strictly under 14, as `Staff._fridge_with` and
`Traffic._has_nearby` measure it today.

## Staff carrying (step 3)

### The Stocker

- A third job, **Stocker**, beside Counter and Prep in the Business app. It is one of the two hires (`Staff.MOST` stays
  2). Its job switch becomes a three-way choice; a Stocker has no post ("Show me where" is hidden).
- A Stocker parks by the Help Wanted sign, or the middle of the road front, as staff with no post do now. Code that
  assumes every job has a post (`Staff._work`, `is_post_for`, `POSTS`, `view/main.gd`) handles a Stocker.
- A Stocker carries **six stacks** a trip, shown as a stack of boxes in their arms. *(My call, after review: at two stacks
  a shift was worth about 40 seconds of a player's carrying, which nobody would hire.)*
- They work the whole plot. Each trip, the host plans:
  1. **Which zone and what:** the zone missing the most of what it uses. In order:
     1. ingredients for dishes on its menus that it can't make two batches of from what it can reach;
     2. goods on its signs that it has fewer than a full stack of, above the kept amount;
     3. anything else its storage takes, until full, **except** goods another zone uses for 1 or 2, so one zone's
        shelves never swallow what another's kitchen needs.

     They bring as much as the zone's storage that takes it has room for, within the six stacks, and take a second or
     third thing for the same zone with what's left, not just the shortfall. Storage set to **Anything** in a zone is
     only filled with 1 and 2, so a new crate in a shop doesn't fill with firewood.
  2. **From where:** the nearest back store holding it, piles and delivery pallets included. Never another zone.
  3. **Into where:** the zone's storage that takes it and has room, nearest the zone's counter or sign.
- If two zones want the same thing and there isn't enough for both, the zone with fewer gets it first.
- A need with nothing in the back store to fill it is skipped until something arrives, so the Stocker moves on.
- Emptying a delivery pallet is fine: the delivery has already been met at the bay by a person (Part 2).
- **Tidying:** when no zone needs anything, a Stocker moves marked goods (not dishes) into back store that takes them,
  then puts loose piles away the same way. With nowhere to go, it stays.

### Counter and prep staff helping

- Only for **their own zone**, only when nobody is queuing at their counter and nothing needs making at their table.
- **One trip at a time**, one stack, only from back store within 20 tiles of their post, and only needs 1 and 2. A
  customer waits at most about 10 seconds of walking (20 tiles at 2.1 a second), well inside their 90 seconds' patience.
- They go back to their post the moment someone queues or a dish is wanted; what they carry goes into their zone's or the
  back store's storage that takes it on the way, or back where it came from.
- Helpers don't tidy.

### Rules for all staff carrying

- Goods carried are kept apart from the plate a counter worker carries (`walker.carries` stays dishes only).
- Staff never move dishes, and never take from a zone except to move marked goods out.
- Two staff never plan the same goods: the host holds what each is fetching until they're done.
- **Nothing carried is ever lost:** goods come out of storage when picked up, and the saved copy (never the live game,
  so autosaves don't cancel trips) has what staff are carrying back in the storage it came from (or a pile beside it, if that's full or gone), so a host quitting mid-trip loses
  nothing and nothing is counted twice. *(After the fix check.)*
- If what they're walking to fetch is gone when they get there (sold, used, taken), the trip is called off.
- If the storage they're taking it to is moved, taken down or filled while they walk, they try the zone's other storage,
  then put it back where it came from, then drop it as a pile. (`_move` tells staff as it tells shoppers.)
- At the end of a shift, anything carried goes into the nearest storage that takes it, or a pile.
- Players come first: staff wait if a player is standing at the storage, as they step aside at posts today.
- Clients see that staff are carrying: one "boxes" carry code for goods (`Staff.packed` has one code a walker), shown as
  a stack of boxes whatever is in them.
- Planning runs on the host, about every 2 seconds per walker, picking storage by straight-line distance and then one
  path. *(My call.)*

### The short note

One line along the bottom of the Storage app when a zone or something in it is picked, and on the zone's counter's and
menu board's panels: the most important thing the shop is short of, and where some is. It counts everything the zone's
tables can actually reach, so it never nags about a crate that's already in reach. *(My call, after review.)*

- "Cafe is short: 6 tomatoes. 9 in the crate by the garden."
- "Salad sandwiches: no loaves here. 4 on the pallet."
- "Cafe has all it needs."

## Multiplayer and saves

- New state: `zones: {id: {name, cells, by}}` and, on storage builds, `takes: {tags: [...], items: [...]}` (no `takes`
  means Anything). Both go in saves and in the state sent to someone joining (8 zones over 88x68 tiles is small). Save
  checks validate both.
- New requests, each one change applied on every PC, each with `by`:
  - `takes`: a chunk of storage ids, plus one tag or item to add or take away, or a whole setup to paste.
  - `zone`: make, rename or delete; `zone_paint`: a rectangle, on or off.
  - `not_for_sale` / `put_in_zone` from the world panel (or done with `zone_paint` on one tile).
- Anyone in the crew can change any zone or storage setup, from anywhere. Who did it is recorded, and zone changes are
  shown to everyone.
- Copied setups are local to each player.
- A player joining midway sees the same zones, setups and marks.
- Staff planning is host-only; walkers (with what they carry) go to clients as staff walkers do today.

## Who it serves, and who might be left behind

- **Solo:** the Stocker does the carrying a second player would; opening the app is optional.
- **Four to six:** one friend can set the shop up on the phone while others farm, and still sees them as dots; anyone can
  fix it later, from the phone or the storage itself.
- **A player who never opens the phone:** signs and counters make and grow their own zones, storage takes anything,
  "Not for sale" is on the storage, and the short note is on the counter. It works.

## Games it resembles

The other-games reviewer's findings, in short:

- **RimWorld** (closest): painted zones, an allow-everything default, copy and paste of settings, haulers. Each is a
  genre idea, but together they risk reading as "stockpiles with a shop label". What makes ours its own: zones grow from
  the shop and are shops, not dumping grounds; there are no priorities or amounts; a zone sells to drivers; single items
  are a grid of labels, not a category tick tree; carrying is shared between friends and two named staff, not a colony.
- **Going Medieval, Dwarf Fortress, Oxygen Not Included:** storage filters and sweeping. Shared ideas; our nine tags
  are deliberately short.
- **Factorio, Satisfactory:** copy and paste of settings. A common convention.
- **Prison Architect, Two Point Hospital:** painting areas a purpose. A shared idea.
- **Supermarket Simulator, Big Ambitions:** restockers moving stock from a back room or warehouse to shops. Ours leaves
  players the choices and keeps the carrying with staff (Part 5).
- **The phone turning sideways** is how real phones work. No game owns it.

## Testing

- Every storable item has at least one tag; tags are from the fixed list.
- `takes`: a crate set to Food refuses wood by hand; "Put it all in" and Hold F skip what doesn't go in; automatic
  putting away prefers matching storage and falls back; wood racks, bays and fridges offer only what they hold;
  stockpiles have no setup; adding a tag on a selection doesn't undo a friend's other tag.
- Zones: painting and rubbing out rectangles; middle-tile membership; loose builds never in a zone; the 8-zone and
  600-tile limits for painting, joining and growing; a finished sign making a zone; a counter near a zone growing it and
  taking in its kitchen; storage built near a shop joining it; a build near two zones joining the nearer; a sign built on
  a kept-out tile clearing it; an emptied auto-made zone removing itself; a table cooking from a crate across its zone,
  beyond today's 16 tiles; a fridge or prep table built later within 14 of a counter joining its zone; "Put in" and
  joining refused at 600 tiles.
- Selling: a sign sells only from its zone; back store never sells; keep back holds the kept amount in the zone; "Not for sale" tiles stay out when a zone grows; `sell()` refuses
  storage rubbed out of its zone.
- Kitchen: counter staff and the bell check use fridges in their zone and back-store fridges within 14; prep puts
  dishes only where a counter can fetch them; prep uses its zone plus nearby back store, never
  another zone's; prep staff make only their zone's menu.
- Old saves: nothing private starts selling and nothing stops at its nearest sign; a crate built beside an old sign
  afterwards sells.
- Tests that build signs with a bare `change({"do": "build"})` get a helper that also makes their zone (`test_traffic`,
  `test_open`, `test_phone`, `test_keep`, `test_walls`, `test_session`, `test_car_parks`, `test_music`); tests built on
  privacy (`test_keep`, `test_pile_sales`, `test_piles`, `test_sides`, `test_moving`) are rewritten to zones.
- Stocker: fills menu ingredients first; brings a full stack above the kept amount; skips a need with no back-store
  source and moves on; never takes from a zone; two staff never take the same
  goods; a save mid-trip loses nothing; a shift ends with nothing lost. Helpers go back when someone queues.
- Multiplayer: someone joining gets zones and setups; two players changing setups at once both apply.
- **Seen in the game:** the phone turning sideways at 1090x617 and larger, the map, picking a box of storage, paste, a
  zone growing from a new sign, "Not for sale", a Stocker carrying into a zone. Test windows on the side monitor, test
  saves in their own folder.

## Left to the builder

- How the turn is animated.
- Chip and item-grid layout; zoom steps; zone colours (distinct from `MapView.KINDS`).
- How zones store cells (a list of `[x, y]` or packed), as long as saves stay small and joining stays fast.
- Where the stocker plan lives (`sim/staff.gd` or a new `sim/stocking.gd`).

## My calls, for the owner to check

- Zones are a tab in the Storage app, not an app of their own.
- The tag list: "Building" for "Construction"; Produce, Stone and Gear added.
- The sideways phone fills 85% by 80% of the window; friends and staff show as dots on its map.
- Single items are picked from a grid of icons, not a tick list.
- Setups stop players putting in what doesn't belong; automatic putting away falls back to any storage.
- Anyone can change zones and setups; zone changes are shown to everyone.
- A thing belongs to the zone holding its middle tile; piles and pallets never do; at most 8 zones. (The 600-tile cap
  is yours.)
- Zones grow from finished signs, counters and bells, taking in a counter's kitchen.
- A prep table uses its zone plus nearby back store; building and crafting take from the back store first.
- Keep back counts the sign's zone and holds the kept amount there; with "Not for sale", this replaces "Make private".
- "Not for sale" and "Put in Cafe" on the storage panel in the world; rubbed-out tiles stay out when a zone grows.
- Old saves: nothing private starts selling, nothing stops at its nearest sign; shared storage may sell at one sign only.
- Step 2 split in two: zones first, staff carrying after.
- A Stocker carries up to six stacks, filling the zone's room; helpers one, only within 20 tiles of their post, only for their own zone.
- What a Stocker brings first, and that it never fills one zone with what another zone's kitchen needs.
- The short note is one line, also on the counter and menu board.

## What the reviewers found

Five fresh agents read the first draft: a builder check, and reviewers for scope and multiplayer, balance and fun, other
games, and fit with the code. I checked their claims against the code before changing anything.

**Fixed in this draft**

- *Goods lost mid-trip* (scope, code): walkers aren't saved, and saves run every two minutes. Now nothing carried is lost.
- *Kitchens split from their counters* (builder, scope, code): a counter 12 tiles from a sign became a second shop that
  couldn't see its fridges; prep tables lost fridges just outside their zone. Now zones grow, take in the kitchen, and
  back-store fridges in reach still count.
- *Pallets inside the sign's zone* (code): deliveries land within 5 tiles of the road, so they'd have been zone storage
  the Stocker never touches. Loose builds are never in a zone now.
- *Back store fed straight to the sign* (balance): with private storage gone, staff would carry every pumpkin to the
  sign. Keep back now holds the kept amount in the zone, unsold.
- *One zone swallowing another's ingredients* (balance): "fill until full" no longer takes what another kitchen needs.
- *A Stocker nobody would hire* (balance): a player carries about 14 stacks and walks 3.6 tiles a second to a Stocker's 2
  stacks at 2.1. Now six stacks.
- *Two friends' changes undoing each other, and request limits* (scope): chips send one tag at a time; boxes go in
  chunks; zones paint as rectangles sent on release.
- *Planned signs using up zones* (scope): zones come from finished builds.
- *Old saves can't be "exactly the same"* (builder, code): the promise is now "nothing private starts, nothing stops".
- *Forgotten code* (code): the bell's fetch check, prep staff cooking every zone's menu, the new-player guide, side marks,
  automatic putting away, `sell()` rechecking, a Stocker with no post, the carry code, `_move` telling staff, fridges and
  tidying, tests that build signs bare.
- *Looking too much like RimWorld* (other games): zones grow from shops, single items are a grid of labels, and the
  phone shows friends.
- *The inventory person* (balance, other games): friends shown on the map; the short note also on the counter; "Not
  for sale" on the storage itself; zone changes announced.

**Fixed after a sixth reviewer checked the fixes**

- *"Not for sale" holes filled again* whenever a zone grew, and old saves' private storage with them: rubbed-out tiles
  are now remembered and kept out.
- *Plates stranded in back-store fridges*, and a fridge built later just outside a zone no longer serving: counters use
  back-store fridges within 14 too.
- *Growth against the size and zone limits*: growth takes the build's own tile and its kitchen first, and zones that lose
  their last shop build are removed.
- *Keep back over the whole plot* would have let drivers buy goods kept near the sign in old saves: drivers' rule stays
  per zone.
- *Goods counted in their crate while carried* could be sold twice: they now come out when picked up and go back on save.
- *Old saves left with scattered single tiles*: they now grow zones the same way as new shops.
- *A six-stack Stocker carrying one stack*: it now fills the zone's room, several things a trip, under one boxes look.

**Fixed after a seventh reviewer checked those**

- Keep back would have held the kept amount twice and stalled the Stocker: staff now carry freely, and the kept amount
  is held in the zone.
- Kept-out tiles are one set for the plot, and a sign built on one clears it.
- Growth took every tile within 10 and filled the size limit: zones now take the shop's builds, a little room, and
  storage within 10; storage built near a shop later joins it.
- A moved sign's emptied zone is removed before it grows again; old saves make their zones in a fixed order.
- Autosaves never cancel staff trips: carried goods go back only in the saved copy.

**Fixed after a final consistency check**

- The 600-tile cap now covers painting, "Put in" and joining, not just growing.
- "Serving it" is defined: fridges and prep tables within 14 of a counter or bell, for growing and joining alike.
- Plates are only put where a counter can fetch them.
- Old saves give selling storage to its nearest sign's zone before anything grows, so the promise holds.
- Keep back is one plain rule, so the Stocker never stalls on it; the planner skips any need it has no source for.
- A build near two zones joins the nearer; rubbing out doesn't stop an auto-made zone removing itself.
- Last check: old-save ties go to the lower id; a full zone says so on the storage; "within 14" is one named test;
  keep back is per zone; tests added for the new rules.

**Not taken**

- Renaming "Back store" to "Shed" or "Out back" (other games): you used "back store" yourself, so it stays unless you'd
  like a change.
- Cutting single items from step 1 (balance): you asked for "by tag or by specific items", so it stays, as a grid.
- Cutting helpers (scope): you asked for both, so they stay, built last in step 3.
- An undo for zone changes (other games): the announcement and repainting cover it for now.

**Decided by the owner**

- How far a zone reaches: the whole zone, with zones capped at 600 tiles ("whole zone with the 600 tile cap"), so
  painting the whole plot can't replace carrying.
