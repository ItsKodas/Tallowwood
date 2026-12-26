# Cooks learn Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a meal comes out Plain, Good or Ripper by how carefully it was made and how good a Cook made it, and Cooks get better as people buy their food.

**Architecture:** a new static `Trades` has the levels, grades and tips. Food made by a player carries `grade` beside `by`, set once as it's made. A new host-only `Learning` (`home.learning`) hears of each meal sold through `Thanks.sold`, works out what it taught, and keeps `state.trades`. The cook trial's cuts become part of the game, and its made-up level bar becomes the real one.

**Tech Stack:** Godot 4.8, GDScript. Checks with `game/tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-25-trades-and-regulars-design.md`, approved by the owner. This is its step **2a** only: "Who did it", "Plain, Good or Ripper", "Experience", "Levels", and the chances in "Faces who come back". The owner said "start on Cook levels now" on 26 December 2026, before playing 1a and 1b.

**Not in this plan:** the Trades app, perks and "Take this further?" (2b), bread and pastries (2c), crops (3), staff who learn (5).

## Global Constraints

- The host runs the world. Changes to `state` go through `Homestead.change()`. `rules/` is static, `sim/` is host only.
- **A Cook's food is every dish:** the four from the prep table and the two from the fryer. Bread, pastries, crops, staff's food and food from before this carry no grade. They sell as now, with no new tip. For who comes back, staff's dishes count as Plain and the rest as Good.
- There's no "bad", nothing unkind is said about Plain, and nothing shows one friend's level to another.
- Good needs 0.8 at levels 1 and 2, 0.75 at 3, 0.7 at 4 and 5, then 0.65. Ripper needs 0.95 at 4 and 5, 0.9 at 6 and 7, 0.8 at 8 and 9, and 0.75 at 10. Not before level 4.
- Tips: 10% for Good and 25% for Ripper of what those things cost, added up over a customer's visit, to the nearest dollar, $10 at most.
- A customer teaches 2 for Plain, 3 for Good and 4 for Ripper, once a customer, divided by `more_hands()`.
- Level *n* to the next takes *n* × 100. Ten levels. Nobody loses a level.
- Remembered: 2%, 5%, 10%. Keeps coming: 50%, 75%, 90%.
- Old saves open: anything missing is empty and any junk goes. Works for someone joining midway, for one player and for ten.
- Words are plain Australian English, no em dashes, no assumed gender.
- **No new committed tests** (owner's rule). Tests that check the trial or the fryer's old scores are changed to match. Throwaway checks go in `game/tests/zz_*.gd`. Run only the files a task touches.
- Commits end with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. Never push or release.

## Measured first

The design's hours were sums, and said to measure before setting numbers. Four simulated days each, the staff serving and the fridges
kept full, players doing nothing. "For each Cook's worth" is meals a day divided by `more_hands()`, which is what experience goes by.

| Stop | On | Meals a day | For each Cook's worth | Minutes a day |
|---|---|---|---|---|
| Diner | 1 | 12.3 | 12.3 | 17 |
| Diner | 4 | 27.5 | 12.5 | 17 |
| Diner | 10 | 31.8 | 6.9 | 17 |
| Truck stop | 1 | 13.8 | 13.8 | 17 |
| Truck stop | 4 | 25.5 | 11.6 | 17 |
| Nearly a cafe | 1 | 9.3 | 9.3 | 17 |
| Nearly a cafe | 4 | 19.0 | 8.6 | 17 |

At 3 a customer that's 26 to 41 a day for one or four on: level 2 in 45 to 65 minutes, level 5 in 7 to 11 hours and level 10 in about
30 to 45, sooner with more Ripper. The design aimed for 40 minutes, 7 hours and 30 hours, and nobody but staff served in these, so its
numbers stay. Ten on are held up by one till and two staff here, which players at a second till would fix. Nobody had a second meal in a
visit. The farm stall has no staff, so it only feeds people when somebody's there to serve.

## My calls

- **The grade is set as the food's made, and kept.** The design stores the care and works the grade out later. Then food would get better in the fridge when its Cook went up a level, and tenths can't tell 0.65 from 0.7.
- **A customer teaches as they pay for their first meal.** A second meal in the same visit, from a menu board, teaches nobody. It's rare, and waiting till they leave would lose whoever's still eating when the game closes.
- **Learning from a friend's customers pairs them off:** my third customer today with your third. As each pair fills, each of us learns what the other's customer taught, or double from a friend two or more levels ahead.
- **Cut chips have no grade,** as the fryer decides. The strip says so.
- **Levels go straight past 5 for now.** Asking "Take this further?" only means something with a second trade, so it comes with the app. Which trade is first can still be changed until level 7.
- **Staff's dishes count as Plain for who comes back,** as the design says they are, or a friend's rushed lunch would lose regulars that
  staff's would've kept. Bread, crops and old food count as Good.
- **Nothing ever says "Plain".** In a shared fridge it would mark a friend's rushed work. Only Good and Ripper are named.
- **These tips aren't counted in the "Take $ in tips" goals,** which were set for tips at the table and in the box. They'd be done in a few days. They are in the day's takings, as the dollar for home baking is.
- **Test stops start with a Cook level** to match how far along they are, so Ripper can be tried at once.

## Review Focus

1. **A plate with a grade moved anywhere** (hands, fridge, hotbox, fryer, staff, bag, bin, a save): it keeps its grade and its maker, and two grades never become one lot unless there are too many lots. (Task 1)
2. **A care that isn't a real number, or is out of range, from another PC:** no crash, nothing better than 1. (Task 2)
3. **A friend's id changes while they have a level, or on a day they've sold food:** the higher level stays, and they never learn from themself as a friend. (Tasks 1 and 3)
4. **A Cook goes up a level while they're away:** they're told once, when they join. (Task 4)
5. **A friend lifts someone's basket:** never worse for the owner of it than 0.7, unless it was already past it. (Task 2)

## Files

| File | What it's for |
|---|---|
| `rules/trades.gd` (new) | `Trades`: levels, what each grade needs, marks, tips, reading and mending `state.trades` |
| `sim/learning.gd` (new) | `Learning`, `home.learning`: what each customer teaches, and to whom |
| `rules/bag.gd`, `rules/ages.gd`, `rules/plates.gd` | Food keeps its grade |
| `rules/frying.gd`, `sim/fryers.gd`, `sim/kitchen.gd`, `sim/homestead.gd` | How careful it was, and the grade that gives |
| `sim/service.gd`, `sim/kitchen.gd`, `sim/thanks.gd`, `sim/regulars.gd`, `rules/whose.gd` | Tips, learning, who comes back, and words for a Ripper |
| `view/panels/trade_bar.gd` (new), `prep_strip.gd`, `prep_board.gd`, `prep_steps.gd` | Rated cuts for everyone, the level bar, and how the lot will come out. `cook_trial.gd` goes |
| `view/main.gd`, `view/screen/slot_row.gd`, `view/screen/hud.gd`, `view/panels/missed_card.gd` | Seeing the grade on food, and hearing about a new level |

---

### Task 1: Levels, and food that keeps its grade

**Files:** create `rules/trades.gd`; modify `rules/bag.gd` `STAMP`, `with_lots`, `_nearest_two`, `_together`; `rules/ages.gd` `older`; `rules/plates.gd` `KEEPS`, `fill_old`; `rules/whose.gd` `changed`; `sim/homestead.gd` `_init`, `apply`. Check: `zz_trades.gd`, `zz_whose_food.gd`, `test_kitchen`, `test_served_goods`.

**Interfaces:**
- `Trades.PLAIN`, `GOOD`, `RIPPER` are 1, 2, 3. A slot's, lot's or plate's `grade` is one of them, or missing. `Trades.grade_of(food: Dictionary) -> int` gives 0 for missing or junk. `Trades.WORDS` is `{1: "Plain", 2: "Good", 3: "Ripper"}`.
- `state.trades`: `{player id: {"cook": experience as a float}}`.
- `Trades.level_at(total: float) -> int`, `into_level(total) -> float`, `needed(level) -> int`, `Trades.learnt(state, player, trade) -> float`, `Trades.level(state, player, trade) -> int`.
- `Trades.of_item(item) -> String`: `"cook"` for a dish, else `""`.
- `Trades.grade(level: int, care: float) -> int`, allowing for 0.8 being a hair under itself.
- `Trades.mark(state, name, care: float) -> Dictionary`: `Whose.mark`, and a grade if that's a player and care isn't under 0, which means nobody judged it.
- `Trades.tip(worth: float) -> int`, worth being the shares of the price already added up, and `Trades.share(grade) -> float`.
- `Trades.changed(to, from, player)` keeps the higher of the two. `Trades.drop_bad(state)`.
- Change `{"do": "trade", "player", "trade", "learnt": float, "up": level}`, with `up` only when it's a new level.
- Lots join only with the same maker and grade. With too many, one maker's near in age join first and take the lower grade, before anybody's name is lost.

- [ ] Checks: level edges (0, 99.9, 100, 1000, 4500). The needs table at every level. Two grades by one maker stay two lots through a fridge, a hand, a hotbox, a bag and a save. Nine lots by three makers keep all three names. Junk goes. An id change keeps the higher.
- [ ] Commit.

### Task 2: How careful it was

**Files:** `view/panels/prep_steps.gd`, `prep_strip.gd` `refresh`, `sim/homestead.gd` `prep_done`, `sim/kitchen.gd` `prep_done`, `_finish_by_hand`, `_finish`; `rules/frying.gd` `how_well`; `sim/fryers.gd` `_lift`. Check: `zz_trades.gd`, `test_frying`, `test_fryer`, `test_kitchen`, `test_prep_strip`.

**Interfaces:**
- `PrepSteps.care() -> float`: the average of the cuts so far, Spot on 1, Near enough 0.6, Bit off 0.
- Ask `prep_done` may have `"care": float`. Not a real number: turned down as nonsense. Otherwise it's kept within 0 to 1. Missing: not judged. It waits on the job with `done`, and never goes on to the next lot.
- `Frying.how_well(basket, now, is_helped := false) -> float`: 1 until 6 seconds after it's cooked, down in a straight line to 0.5 as it overcooks, never more than 0.25 from then, 0.4 off for chips that weren't shaken, 0 burnt. Helped, at least 0.7 until it overcooks.
- `made_dish` and `fried` changes have `grade`. The `fried` record's `well` is this score.

- [ ] Checks: all Spot on is 1. NaN, infinity, -3 and 7. A quick lot held by the host keeps its care, and the next lot starts without it. Fried at 0, 6, 13, 20 and 21 seconds past cooked, unshaken, helped, helped and overcooked. Staff's lots have no grade.
- [ ] Commit.

### Task 3: Tips, learning, and who comes back

**Files:** create `sim/learning.gd`; modify `sim/kitchen.gd` `hand_over`, `sim/service.gd` `bring`, `sim/thanks.gd` `sold`, `sim/regulars.gd` `left`, `rules/whose.gd` `LINES`, `lines_for`, `sim/homestead.gd` `end_day`. Check: `zz_trades.gd`, `zz_thanks.gd`, `zz_faces.gd`, `test_take_orders`.

**Interfaces:**
- `Learning.tip_for(who: int, item: String, took: Array) -> int`: what this customer adds for these. `shopper.worth` is the shares so far and `shopper.tipped` what they've given. It's in the sale's `paid`, with `tip` on the `sale` change.
- `Learning.sold(who: int, item: String, took: Array)`, called once by `Thanks.sold`: nothing if `shopper.taught` has that trade already, which it only does once a player's learnt.
- `today.learnt`: `{trade: {player id: [what each customer taught, in order]}}`, saved with the day and left out of the morning's report. Ids in it go through `Whose.now` before they're used.
- Each customer: the maker learns `{0: 3, 1: 2, 2: 3, 3: 4}[grade] / more_hands()`. Then for each friend with at least as many customers of that trade today, each learns the other's of the same number, double from a friend two or more levels ahead, by the levels before this customer.
- `Regulars.REMEMBERED` and `KEEPS_ON` become tables by grade, by the best of what they had that visit.
- `had` entries keep the best `grade`. For a Ripper there are more things to say: "Ripper feed. Tell {by} from me.", "{by} made this? That's a ripper.", and to them "Ripper feed, {by}. Cheers.", "That's a ripper, {by}."

- [ ] Checks: two Cooks sharing 20 customers each learn what one on their own would. A late starter two levels behind learns faster. One token tray teaches a token. A day carried over a save doesn't pay twice. An id change mid-day. A $6 to $9 meal tips $1 for Good, $2 for Ripper.
- [ ] Commit.

### Task 4: Seeing it

**Files:** create `view/panels/trade_bar.gd`; delete `view/panels/cook_trial.gd`; modify `prep_strip.gd`, `prep_board.gd`, `view/main.gd`, `view/screen/slot_row.gd`, `view/screen/hud.gd`, `view/panels/missed_card.gd`, `sim/regulars.gd` `note_missed`, `rules/familiar_faces.gd` `missed`, `sim/presets.gd`; tests `test_cut_quality`, `test_prep_glide`, `test_prep_strip`.

**Interfaces:**
- The rated cuts, big foods, ticks and knife are always on. `PrepBoard.WORDS` has the three ratings.
- `TradeBar.new("cook")` draws "Cook 3" and how far through the level I am, from `state.trades`. Pointing at it: "120 of 300 to level 4. You learn when people buy what you've made."
- Once a lot's chopped, the bar says what it will be, "Good" or "Ripper". The number that flies into the fridge and floats over the table says it as well: "+5 Good". So does a lifted basket.
- Food on a slot is named "Ripper garden salads". A stack of more than one kind: "3 Ripper, 2 Good."
- A sale's tip floats on its own: "+$8", then "+$2 tip" (`paid` has both).
- On a new level, only its Cook is told: "You're a level 4 Cook now. Your best can be Ripper." If they're away it's on the card when they join, as `missed[player].up`: `{trade: level}`, which `FamiliarFaces.changed` and `drop_bad` keep.

- [ ] By eye at the smallest window and the usual one.
- [ ] Commit.

### Task 5: Check it, review it, finish

- [ ] Simulate days with one, four and ten: experience a day, tips, takings, and faces, on Plain, Good and Ripper. Compare with the design's hours.
- [ ] Two windows on the side monitor from a 0.17.0 save: a friend joins midway, both cook, a level comes up. Take pictures.
- [ ] Fresh reviewers of the branch: one for code, saves and multiplayer, one for balance and feel. Check what they claim, fix, and have the fixes checked.
- [ ] Update `docs/README.md`, the code map, Parts 2 and 3 of the game plan, and the design's status. Delete the `zz_` files, merge into local main, import there, and report.

## Changed by the reviews

**Of this plan,** by one fresh reviewer, all checked against the code: staff's dishes and "Plain" as above; a new level surviving a reload and
an id change; radish and pineapple cuts, whose marks are only two of the picture's dots apart, so one dot off came out Near enough on one
side and Bit off on the other; too many lots joining the nearest in grade first; an open strip hearing about its Cook's level.

**Found while looking at it:** the level bar was only ever in copies run from the project, and with it the strip was 126 units too wide
for the smallest window. It takes only what's spare now.

**Of the build,** by two fresh reviewers, one for code and one for balance and feel. Fixed:

- The hint under the board says to cut on the marks, and that the fryer decides for chips.
- Level 2 says what's coming at level 4, and level 4 how to get it.
- A regular who only knows a friend for serving or building keeps coming 75% of the time after plain food, as before levels. One who
  knows a Cook just as well still goes by the food.
- With two or more friends playing lately, cooking stops bringing one player more regulars once they have half the room, or 8 if that's
  more (what they'd have alone). A Ripper Cook could've filled it.
- The goal for tips says which tips: at tables and in donation boxes.
- The Storage app could call a mixed stack Ripper, by the first of it.
- Junk in the day's learning, in a broken save, is dropped.

## Left as it is

- Someone who only fries sees their level on the prep strip, not at the fryer. The Trades app (2b) will show it.
- Levels 5, 7 and 9 only say the number. That's where perks go in 2b.
- A friend lifting your unshaken chips makes them Good from level 4. The design says help never hurts.
- Six-cut dishes (wraps and fruit cups) are no easier at level 3 than 2, or at 10 than 8.
- Anyone patient can make Good from level 1 and Ripper from level 4 every time. The levels help the quick and the clumsy.
- If someone's id changes in the middle of a day, a friend may miss learning from a few of their customers.
- By the owner's rule there are no new tests, so levels, tips and learning were only checked by throwaway ones.

## Simulated

Two days each, players serving as well as staff, care 0.85 (Good) unless it says.

| Stop | On | Cooks | Each learns a day | Tips a day | Takings a day |
|---|---|---|---|---|---|
| Diner, staff serving | 1 | 1 | 36 | $12 | $728 |
| Diner, staff serving, care 0.5 (Plain) | 1 | 1 | 21 | $0 | $754 |
| Diner | 1 | 1 | 63 | $21 | $879 |
| Truck stop | 1 | 1 | 63 | $21 | $832 |
| Diner | 4 | 1 | 61 | $45 | $1,537 |
| Diner | 4 | 4 | 46 | $48 | $1,620 |
| Diner | 10 | 1 | 40 | $61 | $2,163 |
| Diner | 10 | 5 | 39 | $62 | $1,914 |
| Truck stop, level 6, all Ripper | 4 | 2 | 48 | $89 | $1,215 |
| Nearly a cafe, level 6, all Ripper | 10 | 4 | 48 | $137 | $1,765 |

So a bigger crew doesn't learn faster: it's 63 on your own and 61 with four on, as long as you serve too. These players serve the moment
anyone waits, so real ones fall between them and leaving it all to staff. Level 2 comes in 30 to 50 minutes, level 5 in 5 to 8 hours and
level 10 in about 20 to 30. Ten with one Cook is slower, as there are only so many tills. Tips are 2% to 8% of takings.
