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

- [ ] `Bag.STAMP` and `Plates.KEEPS` get `baked` and `grew`.
- [ ] `Bag.with_lots`: only lots with the same maker, grade and marks are the same lot. With too many, the first to go together are two of one maker's within `JOINS`, chosen by what's lost: nothing, then a grower, then a baker, then a grade, and after that by nearest in age.
- [ ] `Bag._together` and `Ages.older`: a mark stays only when both have the same one.
- [ ] `Plates.fill_old` drops a mark that's junk.
- [ ] Check: 36 lots of 5, six cooks by six growers, into one fridge and served one at a time. Every plate still has its Cook and grade. Count how many still have their grower.

### Task 2: Who's in it

**Files:** create `game/sim/ingredients.gd`; modify `game/sim/kitchen.gd`, `game/sim/fryers.gd`, `game/sim/homestead.gd` (make it, clear it each day), `game/rules/whose.gd`

**Produces:** `Ingredients.marks(took: Dictionary, maker: String, plates: int) -> Dictionary`, `{baked, grew}` or fewer, from `Pockets.take`'s records and the maker's id. It counts `plates` towards whoever's named, on the host only, for today. `Ingredients.fried(grew: Array, maker: String) -> Dictionary`, the same from marks already on what went in the basket, counting nothing as they were counted when cut.

- [ ] `Kitchen._finish` adds them for every lot, staff's and cut chips too.
- [ ] Of a grower's crops in a lot, `what` is the first in the recipe's order, and `grade` their best of it.
- [ ] `Fryers._put_in` keeps each different `grew` it takes in `basket.grew`, and `_lift` puts one on the batch.
- [ ] Check: each recipe, by a player and by staff; six lettuces against thirty tiles; the maker's own; chips all the way to a sale.

### Task 3: Wheat

**Files:** `game/sim/ingredients.gd`, `game/sim/farming.gd`, `game/sim/farmhands.gd`, `game/sim/homestead.gd`, `game/rules/garden.gd`, `game/rules/whose.gd`

**Produces:** `state.sheaves`, `{player's id: {grade: how many}}`, changed by `{"do": "sheaves", "player", "has"}`; `Ingredients.picked(soil: Dictionary, many: int, is_by_staff := false)`; `Ingredients.sheaves_sold(item: String, took: Array, maker: String) -> Dictionary`, who the wheat was, as `{by, grade}`, or `{}`.

- [ ] Every way of picking calls `picked`. The grade is what a crop as well looked after would get. At most 200 are kept for each player, as some of it goes into sandwiches or the bin and is never counted off.
- [ ] Whoever's had the fewest sheaves used today is next, best grade first, and the maker only when nobody else has any.
- [ ] `Whose.changed` moves a player's count to their new id. Opening a save drops whatever's junk.
- [ ] Check: loaves, pastries, flour and raw wheat; two growers taking turns; a baker who grew their own.

### Task 4: Lessons, thanks and who comes back

**Files:** `game/sim/learning.gd`, `game/sim/thanks.gd`, `game/sim/regulars.gd`, `game/rules/whose.gd`, `game/view/panels/phone/trades_app.gd`

- [ ] `Learning.sold` goes through Cook, Baker, Grower. A player who's had their turn from this sale is passed over, unless that trade's at level 10. A customer still teaches each trade once.
- [ ] `Thanks.sold` puts `{by, how: "grew_in" or "baked_in", item: what, grade}` in `shopper.had`. They count towards what an absent friend's told they missed, and not towards whose food goes out first.
- [ ] Lines, `{crops}` being "tomatoes": "Are those {by}'s {crops} in here? Beauty.", "You can taste {by}'s {crops} in this.", with ones for a Ripper, for bread, and said to the grower.
- [ ] `Regulars`: they get to know the grower and the baker, by the crop or bread and not the dish, so the Trades app lists them under the right trade. `_best_of` leaves them out.
- [ ] "Jo off today?" is never said when Jo's crop is in it.
- [ ] The Trades app says meals with your crops in count, and that what you made yourself counts for the job nearest the plate.
- [ ] Check: every line with every crop; every row of the one-lesson rule; a face who had Jo's lettuce in Sam's salad.

### Task 5: Measure, review, documents, merge

- [ ] Run `zz_grows` with crops' names in the dishes: truck stop and diner, four players, before and after. If a Grower's days to level 5 fall well under a Cook's, raise `EACH[GROWER]`.
- [ ] Rerun the touched test files, an old save, and two windows with somebody joining midway.
- [ ] Fresh reviewers, fixes, a check of the fixes.
- [ ] `docs/README.md`, `docs/game-plan.md` Parts 2 and 3, `docs/trades.md`, `docs/code-map.md`, the design's status line. Merge into local main.

## Left out, to tell the owner

- What goes in a pastry (Jo's pumpkins in Sam's pies) teaches nobody but through its wheat: raw pastry can't carry a name.
