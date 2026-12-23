# First-days guide (tutorial) — design

21 December 2026. The owner asked how hard an interactive, skippable tutorial would be, one that takes a new player from selling
basic materials to hiring someone, watching them work, growing plants and selling a salad. Later they said "i reckon you could
make a tutorial within 98%, wanna try?", then went to bed. **Every call below is mine, made for the owner, and listed at the
end for them to check.**

## Intent

A new group (or someone solo) opens a fresh game and doesn't know where to start. The guide gives them one small goal at a
time, in a corner, while they play the real game. It watches what actually happens in the world, so there is no "Next" button
to click through and nothing is faked. It finishes when they've sold their first garden salad. By then they've touched the
main loops: gathering, selling, staff, farming and the kitchen.

**Goals**
- One goal at a time, short and friendly, in pixel text, in a corner. It never blocks play or input.
- Advances by itself when the real thing happens, for whichever player does it.
- Skippable at any time. It can be turned off for new games in Esc > Settings.
- Works solo and in co-op. Everyone sees the same step, and a friend joining midway sees where the group is up to.

**Non-goals (first version)**
- No arrows, markers or highlighted buttons in the world. Words only, naming keys through the key bindings.
- No forced pauses, locked doors or scripted events.
- No guide on old saves, and no separate guide per joining player.

**Anti-goals**
- It must not feel like homework: no walls of text, no step that takes long without telling you what's happening (crops).
- It must not make friends wait on one person. Anyone can do any step.

## Approaches

1. **State-watching tracker on the host (chosen).** The host checks the current step's condition against the real save state
   about once a second. When it's met, it sends a `tutorial` change. Every PC shows the step from `state.tutorial`. This syncs
   and saves for free, and a joiner gets it in the state.
2. **Client-side only.** Each PC tracks its own player. Simpler, but in co-op the steps would disagree, and a friend's work
   wouldn't count. Rejected.
3. **Scripted scenario map.** A special tutorial save with things set up. It teaches a fake start, costs a lot, and the
   owner's ask was "at the start of a game". Rejected.

## How it works

- `state.tutorial = {"step": int, "done": bool}` exists only in games started after this version with the guide switched on.
  Old saves have no key, so they get no guide.
- The host's `sim/tutorial.gd` (class `Tutorial`) holds the STEPS table: id, title, how-to words, condition, and an
  optional progress count. The host checks the current step once a second and on changes. When the condition holds, it sends
  `change({"do": "tutorial", "step": n + 1})`, or `{"do": "tutorial", "done": true}` after the last step.
- If several steps are already met (a player ran ahead), it skips through them in one go.
- `view/panels/guide_card.gd`: a small ChunkyPanel in the top-left corner, under anything already there. It shows:
  - "Step n of N", the title, and one or two lines of how-to with keys named from `Keys`;
  - a progress line where it helps ("Wood 4 of 10");
  - a "Skip guide" button.
- **Skip:** anyone's Skip ends the guide for the save (`done: true`, sent to the host). "Hide" hides it on one PC for
  this session.
- A short news line with a chime-free "Done!" shows when a step completes.
- **Esc > Settings:** a "Guide for new games" switch, saved in `view.cfg` and ON by default. It decides whether a new game
  gets `state.tutorial`.
- **Starter seeds:** with the guide on, the first person to arrive gets 4 each of lettuce, tomato and radish seeds (see
  Changes from the critics). That way the farming steps don't need a trip to town on day 1. The guide card says Dot left
  them.

## The steps (revised after two critics)

Each condition is checked on the host only while its step is current. Once met, the step is passed for good, even if the
wood is later dropped. The tick does nothing while `awaits_start` is true. Counts of "have" mean carried by anyone in
`state.people` (here or not) plus in any storage build.

1. **Start your first day.** "The highway's quiet until you start the day. Press Start day on the morning card." Met when
   `awaits_start` is false.
2. **Gather wood and stone.** "Hold [use] on trees with your axe and on rocks with your pickaxe. Get 12 wood and 3 stone."
   Progress shows both. Met when the totals are reached.
3. **Build a workbench.** "Press [build] and put down a workbench. Most things are made there." Met when a finished
   workbench stands.
4. **Plant Dot's seeds.** "At the workbench, make a hoe with [craft]. Till some soil and plant the seeds Dot left you." Met
   when any soil tile has a crop planted.
5. **Water them.** "Make a watering can at the workbench (planks first, from wood). Fill it at the rain tank and water your
   plants. Water them each day: dry crops die." Met when any planted tile is watered. From here on, the card adds a line:
   "Crops ripe in N days."
6. **Sell something.** The builder reads the code for the shortest real path from $0 to a first sale of basic goods (most
   likely a road sign plus an honesty box selling from storage set up as shop stock) and words the step to match. Met when
   `state.takings.paid` > 0, i.e. the first money from any sale.
7. **Hire a hand.** "Build a Help Wanted sign. Someone comes by between 7 am and 6 pm: walk up and talk to them, then hire
   them. If it's late, sleep and they'll come tomorrow. Staff cost $6 an hour, so keep selling." Met when `state.staff`
   isn't empty.
8. **Let them work.** "Give them a job and watch them get to it." Met when any staff member's `worked` > 0.
9. **Set up a kitchen.** Done while the crops grow. "Build a prep table, a fridge and a service bell. A fridge needs glass:
   order it on your phone." Progress shows which of the three stand. Met when all three finished builds exist. The builder
   confirms the build ids and costs, and that a new player can afford the glass by now.
10. **Pick your crops.** "When they're ripe, pick a lettuce, a tomato and a radish." Met when the lettuce, tomato and radish
    totals are each at least 1. Progress shows each.
11. **Make a garden salad.** "At the prep table, pick Garden salad and follow the steps. The plates go in the fridge." Met
    when any garden_salad plates exist.
12. **Sell a salad.** "Ring for service with the bell, and serve a driver who orders a salad." The builder confirms the
    exact path in the code. Met on the first garden_salad sale. The host sets a one-way flag in `state.tutorial` when it
    applies a sale whose item is garden_salad, since `today` is host-only and resets.

Last card: "That's the start. You've got the hang of it." With a Close button, then `done`.

## Changes from the critics

- **Workbench:** steps 2 to 5 now cover the workbench, the stone and the watering can (the hoe takes 2 wood and 1 stone at a
  workbench).
- **Money first:** the kitchen comes after a sale and a hire, because the fridge's glass costs money and so do wages.
- **The bell:** the honesty box can't sell dishes, so the last step uses the service bell.
- **Late in the day:** step 7 says applicants come from 7 am to 6 pm, and to sleep if it's late.
- **While crops grow:** a "ripe in N days" line, and the kitchen step to do in the meantime.
- **One-way steps;** the tick waits for `awaits_start`.
- **The save key:** `state.tutorial` is made only in `Homestead.start(..., guide := false)`, never backfilled in `_init`.
  `Session.host` passes the view setting in, and tests keep `false` by default.
- **Seeds:** given to the first person to `arrive()` while `state.tutorial.seeded` is unset, then marked seeded. If the pack
  is full, they drop at their feet as a pile.
- **Skip:** any player can send a skip request and the host ends the guide. A player can also just hide it on their own PC
  for this session (a local flag).

## Multiplayer and saves

- Host-authoritative through `change`, so it saves and syncs. Joiners read `state.tutorial` and show the card.
- Four to six players, up to ten: anyone's actions count, and no step needs one person in particular.
- Old saves are unaffected (no key). A save that finishes or skips keeps `done: true` and never shows it again.
- Cost: one dictionary check a second on the host. The card refreshes on changes.

## Left to the builder

- Exact wording, kept short and Australian-friendly, in the game's voice. Key names via the Keys bindings.
- The shortest real paths for steps 5 and 10, read from the code and worded to match.
- Where the card sits so it doesn't cover the money, news or other corner panels.

## Calls made for the owner

- Seeds are gifted rather than a ripe starter garden, so the player learns growing, and the guide says crops take a few days.
- No arrows or markers in version 1.
- The guide is on by default for new games, with a Settings switch. Old saves never get it.
- Twelve steps, ending at the first salad sold, as the owner described (the critics added the workbench and the kitchen).
- Anyone can skip for the group, so an absent host can't leave friends stuck with it.
- The kitchen step is placed while crops grow, so nobody waits days with nothing to do.
