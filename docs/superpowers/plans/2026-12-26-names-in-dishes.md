# Names in Dishes Implementation Plan

> **For agentic workers:** Steps use checkbox (`- [ ]`) syntax for tracking. The owner asked for no new committed tests and no full suite: checks are throwaway `zz_*.gd` files, removed before merging.

**Goal:** Whoever grew what's in a meal, or baked its bread, learns from it and gets thanked by name, and a bakery's wheat grower learns too.

**Architecture:** A dish's stamp gets two more marks beside `by` and `grade`: `grew` and `baked`, each `{by, what, grade}`. They're settled as it's made, by one new host class, `Ingredients`, which also keeps the count of wheat. `Learning.sold` then teaches each of them, one trade a player for each thing sold.

**Tech Stack:** Godot 4.8, GDScript.

**Spec:** [`docs/superpowers/specs/2026-12-26-grower-sheddie-yard-boss-miner-design.md`](../specs/2026-12-26-grower-sheddie-yard-boss-miner-design.md), approved by the owner on 26 December 2026. This is its step 2.

## Global Constraints

- **One thing sold teaches you one trade.** It goes to whichever job was nearest the plate: Cook, then Baker, then Grower. At level 10 in one, the lesson goes to the next. If Jo grew it and Sam made it, each learns a whole lesson.
- Each plate names one grower. If a few of us grew what's in it, it's whoever's been named least that day. Whoever made it only gets a turn if nobody else grew any of it.
- A stack only holds so many different makers (8). When it's full, the grower's name goes and the Cook's never does because of it.
- A better tomato doesn't make a better salad: `grew` and `baked` change no grade, price, tip or chance of a customer coming back.
- Wheat: one sheaf comes off the count for each loaf or pastry made here that's sold, one for each sheaf sold raw, two for each bag of flour. Growers with some left take turns.
- What staff plant is nobody's. Dishes staff make still name the player who grew or baked what's in them.
- Old saves open: food with neither mark names nobody, and nobody has any wheat counted yet. Somebody joining midway needs nothing extra.
- Host only changes state through `Homestead.change`. Plain Australian English, no em dashes.

## Review Focus

- Six growers and six cooks filling one fridge: no Cook's name or grade lost because of a grower's.
- Chips: the potato's grower has to get through being cut, a basket shared by two friends' chips, the fryer, hands, a hotbox and a staff member's plate.
- A level 10 Cook: their customers still teach their friends, and their own lettuce now teaches them as a Grower.
- A player whose id changes, or who's left for good, with wheat still counted or their name on a plate.
- A broken save with junk in `grew`, `baked` or `sheaves`.

---

### Task 1: The marks, and stacks that hold them

**Files:** `game/rules/bag.gd`, `game/rules/plates.gd`, `game/rules/ages.gd`, `game/rules/trades.gd`

**Produces:** `Trades.PARTS := {"baked": BAKER, "grew": GROWER}`; `Trades.part_of(food: Dictionary, part: String) -> Dictionary`, the mark, or `{}` when there's none or it's junk.

- [x] `Bag.STAMP` and `Plates.KEEPS` get `baked` and `grew`.
- [x] `Bag.with_lots`: only lots with the same maker, grade and marks are the same lot. With too many, the first to go together are two of one maker's within `JOINS`, chosen nearest in age as now, and of any as near as each other by what's lost: a grower, then a baker, then a grade.
- [x] `Bag._together` and `Ages.older`: a mark stays only when both are the same player's, as good as the worse.
- [x] `Plates.fill_old` drops a mark that's junk.
- [x] Check: 36 lots of 5, six cooks by six growers, into one fridge and served one at a time. Every plate still has its Cook and grade. Count how many still have their grower.

### Task 2: Who's in it

**Files:** create `game/sim/ingredients.gd`; modify `game/sim/kitchen.gd`, `game/sim/fryers.gd`, `game/sim/homestead.gd` (make it, clear it each day), `game/rules/whose.gd`

**Produces:** `Ingredients.marks(took: Dictionary, maker: String, plates: int) -> Dictionary`, `{baked, grew}` or fewer, from `Pockets.take`'s records and the maker's id. It counts `plates` towards whoever's named, on the host only, for today. `Ingredients.fried(grew: Array, maker: String) -> Dictionary`, the same from marks already on what went in the basket, counting nothing as they were counted when cut.

- [x] `Kitchen._finish` adds them for every lot, staff's and cut chips too.
- [x] Of a grower's crops in a lot, `what` is the first in the recipe's order, and `grade` their best of it.
- [x] `Fryers._put_in` keeps each different `grew` it takes in `basket.grew`, and `_lift` puts one on the batch.
- [x] Check: each recipe, by a player and by staff; six lettuces against thirty tiles; the maker's own; chips all the way to a sale.

### Task 3: Wheat

**Files:** `game/sim/ingredients.gd`, `game/sim/farming.gd`, `game/sim/farmhands.gd`, `game/sim/homestead.gd`, `game/rules/garden.gd`, `game/rules/whose.gd`

**Produces:** `state.sheaves`, `{player's id: {grade: how many}}`, changed by `{"do": "sheaves", "player", "has"}`; `Ingredients.picked(soil: Dictionary, many: int, is_by_staff := false)`; `Ingredients.sheaves_sold(item: String, took: Array) -> Dictionary`, called once for each sale by `Thanks.sold` before anything else, who the wheat was, as `{by, grade}`, or `{}`.

- [x] Every way of picking calls `picked`. The grade is what a crop as well looked after would get. At most 200 are kept for each player, as some of it goes into sandwiches or the bin and is never counted off.
- [x] Whoever's had the fewest sheaves used today is next, best grade first, and the maker only when nobody else has any.
- [x] `Whose.changed` moves a player's count to their new id. Opening a save drops whatever's junk.
- [x] Check: loaves, pastries, flour and raw wheat; two growers taking turns; a baker who grew their own.

### Task 4: Lessons, thanks and who comes back

**Files:** `game/sim/learning.gd`, `game/sim/thanks.gd`, `game/sim/regulars.gd`, `game/rules/whose.gd`, `game/view/panels/phone/trades_app.gd`

- [x] `Learning.sold` goes through Cook, Baker, Grower. A player who's had their turn from this sale is passed over, unless that trade's at level 10. A customer still teaches each trade once.
- [x] `Thanks.sold` puts `{by, how: "grew_in" or "baked_in", item: what, grade}` in `shopper.had`. They count towards what an absent friend's told they missed, and not towards whose food goes out first.
- [x] Lines, `{crops}` being "tomatoes": "Are those {by}'s {crops}? Beauty.", "{by} grew the {crops}? Good on 'em.", with ones for a Ripper, for bread, and said to the grower.
- [x] `Regulars`: they get to know the grower and the baker, by the crop or bread and not the dish, so the Trades app lists them under the right trade. `_best_of` leaves them out.
- [x] "Jo off today?" is never said when Jo's crop is in it, or of somebody who's never done that job for them.
- [x] The Trades app says meals with your crops in count, and that what you made yourself counts for the job nearest the plate.
- [x] Check: every line with every crop; every row of the one-lesson rule; a face who had Jo's lettuce in Sam's salad.

### Task 5: Measure, review, documents, merge

- [x] Run `zz_grows` with crops' names in the dishes: truck stop and diner, four players, before and after. If a Grower's days to level 5 fall well under a Cook's, raise `EACH[GROWER]`.
- [x] Rerun the touched test files, an old save, and two windows with somebody joining midway.
- [x] Fresh reviewers, fixes, a check of the fixes.
- [x] `docs/README.md`, `docs/game-plan.md` Parts 2 and 3, `docs/trades.md`, `docs/code-map.md`, the design's status line. Merge into local main.

## Left out, to tell the owner

- What goes in a pastry (Jo's pumpkins in Sam's pies) teaches nobody but through its wheat: raw pastry can't carry a name.

## As built

- **Being in a meal, or a pastry for lunch, counts double for the Grower.** Bread off the shelf doesn't. Far more people buy crops off the shelf than sit down to a meal, so without that
  somebody who only grows for the kitchen would take about 200 days to get to level 5.
- **After the stop's first 15 Grower lessons in a day, each counts half.** Without that, a group with a big garden and a kitchen got to level 5 in
  about 23 days, against 40 for a Cook.

What people learn each day, with everything Good, each of us cooking and growing, and nobody's meal having their own crops in it:

| Stop | Players | Crops a day | Cook | Grower | Days to level 5, Cook | Grower |
|---|---|---|---|---|---|---|
| Diner | 1 | 28 | 27 | 42 | 37 | 60 |
| Diner | 1 | 63 | 25 | 73 | 40 | 34 |
| Diner | 4 | 63 | 16 | 61 | 61 | 41 |
| Diner, no crops on the shelf | 4 | 0 | 17 | 33 | 58 | 75 |
| Truck stop | 4 | 140 | 29 | 87 | 35 | 29 |
| Truck stop, no crops on the shelf | 4 | 0 | 29 | 47 | 34 | 53 |

A bakery selling four pastries and bread, with wheat always to hand:

| Stop | Players | Buyers | Baker | Grower | Days to level 5, Baker | Grower |
|---|---|---|---|---|---|---|
| Diner | 4 | 43 | 30 | 71 | 44 | 35 |
| Truck stop, six pastries | 4 | 47 | 37 | 79 | 35 | 32 |

- **Names in a full fridge:** six cooks by six growers, 36 lots with three plates sold for each lot made. All 180 plates kept their Cook, and 133 to 155 kept their grower.

**The plan's review** found that wheat could go uncounted, that "Jo off today?" would be said about the wrong job, and that crops would have lost freshness for nothing.
All three are fixed above. Two of its points are left as the approved design has them:

- **Friends still share.** If Jo and Sam each cook with the other's lettuce, they both learn as Cooks and as Growers from each other's customers. Somebody alone only learns as the Cook.
- **A meal staff make can win its grower a regular,** as the design counts those meals for the grower.

**The build's reviews,** one on the code and one as a player, found nothing critical. Fixed: "Jo's lettuce again?" could be said to somebody who'd never had it, a
Plain meal cooked by staff could lose a grower their regulars, crops read oddly in a dish ("Jo's pumpkins"), a bakery's wheat grower was never named, wheat
taught twice as fast as other crops, whoever's crop came second in a recipe could go unnamed for days, and broken saves could trip up a fryer.
A fresh checker went over the fixes and found small gaps in whose turn it is and what's said, which are closed too.

**Left as it is:** somebody who stops coming after a friend's Plain meal is lost to whoever grew for it as well, if they like them both the same. It's the same for whoever served them.
