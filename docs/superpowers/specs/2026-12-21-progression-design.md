# Progression: earning what you can build and buy

Draft, 21 December 2026. Not yet checked by a builder or reviewed by critics. Not yet approved by the owner.

## Why

The owner's words: early on you should "only have access to basic things, it would make it so much easier to navigate and
find things", with later things "locked, blacked out, and question marks to keep the later items secret (but the next
thing in a category to unlock can show its name)". And: "don't make it toooo easy … you shouldnt be able to have
everything unlocked just like that, it should take time and effort", for "a fun fulfilling experience that can also be
played for a long time". The game will grow far bigger than it is now, so this has to carry hundreds of things later,
not only today's 50.

The owner chose **deeds**: each thing opens when the stop does something that leads to it.

## Goals

- A short build menu at the start, so new players find things, with the menu growing as the stop does.
- Every unlock feels earned and points somewhere: the next thing is named with the deed that opens it.
- Later things stay secret until you're close.
- The whole of today's game takes many sessions to open, and each new shop (the Café, the Servo, the Garage, the Pub)
  arrives as a chapter that opens a new set.
- It teaches the game: deeds are the things the game wants you to try.

## Not goals

- Per-player levels or skill trees. Trades and their levels are a separate system in the game plan; this is the stop's.
- Locking gathering, walking, tools you start with, or anything needed to escape a dead end.
- Buying unlocks with money. Money already pays for every build; it shouldn't do two jobs.

## Anti-goals (a failure even if it works)

- **One right path.** Deeds must never force one business. A group that runs a bakery, a farm stall or a fryer should
  all progress (the owner's rule: every path must work for any business a group picks). Most unlocks can be earned more
  than one way.
- **Grind for its own sake.** Counts should be met by playing well, not by repeating one cheap action. A deed counts
  sales, meals, days and customers, not button presses.
- **Someone left behind.** Unlocks belong to the whole stop. A friend who joins midway sees what everyone has, and
  anyone's deeds count for everyone.
- **A wall.** At any moment there are several open deeds in different tabs, so there's always something to work on.

## How it works

### Deeds

- The host keeps a running count for the stop (`state.deeds`) of things that already happen in the sim: things sold (by
  where and what), meals served (by dish), crops picked, items made at each station, builds placed (by kind), customers
  served and how they left, drivers who stopped, cars and trucks parked, days opened, nights slept, money taken in a day,
  tips, hours staff worked.
- Each unlockable thing has an `opens` rule: one or more deeds with counts. A rule can be **all of** (do both) or
  **any of** (do one). Most use any-of, so different businesses get there differently.
- Counting is host-only, saved with the stop, and sent to everyone like other state. Unlocks are one-way: nothing
  re-locks.

### Chapters

The stop moves through **chapters**. Each holds a set of things across the tabs. A chapter opens when the one before has
been **finished**: a capstone of several deeds (pick 3 of 5, say), plus the chapter's big build.

| Chapter | Feel | Opens with |
|---|---|---|
| 1. A patch of dirt | Gathering, a workbench, first garden, an honesty box | Start |
| 2. The roadside stall | Shelves, a counter, paths, the first kitchen, a hire | The first-days guide's end, roughly |
| 3. The truck stop | Fryer, oven, hotbox, parking for trucks, comforts, every phone shop | A busy stall, kept up for days |
| 4. The Café (game plan step 5) | The café's own things | Its capstone and the café building |
| 5+. The Servo, the Garage, the Pub, … | Each shop as its own chapter | One at a time, as the game plan adds them |

Chapter 1 and 2 together are about the size of the first-days guide; Chapter 3 holds most of today's game. Later
chapters are filled as each shop is made. Until a chapter opens, its things don't appear at all.

### What you see

In the build menu, each tab lists its things in unlock order:

- **Open:** as now.
- **Next:** the first locked thing in the tab shows its name and picture, darkened, with its deed and progress
  underneath ("Sell 40 things from honesty boxes, 23/40").
- **Later in this chapter:** blacked out with a question mark.
- **Later chapters:** not shown.

The same applies to the phone's shops: a shop that hasn't opened shows its name and what opens it, and a shop's locked
goods are question marks. The crafting list does the same for recipes.

When something opens, everyone gets a short note in the corner ("Shelves are open"), and the tab gets a dot until
someone looks.

A **Deeds** page on the phone shows the chapter, every open deed with its progress, and what each leads to (named if
next, a question mark if later). The capstone shows here as the chapter's last row.

### Tabs

The owner allowed changing the tabs. Today's ten are lopsided (Comforts has 15, Garden 2, Making 2). New tabs, by what
you're doing:

| Tab | What's in it today |
|---|---|
| **Land** | Gravel path, stone path, boardwalk, rail fence, low stone wall |
| **Storage** | Crate, shelves, and the stockpiles |
| **Making** | Workbench, hand mill (and later benches) |
| **Garden** | Rainwater tank, sprinkler (and later beds, trellises, sheds) |
| **Shopfront** | Road sign, honesty box, counter, menu board, Help Wanted sign, donation box |
| **Kitchen** | Service bell, prep table, fridge, wheelie bin, deep fryer, brick oven, hotbox |
| **Seats** | Stump seat, log bench, picnic table, park bench, campfire, barbecue |
| **Looks** | Wooden post, lantern post, string lights, Christmas lights, flower box, birdbath, pond, radio |
| **Parking** | Driveway, car space, long bay |
| **Sleep** | Swag, bed |

### The first ladder (today's things)

First guesses, to be balanced by the critics and by playtesting. "Or" means any one.

**Chapter 1, a patch of dirt (open at the start):** workbench, crate, wood and stick stockpiles, gravel path, road sign,
honesty box, swag, stump seat, campfire. Dot's (seeds: radish, lettuce, tomato). Crafting: sticks, gravel, planks,
hoe, watering can.

**Chapter 2, the roadside stall**, opened by finishing the first-days guide or, on games without it, by its last deed
(sell a salad):

| Thing | Opens when |
|---|---|
| Help Wanted sign | First sale (the guide's step 7 needs it) |
| Service bell, prep table, fridge; Bev's | Staff work half an hour (the guide's step 9) |
| Shelves | Sell 40 things from honesty boxes, or 15 meals |
| Stone stockpile | Gather 150 stone |
| Plank stockpile | Make 150 planks |
| Rail fence | Lay 30 path tiles |
| Log bench | Customers sit down 20 times |
| Counter | Sell 100 things, or serve 30 meals |
| Wooden post, lantern post | Open past dusk on 3 days |
| Rainwater tank | Water crops 60 times |
| Car space, driveway | 20 drivers stop |
| Potatoes, pumpkins at Dot's | Pick 40 crops |
| Bed | Sleep 5 nights at the stop |

Capstone (3 of 5): take $300 in a day; serve 40 meals; sell 150 things from shelves and boxes; open 7 days; have 3
customers come back.

**Chapter 3, the truck stop:**

| Thing | Opens when |
|---|---|
| Wheelie bin | Serve 50 meals |
| Menu board | Serve 4 different dishes |
| Picnic table | Customers sit 60 times |
| Gravel, brick stockpiles | Make 200 gravel / 200 bricks |
| Stone path | Lay 80 path tiles |
| Low stone wall | Build 40 fence pieces |
| Boardwalk | Make 400 planks |
| Deep fryer; the kitchen supplier | Serve 80 meals, or take $500 in a day |
| Hand mill; wheat at Dot's | Pick 120 crops |
| Brick oven | Mill 20 bags of flour |
| Hotbox | Sell 60 hot things (fried or baked) |
| Long bay | 10 trucks stop |
| Sprinkler | Pick 250 crops and own a rainwater tank |
| Hay stockpile | Cut 200 grass |
| Park bench, barbecue | 150 customers served |
| String lights, flower box, birdbath | Build 10 things from Seats and Looks |
| Pond | Build 25 things from Seats and Looks |
| Radio; the wireless shop | Open 15 days |
| Donation box | Take $50 in tips |
| Christmas lights | It's December |
| Hollis's | Serve 30 meals with something cooked |
| The produce wholesaler | Sell 200 things you grew (buying in comes after growing, per the game plan's step 6) |
| The packs shop | Carry 2,000 things |

Capstone (3 of 5) for the Café chapter: take $1,500 in a day; serve 300 meals; 25 trucks stop in a week; 10 regulars;
open 30 days. Then build the café.

### How hard

"Not too easy." A group playing normally should finish Chapter 1 in the first session (it's the guide), Chapter 2
over roughly the next two or three sessions, and Chapter 3 over many more. Counts are written so a stop working
several lines at once opens something every so often, and a stop doing one thing opens its own line faster but not the
others. The critics recompute this against real prices and day lengths before it's built, and playtesting tunes it.
Counts live in one table so tuning is a data change.

## Constraints

- Host-authoritative, saved in `Session.state`, sent to joiners like the rest of the stop. Counts are integers. Builds
  look up whether they're open in one place, so later things add a line each, not code.
- All words are pixel text.
- Old saves: everything already built, owned or on the phone stays open. A save that has built anything past Chapter 1
  starts in the chapter of its furthest build, so nobody's stop shrinks. Counts start from zero.
- The console has an "unlock all" for testing.
- The first-days guide's steps must each find their thing already open.

## Approaches considered

1. **Deeds** (chosen by the owner): each thing opens from something you do that leads to it. Most natural, and it
   teaches; more to write per item, but one data field each.
2. **Stop levels:** one bar filled by money and customers, opening batches. Simple, but grindy, and says nothing about
   what to try next.
3. **Permits bought with money:** real choices, but one best order, and money does two jobs.

## Left to the builder

The exact deed names and which events feed them; how the menu draws a locked tile (in the One Dusk style); the note's
wording; the Deeds page layout on the phone; how old saves pick their chapter.

## Open for the owner

- Old saves: start at the chapter of their furthest build (the draft's call), or open everything they had and leave the
  rest to earn?
- Should solo play be any easier? (The draft's call: no, but deeds count anyone's work, so staff help.)
