# The Storage app, and shop zones

Status: **design, waiting for the owner's approval.** Brainstormed with the owner on 17–18 December 2026.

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
  until full.
- **Zones for anything but shops.** No farming zones, no "dump here" zones, no zones that limit where people walk.
- **Moving meals.** Staff never carry dishes between fridges; fridges keep their leftovers (`yesterdays`) where they are.
- **Belts, carts, haulage machines.** Goods move in hands.
- **New storage builds.** The existing crate, wood rack, stone bay, shelves, stockpiles and fridge are enough.
- **Changing seats.** Seats keep their own "Keep it just for us" (G) switch. Only storage loses privacy.

## Anti-goals (it fails if this happens, even if it works)

- **Food turns into a spreadsheet** (Part 5 of the game plan). The app must be a quick look and a few clicks, not a
  screen anyone has to live in. A crew that never opens it still has working shops.
- **Shops turn into restocking chores** (Part 5: "One carry fills a shelf, staff can keep shelves full, and players make
  the choices"). Players decide what goes where; staff do the carrying.
- **Someone is left out.** Anyone in the crew can open the app and change anything, from anywhere. Nobody becomes "the
  inventory person" who has to be online for the shop to work.
- **The first sign stops working.** A new player who builds a sign and a crate beside it, and never opens the phone, sells
  from it as today.

## Constraints

- Host-authoritative `Homestead`: everything goes `Session.ask` → `request()` → `change()` → `apply()` on every PC.
  Changes carry `by`.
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

1. **Painted tiles**, any shape. **Chosen** (my call): matches "areas of tiles", and a shop round a corner is one zone.
2. Rectangles. Rejected: an L-shaped shop needs two zones.

**Where zones live**

1. **A Zones tab in the Storage app**, on the same map. **Chosen** (my call; the owner saw both tabs in the mock-up and
   didn't object): zones and storage are set side by side, and a zone's storage is right there.
2. A Zones app of its own. Rejected: two apps showing the same map.

**Phone layout**

- **Map with a panel down the side** (layout A). **The owner's pick** ("Definitely A").

**Order**

- **Two steps** (agreed): step 1 is tags, the Storage app and storage setups; step 2 is zones, selling by zone, the
  Stocker and helpers, and the end of private storage.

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
are added; grass is Building because a swag is made of it.*)* New items added later get tags when they're added.

## The Storage app

### Opening it

- A fifth app on the home screen: **Storage**, with a box icon.
- Opening it **turns the phone sideways while it grows**, in about a quarter of a second (eased, no bounce). Back to the
  home screen, or Close, turns it upright again the same way. Every other app stays upright.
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
│ │   picked storage outlined            │ │ [Raw] [Wood]... │ │
│ │                                      │ │ [Pick items]    │ │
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
- Storage is drawn as today on the M map, with a fill showing how full it is.
- **Zones** are tinted, one colour each, with their name across them. The back store isn't tinted.
- A **mark** sits on storage holding something it doesn't take.
- Picked storage gets a bright outline; the pointer's storage a faint one.

### One storage

Clicking storage on the map picks it. The side panel shows:

- Its name and where it is: the zone's name, or **Back store**.
- What's in it, as stacks with counts (the world's storage panel already draws these).
- **Takes:** chips for each tag the storage could hold. Clicking a chip turns it on or off.
  - **Anything** is on for new storage, and turning any tag on turns Anything off.
  - **Pick items** opens a list of single items, grouped by tag, to tick. A storage can take tags and single items
    together; it takes an item if any of its tags or items match.
  - Storage built for one kind of thing only offers what it can hold: a wood rack only offers Wood and its items, a stone
    bay Stone, a fridge Meal and the four dishes. Stockpiles hold one item and have no chips.
- **Copy** and **Paste** (below).

### Many at once

- **Dragging a box** on the map picks every storage inside it. Shift-click adds or takes one away. *(My call.)*
- The panel says how many are picked ("5 picked"), what's in them all together, and the chips: on, off, or half for a
  tag some of them take.
- Any change to the chips applies to all of them. Storage that can't hold a tag (a fridge asked to take Wood) is left out,
  and the panel says so: "2 can't take Wood".

### Copy and paste

- **Copy** takes the picked storage's setup (one storage; with several picked, Copy is greyed out).
- **Paste** puts it on everything picked, with the same leave-out rule.
- What's copied stays while the game is open, and is only mine.

### The short note (step 2)

A line along the bottom when a zone or something in a zone is picked: the most important thing the shop is short of,
and where some is. Menu ingredients come first, then goods on the zone's signs. For example:

- "Cafe is short: 6 tomatoes. 9 in the crate by the garden."
- "Salad sandwiches: no loaves here. 4 on the pallet."
- "Cafe has all it needs."

*(My call.)* It's one line, so it never turns into a list to manage.

### The world's storage panel

Clicking storage in the world still opens its own panel. The **Make private / Let drivers buy** switch goes (step 2). In
its place: **"Takes: Food, Raw"** and where it is ("In Cafe" / "Back store"), plus a **Set up** button that opens the
phone's Storage app with this storage picked. *(My calls.)*

## Zones (step 2)

### The Zones tab

- **New zone** starts one, named "Shop 1", "Shop 2" and so on. Clicking its name renames it (up to 12 letters).
- **Dragging over tiles** paints the picked zone; **right-dragging** rubs it out. A paint brush tile at a time, or a
  dragged rectangle; both are fine. *(The builder picks; a rectangle drag is enough.)*
- A tile belongs to one zone at most. Painting over another zone's tile moves it to this one.
- **Delete zone** asks first ("Delete Cafe? Its storage goes back to the back store.").
- At most **8 zones** a plot. *(My call.)*
- The panel for a zone lists what's in it: signs, counters and bells, prep tables, how many storage, and the short note.

### What belongs to a zone

- A storage, sign, counter, bell or prep table belongs to the zone holding **its middle tile**. *(My call: one rule, no
  half-in storage.)*
- A zone with no sign, counter or bell in it sells nothing and isn't stocked; its panel says "No sign or counter here".

### A new sign or counter makes its own zone

Placing a sign, counter or bell **outside every zone** draws a zone round it: every tile within 10 of it
(`SELLS_WITHIN`) that isn't in another zone, named "Shop 1" and so on. *(My call.)* This keeps the first ten minutes
working without the phone: build a sign and a crate beside it, and it sells. If the plot already has 8 zones, no zone is
made and the sign's panel says "Not in a shop. Make room for one in Storage."

## What zones change (step 2)

### Selling to drivers

- A sign sells only from storage in **its own zone** (replacing "non-private storage within 10 of the sign").
  `shelves_near`, `stock_near`, `on_offer` and `can_spare` count a zone's storage instead of storage within reach.
- The back store never sells. Loose piles and pallets never sell, as now.
- **Keep back** (`state.keeps`) works as now, counted per zone instead of per sign's reach.
- Open and closed (`state.is_closed`) stays one switch for the whole place.

### Counters and the kitchen

- Counter staff fetch plates from **fridges in the counter's zone** (replacing "fridges within 14 of the counter").
- A prep table in a zone cooks from **its zone's storage, plus back store within today's reach**, and never from another
  zone's storage. *(My call.)* Its fridges are the fridges in its zone.
- Players cooking at a table get the same storage as staff (both go through `Pockets` and `storage_for`).
- A counter, bell, prep table or fridge **outside every zone** keeps today's distance rules. (It can only happen if a
  zone is rubbed out from under one.)

### Building and crafting

- Building and the workbench still use storage within today's reach, but take from **back store first**, then zone
  storage. *(My call.)* Nothing becomes unreachable; shop stock is just touched last.

### Storage setups

- Putting things in (click, "Put it all in", Hold F) won't put in what the storage doesn't take: "That doesn't go in
  here." (the existing `WONT_TAKE`). *(My call.)* This lands in step 1.
- Anything already in it that it doesn't take gets a mark on the map and in its panel, and staff move it out.
- Taking out is never limited.

## Staff (step 2)

### The Stocker

- A third job, **Stocker**, beside Counter and Prep in the Business app. It is one of the two hires (`Staff.MOST` stays 2).
- A Stocker has no post. They park by the first sign, as staff without a post do now.
- They work the whole plot. Each trip, the host plans:
  1. **Which zone and what:** the zone missing the most of what it uses. In order:
     1. ingredients for dishes on its counters' and bells' menus that it can't make two batches of; *(my call)*
     2. goods on its signs that it has fewer than a full stack of; *(my call)*
     3. anything else its storage takes, until full.

     Storage set to **Anything** in a zone is only filled with the first two, so a new crate in a shop doesn't fill with
     firewood. *(My call.)*
  2. **From where:** the nearest back store holding it, piles and delivery pallets included. Never another zone.
  3. **Into where:** the zone's storage that takes it and has room, nearest the zone's counter or sign.
- If two zones want the same thing and there isn't enough for both, the zone with fewer gets it first.
- A Stocker carries **two stacks** a trip (up to 40 of one thing, or two things). *(My call; balance to be checked.)*
- **Tidying:** when no zone needs anything, a Stocker moves marked goods (ones their storage doesn't take) into back
  store that takes them, then puts loose piles away the same way. With nowhere to go, it stays.

### Counter and prep staff helping

- Only in **their own zone**, only when nobody is queuing at their counter and nothing needs making at their table.
- **One trip at a time**, one stack, and only from back store within 20 tiles of their post, so a customer waits a
  short walk at most. *(My calls.)*
- Only the first two needs above (menu ingredients, sign goods). Helpers don't tidy.
- They go back to their post the moment someone queues or a dish is wanted; what they carry goes into the nearest
  storage on the way, or back where it came from.

### Rules for all staff carrying

- Staff never move dishes, and never take from a zone except to move marked goods out.
- Two staff never plan the same goods: the host holds what each is fetching until they're done.
- If the storage is full when they get there, they try the zone's other storage, then put it back where it came from,
  then drop it as a pile.
- At the end of a shift, anything carried goes into the nearest storage that takes it, or a pile. Nothing is lost.
- Players come first: staff wait if a player is standing at the storage, as they step aside at posts today.
- Staff carrying goods show it (a box in their arms), and clients see it.
- Planning runs on the host, about every 2 seconds per walker, not every frame. *(My call.)*

## The end of private storage (step 2)

- The "private" request stops accepting storage; it stays for seats. The storage panel's switch goes. The sign panel's
  "All private" stock line goes.
- `is_private` is dropped from storage when a save loads. Stockpiles are no longer private by default.
- **Old saves:** before `is_private` is dropped, every finished sign gets a zone (as a new sign does) made of tiles within
  10 of it, **minus** the middle tiles of storage that was private, so nothing private starts selling. Every counter and
  bell with fridges serving it today gets its fridges' tiles added to a zone. Zones that touch or overlap are merged into
  one. Names are "Shop 1", "Shop 2"... More than 8 merge into the nearest. *(My calls.)* A test loads an old save and
  checks drivers can buy exactly what they could before.

## Multiplayer and saves

- New state: `zones: {id: {name, cells, by}}` and, on storage builds, `takes: {tags: [...], items: [...]}` (no `takes`
  means Anything). Both go in saves and in the state sent to someone joining. Save checks validate both.
- New requests, each one change applied on every PC, each with `by`:
  - `takes` with a list of storage ids (as take-down marks are asked for in lists), tags and items.
  - `zone` to make, rename or delete one; `zone_paint` with a rectangle and on/off.
- Anyone in the crew can change any zone or storage setup, from anywhere. Who did it is recorded, as for parking.
- Copied setups are local to each player.
- A player joining midway sees the same zones, setups and marks.
- Staff planning is host-only; walkers (with what they carry) go to clients as staff walkers do today.

## Who it serves, and who might be left behind

- **Solo:** the Stocker does the carrying a second player would; opening the app is optional.
- **Four to six:** one friend can set the shop up on the phone while others farm; anyone can fix it later.
- **A player who never opens the phone:** signs and counters make their own zones, storage takes anything, staff stock
  what the menu needs. It works.

## Games it resembles

The reviewers check this in full. In short:

- **RimWorld** stockpile zones (painted tiles with filters and copy/paste) and haulers. Ours differs: zones are shops,
  not dumping grounds; there are no priorities or amounts; a zone sells to drivers rather than storing for colonists; and
  carrying is shared between friends and two staff, not a colony of pawns.
- **Oxygen Not Included** and **Factorio** storage filters. Ours uses a handful of tags, not a tree of hundreds.
- **Supermarket Simulator** restocking. Ours keeps the carrying with staff and leaves players the choices (Part 5).

## Testing

- Every storable item has at least one tag; tags are from the fixed list.
- `takes` filters: a crate set to Food refuses wood; "Put it all in" and Hold F skip what doesn't go in; wood racks,
  bays and fridges offer only what they hold; stockpiles have no setup.
- Zones: painting, rubbing out, middle-tile membership, 8-zone limit, a new sign making its own zone.
- Selling: a sign sells only from its zone; back store never sells; keep back per zone.
- Kitchen: counter staff fetch from fridges in their zone; prep uses its zone plus nearby back store, never another
  zone's.
- Old saves: drivers can buy exactly what they could before; private storage doesn't start selling.
- Stocker: fills menu ingredients first; never takes from a zone; two staff never take the same goods; shift ends with
  nothing lost. Helpers go back when someone queues.
- Multiplayer: someone joining gets zones and setups; two players changing setups at once both apply in order.
- **Seen in the game:** the phone turning sideways at 1090x617 and larger, the map, picking a box of storage, paste, a
  zone painted, a Stocker carrying into it. Test windows on the side monitor, test saves in their own folder.

## Left to the builder

- How the turn is animated (rotating the phone's `ChunkyPanel` and growing it, or a quick turn then a re-layout).
- Chip layout and the item list in the panel; zoom steps; colours for zones (distinct from `MapView.KINDS`).
- How zones store cells (a list of `[x, y]` or packed), as long as saves stay small and joining stays fast.
- Where the stocker plan lives (`sim/staff.gd` or a new `sim/stocking.gd`).
- How "nearest" is measured for picking storage (walk or straight line).

## My calls, for the owner to check

- Zones are a tab in the Storage app, not an app of their own.
- The tag list: "Building" for "Construction"; Produce, Stone and Gear added.
- The sideways phone fills 85% by 80% of the window.
- WASD looks around the phone's map; Shift-click adds to a box.
- Filters stop players putting in what doesn't belong (step 1).
- Anyone can change zones and setups; who did it is recorded.
- A thing belongs to the zone holding its middle tile; at most 8 zones.
- A new sign, counter or bell outside every zone makes its own zone.
- A prep table uses its zone plus nearby back store; building and crafting take from the back store first.
- What a Stocker brings first: menu ingredients short of two batches, then sign goods short of a stack, then anything
  the zone's storage takes. "Anything" storage in a zone only gets the first two.
- A Stocker carries two stacks; helpers one, only within 20 tiles of their post.
- Stockers tidy marked goods and loose piles when the shops are full.
- Old saves get zones round each sign and serving fridge, leaving out what was private.
- The short note is one line.
