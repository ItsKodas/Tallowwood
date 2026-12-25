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
- **"No regular yet" means nobody knows you best,** ties counting as yours. The one everyone's promised is theirs from the start (`own`): it counts as two visits more when working out who they know best, never in what they say. Without it the cook soon ends up with everybody's.
- **A visit counts once they've bought something,** or for someone who only rests, once they've sat on a seat a player built.
- **Thunder eggs are never a usual.** They're rare and dear.
- **If nobody they know has been on in 14 real days** they stay, and don't count towards the room.
- **They only take the place of the same sort of vehicle:** a car or ute for a car or ute, a semi for a semi, a caravan for a caravan. Parking and the truck driver goals come out the same.
- **The card only has what drivers really said.** With nothing said it's only the count.

## Changed by the plan's review

It was read against the code before anything was built. It found that opening a save would have marked friends who'd left long ago as on lately, that a regular who gave up waiting would have come straight back all day, that one count for each friend couldn't tell a cook from whoever served, and that the cook would have ended up with about 13 regulars to everyone else's 1. All fixed below. Its sums give about 5 to 7 faces alone and 11 to 14 for four, up to 19 with the promised ones.

## Review Focus

1. **A regular who's due while their car is still on the road, on staff, or rung from someone's phone:** never two of them. (Task 3)
2. **A friend whose id changes, or who takes over hosting:** the people who know them still do, and their card isn't lost. (Task 1)
3. **The PC's clock is wrong:** set back, nobody's "lately" is stuck in the future; set forward, nothing breaks. (Task 1)
4. **The friend they know is away for a month:** they don't drift off for that, and don't fill the room for good. Opening the save alone doesn't count as that friend being on. (Tasks 1 and 4)
5. **Saved and opened with a regular halfway through a visit:** they're still remembered, still due, and that visit wasn't counted. (Task 4)

## Files

| File | What it's for |
|---|---|
| `rules/familiar_faces.gd` (new) | `FamiliarFaces`: the rules and numbers, reading and mending `faces`, `last_on` and `missed` |
| `sim/regulars.gd` (new) | `Regulars`, `home.comers`: who comes back, when, and who's remembered |
| `sim/traffic.gd` | Asks it for each new customer, when the order's placed, and as each one leaves |
| `sim/thanks.gd`, `rules/whose.gd` | Their words, and noting what an absent player missed |
| `rules/known.gd`, `sim/homestead.gd`, `sim/progress.gd`, `rules/whose.gd` | Keeping their look, the changes, real dates, and ids that change |
| `view/panels/missed_card.gd` (new), `view/around/around.gd` | The card |

---

### Task 1: What's kept

**Files:** create `rules/familiar_faces.gd`; modify `rules/known.gd` `forget_strangers`, `rules/whose.gd` `changed`, `sim/homestead.gd` `_init` and `apply`, `sim/progress.gd` `meet`, `Homestead.go_away` and `end_day`. Check: `zz_faces.gd`, `test_rename`, `test_session`.

**Interfaces:**
- `state.faces`: `{id: {"kind": String, "visits": int, "knows": {player id: {"n", "made", "served", "built"}}, "own": player id or "", "had": {item: visits they had it}, "due": float}}`. `due` is `day * 24 + hour`. The visit that made them a regular is the first: `visits` 1 and `n` 1. So on a visit where `n` was 2 before it, it's their third time.
- `state.last_on`: `{player id: unix seconds}`. `state.missed`: `{player id: {"many": int, "said": [{"who": String, "words": String}]}}`.
- Changes: `{"do": "face", "id", "face"}` (`{}` takes it out), `{"do": "last_on", "players": [ids], "at": float}`, `{"do": "missed", "player", "missed"}` (`{}` takes it out).
- `FamiliarFaces.clock: Callable`, the real time, so checks can set it. `FamiliarFaces.is_lately(state, player) -> bool`. The host makes a date after now into now before it's sent, and `drop_bad` does as a save's opened.
- `FamiliarFaces.room(state) -> int`, and `FamiliarFaces.count(state)`, leaving out those with no `best`. `FamiliarFaces.usual(face) -> String`, the item had on most visits, the latest on a tie (it's put back in last), `""` for none. `FamiliarFaces.best(state, face) -> Array`: of the players they know who've been on lately, whoever they know best, more than one on a tie, empty for nobody. `FamiliarFaces.has_one(state, player) -> bool`: some face has nobody it knows better.
- `FamiliarFaces.changed(to, from, player)`: moves what's kept under an id. Counts add up, the later date stays, and quotes join up to three.
- `FamiliarFaces.drop_bad(state)`: junk goes and missing fields start empty.
- `last_on` is said when someone joins and as each day ends. Never in `go_away`: opening a save calls that for everyone who was on when it was kept.
- `FamiliarFaces.drop_bad` runs before `Known.forget_strangers`.

- [ ] Checks: a save with two on, opened alone 30 days later, has one lately. `room` is 8 for one lately player, 14 for four, 24 for ten, and 6 for none. Two players' counts and cards join when an id changes. A date a year ahead becomes now. Junk of every wrong type goes. A 0.16.0 save opens with all three empty. The people in `faces` keep their entry in `known`.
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
- `Regulars.due(sort, on_sale) -> int`: whose turn it is, the longest due first, or 0. Not anyone with a car on the road, on staff, or in `state.phone`'s `coming`. Not again for 3 hours after they last came, however that went (`_not_before`, set in `take_place`, not saved).
- Their sort is `"meal"` when their usual's a dish and `"goods"` for anything else. With no usual, or a dish and too big a vehicle for a hungry driver's, they come for goods or a rest, the first that fits.
- `vehicle.usual` is what they order when the counter they pick has it.
- What's on sale is only worked out when somebody's due, so an ordinary car costs nothing more.
- Not a car a traveller with more of a yarn to tell is in (`state.regulars`), nor one the road sign brought for something, nor one that's rung, applying, delivering or bringing someone.

- [ ] Checks: with one due whose usual is garden salads, a car wanting them becomes theirs, with the same id and vehicle, and one that doesn't is left alone until 12 hours on. Nobody due changes nothing. Nobody's on the road twice. With nothing on sale nobody comes. Over 2,000 cars, how many stop and what they spend matches with and without regulars, within what chance would give.
- [ ] Commit.

### Task 4: Who's remembered, and who drifts off

**Files:** `sim/regulars.gd`, `sim/traffic.gd` where a shopper is `"gone"` into their car. Check: `zz_faces.gd`, `zz_weeks.gd`.

**Interfaces:**
- `Regulars.left(shopper, kind)`, once as each one gets back in their car.
  - **Already a face:** if the visit counts, `visits` and each player's count in `knows` go up by one, `had` by one for each thing they got, and they're due again. Then, if everyone in `FamiliarFaces.best` has been on today and there's someone in it, a 25% chance they're gone for good. One we rang counts as a visit too.
  - **New:** if a player made or grew something they bought, 5% and only with room. Or the third customer today (`today.first_faces`, `{player: many}`) of a player with nobody of their own, room or not, and theirs (`own`). `Known.remember` keeps their name and look.
  - Never someone we rang, on staff, or here about a job, the farmer or the passerby.
- Someone who's hired is no longer a face. `today.first_faces` is left out of the morning's report.
- `keep_roll` and `new_roll` stand in for luck in checks, as `sign_roll` does.

- [ ] Checks: a player who only serves gets one from their third customer, and so does one who only built the bench. The best-known friend away: nobody drifts. Away over 14 real days: the next best counts. Saved and opened mid-visit: nothing counted.
- [ ] `zz_weeks.gd`: 20 days at the diner preset, alone and with four. And a baker's stop alone. Print faces and visits each day, how many each player has, and takings with and without. The design expects about 5 faces and 2 visits a day alone, and 11 to 14 with 5 or 6 for four.
- [ ] Commit.

### Task 5: What they say

**Files:** `rules/whose.gd` `LINES`, `sim/thanks.gd` `words`, `sim/traffic.gd` `_queues`. Check: `zz_thanks.gd`, `zz_faces.gd`.

One line a visit when they pay, the first row that fits, and maybe one as they order or get up:

| When | Words |
|---|---|
| A friend in `best`, whose food they've had and who's not connected, and today it's another **player's** (third time for the friend) | "{best} off today? This one's {by}'s? Not bad." For more than one: "{best} off today? These are {by}'s? Not bad." It's "tonight" from 6 pm |
| Whoever's serving has served them before, third time on | "G'day, {by}. Good to see you." "Me again, {by}." "How's things, {by}?" |
| They've had this friend's food before, third time on | "{by}'s again? Beauty." "I was hoping for some of {by}'s." "Can't go wrong with {by}'s." To whoever made it: "Yours again, {by}? Beauty." "I was hoping for some of yours, {by}." |
| Second visit | "Back again. Couldn't stay away." "Reckoned I'd stop in again." "Me again. Good to be back." |
| Fifth visit on, ordering their usual at a till | "The usual, thanks." "Just the usual, thanks." "Same as always, thanks." |
| Getting up from a seat by a friend who's built one they've used before, third time on | "Back in my spot. Thank {by} for me." "Good to be back on one of {by}'s seats." |

- A name still takes a turn (`Thanks.turn`), so the 40 seconds between names holds. A regular who knows someone may say theirs sooner than their next turn, as there are only a few a day.
- The second visit and usual lines have no name in them and take no turn.
- When a turn's refused, they say nothing, as now. Strangers' lines stay as they are.

- [ ] Checks: each row, with a fixed face. The bubble fits. "Off today" is never said of someone who's here, in town or at the mine.
- [ ] Commit.

### Task 6: The card when you join

**Files:** create `view/panels/missed_card.gd`; modify `sim/thanks.gd`, `view/around/around.gd` `_process` and its screens, `sim/homestead.gd` for the ask. Check: `zz_faces.gd`, then by eye.

**Interfaces:**
- `Thanks.sold` adds one to `missed[player].many` for each customer who had something made or grown by a player who isn't connected, once a customer. What's said with that player's name in it is kept, the newest three, with who said it, seats and praise from `_get_up` too. Away is not in `connected()`: someone in town or at the mine is here.
- Ask `heard_missed`, no args: takes out the asker's own.
- The card: "While you were away", "23 people had something of yours." (or "1 person"), up to three quotes with who said each, and one button, "Righto". With quotes and nobody counted, that line's left out. It comes up once when I've joined, after the morning card, and not at all with nothing in it. Esc closes it as the button does. A new morning takes its place, and it comes back after.

- [ ] Checks: counts only while away, once a customer. The ask clears only mine. It's still there next time if I left before closing it. The host sees theirs if a friend's been hosting.
- [ ] Commit.

### Task 7: See it, review it, finish

- [ ] Two windows on the side monitor from a 0.16.0 save: a regular comes back in the same car on both PCs, says a name, and Jo gets the card on joining midway. Take pictures.
- [ ] Fresh reviewers of the branch: one for the code, saves and multiplayer, one for feel, fairness and balance. Check what they claim, fix, and have the fixes checked.
- [ ] Update `docs/README.md`, the code map, Parts 2 and 3 of the game plan and the design's status. Delete the `zz_` files, merge into local main, import there, and report.

## Changed by the reviews of what was built

- A friend who's stopped playing brings in nobody new. Benches they'd left behind were giving them more every day.
- Three days overdue, a regular comes for anything they could have, and after ten they stop taking up room. A stall that became a
  restaurant used to keep its old regulars for good, never seen, with no room for new ones.
- A new car never gets a number somebody known already has.
- When food's as fresh, a regular gets it from the friend they know best. Everyone else's still takes turns. That goes for shelves and
  for plates staff fetch. A player picks up a plate before anyone knows who it's for.
- They say who they are on their second visit, so they can be told from strangers.
- They can say it's their usual at an honesty box, and it takes having had it three times.
- "Back in my spot" went, as it might be another seat, and a line that ranked one friend's food against another's was changed.

## Left as it is

- A friend who's away can lose some who'd only just got to know them, once those know somebody who's playing as well. Settle this before
  written regulars count on who knows whom best.
- Mining, hauling, chopping, and building anything but seats bring nobody in yet.
- A regular having their usual isn't swayed by a menu board.
- After a change of business, old regulars come back slowly until they've a new usual.
- An hour's play gets to "back again". A name usually takes about two hours, and "the usual" a second evening.
