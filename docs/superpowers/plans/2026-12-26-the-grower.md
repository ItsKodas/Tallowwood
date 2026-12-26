# The Grower Implementation Plan

> **For agentic workers:** Steps use checkbox (`- [ ]`) syntax for tracking. The owner asked for no new committed tests and no full suite: checks are throwaway `zz_*.gd` files, removed before merging.

**Goal:** Whoever plants a crop gets better at growing as people buy it, and how well it was looked after decides how good it is.

**Architecture:** The soil keeps two marks for each planting: dry nights, and whether a player has tended it. As a crop's picked they become a care score, and `Trades.mark` turns that into a grade beside `by`, as for food. `Learning`, tips, thanks, the Trades app and `Perks` then work as they do for the Cook and the Baker.

**Tech Stack:** Godot 4.8, GDScript.

**Spec:** [`docs/superpowers/specs/2026-12-26-grower-sheddie-yard-boss-miner-design.md`](../specs/2026-12-26-grower-sheddie-yard-boss-miner-design.md), approved by the owner on 26 December 2026. This is its step 1. **Step 2 (names on dishes, wheat in bakes, one lesson for each thing sold) isn't in this plan.**

## Global Constraints

- Good needs 0.75 at every level. Ripper needs 0.95 at levels 4 and 5, 0.9 from level 6, 0.85 at level 10, and nobody makes one before level 4.
- 0.2 off for a night it stood dry if the planter was playing that day. 0.05 off for each day it stood ripe, up to 0.2. Never over 0.8 if staff picked it and no player ever watered it.
- A crop that comes back starts again with full marks after each picking.
- What staff plant is nobody's, and Plain. A friend can water or pick yours and it's still yours.
- Tips are the same share as for meals, and at most $2 a customer for crops, inside the $10 (see As built).
- No perk earns money or makes anything better.
- Old saves open. What's planted keeps its planter's name and loses no marks for nights before the update. Somebody joining midway needs nothing extra.
- Host only changes state through `Homestead.change`. Plain Australian English, no em dashes.

## Review Focus

- An old save, or a broken one, with soil that has none of the new fields, or junk in them.
- A planter who's renamed, has left for good or was away: their dry nights don't count, their name still goes on.
- Strawberries: marks from the last picking mustn't carry over.
- One crate with six growers' crops at three grades each: nobody's name lost before it has to be, and no Ripper made from a Plain.
- Armful and long rows from a client that lies: too many tiles, tiles too far off, without the perk, with full hands.

---

### Task 1: What the soil remembers, and what a crop's worth

**Files:** `game/rules/garden.gd`, `game/rules/trades.gd`, `game/sim/farming.gd`, `game/sim/farmhands.gd`, `game/sim/watering.gd`

**Produces:** `Garden.care(soil: Dictionary, day: int, is_by_staff := false) -> float`; soil fields `parched: int` (dry nights that count) and `tended: bool`; `Trades.GROWER := "grower"`; `Trades.grade(at_level: int, care: float, trade := COOK) -> int`; `Trades.mark` passes its trade on.

- [x] `Garden.overnight` adds one to `parched` where it adds one to `dry`. `picked` clears `parched` and `tended`. Neither is there until it's needed, so old soil reads as none.
- [x] `Farming.tend` and `Watering.water_row` set `tended` when a player waters. Sprinklers, rain and staff don't.
- [x] `Garden.care`: `1.0 - 0.2 * parched - minf(0.05 * (day - ready), 0.2)`, not under 0, and at most 0.8 when staff pick one that isn't `tended`.
- [x] `Trades`: `GOOD_NEEDS` and `RIPPER_NEEDS` go by trade. The Baker keeps the Cook's. `of_item` gives `GROWER` for a crop that's food, so not wheat. `NAMES` and `EACH` get it (200 for now: Task 5).
- [x] Picking, by a player or staff, marks the crop with `Trades.mark(state, soil.by, GROWER, Garden.care(...))`. `Farmhands._add_lot` only joins lots of one maker *and* grade.
- [x] `Garden.fill_in` puts junk right: `parched` a whole number from 0, `tended` a bool.
- [x] Check in `zz_grower.gd`: every row of the design's table at levels 1, 4, 6 and 10; strawberries picked twice; a planter who was away; soil with no new fields; six growers' crops in one crate.

### Task 2: Learning, tips, thanks and who remembers you

**Files:** `game/sim/learning.gd`, `game/rules/whose.gd`, `game/rules/familiar_faces.gd`, `game/sim/thanks.gd`

- [x] A shopper who buys a crop somebody planted teaches the Grower, as `Learning.sold` does for the rest. It isn't shared out by `more_hands`, as just as many shoppers come however many of us are on.
- [x] `FamiliarFaces._goes_with`: crops go with the Grower, not the Cook. Faces from before `ate` was kept still show in every trade.
- [x] `Whose.LINES` gets `ripper_grew`, `ripper_grew_self`, and `signature` works for crops too. "Ripper feed" is never said about a lettuce.
- [x] Check: each line reads right for "lettuces", "a pumpkin" and "potatoes".

### Task 3: Seeing it

**Files:** `game/view/main.gd`, `game/view/hands.gd`, `game/view/panels/phone/trades_app.gd`, `game/view/panels/trade_bar.gd`

- [x] Picking floats "+3 Good" or "+3 Ripper". `tended` carries `grade`.
- [x] Pointing at a crop says "Went dry one night" or "Went dry 2 nights", and "Ready for 3 days" once it's been waiting more than one.
- [x] The Trades app has the Grower's words. It's open from the first day, as anybody can hoe, so the app is never empty.
- [x] Look at it at 1,090 by 617 with three trades open.

### Task 4: The six perks

**Files:** `game/rules/perks.gd`, `game/rules/garden.gd`, `game/view/nudges.gd`, `game/view/panels/morning_card.gd`, `game/view/hands.gd`, `game/view/main.gd`, `game/sim/farming.gd`, `game/sim/homestead.gd`

| Perk | What it does here |
|---|---|
| **Paddock rounds** | My morning card also says what'll be ripe tomorrow if it's watered, what went dry last night, and tomorrow's weather (`Weather.day_of`) |
| **Hands off** | At 5 pm, one line naming what I planted that hasn't had water today |
| **Armful** | Shift and click picks every ripe tile of that crop joined to the one I clicked, that I can reach (`Water.ROW_REACH`) and carry, 25 at most |
| **Long rows** | Shift and drag with the hoe or seeds, up to 10 tiles, as the can does |
| **Remembered** | As the others have |
| **Your signature** | A crop. The road sign says "Jo's tomatoes" while they're up there. No menu board shows a crop |

- [x] `Farming.armful(name, cell)` and `Farming.row(name, slot, cells, does)` on the host, each checking the perk, the reach of every tile and what's being carried. Each sends one `garden` change, one for what they carry, and one `tended` with `cells`.
- [x] Everything that listens for `tended` (`Homestead`, `Moments`, sounds, pictures) copes with `cells`.
- [x] The host's answer to a tile somebody else got to first: skip it and do the rest.
- [x] `Perks.can_sign` for a crop goes by `Discovered.knows`.
- [x] Check each in `zz_grower.gd`, with a client that lies.

### Task 5: Measure, then set the number

- [x] Crop buyers a day, three days each: only a stall, solo and with four; a kitchen as well, solo and with four.
- [x] Set `EACH[GROWER]` so that with a kitchen as well, the Grower keeps up with the Cook. Write the numbers here.

### Task 6: See it, review it, merge it

- [x] Two windows, host and a friend who joins midway. An old save opened.
- [x] Fresh reviewers, then a checker for the fixes. Update `docs/README.md`, `docs/code-map.md`, Parts 2 and 3 of the game plan, `docs/trades.md` and this file. Merge into local main.

## As built

What differs from the design, and why:

- **Tips on crops stop at $2 a customer**, not $10 or the $5 it had to fall back on. The design meant about $50 a day from 100 tiles, and $2 is what comes
  near that ($64). At $10 it was $132 to $141.
- **The signature is on the road sign**, not a menu board, as no board shows crops.
- **"Round the paddocks" is called "Paddock rounds"**, so it fits in the smallest window.
- **Long rows leave alone what a friend dug today.** One tile at a time still can be planted.
- **Armful is Shift and click**, so a plain click still picks one. A picked lettuce keeps six days, and one on the plant waits.
- **A ripe crop says how good it'd be** if it's picked today, once that's better than Plain.
- What staff grow counts as Plain for who comes back. Wheat carries no name or grade, so it teaches nothing till step 2.

Measured, three days each, with everything Ripper. Crops a day is what's picked: 28 is about 40 tiles and 63 about 100.

| Stop | Players | Crops a day | Crop buyers | Meals | Grower learns, each | Cook learns, each (all Good) | Tips on crops at $2, and at $10 |
|---|---|---|---|---|---|---|---|
| Diner, stall only | 1 | 28 | 16 | | 64 | | $30, $64 |
| Diner, stall only | 1 | 63 | 33 | | 132 | | $64, $141 |
| Diner, stall only | 4 | 63 | 20 | | 68 | | $41, $132 |
| Diner with a kitchen | 1 | 28 | 14 | 9 | 55 | 26 | |
| Diner with a kitchen | 1 | 63 | 32 | 8 | 128 | 23 | |
| Diner with a kitchen | 4 | 63 | 20 | 14 | 58 | 16 | |
| Truck stop with a kitchen | 4 | 140 | 32 | 23 | 94 | 24 | |

Nobody makes a Ripper before level 4, and all Good teaches three quarters of that. So with `EACH[GROWER]` at 250 against the Cook's 100, and a kitchen
as well, getting to level 5 takes about this many days:

| | Cook | Grower |
|---|---|---|
| Alone, 40 tiles | 38 | 61 |
| Alone, 100 tiles | 43 | 26 |
| Four of us, 100 tiles | 62 | 57 |

A big garden is quicker for somebody alone. If that feels wrong in play, the thing to try is half a lesson after the first 20 buyers a day.

**Reviews.** The plan had one reviewer, and the build had two: one for the code and one as a player. Nothing critical in the build. Fixed: the morning card
said crops missed water after rain, wheat floated a grade, nobody was told why a crop was only Plain, Armful couldn't pick just one, tips were
over what was approved, the sign wasn't painted again when a signature changed, a row's hint counted tiles it'd skip, and a quick hoe drag could be lost. A fresh checker went over the fixes and found small gaps in the rows and the sign, which are closed too.

**Left as it is:** a grower whose crops all go into meals learns nothing till step 2, so the two should come out together. The sign can say "Jo's tomatoes"
when it's Sam's in the crate, as a menu board can with a dish. Whoever waters a friend's crop isn't thanked for it.
