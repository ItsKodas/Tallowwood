# They come back Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** some of the people who stop come back in the same vehicle, get to know each friend separately, and whoever was away hears what people had of theirs.

**Architecture:** `state.faces` keeps everyone who comes back: what they drive, who they know, what they have and when they're next due. A new host-only `Regulars` puts one in place of a car that was already coming for the same thing, and decides who's remembered as each customer leaves. `Thanks` gives them their own words. `state.missed` counts what an absent player's food did, for a card when they join.

**Tech Stack:** Godot 4.8, GDScript. Checks with `game/tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-25-trades-and-regulars-design.md`, approved by the owner. This is its step **1b** only: "Faces who come back", "Hearing about it later", "Real days are new to the rules" and "Faces". The owner said to start it on 25 December 2026.

**Not in this plan:** Plain and Ripper (everything counts as Good), levels, written regulars such as Nadine, big nights.

## Global Constraints

- The host runs the world. Changes to `state` go through `Homestead.change()`. `rules/` is static, `sim/` is host only.
- **What the stop earns doesn't change.** A regular only takes the place of a customer who'd have bought something, and only changes which of the things that customer already wanted they have.
- "Good" is the only quality: 5% are remembered, 75% keep coming after each visit. They're back in 1 to 3 game days.
- Room for 6, and 2 more for each player on in the last 14 real days, up to 24. Nobody's dropped because the room shrinks.
- Third time they use your name. Fifth time they have a usual.
- Never says anything unkind about a player, compares two friends, or names anything locked in Research.
- Player ids are `Whose.id_of` and `Whose.now`. When an id changes, everything kept by id moves with it.
- Old saves open: any new field missing is empty, any junk in one goes. The two talks travellers have (`state.regulars`) and phone contacts work as they do now.
- Works for someone joining midway, for one player and for ten.
- Lines are plain Australian English, no em dashes, no assumed gender, and true for what they had.
- **No new committed tests** (owner's rule): checks go in throwaway `game/tests/zz_*.gd`. Run only the files a task touches, never the whole suite, guarded as in [the last plan](2026-12-25-they-know-who-did-it.md).
- Commits end with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. Never push or release.

## My calls

- **They come in place of a car that wants their usual.** Money can't move, and it needs no special case. If nobody's wanted it for half a day after they were due, they take the place of any customer of the same sort who'd find something, and have what that customer wanted.
- **A due time, not only a day,** between 7 am and 8 pm, or all of them would turn up at breakfast.
- **Meal people come for meals and shoppers for goods.** Someone who's only ever sat on your bench comes to shop or to rest.
- **"No regular yet" means nobody knows you best,** ties counting as yours.
- **A visit counts once they've bought something,** or for someone who only rests, once they've sat on a seat a player built.
- **Thunder eggs are never a usual.** They're rare and dear.
- **If nobody they know has been on in 14 real days** they can drift off, so old friends' regulars don't fill the room for good.
- **The card's quotes** are what drivers really said about you first. If there are fewer than three, some of the customers who had your food add one of the usual lines, which nobody at the stop heard.

## Review Focus

1. **A regular who's due while their car is still on the road, on staff, or rung from someone's phone:** never two of them. (Task 3)
2. **A friend whose id changes, or who takes over hosting:** the people who know them still do, and their card isn't lost. (Task 1)
3. **The PC's clock is wrong:** set back, nobody's "lately" is stuck in the future; set forward, nothing breaks. (Task 1)
4. **The friend they know is away for a month:** they don't drift off for that, and don't fill the room for good. (Task 4)
5. **Saved and opened with a regular halfway through a visit:** they're still remembered, still due, and that visit wasn't counted. (Task 4)

## Files

| File | What it's for |
|---|---|
| `rules/faces.gd` (new) | `Faces`: the rules and numbers, reading and mending `faces`, `last_on` and `missed` |
| `sim/regulars.gd` (new) | `Regulars`, `home.comers`: who comes back, when, and who's remembered |
| `sim/traffic.gd` | Asks it for each new customer, when the order's placed, and as each one leaves |
| `sim/thanks.gd`, `rules/whose.gd` | Their words, and noting what an absent player missed |
| `rules/known.gd`, `sim/homestead.gd`, `sim/progress.gd`, `rules/whose.gd` | Keeping their look, the changes, real dates, and ids that change |
| `view/panels/missed_card.gd` (new), `view/around/around.gd` | The card |

---

### Task 1: What's kept

**Files:** create `rules/faces.gd`; modify `rules/known.gd` `forget_strangers`, `rules/whose.gd` `changed`, `sim/homestead.gd` `_init` and `apply`, `sim/progress.gd` `meet`, `Homestead.go_away` and `end_day`. Check: `zz_faces.gd`, `test_rename`, `test_session`.

**Interfaces:**
- `state.faces`: `{id: {"kind": String, "visits": int, "knows": {player id: int}, "had": {item: int}, "due": float}}`. `due` is `day * 24 + hour`.
- `state.last_on`: `{player id: unix seconds}`. `state.missed`: `{player id: {"many": int, "said": [{"who": String, "words": String}]}}`.
- Changes: `{"do": "face", "id", "face"}` (`{}` takes it out), `{"do": "last_on", "players": [ids], "at": float}`, `{"do": "missed", "player", "missed"}` (`{}` takes it out).
- `Faces.clock: Callable`, the real time, so checks can set it. `Faces.is_lately(state, player) -> bool`. A date after now is made now when it's read by `last_on`'s change and by `drop_bad`.
- `Faces.room(state) -> int`. `Faces.usual(face) -> String`, the item had most, the latest on a tie, `""` for none. `Faces.best(state, face) -> String`: of the players they know who've been on lately, the one they know best, `""` for nobody. `Faces.has_one(state, player) -> bool`: some face has nobody it knows better.
- `Faces.changed(to, from, player)`: moves what's kept under an id. Counts add up, the later date stays, and quotes join up to three.
- `Faces.drop_bad(state)`: junk goes and missing fields start empty.
- `last_on` is said when someone joins, when they leave and as each day ends.

- [ ] Checks: `room` is 8 for one lately player, 14 for four, 24 for ten, and 6 for none. Two players' counts and cards join when an id changes. A date a year ahead becomes now. Junk of every wrong type goes. A 0.16.0 save opens with all three empty. The people in `faces` keep their entry in `known`.
- [ ] Commit.

### Task 2: What each customer leaves with

**Files:** modify `sim/thanks.gd` `sold`, `sim/traffic.gd` `_get_up`. Check: `zz_faces.gd`, `zz_thanks.gd`.

**Interfaces:**
- `shopper.got`: every item they've paid for. `shopper.sat_by`: the player who built the seat they've just got up from, `""` for a town seat or nobody known.
- `Regulars.players_of(shopper) -> Array`: every player in `had`, and `sat_by`, each once. Staff aren't in it.

- [ ] Checks: a basket from two makers and a server gives three players. Staff give nobody. A seat from town gives nobody.
- [ ] Commit.

### Task 3: Coming back

**Files:** create `sim/regulars.gd`; modify `sim/traffic.gd` `step`, `_send_hungry`, `_think_about_eating`, `_send_in`. Check: `zz_faces.gd`, `test_road_sign`, `test_hungry_wants`, `test_rings`.

**Interfaces:**
- `Regulars.take_place(vehicle: Dictionary, sort: String, on_sale: Array) -> bool`, `sort` being `"meal"`, `"goods"` or `"rest"`, and `on_sale` what this car wants that it could buy now. When someone's due it gives the car their id and what they drive, puts their usual first among what it wanted, and sets `vehicle.face`.
- `Regulars.due(sort, on_sale) -> int`: whose turn it is, the longest due first, or 0. Not anyone with a car on the road, on staff, or in `state.phone`'s `coming`. Not again for 3 hours after they drove by without stopping (`_not_before`, not saved).
- `vehicle.usual` is what they order when the counter they pick has it.
- What's on sale is only worked out when somebody's due, so an ordinary car costs nothing more.
- Not a car the road sign brought for something, nor one that's rung, applying, delivering or bringing someone.

- [ ] Checks: with one due whose usual is garden salads, a car wanting them becomes theirs, with the same id and vehicle, and one that doesn't is left alone until 12 hours on. Nobody due changes nothing. Nobody's on the road twice. With nothing on sale nobody comes. Over 2,000 cars, how many stop and what they spend matches with and without regulars, within what chance would give.
- [ ] Commit.

### Task 4: Who's remembered, and who drifts off

**Files:** `sim/regulars.gd`, `sim/traffic.gd` where a shopper is `"gone"` into their car. Check: `zz_faces.gd`, `zz_weeks.gd`.

**Interfaces:**
- `Regulars.left(shopper, kind)`, once as each one gets back in their car.
  - **Already a face:** if the visit counts, `visits` and each player's count in `knows` go up by one, `had` by what they got, and they're due again. Then, if `Faces.best` has been on today or is nobody, a 25% chance they're gone for good.
  - **New:** if a player made or grew something they bought, 5% and only with room. Or the third customer today (`today.first_faces`, `{player: many}`) of a player with nobody of their own, room or not. `Known.remember` keeps their name and look.
  - Never someone we rang, on staff, or here about a job, the farmer or the passerby.
- `keep_roll` and `new_roll` stand in for luck in checks, as `sign_roll` does.

- [ ] Checks: a player who only serves gets one from their third customer, and so does one who only built the bench. The best-known friend away: nobody drifts. Away over 14 real days: the next best counts. Saved and opened mid-visit: nothing counted.
- [ ] `zz_weeks.gd`: 20 days at the diner preset, alone and with four. Print faces and visits each day, how many each player has, and takings with and without. The design expects about 5 faces and 2 visits a day alone, and 11 to 14 with 5 or 6 for four.
- [ ] Commit.

### Task 5: What they say

**Files:** `rules/whose.gd` `LINES`, `sim/thanks.gd` `words`, `sim/traffic.gd` `_queues`. Check: `zz_thanks.gd`, `zz_faces.gd`.

One line a visit when they pay, and maybe one as they order:

| When | Words |
|---|---|
| Second visit | "Back again. Couldn't stay away." "Told myself I'd stop here again." "Me again. Good to be back." |
| They know whoever's serving, third time on | "G'day, {by}. Good to see you." "Me again, {by}." "How's things, {by}?" |
| They know who made or grew it, third time on | "{by}'s again? Beauty." "I was hoping it'd be one of {by}'s." "Always happy with {by}'s." |
| The friend they know best is away, and it's another's | "{best} off today? This one's {by}'s? Not bad." "today" is "tonight" from 6 pm |
| Fifth visit on, ordering their usual at a till | "The usual, thanks." "Just the usual, thanks." "Same as always, thanks." |

- A name still takes a turn (`Thanks.turn`), so the 40 seconds between names holds. A regular who knows someone may say theirs sooner than their next turn, as there are only a few a day.
- The second visit and usual lines have no name in them and take no turn.
- When a turn's refused, they say nothing, as now. Strangers' lines stay as they are.

- [ ] Checks: each row, with a fixed face. The bubble fits. "Off today" is never said of someone who's here, in town or at the mine.
- [ ] Commit.

### Task 6: The card when you join

**Files:** create `view/panels/missed_card.gd`; modify `sim/thanks.gd`, `view/around/around.gd` `_process` and its screens, `sim/homestead.gd` for the ask. Check: `zz_faces.gd`, then by eye.

**Interfaces:**
- `Thanks.sold` adds one to `missed[player].many` for each customer who had something made or grown by a player who isn't connected, once a customer. What's said with that player's name in it is kept, the newest three, with who said it.
- Ask `heard_missed`, no args: takes out the asker's own.
- The card: "While you were away", "23 people had something of yours." (or "1 person"), up to three quotes with who said each, and one button, "Righto". It comes up once when I've joined, after the morning card, and not at all with nothing in it.

- [ ] Checks: counts only while away, once a customer. The ask clears only mine. It's still there next time if I left before closing it. The host sees theirs if a friend's been hosting.
- [ ] Commit.

### Task 7: See it, review it, finish

- [ ] Two windows on the side monitor from a 0.16.0 save: a regular comes back in the same car on both PCs, says a name, and Jo gets the card on joining midway. Take pictures.
- [ ] Fresh reviewers of the branch: one for the code, saves and multiplayer, one for feel, fairness and balance. Check what they claim, fix, and have the fixes checked.
- [ ] Update `docs/README.md`, the code map, Parts 2 and 3 of the game plan and the design's status. Delete the `zz_` files, merge into local main, import there, and report.
