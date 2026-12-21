# Progression: earning what you can build and buy

21 December 2026. Reviewed by two critics (balance and fun; building, multiplayer and scope), and fixed after their
findings. Awaiting the owner's approval.

## Why

The owner's words: early on you should "only have access to basic things, it would make it so much easier to navigate and
find things", with later things "locked, blacked out, and question marks to keep the later items secret (but the next
thing in a category to unlock can show its name)". And: "don't make it toooo easy … you shouldnt be able to have
everything unlocked just like that, it should take time and effort", for "a fun fulfilling experience that can also be
played for a long time". The game will grow far bigger than it is now, so this has to carry hundreds of things later.

The owner chose **deeds**: each thing opens when the stop does something that leads to it. The owner also allowed
changing the tabs, their order and what's in them.

## Goals

- A short build menu at the start, growing as the stop does.
- Every unlock is earned and points somewhere: the next thing is named with the deed that opens it.
- Later things stay secret until you're close.
- Today's game takes many sessions to open, and each new shop (the Café, the Servo, the Garage, the Pub) arrives as a
  chapter.
- It teaches the game: deeds are what the game wants you to try.

## Not goals

- Per-player levels. Trades are a separate system in the game plan; this one belongs to the stop.
- Locking gathering, the tools you start with, things found in town, or dishes (the stations that make them are locked
  instead).
- Points or a currency. Deeds open things directly, and money already pays for every build. This also keeps us clear of
  Dinkum's licence points, the closest match (see below).

## Anti-goals

- **One right path.** Deeds never force one business (the owner's rule: every path must work for any business a group
  picks). Most rules are any-of, and each any-of includes a customer, money or day deed, so a big group can't race the
  hands-on ones and a small group isn't stuck on them.
- **Grind or cheese.** Count what lasts, not what can be looped: dollars, not item counts; builds still standing at
  dawn, not placements; planks used in builds, not planks made; each tile watered once a day.
- **Someone left behind.** Unlocks belong to the stop. Anyone's deeds count for everyone, and joiners see it all.
- **A wall or a dead end.** Several deeds are always open, in different tabs. Anything the stop has ever built stays
  buildable, and anything owned can always be placed.

## How it works

### Deeds

- Every deed is a field of the host's `world.today`, which already tallies sales by item, gathering, drivers stopped,
  pieces built and drawn, money spent, things fried and burnt. That covers meals, hot food sold, different dishes, money
  taken, days opened and nights slept.
- New tallies, one line each: planks, gravel, bricks and flour made (`Making.collect`); tiles watered, once each a day
  (`Watering`); seats taken; trucks (from the vehicle kind in `Traffic._send_in`); tips; open past dusk.
- Builds are counted from `state.builds` as they stand, never from placing: paths, fences, the Seats and Looks totals,
  and "owns a tank".
- Each morning the host folds the day into `state.deeds`. Through the day it sends today's running totals as absolute
  values in one `deeds` change about every 5 s, so applying one twice does no harm. A **day counts** only if it took at
  least $50.
- Unlocks are one-way. `state.deeds`, `state.chapter` and `state.open` (everything unlocked) go to joiners with the
  rest of the state.

### Rules, in one table

A new `rules/unlocks.gd` holds every unlockable thing (builds, phone shops, shop goods, recipes) with its chapter, its
tab position, and an `opens` rule: all-of or any-of, each a deed key and a count. Deed keys are flat strings like
`sold:wings` or `took_day`. Hundreds of entries are data only. All tuning is in this one table.

The host checks a lock where things are asked for: `Carpentry.want`, a direct `place`, `Orders` and `Making.make`.
An existing build plan or Builder job is never checked, so old saves' jobs keep working.

### Chapters

The stop moves through chapters. A chapter's things appear only once it opens. A chapter is finished by its capstone:
one required deed plus 3 of 4 others. Finishing one opens the next.

| Chapter | Feel |
|---|---|
| 1. A patch of dirt | Gathering, a shelter, a workbench, a garden, an honesty box, a hire and a first kitchen: all the first-days guide needs |
| 2. The roadside stall | Shelves, a counter, paths and fences, seats, parking, more crops |
| 3. The truck stop | Fryer, mill, oven, hotbox, trucks, comforts, every phone shop |
| 4. The Café (game plan step 5) | The café's things, filled when it's made |
| 5+. The Servo, the Garage, the Pub, … | One chapter per shop, as the game plan adds them |

### What you see

Each build tab lists its things in unlock order:

- **Open:** as now.
- **Next:** the first locked thing in the tab, darkened, with its name, its deed and progress ("Take $150 at honesty
  boxes, $82/$150"). With an any-of rule it shows the one you're closest to, and the rest on hover.
- **Later in this chapter:** blacked out, with a question mark.
- **Later chapters:** not shown.

When something opens, everyone gets a short note ("Shelves are open"). A tab also gets a dot until someone looks.
The dot is kept on each PC, isn't saved, and only shows for unlocks heard while playing, so joiners don't see every tab
dotted.

Later (step C) the phone's shops, their goods and the crafting list work the same way. A **Deeds** page on the phone
(step D) shows the chapter, every open deed with its progress, what each leads to, and the capstone.

### Tabs

The new tabs go in a separate `tab` field on each build. `in` stays as it is, because the sim reads it: `"Ground"`
decides what sits under what, and Parking, Storage and Town are read by the sim too. Tab icons, map colours and tests
keyed to the old tab names follow the new field where they're about the menu.

| Tab | What's in it today |
|---|---|
| **Building** | Walls, floors, doors, windows, roofs (as now) |
| **Land** | Gravel path, stone path, boardwalk, rail fence, low stone wall |
| **Storage** | Crate, shelves, the stockpiles |
| **Making** | Workbench, hand mill |
| **Garden** | Rainwater tank, sprinkler |
| **Shopfront** | Road sign, honesty box, counter, menu board, Help Wanted sign, donation box |
| **Kitchen** | Service bell, prep table, fridge, wheelie bin, deep fryer, brick oven, hotbox |
| **Seats** | Stump seat, log bench, picnic table, park bench, campfire, barbecue |
| **Looks** | Wooden post, lantern post, string lights, Christmas lights, flower box, birdbath, pond, radio |
| **Parking** | Driveway, car space, long bay |
| **Sleep** | Swag, bed |

### The first ladder (today's things)

The numbers below were recomputed by the balance critic against the code. A day is about 14–21 real minutes (60 s an
hour, 6 am to sleep), so a 3-hour session is about 8–10 days. A group sees about 55 hungry drivers a day, solo about 25.
Playtesting tunes the numbers further.

**Chapter 1, a patch of dirt.** Open at the start: walls, floors, doors and roofs; workbench, crate, wood and stick
stockpiles, gravel path, road sign, honesty box, rainwater tank, swag, stump seat, campfire; Dot's radish, lettuce and
tomato seeds; crafting sticks, gravel, planks, hoe and watering can.

| Thing | Opens when (or the first-days guide reaches its step) |
|---|---|
| Help Wanted sign | First sale (guide step 6) |
| Service bell, prep table, fridge; windows; Bev's | Staff work half an hour (guide step 8) |

Chapter 1's capstone opens Chapter 2: the guide finished (not skipped), or any of sell a salad, take $100 at honesty
boxes, or sell 10 loaves. A skipped guide falls back to the deeds.

**Chapter 2, the roadside stall:**

| Thing | Opens when (any of) |
|---|---|
| Shelves | Take $150 at honesty boxes; serve 15 meals |
| Stone stockpile | Gather 150 stone; 2 days counted |
| Plank stockpile | Use 60 planks in builds; 3 days counted |
| Rail fence | 30 path tiles standing; 3 days counted |
| Log bench | Customers sit 20 times; serve 20 meals |
| Counter | Take $400 from sales; serve 30 meals |
| Wooden post, lantern post | Open past dusk on 3 days |
| Car space, driveway | 20 drivers stop |
| Potatoes, pumpkins at Dot's | Pick 40 crops; take $200 from sales |
| Bed | Sleep 5 nights at the stop |

Capstone: 14 days counted, plus 3 of: take $600 in a day; serve 120 meals; take $1,200 at shelves and honesty boxes;
5 regulars come back (step D; until then, 60 customers served on 3 different days).

**Chapter 3, the truck stop:**

| Thing | Opens when (any of) |
|---|---|
| Wheelie bin | Serve 50 meals; throw out 20 things |
| Menu board | Serve 3 different dishes; sell 10 loaves |
| Picnic table | Customers sit 60 times; serve 60 meals |
| Gravel, brick stockpiles | Use 200 gravel / 200 bricks in builds; 8 days counted |
| Stone path | 80 path tiles standing; 8 days counted |
| Low stone wall | 40 fence pieces standing; 8 days counted |
| Boardwalk | Use 300 planks in builds; 10 days counted |
| Deep fryer; the kitchen supplier | Serve 80 meals; take $500 in a day |
| Hand mill; wheat at Dot's | Pick 120 crops; take $1,000 from sales |
| Brick oven | Mill 20 bags of flour; take $1,500 from sales |
| Hotbox | Sell 60 hot things (fried or baked); take $800 from meals |
| Long bay | 10 trucks stop |
| Sprinkler | Own a rainwater tank and pick 250 crops; 12 days counted |
| Hay stockpile | Cut 200 grass; 10 days counted |
| Park bench, barbecue | Serve 150 customers |
| String lights, flower box, birdbath | 10 Seats and Looks pieces standing |
| Pond | 25 Seats and Looks pieces standing |
| Radio; the wireless shop | 15 days counted |
| Donation box | Take $50 in tips |
| Christmas lights | December in the game's calendar, or 20 days counted if it has none |
| Hollis's | Serve 30 meals with something cooked; 10 days counted |
| The produce wholesaler | Sell or cook with 200 things you grew; 15 days counted |
| The packs shop | Gather, pick or buy 2,000 things |

Capstone for the Café: 30 days counted, plus 3 of: take $1,500 in a day; serve 300 meals; feed 25 truck drivers in a
day; 10 regulars (step D; until then, 150 customers served in a week). Then build the café.

### How hard

With these numbers a group finishes Chapter 1 in the first session, Chapter 2 around day 14–20 (sessions 2–3), and
Chapter 3 around day 35–40 (sessions 4–5) before the Café. Solo takes longer. Chapter 3's contents trickle in through
the whole chapter, because they ask for days and dollars as well as deeds.

## Old saves

- An old save starts in the chapter of its furthest build (the owner's call, 21 December), and every earlier chapter
  is fully open. Retired kinds (wood rack, stone bay, parking bay), loose kinds (piles, pallets) and things found in
  town don't count towards the furthest build.
- Everything already built, owned or on order stays open, and orders on the way still arrive.
- Counts start from zero.
- An old save with a first-days guide in progress gets the guide's things open at once.

## Multiplayer

- The host counts and decides. Clients only draw.
- Joiners get the deeds, chapter and open list with the state.
- 4–10 players: the hands-on deeds go faster with more hands, which is why each any-of rule has a day, money or customer
  deed too.

## Too close to another game

- **Dinkum** (also Australian) gates licences behind deeds and points. That's the closest match.
- **Animal Crossing's** Nook Miles tasks and **Stardew's** Community Center bundles gate things too.

What keeps ours different: no currency, the next thing named right in the build menu, one shared ledger for a co-op
crew, and chapters that are whole shops. Points must never be added later.

## Steps

Too big for one go. In order:

- **A.** The `tab` field and the new tabs.
- **B.** The core:
  - `rules/unlocks.gd`, with `state.deeds`, `state.chapter` and `state.open`;
  - the fold from `today`, plus the cheap new tallies;
  - the host checks, and the locked, next and later tiles in the build menu;
  - the chapter for old saves, and unlocks at the guide's steps;
  - the note when something opens, the tab dot, and an "unlock all" console command.
- **C.** Phone shops, their goods and recipes locked the same way.
- **D.** The Deeds page on the phone, regulars counted from visits, and the costlier tallies.

A and B ship first. C and D follow.

## Left to the builder

The exact deed keys and where each is fed; how a locked tile is drawn, in the One Dusk style; the note's wording; how an
any-of rule shows its closest deed.

## Approaches considered

1. **Deeds** (the owner's choice): each thing opens from something you do. Most natural, and it teaches; one data
   entry per thing.
2. **Stop levels:** one bar filled by money and customers. Simple, but grindy, and it says nothing about what to try.
3. **Permits bought with money:** real choices, but one best order, and money does two jobs.
