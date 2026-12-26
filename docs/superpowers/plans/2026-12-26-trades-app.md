# The Trades app and the Cook's tree Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a Trades app on the phone shows how far along you are as a Cook, and lets you pick six perks as you go up levels.

**Architecture:** `Trades` gets the list of perks and the rules for picking one. What each player's picked is in a new `state.perks`, changed only by the host. The perks themselves are what one player's own PC shows them, worked out from what every PC already has, so the host does nothing more while they're in use, but for whose name is on a menu board. The app is drawn like Research, with its own small map.

**Tech Stack:** Godot 4.8, GDScript. Checks with `game/tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-25-trades-and-regulars-design.md`, approved by the owner. This is its step **2b** only: "Skill trees", and the Cook's half of it. The owner said "Start the Trades app" on 26 December 2026, before playing Cook levels.

**Not in this plan:** the Baker's tree and Baker's clock (2c), so what the oven says doesn't change yet. "Take this further?" and the rising cost of a second trade, which mean nothing until there's a second trade, so they come with 2c.

## Global Constraints

- The host runs the world. Changes to `state` go through `Homestead.change()`. `rules/` is static, `sim/` is host only.
- Six perks in three branches of two. One pick each at levels 2, 3, 4, 5, 7 and 9. The second of a branch needs the first. By level 9 you have them all.
- Perks help you notice more, or put your name to something. None pays money, changes a score or a price, or makes food better.
- Anything locked in Research is never named. A perk that needs something the stop hasn't opened is blacked out, says only that it's for later, and can't be picked. The pick waits.
- Nobody's shown another player's level, perks or regulars.
- Old saves open: anything missing is empty and any junk goes. Works for someone joining midway, for one player and for ten.
- Words are plain Australian English, no em dashes, no assumed gender. Text in the game's pixel letters.
- **No new committed tests** (owner's rule). Tests that check words or lists this changes are changed to match. Throwaway checks go in `game/tests/zz_*.gd`. Run only the files a task touches.
- Commits end with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. Never push or release.

## What the code already does

Found before planning, and it changes two of the perks.

- **Everyone already sees orders from anywhere at the stop.** The Orders list does it, but only for tills set to "Take orders only". At an ordinary counter or bell, what the line wants shows only over their heads. So **What's wanted** adds the line at every till to that list. Each PC is already sent what everyone in line wants (`Highway.rings`).
- **The game doesn't know what a regular's had from you,** only what they've had, and how many times they've had something of yours. So **Remembered** needs that noted from now on, for everybody, or it would be empty when picked.
- **Nobody's told when a basket wants a shake or a lift.** You hear the oil change if you're near. The smoke alarm before it burns is for anybody in or near that shop, and stays.

## My calls

- **Six perks, as the design has them:**

| Branch | First | Then |
|---|---|---|
| Kitchen | **What's wanted.** The Orders list also shows what everyone in line is after, before they've ordered | **Running low.** You hear when a dish is down to its last two plates |
| Fryer | **Good ear.** You hear when your basket wants a shake or a lift, wherever you are at the stop | **Cook's clock.** Your basket says exactly how long till it wants you, and how long you've got |
| Name | **Remembered.** See who comes back for your food, what they've had of yours and when they're due | **Your signature.** Pick a dish, and any menu board showing it has your name on it |

- **A pick can't be undone.** You get all six in the end, so it's only the order that's yours.
- **"Your basket" is one you lowered,** as it is for the grade.
- **Running low is once a dish,** and not again till there's more than two and a minute's gone by. It goes by the open till with the fewest it could fetch, and names that till if another has more, so a full fridge in one shop doesn't hide an empty one in the other. It says nothing about what went off overnight, and nothing while you're in town or down the mine.
- **Two Cooks can sign the same dish.** The board has one name a day and they take turns, so nobody has to be first and nobody's signature is taken. There are six dishes and up to ten players.
- **A signature isn't a promise about the plate.** Sam's salad may go out under Jo's sign. But when the plate really is by whoever signed it, a driver may say so: "So this is the famous garden salad, Jo?"
- **When there's nothing to pick,** because all that's left waits for Research, nobody's nagged. The app says the next one waits for the stop to grow.
- **You're told of a pick** with the new level, on the card when you join, and by a number on the app's tile till it's used.
- **The app's always on the home screen.** With no prep table opened yet it only says that trades turn up as the stop grows.
- **A pick that's been waiting is told once** when Research opens what it was waiting for.
- **What's wanted says the most where people order at the counter.** At a till that only takes orders, it adds just those who haven't got to the front. Its words say it's for the line.
- **The level bar in the prep strip stays,** and this is where someone who only fries sees theirs.

**For 2c:** the design lets a first trade change until level 7, and until 2c nothing stops a Cook going past it. So 2c has to give anyone already past 7 one free choice.

**For the owner to know:** with Jo away, salads somebody else made still sell under "Jo's garden salad" while Jo's signature's on it. Drivers still thank whoever made the plate.

## Review Focus

1. **A perk whose thing is locked in Research, with picks to spare:** it isn't named anywhere (map, tip, panel, news, missed card), and can't be picked by asking the host directly. (Tasks 1 and 3)
2. **A friend's id changes after they've picked** (`Whose.changed`): nothing they'd picked is lost, and their regulars keep what they've had. (Tasks 1 and 2)
3. **Two PCs show the same name on a board** at the same moment, on the day it changes too, and with a signer who's left for good. (Task 4)
4. **Running low when plates come and go fast:** a tray being served two at a time, a fridge taken down, one dish in three fridges, the morning. No stream of messages. (Task 4)
5. **Good ear after a reload, a friend shaking first, a basket lifted and lowered again,** and while I'm in town or down the mine. One nudge each, never a late one. (Task 4)

## Files

| File | What it's for |
|---|---|
| `rules/trades.gd` | The perks, who can pick what, signatures, mending and moving `state.perks` |
| `sim/homestead.gd` | Asks `perk` and `signature`, and the `perks` change |
| `rules/familiar_faces.gd`, `sim/regulars.gd` | What each regular's had of whose |
| `view/panels/phone/trades_app.gd`, `perk_map.gd` (new) | The app |
| `view/panels/phone/phone_panel.gd`, `view/screen/icon_pictures.gd` | Its tile, its number and pictures |
| `view/nudges.gd` (new) | What my perks tell me: Running low and Good ear |
| `view/screen/orders_list.gd`, `view/screen/overlay.gd`, `view/main.gd`, `rules/frying.gd` | What's wanted, Cook's clock |
| `rules/promotion.gd`, `view/screen/overlay.gd`, `view/panels/business/till_card.gd`, `rules/whose.gd`, `sim/thanks.gd` | Your signature |
| `view/panels/missed_card.gd` | Picks waiting when I join |

---

### Task 1: The perks and picking them

*As built: the rules went into a file of their own, `rules/perks.gd` (`Perks`), not `Trades`, with these names: `OF`, `why_not`, `to_pick`, `to_pick_in_all`, `signs`.*

**Files:** `rules/trades.gd`, `sim/homestead.gd` (`_request` beside `chip`, `apply`, `_init` through `Trades.drop_bad`), `rules/whose.gd` `changed` (already calls `Trades.changed`). Check: `zz_perks.gd`.

**Interfaces:**
- `Trades.PICKS_AT := [2, 3, 4, 5, 7, 9]`.
- `Trades.PERKS := {"cook": {id: {"name", "words", "branch", "icon", "after"?: id, "needs"?: build}}}`, in order. Ids: `wanted`, `low`, `ear`, `clock`, `remembered`, `signature`. `ear` and `clock` need `fryer`, `signature` needs `menu_board`.
- `state.perks`: `{player id: {trade: {"has": [ids in the order picked], "signs"?: dish}}}`.
- `Trades.has(state, player, trade, perk) -> bool`, `picks(state, player, trade) -> int` (for this level, less what's picked, never under 0), `can_show(state, trade, perk) -> bool` (`Unlocks.is_open` of its `needs`), `why_no_pick(state, player, trade, perk) -> String`, "" when it can be picked, `to_pick(state, player, trade) -> int`: picks, or 0 with nothing that can be picked now.
- `Trades.is_open(state, trade) -> bool`: the Cook's once `prep_table` is open.
- Ask `perk` `{"trade", "perk"}` and ask `signature` `{"trade", "dish"}`, dish "" for none, only with that perk and a dish. Both beside `chip`: from anywhere, asleep or not. Change `{"do": "perks", "player", "trade", "perks": the whole record}`.
- `Trades.signer(state, dish) -> String`: the player whose name it has today, "" for none. Of everyone who signs it and can still be named (`Whose.name_of`), ids sorted, the `state.day`th round.
- `Trades.pick_words(state, player, trade) -> String`: "You've got a perk to pick, in Trades on your phone.", or "". Said after `up_words` in the news, on the missed card when that's up anyway, and by itself when an `unlock` makes the first one that can be picked.
- Whose they are goes by `Whose.id_of`, as `trades` does, never `Unlocks.player_of`. Nobody known is refused.
- `Trades.changed` joins both ids' picks, each once, even with no `trades` under the old one. `Trades.drop_bad` drops what isn't known, a second pick without its first, and a signature without its perk.

- [ ] Checks: picks at every level. Second before first refused. Locked refused, and its name in no words given. Two players at once. Junk of every shape. Ids joined. `signer` with none, one, two, and one whose person's gone.
- [ ] Commit.

### Task 2: What each regular's had of yours

**Files:** `rules/familiar_faces.gd` `knows`, `changed`, `drop_bad`; `sim/regulars.gd` `players_of`, `_get_to_know`. Check: `zz_perks.gd`, `zz_faces.gd`.

**Interfaces:**
- `face.knows[player].ate`: `{item: visits they had one by that player}`, only once there's any. It counts nothing else: who knows whom best doesn't change. `players_of` stays as it is, since `_get_to_know` counts every key it gives: what each made is given separately. `changed` and `drop_bad` go through `ate` by name, and copy it.
- `FamiliarFaces.theirs(state, player) -> Array`: ids of faces that have had something that player made or grew and aren't lost, soonest due first.
- `FamiliarFaces.due_words(state, face) -> String`: "Due today", "Due tomorrow", "Due in 2 days", or "Any day now" once it's past.

- [ ] Checks: two makers in one visit each get only theirs. An id change adds them up. A face from 0.17.0 with no `ate` opens and shows "Had yours 4 times", then "Hot chips 1, and 4 times before".
- [ ] Commit.

### Task 3: The app

**Files:** create `view/panels/phone/trades_app.gd` (`TradesApp`), `view/panels/phone/perk_map.gd` (`PerkMap`); modify `phone_panel.gd`, `icon_pictures.gd`, `view/main.gd`, `missed_card.gd`; `tests/test_phone_screens.gd` if it counts apps.

**Interfaces:**
- `PhonePanel.TRADES := "trades"`, last in `APPS` as "Trades" with a new `trades` icon, and in `SIDEWAYS`. `AppTile.number`: how many picks are waiting, drawn in the corner, none for 0.
- `TradesApp`: the title, "Cook 3" and its bar with "120 of 300 to level 4" written out, and how you learn. On the left `PerkMap`, on the right the picked perk: its name, what it does, and one of: yours, **Pick this**, "Pick What's wanted first", "Your next pick is at level 5", or that it's for later. Mine and its panel has more: Remembered lists my regulars, Your signature has the dishes to pick from.
- `PerkMap`: three columns of two with a link down each, `state` of each `has`, `next`, `later` or `hidden`. Same colours, ring, tick and hover as `TreeMap`.
- A regular's row: face, name, "Hot chips 3, garden salad 1", and when they're due. Up to eight, then "and 4 more".
- `where` and `go_to` bring it back to the perk it was on.

- [ ] By eye, at the smallest window and the usual one: level 1 with nothing, level 5 with the fryer locked, all six, ten regulars, a long name.
- [ ] Commit.

### Task 4: What each perk does

**Files:** `view/nudges.gd` (new), `orders_list.gd`, `overlay.gd`, `main.gd`, `rules/frying.gd`, `rules/promotion.gd`, `till_card.gd`, `rules/whose.gd`, `sim/thanks.gd`.

**Interfaces:**
- **What's wanted:** `OrdersList.lines(state, line := {})`, `line` being `{dish: how many}` for everyone in `Highway.rings` after a dish who has no order. Each is `["Garden salad", "In line", "2"]`, most wanted first, under the orders. They fill what's left of `MOST_LINES`, and always have two. It's looked at again whenever the line changes, not only the orders. Nothing changes without the perk.
- **Running low:** `Nudges.plates(state) -> {dish: [how many, till or 0]}`: for each open till's dishes, what it could fetch (`Kitchen.stores_for_counter`, `MealOrders.plates_of`), the least of any till, and which till if they aren't all the same. Counted at most once a second and only with the perk. From over 2 to 2 or fewer: "Only 2 garden salads left", "Only 1 garden salad left", "No garden salads left". A new day, a load, or the perk just picked starts it again from what's there.
- **Good ear:** `Frying.crossed(state, fryers, me, was, now) -> [[id, "shake" or "lift"]]`, as `Baking.crossed` is, for baskets `me` lowered. "Your chips want a shake", "Your wings are ready to lift". Heard at the stop only.
- **Cook's clock:** `Frying.clock_words(basket, now) -> String`: "Shake in 12", "Shake now", "Lift in 24", "Lift now, best for 6" (`JUST_RIGHT`, as the care goes down after), "Lift now, overcooks in 14", "Lift now, burns in 20", and "" once burnt. On a tag over the fryer while I can see it, on baskets I lowered, and in what hovering over anybody's says. Seconds, rounded up, by the steady clock (`FryerLook.steady`).
- **Your signature:** the host puts the signer's name in `state.promo_lit.boards[id].by` as it works out what's lit, so every PC has the same one, and a new day, signature or name redraws it as a new meal does. `Promotion.board_words(meal, by)`: "Jo's garden salad", else as now. On the tag over a board and its row in Y. `Whose.LINES.signature` and `signature_self`, said only when the plate's by a player who signs that dish and a menu board shows it.

- [ ] Checks in `zz_perks.gd` for everything that's worked out without a screen, and Review Focus 3, 4 and 5.
- [ ] Commit.

### Task 5: Check it, review it, finish

- [ ] Two windows on the side monitor: a friend joins midway, both have perks, different picks, one shared signature. Take pictures of every perk working and of both PCs' boards.
- [ ] Open a 0.16.0 save and play a day.
- [ ] Touched test files only. Two fresh reviewers: one for code, saves and multiplayer, one for balance, feel and words. Fix, and have the fixes checked.
- [ ] Documents: `docs/README.md`, `docs/code-map.md`, Parts 2 and 3 of the game plan, `docs/trades.md`, the design's status and What's wanted. Merge into local main.

## Reviewed

26 December 2026, by a fresh agent, before anything was built. No blockers. Fixed above: names on boards going stale so that two PCs differ, a clock that let the best care slip away while it said there was time, What's wanted with no room for it on a busy night, `ate` breaking an id change, a waiting pick nobody's told of, and Running low hiding an empty shop behind a full one. Not taken up: opening the missed card for picks alone, which the reviewer advised against too.

### As built

What the reviews of the finished work changed. Where this differs from the tasks above, this is right.

- **Running low** goes by each shop's zone, not the till with the fewest: `Nudges.plates(state) -> {dish: {zone: how many}}`. A shop only speaks up about a dish once it's had more than two of it, so one that never keeps it says nothing and hides nothing. The shop's named when there's more than one, unless they all drop to the same number at once, as with a fridge they share. What's counted is kept while you're away, so a dish that ran low meanwhile is told as you come home.
- **Picks:** `to_pick` is how many can be used now, and `next_at` goes by how many you have.
- **Signature:** `can_sign` allows only dishes the stop's come across and could make.
- **Cook's clock** has its seconds: "Shake in 12s", "Shake now, 25s to go", "Lift now, best for 6s".
- **Remembered** says "Bag of hot chips x3, garden salad x1, and 2 other things". It doesn't count what a regular had before this was kept.
- **Good ear** also says at 4 pm if cold food you made will go off that night, as the owner chose on 26 December 2026 for Cooks who never fry (`Nudges.off_words`). So it doesn't wait for the fryer, and its words leave the basket out until the fryer's open (`Perks.words`). Cook's clock is still only for frying.
