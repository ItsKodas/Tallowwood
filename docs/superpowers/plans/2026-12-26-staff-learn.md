# Staff Learn Implementation Plan

> **For agentic workers:** Steps use checkbox (`- [ ]`) syntax for tracking. The owner asked for no new committed tests and no full suite: checks are throwaway `zz_*.gd` files, removed before merging.

**Goal:** staff get better at the work they do, and an Old hand in the kitchen makes Good food the way one of us showed them. The owner said "Start staff who learn" on 26 December 2026.

**Architecture:** each person's hours in four areas live on their entry in `state.staff`, as `skill`. One new rules class, `Skills`, turns hours into a step and a step into speeds. The host marks a walker when they get something done and hands out hours as they pass. Which dishes one of us has made Good, and who, is a new `state.showed`.

**Tech Stack:** Godot 4.8, GDScript.

**Spec:** [`docs/superpowers/specs/2026-12-25-trades-and-regulars-design.md`](../specs/2026-12-25-trades-and-regulars-design.md), "Staff learn too", approved by the owner on 25 December 2026. This is its step 5.

## Global Constraints

- Four areas: Counter, Kitchen, Stock, Garden. Five steps: New, Learning, Handy, Solid, Old hand.
- They learn by the hour worked, only for hours in which they got something done. Whatever's needed learns whatever they end up doing.
- Old hand takes 160 hours in one area. That's 20 full working days, or about 6 real hours.
- Staff never make Ripper. Good is only for an Old hand, and only for a dish one of us has already made Good.
- No perks, and pay stays at $6 an hour. The limit of 1 to 4 staff doesn't change.
- If they leave, what they've learnt goes with them, and the phone says so before you let them go.
- Staff already hired in an old save start at Learning in the job they're doing. Somebody joining midway needs nothing extra.
- Staff never teach a player's trade anything, and a player's food still goes out before theirs when it's as fresh.
- The host only changes state through `Homestead.change`. Plain Australian English, no em dashes.

## The numbers

| | New | Learning | Handy | Solid | Old hand |
|---|---|---|---|---|---|
| Hours in that area | 0 | 10 | 40 | 90 | 160 |
| Full days at 8 hours | 0 | 1¼ | 5 | 11¼ | 20 |
| Counter: a moment before they serve | 2.5 s | 2.25 s | 2 s | 1.75 s | 1.5 s |
| Kitchen: one lot | 45 s | 42.75 s | 40.5 s | 38.25 s | 36 s, and Good |
| Stock or Garden: walks at | 2.1 | 2.2 | 2.3 | 2.4 | 2.5 |

The two ends and the 160 hours are the spec's. The steps between are mine: quick at first, so the first one comes on their second day.

What Good from an Old hand is worth: 10% of a meal in tips, which rounds to $1 on anything staff can make. That's about $15 on a solo day of 15 meals and $40 with four of us and 40 fed, if they made every one: less than their $48 wages. Ripper is $2, and still only ours.

Measured on the test stops, 9 to 5, with a harvest coming in, in hours learnt a day:

| | Their own area | To Old hand |
|---|---|---|
| Counter | nearly 8 | about 21 days |
| Prep, in a quiet diner making 2 lots a day | 4 to 5½ | 30 to 40 days |
| Stocker | about 5, from few days of it | about 30 days |
| Farmhand | most of a shift, from few days of it | 20 to 30 days |
| Whatever's needed | 5 at the counter, 2 in the kitchen, under 1 in the rest | about 30 days at the counter, 80 in the kitchen |

The busier the stop, the nearer each gets to the spec's 20 days.

## What's settled here

- **An hour with two kinds of work in it** goes to their own job if any of it was that. For Whatever's needed, and for an hour of only helping out, it's split evenly. Nobody learns more than they work.
- **Something done at their own job counts for up to 3 hours, waits included.** The spec only counts hours in which they got something done. But a Prep hand has nothing to make for most of a quiet day, and would have taken 60 to 80 days to become an Old hand instead of 20. A day with nothing done still teaches nothing. Helping with another job counts for an hour at most.
- **When there isn't the money for wages,** whoever's learnt the most is paid first, and whoever can't be paid in full leaves, as before. The host works out who that'd be each second from the hours really worked (`state.unpaid`), and the Staff tab and going to bed both say.
- **`Dishes.STAFF_MAKE_IN` stays at 45 seconds a lot,** the slowest cook's, so nobody's offered a meal they won't wait for.
- **A part of an hour** at the end of a shift or at bedtime counts as that part. Quitting without going to bed loses that part, and for someone who's been waiting for work, up to 3 hours of waiting.
- **Walking faster** is only while they're carrying stock (the Stock step) or gardening (the Garden step).
- **Who gets the credit.** `state.showed` is `{dish: [players' ids]}`: everyone who has made a Good one of it, each once. A driver who buys an Old hand's Good one may say "That's how Jo does it", naming whoever of them was named longest ago, so whoever did it first doesn't get it for ever. It's that player's turn, as any thanks is, and it goes on their card if they're away.
- **Whatever's needed in an old save** starts at Learning at the counter, which is the first thing that job does.
- **Fired and rung back:** they start again. It's what the spec says, and the phone warns you.

## Review Focus

- A save from before this, and one with junk in `skill` or `showed`.
- A walker let go, sent home, given a new job or caught by bedtime partway through an hour.
- An Old hand's Good plates beside their own Plain ones from before, in one fridge.
- The Staff tab open on someone's controls while their hours tick over: nothing may move under the mouse.
- Four staff by a counter: nothing new runs every frame but a sum or two.

---

### Task 1: The rules

**Files:** create `game/rules/skills.gd`; change `game/sim/homestead.gd` (open, apply).

**Produces**

- `Skills.AREAS := ["counter", "kitchen", "stock", "garden"]`, `Skills.STEPS`, `Skills.NEEDS := [0.0, 10.0, 40.0, 90.0, 160.0]`, `Skills.OLD_HAND := 4`
- `Skills.step(one: Dictionary, area: String) -> int`, from 0 to 4; `Skills.progress(one, area) -> float`, through the step, from 0 to 1
- `Skills.serves_after(one) -> float`, `Skills.makes_in(one) -> float`, `Skills.walks(one, area) -> float`
- `Skills.learns(one, did) -> Array`, the areas the time goes to; `Skills.worked(skill: Dictionary, did: Array, long: float) -> Dictionary`, the new `skill`
- `Skills.makes_good(state, one, dish) -> bool`
- `Skills.drop_bad(state)`; `Skills.shown_by(state, dish) -> Array`, by the ids they go by now

Changes: `{"do": "staff_skill", "name", "skill", "ups": [areas]}` and `{"do": "showed", "dish", "player", "to": [names of Old hands, when the dish is new to them]}`.

- [x] Hours stop at 160. A missing `skill` on opening means an old save; anyone hired from now on starts with `{}`.

### Task 2: Learning it

**Files:** `game/sim/staff.gd`, `kitchen.gd`, `service.gd`, `trips.gd`, `farmhands.gd`.

- [x] `Staff.did(name, area)` marks the walker. Counter: handing over a plate or goods, taking an order, bringing one. Kitchen: a lot finished. Stock: something put down where it was going, or in a bin. Garden: watering, picking, digging, planting or clearing.
- [x] Hours are handed out each full hour, as they set off home and at bedtime.

### Task 3: What it changes

**Files:** `game/sim/staff.gd` (`SERVES_AFTER`, `_walk`), `kitchen.gd` (`prep`, `_finish`), `thanks.gd` (`words`), `game/rules/whose.gd` (lines).

- [x] An Old hand's lot is stamped `grade` Good when the dish is in `state.showed`.
- [x] A lot a player makes Good or better goes in `state.showed` under them.

### Task 4: Seeing it

**Files:** `game/view/panels/business/staff_card.gd`, `staff_tab.gd`, `game/view/main.gd`.

- [x] The card gets a Skill line: the step in their job's area, or the best one for Whatever's needed. Pointing at it lists all four.
- [x] Their controls get four bars, and for the kitchen what they make Good.
- [x] Letting someone go says what goes with them, if they're past New in anything.
- [x] Everyone's told when someone gets to a new step, and whoever shows an Old hand a new dish is told that.

### Task 5: Checks

- [x] Throwaway: a run of each job for a few days, an old save, junk, a fridge of mixed plates, two windows.
- [x] Touched test files only: `test_staff*`, `test_served_goods`, `test_meal_orders`, `test_known`.
- [x] Fresh review, fixes, fixes checked, then merge.
