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
- Tips are the same share as for meals, up to $10 a customer.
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

- [ ] `Garden.overnight` adds one to `parched` where it adds one to `dry`. `picked` clears `parched` and `tended`. Neither is there until it's needed, so old soil reads as none.
- [ ] `Farming.tend` and `Watering.water_row` set `tended` when a player waters. Sprinklers, rain and staff don't.
- [ ] `Garden.care`: `1.0 - 0.2 * parched - minf(0.05 * (day - ready), 0.2)`, not under 0, and at most 0.8 when staff pick one that isn't `tended`.
- [ ] `Trades`: `GOOD_NEEDS` and `RIPPER_NEEDS` go by trade. The Baker keeps the Cook's. `of_item` gives `GROWER` for a crop that's food, so not wheat. `NAMES` and `EACH` get it (200 for now: Task 5).
- [ ] Picking, by a player or staff, marks the crop with `Trades.mark(state, soil.by, GROWER, Garden.care(...))`. `Farmhands._add_lot` only joins lots of one maker *and* grade.
- [ ] `Garden.fill_in` puts junk right: `parched` a whole number from 0, `tended` a bool.
- [ ] Check in `zz_grower.gd`: every row of the design's table at levels 1, 4, 6 and 10; strawberries picked twice; a planter who was away; soil with no new fields; six growers' crops in one crate.

### Task 2: Learning, tips, thanks and who remembers you

**Files:** `game/sim/learning.gd`, `game/rules/whose.gd`, `game/rules/familiar_faces.gd`, `game/sim/thanks.gd`

- [ ] A shopper who buys a crop somebody planted teaches the Grower, as `Learning.sold` does for the rest. It isn't shared out by `more_hands`, as just as many shoppers come however many of us are on.
- [ ] `FamiliarFaces._goes_with`: crops go with the Grower, not the Cook. Faces from before `ate` was kept still show in every trade.
- [ ] `Whose.LINES` gets `ripper_grew`, `ripper_grew_self`, and `signature` works for crops too. "Ripper feed" is never said about a lettuce.
- [ ] Check: each line reads right for "lettuces", "a pumpkin" and "potatoes".

### Task 3: Seeing it

**Files:** `game/view/main.gd`, `game/view/hands.gd`, `game/view/panels/phone/trades_app.gd`, `game/view/panels/trade_bar.gd`

- [ ] Picking floats "+3 Good" or "+3 Ripper". `tended` carries `grade`.
- [ ] Pointing at a crop says "Went dry one night" or "Went dry 2 nights", and "Ready for 3 days" once it's been waiting more than one.
- [ ] The Trades app has the Grower's words. It's open from the first day, as anybody can hoe, so the app is never empty.
- [ ] Look at it at 1,090 by 617 with three trades open.

### Task 4: The six perks

**Files:** `game/rules/perks.gd`, `game/rules/garden.gd`, `game/view/nudges.gd`, `game/view/panels/morning_card.gd`, `game/view/hands.gd`, `game/view/main.gd`, `game/sim/farming.gd`, `game/sim/homestead.gd`

| Perk | What it does here |
|---|---|
| **Round the paddocks** | My morning card also says what'll be ripe tomorrow if it's watered, what went dry last night, and tomorrow's weather (`Weather.day_of`) |
| **Hands off** | At 5 pm, one line naming what I planted that hasn't had water today |
| **Armful** | One click picks every ripe tile of that crop joined to the one I clicked, that I can reach (`Water.ROW_REACH`) and carry, 25 at most |
| **Long rows** | Shift and drag with the hoe or seeds, up to 10 tiles, as the can does |
| **Remembered** | As the others have |
| **Your signature** | A crop. A menu board showing it says "Jo's tomatoes" |

- [ ] `Farming.armful(name, cell)` and `Farming.row(name, slot, cells, does)` on the host, each checking the perk, the reach of every tile and what's being carried. Each sends one `garden` change, one for what they carry, and one `tended` with `cells`.
- [ ] Everything that listens for `tended` (`Homestead`, `Moments`, sounds, pictures) copes with `cells`.
- [ ] The host's answer to a tile somebody else got to first: skip it and do the rest.
- [ ] `Perks.can_sign` for a crop goes by `Discovered.knows`.
- [ ] Check each in `zz_grower.gd`, with a client that lies.

### Task 5: Measure, then set the number

- [ ] Crop buyers a day, three days each: only a stall, solo and with four; a kitchen as well, solo and with four.
- [ ] Set `EACH[GROWER]` so that with a kitchen as well, the Grower keeps up with the Cook. Write the numbers here.

### Task 6: See it, review it, merge it

- [ ] Two windows, host and a friend who joins midway. An old save opened.
- [ ] Fresh reviewers, then a checker for the fixes. Update `docs/README.md`, `docs/code-map.md`, Parts 2 and 3 of the game plan, `docs/trades.md` and this file. Merge into local main.
