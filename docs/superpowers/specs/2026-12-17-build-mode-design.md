# Build mode: plan it, then watch your character build it

*Design, 17 December 2026. Parts marked "owner" are the owner's decisions. Parts marked "my call" were decided by Claude and
can be changed. On 17 December 2026 the owner picked two things from mockups and a camera test: the bottom tray layout (B)
and the straight-down, square camera (picture 4). A builder check and three reviewers have read this design: scope and fun;
multiplayer, saves and code; and closeness to other games. A fourth reviewer then checked the fixes. Their findings are
folded in (see "Reviews"). On 17 December 2026 the owner also chose the orange cross and the clipboard for the look.
**Approved by the owner on 17 December 2026 ("Approved"),** including the three Part 1 changes, which are now in the game
plan.*

## Why

**Building is fiddly (owner).** Today you get the hammer out and open the menu. You pick one thing and place it, and the
menu shuts. To place a second one you open the menu again. Then you walk up to each plan and hold the mouse on it.

**The screen is cluttered, and the owner can't tell where anything is (owner).** The hotbar, the hammer box, the phone, the
sleep button, the hint lines and the build menu all compete for space.

So build mode is about two things:
- **Staying in the flow.** You pick something once and keep placing it, and your character does the walking and hammering.
- **A clear screen.** One tidy tray holds everything for building, and nothing else is on the screen.

## Goals

- **B enters build mode (owner).** The build tray stays open the whole time you're in it (owner). B or Esc leaves it (my
  call).
- **The hammer is no longer something you hold (owner).**
  - Everyone still swings one when they build, but only in the animation.
  - The hammer box beside the hotbar becomes an **Off hand slot** (owner), for things like a flashlight (owner).
- **The camera roams freely in build mode (owner).**
  - It can glide smoothly into a **top-down view** that is still the 3D world (owner).
  - The top-down view looks straight down, turned an eighth of a turn so the tiles are square to the screen (owner,
    picture 4 of the camera test).
- **Two modes: Plan and Build (owner).**
  - **Plan** puts down plans, which need no materials (owner). As today, everyone sees them and anyone can build them.
  - **Build** puts down the same plans and also adds them to your **jobs**. Your character walks over to each one and builds
    it (owner), "sort of like RimWorld" (owner).
  - Taking things down works the same way (owner: "build/destroy").
- **Pick something once and keep placing it (owner: "having to reopen the menu to place multiple of something is
  annoying").** It stays picked until you right-click or pick something else (my call).
- **The tray along the bottom (owner, layout B).**
  - It shows the Plan/Build switch, the categories, the tools and a row of pictures, where the hotbar usually is.
  - The hotbar, phone and sleep button are hidden while you build (my call, shown in the mockup the owner picked).
  - A small **Your jobs** list sits at the top right.
- **Build mode replaces building from the M map (owner).** The map stays as a map you can look at (my call).
- **When you're short of something, your character uses what you carry plus storage near the job (owner).** A job it can't
  afford stays on the list, saying what's missing, and your character moves on to the next one (my call).

## Non-goals

- **Fetching and hauling (owner chose against it).** Your character never walks to storage to fetch things for a job. It
  uses what you carry and the storage in reach of where it stands to build. That's the same rule as today
  (`Homestead.storage_for`: 16 tiles outdoors, 30 indoors).
- **Clearing trees and rocks in a plan's way.** A plan blocked by a tree or rock stays on the list as "Clear the tree
  first". Your character doesn't chop it for you (my call). That's a good next step later.
- **The flashlight itself.** The Off hand slot arrives empty. The flashlight is step 2 of the dark nights design and comes
  as its own project (my call).
- **Saving the jobs list.** Plans save, as they do today. Your jobs are only what your character is doing right now, and
  they're kept on your own PC (my call).
- **Moving things a long way.** Move works within what one person can reach from one spot, as today. Carrying a built thing
  across the land is a later step (my call, after review).
- **New things to build, new costs, or faster building.** Every cost, hit count, reach and swing speed stays as it is.
- **Pausing.** Build mode never pauses the game, even when you're playing on your own (my call). Today only the Esc menu
  pauses solo play (`Main._process`, `around.has_menu()`), and the build menu never did.

## Anti-goals: it has failed if

- Placing ten paths, fences or walls takes more than picking once and clicking (or dragging) ten times.
- Building a friend's planned room needs one click per piece.
- You can't tell, at a glance, whether you're in Plan or Build.
- Your character walks off and you can't tell why, gets stuck and stands there without saying so, or keeps working while
  you're away from the keyboard.
- Your jobs use up storage a friend just filled while you're doing something else.
- One drag takes down part of a friend's building by accident.
- Things are lost, paid for twice or built for free, including when two friends' characters go for the same plan.
- An old save loses its plans, buildings, half-finished builds or anything carried.
- The top-down view shimmers, shows a broken room, or hides where your own character or your friends are.
- Any text in the tray overflows at a 1090×617 window.
- A friend who isn't in build mode is held up by one who is.

## Constraints

- **The host is authoritative.**
  - Every placing, building and taking down is still asked of the host with `Session.ask` and checked there
    (`sim/homestead.gd`, `sim/carpentry.gd`).
  - Build mode changes who walks and clicks, not what the host allows.
  - The host already trusts where a player's own PC says they stand (it clamps positions but doesn't check them). Walking
    yourself to jobs doesn't add to that trust.
- **Old saves keep loading.** Nothing in a save names the hammer.
  - It was never an item. `Things.HAMMER` isn't in `Things.ITEMS`, and saves reject anything not in it.
  - It appears only in the list of things someone can be seen holding (`Session._IN_HAND`) and as `"hammer"` in
    `Messages.WORK`. Both stay, because the animation still uses them.
- **The owner's standing rules:** pixel text everywhere, no text overflow at 1090×617, Male/Female shown only by icons with
  no he/she/they in game text, and no real brand names.
- **The pixel look holds up straight down.** The camera test (17 December 2026) tipped the slope to 90° and turned the camera
  half a quarter turn. The still pictures kept the pixel look. The glide between views still has to be seen moving.
- **Part 1 of the game plan changes. These go to the owner with this design:**
  - "A workbench … also makes a hammer for drawing buildings" becomes: everyone has a hammer, only in the animation; B opens
    build mode with Plan and Build.
  - "B opens building" becomes "B opens build mode".
  - "You walk a character around in it, rather than clicking from above" gets: "except in build mode, where you can plan
    from above and your own character walks over and does the work."

## Approaches considered

- **A. Your own PC walks your character (chosen, my call; the owner left the how to Claude).**
  - Your PC moves your character itself, the way Z walks you to bed (`view/to_bed.gd`, `Plot.way`).
  - It sends the host the same requests the hammer sends today: `place`, `start`, `hammer`, `build_piece`, `take_down`,
    `take_piece`, `clear_soil`, `roof`, `unroof`, `move`, `unwant` and `unplan`.
  - Two host requests change, `unplan` and `unwant`, so friends' plans can't be wiped from afar (see "Take down").
  - It's the least new code, and the host's checks don't change. Nothing new goes into the save except the take-down marks
    in step 3. Joining midway works as it does today.
- **B. The host walks everyone's character, as it walks staff (`sim/staff.gd`).** Dropped.
  - The host would know and save everyone's jobs.
  - But today only your own PC moves you. Handing that to the host would make characters jump on a laggy connection.
  - It's several times the work.
- **C. Little helpers build instead of your character.** Dropped. The owner asked for their own character to do it.

## How it plays

### Getting in and out

- **B opens build mode** whenever you're awake and on your feet. It closes any other panel first (my call).
- **B or Esc leaves it (my call).** The camera glides back to your character, and the normal screen comes back.
- **Esc goes back one step at a time (my call).** First it drops what you've picked, then it leaves build mode. It never
  opens the Esc menu while you're building.
- **These close build mode (my call):** going to sleep, passing out, being rescued, or getting knocked over by a car.
- **B on the M map** closes the map and opens build mode (my call).

### The camera

- **WASD moves the camera, not your character (my call).** The wheel and +/- zoom as usual.
- **Your character never leaves the screen without a trace (my call):**
  - your character has a small marker in your colour, in both views;
  - **Space** brings the camera back to them;
  - in step 2, an arrow at the screen edge points to them while they're off the screen.
- **The camera stays over your land, the road and the strip you can walk to (my call).** That's `MapView.AREA`, the same
  area the map shows.
- **Build mode opens in the view you play in (my call).**
  - **Top-down** (a tray button, and V; my call) glides the camera straight down and an eighth of a turn round, over about
    half a second.
  - The same key glides it back.
  - The glide is smooth, like Q/E turning (owner: "smoothly translates the camera into that position").
- **Q/E still turn the view a quarter at a time, top-down included (my call).** Tiles stay square to the screen, and WASD
  pans along the screen whichever way it's turned.
- **In build mode every building is open to the pointer, in both views (my call, moved into step 1 after review).**
  - Roofs are hidden.
  - What you can point at and draw on no longer depends on roofs or on the room your character is standing in. In build
    mode `Houses.can_point_at` and `can_point_at_wall` ignore both `roofs` and `inside`, so every floor and wall can be
    pointed at. The darkening and cutaway that follow the room you're in are off too.
  - Otherwise you couldn't plan furniture in a roofed room, or click walls elsewhere while your character is indoors.
- **In top-down (my call; each of these came out of the camera test):**
  - the "see-through walls in front of you" cutaway is switched off, so rooms aren't drawn broken;
  - treetops over plans, jobs and the pointer are thinned, the way trees near you thin today (`view/hiding.gd`);
  - every friend's character shows their name and colour, so you can tell who's who from above;
  - there are two more zoom-out levels, because looking straight down shows about half as much land top to bottom as the
    slanted view.
- **Leaving build mode always puts the camera back to the slanted view you play in (my call).** Build mode remembers
  whether you were last in top-down, and opens that way next time.

### The tray (layout B)

```
┌───────────────────────────────────────────────────────────────────┐
│                                                Day 3, 4:10 pm  $212│
│                                               ┌ Your jobs (3) ─────┐│
│            (the land, wide open)              │ Wall      walking  ││
│                                               │ Wall               ││
│                                               │ Door  short 1 plank││
│                                               └────────────────────┘│
├───────────────────────────────────────────────────────────────────┤
│ [Plan|Build] Tab   ⌂ ▣ ☰ ◍ ▭ ✚ ❀ ≡ ╫ ✦ P     Place  Take down  Move  Roof  Top-down V │
│ [Timber floor 4/1][Stone floor 0/1][Wall 4/2][Door 4/3][Window 0/1] …        │
└───────────────────────────────────────────────────────────────────┘
```

- **One strip along the bottom holds, left to right:**
  - the Plan/Build switch, with Tab to flip it (my call);
  - the category icons, which are today's build menu tabs (`BuildMenu.TAB_ICONS`);
  - the tools: Place, Take down, Move, Roof and Top-down.
- **Under it is one row of pictures** for the open category, each with its name. It scrolls sideways when there's more than
  fits (owner's layout).
- **Each picture shows what you have and what one costs (my call, after review).** The counts are what you carry plus
  storage near your character. Pointing at a picture shows every part of the cost.
- **Line and Area stay on Shift and Ctrl + Shift while you draw,** as today (owner's earlier decision). They show as a hint
  beside the pointer, not as buttons, to keep the strip short (my call).
- **The clock and money stay, top right (my call).** The rest of the normal screen is hidden: the hotbar, the Off hand slot,
  the phone, the sleep button and the hint lines.
- **Your jobs, top right, is drawn as a job sheet on a clipboard (owner)** and lists what's left in the order your
  character will do it. Each line says what's happening:
  "walking", "building", "short 1 plank", "Clear the tree first", "Someone's standing there" or "Can't get there".
  - Clicking a line drops that job (my call).
  - Long lists show the next few, then "and 40 more" (my call).
- **The whole tray is pixel text,** and it must fit at 1090×617 (owner's rule). If the strip can't fit, the tools become
  icons with their keys, and the names show when you point at them.

### Plan or Build: always clear which (my call, after review)

- **Build mode opens on Build** the first time. After that it opens on whichever you used last.
- **The two look different everywhere you'd look:**
  - The switch is big and lit.
  - The pointer is a pencil in Plan and a hammer in Build.
  - The tray's edge is tinted differently for each.
  - The note beside the pointer starts with "Plan:" or "Build:".
- **Plans you've given your character carry a small mark in your colour,** so you can see which plans are your jobs.

### What each tool does

**In both modes, placing puts down a plan (my call).** The only difference is that in Build, every plan you place also goes
on your jobs list.

- **Place:**
  - **Plan:** clicking or dragging puts down plans from anywhere on your land, the way the map does today. That's `want`
    for things from the menu, and `plan` or `plan_these` for floors, walls, doors and windows. It costs nothing.
  - **Build:** the same, and each plan goes on your jobs.
  - **Also in Build: clicking a plan that's already there,** yours or a friend's, adds it to your jobs, so you can help
    build theirs.
  - **Dragging a line or an area over plans that are already there adds them all.** Building a friend's planned room
    takes one drag, not a click per wall (my call, from the builder check).
  - **Also in Build: clicking something half-built,** a thing from the menu that's been started but not finished, adds a
    "finish it" job (my call, from the builder check). Half-finished things in old saves, or left by a friend who quit,
    can still be finished this way.
  - **Things that sit on a table or a window ledge** (radios, service bells) can't be plans (`Tops.rides`).
    - In Build they're placed at once (`place`) when your character is within reach, as today. Beyond that they show "Too
      far" (my call, cut back after review).
    - In Plan they're greyed out, with "Switch to Build to put this on a table" (my call).
- **Take down:**
  - **Plan:**
    - Pointing at one of **your own** plans clears it at once, from anywhere, as the map does today
      (`MapView.clear_plan_at`). Dragging a line or area clears only your own plans too.
    - Pointing at a friend's plan, or at anything built, does nothing until step 3. Then it leaves a take-down mark,
      drawn as an orange spray-painted cross, like a tradie marks a tree or wall (owner).
  - **Build:**
    - Your own plans clear at once.
    - Anything else becomes a job: a friend's plan, anything built, soil, or a dead crop. When your character gets
      there, it clears or takes down the thing, and everything comes back, as today.
  - **An area drag only takes the kind of thing you started on (my call, after review).** That's plans, soil and crops, or
    built things. Built things that a friend placed are never caught in a drag. They need their own click, so one drag
    can't pull down part of someone's building.
  - **Hint text changes:** "get your hammer out and press X" (`Farming.CLEAR_DEAD`, `Hands.DIG_IT_UP`) becomes "B, then
    Take down" (my call).
- **While Move, Roof or a table-top thing is picked, a ring on the ground shows how far your character can reach from
  where it stands** (`BUILD_REACH`). Beyond it, the note says "Too far: leave build mode and walk closer" (my call, after
  review). WASD moves the camera in build mode, so walking means stepping out for a moment.
- **Move (Build only; greyed in Plan) (my call, cut back after review):**
  - In step 1 it works from where your character stands now, as the hammer's right click does today. Both the old and new
    places have to be within `BUILD_REACH` of your character (`Homestead._move`).
  - Anything further shows red with "Too far".
  - Walking over to move something is a later step.
- **Roof (Build only; greyed in Plan) (my call, cut back after review):**
  - Pointing at a building opens today's roof panel (`RoofPanel`). It works from where your character stands, within
    `BUILD_REACH`, as today.
  - Taking a roof off (`unroof`) is the same: from where you stand, within reach.
  - Walking over to put a roof on is a later step.
- **Clearing a friend's plans from afar is never instant (my call, after review).**
  - Today the host lets anyone clear any plan from anywhere. Neither `Carpentry.unplan` nor `Carpentry.unwant` checks who
    drew it or how far away you are.
  - Worse, `unplan` clears every plan in its rectangle whoever drew it, and every planned build lying inside it
    (`wanted_in`). So clearing your own floor plan from the map today also wipes a friend's one-tile planned build on the
    same tile.
  - **The fix is on the host, so it holds whatever a PC asks:**
    - `unplan` and `unwant` clear your own plans from anywhere, as now;
    - they clear someone else's only when your character is within reach of it (`Homestead.BUILD_REACH` plus
      `REACH_SLACK`, as the host always adds);
    - plans of others that are out of reach are skipped without a word;
    - `unplan` also gets a "mine only" flag. Plan mode, and every clear that isn't a job, sends it, so a Plan-mode drag never
      clears a friend's plans even when your character happens to be standing beside them.
  - **`unplan` stops sweeping up planned builds,** so clearing a floor or wall plan never takes a planned build with it.
    Planned builds are only cleared by `unwant`. A take-down drag therefore sends `unplan` for the pieces, and one `unwant`
    for each planned build inside it that it's allowed to clear. The "Clear N plans" count (`Drafting.clear`) counts only
    those.
  - **Two tests change with this:** `test_building.gd`'s "anyone can clear them" (Jo clearing Sam's far plans) and
    "cleared along with the rest" (a planned bed swept up by `unplan`). Both are rewritten to the new rules.
  - So only a job, with your character standing there where everyone can see, clears a friend's plan.

### Your character doing the work

- **The order (my call, after review):**
  - Jobs go in the order you gave them.
  - Within one drag or one run of clicks, your character does the nearest first.
  - Floors always come before walls on the same tile, as the host requires (`Carpentry.FLOOR_FIRST`).
  - A take-down that's in the way of a plan comes before the plan.
  - The list doesn't reshuffle as your character walks.
- **Where it stands (from review):**
  - For a piece (floor, wall, door, window), it stands within `Homestead.REACH`. For a wall, door or window it stands
    clear of the strip either side that a person can't stand on, because the host counts your own character as "someone
    standing there" for pieces that block (`Carpentry.why_not` with `spots_here()`). Floors don't check that, but it
    stands off the tile anyway, so it isn't in the way of the next wall (my call).
  - For a thing from the menu, starting it and hammering it need `Homestead.REACH` and a clear line with no wall between
    (`Homestead.why_not_touch`). It stands about half a tile inside that, never inside the thing's footprint, so a laggy
    connection doesn't make the host say "too far". Standing in the footprint would make the host say "someone's standing
    there".
  - Take-downs, moves and roofs need `Homestead.BUILD_REACH`.
  - **Before the last wall that would shut it in, it walks outside first.** It checks a way out still exists once the piece
    is up, using the host's own test (`Carpentry._is_shut_in`). It never walls itself in.
- **It walks there the short way round anything solid**, the way Z walks you to bed (`Plot.way`, then straightened). The
  swing pace stays `Homestead.swing_seconds`, so being sore still slows you down.
- **Paying:**
  - The first swing on a thing from the menu pays for it (`start`). Each piece pays when it goes up (`build_piece`).
  - Both use what you carry plus storage in reach of where your character stands (`Pockets`), as today (owner).
  - The reasons on the list and the counts in the tray are worked out from where your character will stand, not from where
    it is now.
  - When it's short but the goods are in storage too far away, it says so: "Planks in storage too far away: carry some".
- **When it can't do a job,** that job waits on the list with the reason, and your character moves on. Reasons include:
  - short of something;
  - a tree in the way;
  - someone standing there;
  - no way to walk there.
- **Waiting jobs try again (my call, after review):**
  - only while you're in build mode;
  - whenever what you carry or the storage near them changes, and every few seconds anyway.
- **If it gets stuck on the way,** it looks for another way once, like walk-to-bed (`ToBed.is_stuck`). Then that job waits
  as "Can't get there". It tries again only when the land changes (something built, taken down or moved), never on the
  timer, so a parked truck can't send your character back and forth forever.
- **If a friend builds or clears it first,** it drops off your list without fuss.
- **When the list is empty,** your character stands where it finished.
- **Leaving build mode (my call, changed after review):**
  - **Your character works only within a budget.** As you leave, it goes down the list in order, counting each job against
    what you carry and the storage near it right then. It keeps the jobs that fit, and never spends more than that budget,
    even if a friend refills the storage. The rest stay on the list for next time.
  - A budgeted job that has to wait after you've left (say, someone's standing there) stays on the list, and isn't tried
    again until you're back in build mode.
  - **It stops at once when you take over.** That means any of these:
    - walking, or using or swinging something;
    - picking from the hotbar;
    - opening storage, the phone, the map, crafting or your character screen;
    - starting a chat;
    - pressing Z.
  - **It also stops at once if you sleep, pass out, are rescued or are knocked over.**
  - Your jobs never quietly empty a friend's storage while you're off doing something else.
- **Stepping away (my call, after review):**
  - After five minutes with no mouse or keyboard from you, your character stops and the list is paused, not cleared.
    Moving the camera counts as being there.
  - For the last 30 seconds, the clipboard counts down: "Stopping in 30 s, move the mouse to keep going". That way,
    someone watching a long list isn't stopped by surprise.
  - Once stopped, the clipboard says "Stopped while you were away". Any key or click starts it again, if you're in build
    mode.
  - The reason is the owner's rule against racing ahead: a character shouldn't build for long with nobody at the keyboard.
    (It doesn't change when the night ends. The night already waits for anyone who's still up, building or not.)
- **Everything on the list is forgotten when you leave this land** (quitting, hosting or joining another game) (my call,
  after review). Jobs are never carried into another save.

### Seeing friends work (step 2) (my call, after review)

- **When a friend's character sets off on a job,** the plan shows their name in their colour: "Jo's on it".
  - It's one small message when a job starts and one when it ends, through the host. It's never saved.
  - With 4 to 10 friends, two people walking to the same wall can see it and pick something else.
- **Two characters on the same plan still help each other.** For a thing from the menu, the first swing pays and both finish
  it. For a piece, the second request finds it built. Nothing is paid twice.

### The hammer and the Off hand slot

- **No hammer to pick (owner).** These go:
  - `Hands.has_hammer_out`, `pick_hammer` and the hammer box;
  - the "hold the mouse on a plan to build it" way of building.
- **Outside build mode, the left mouse button only swings what's in your hand, uses things and opens doors (my call).**
- **The hammer still shows when your character builds (owner).** It uses the same animation as today (`folks.work =
  "hammer"`, `PersonLook` and `Moves`). Friends see it too, because `held` and `work` still send `"hammer"`.
- **The box beside the hotbar becomes the Off hand slot (owner).** Until the flashlight comes it's faded and empty, with no
  key. Pointing at it says "Off hand" (my call). T is kept for the flashlight.
- **These change (my call):**
  - the Esc menu's help lines: "B Build, with your hammer" becomes "B Build mode";
  - the right-click line ("Move things with your hammer") is reworded, because Move is now a build mode tool;
  - the guide steps that mention the hammer (`view/screen/guide.gd`);
  - the hints in `Farming.CLEAR_DEAD` and `Hands.DIG_IT_UP`.
- **X outside build mode** stops whatever you're doing, as it does today. It no longer starts taking down (my call).

### The M map

- **The map no longer builds (owner).** These go:
  - picking, drawing and clearing plans on the map;
  - the "B to build" line in `MapView.KEY` (reworded to "B for build mode", since B still works from the map);
  - `Hands.is_on_map` and `Hands.WALK_OVER`;
  - placing in `Main._hear_map_mouse`.

## Messages and answers (from review)

- **Jobs are matched to the land, not to the host's answers.**
  - A job is keyed by its place: a piece's edge, or a thing's cell and turn (`Homestead.same_place`).
  - Whether it's done is read from the state.
  - An empty answer can mean it worked, it was too soon, or a friend got there first, so it can't be trusted to mean done.
- **New plans join your jobs when they arrive.** When the host's `wanted` and `plans` changes arrive marked as yours, the
  ones you placed in Build join your jobs. Places the host dropped (already planned, or over the limit) never become jobs.
- **Answers to job requests go to the jobs list, not the warning beside the pointer.** Otherwise "Too far" and "Needs 2
  more planks" would flash over and over (`Main` sends every answer to `Hands.hear_answer` today). They come back in order,
  so they can be matched first-in, first-out for each kind of request.

## What's saved and sent

- **Plans and planned builds** stay exactly as they are (`state.plans`, `state.wanted`), and so do their limits:
  `MOST_PLANNED` is 2000 pieces and `MOST_WANTED` is 300 things per person.
- **Jobs are never saved.** They live in a new class on your own PC, next to `Hands`.
- **"Jo's on it" (step 2)** is one host change per job start and end, `heading`. It's reset every time a land starts or
  loads (`Homestead._init`), the way `visitors_on` is, so nothing stale comes back from a save.
- **Take-down marks (step 3)** are new: `state.marks`, `{key: {"by": name}}`.
  - The key is a build's id, or a piece's edge. Soil and crops are never marked; they're cleared by a Build job.
  - They're sent to anyone joining with the rest of the state.
  - New requests: `mark` and `unmark`. Limit: 300 per person (my call).
  - **A mark goes when its thing is gone or no longer where it was,** inside `Homestead.apply`. That's when the piece is
    taken down or replaced, or the build is removed or isn't in the same place (`Homestead.same_place`). It doesn't go on
    every change: a build's change is sent whenever anything goes in or out of it (`set_build`), and a mark on a crate
    must survive someone storing something. A friend's rebuilt wall never inherits an old mark.
  - **Old saves:** `marks` is added to the fields every land starts with (`Homestead._init`, `Homestead.start`). Bad marks
    are dropped when a save loads (`Carpentry.drop_bad_plans`), and never stop a save opening (`is_sound` ignores them). The
    save format number doesn't change.
- **Nothing about the hammer is in a save,** so old saves need nothing.

## Multiplayer (4 to 6 playing, up to 10)

- **Two characters going for the same plan** help each other. Nothing is paid twice (checked: `Carpentry.start` and
  `Carpentry.build` answer "" once it's gone or built).
- **A friend who isn't in build mode** plays normally. They see your character walk and hammer, and plans appear as they're
  placed.
- **Joining midway** gets the plans with the land, as today. Your own jobs list starts empty.
- **Ten people building at once** sends no more than ten people hammering today. Jobs only send the requests the hammer
  already sent, plus "Jo's on it" in step 2.
- **A laggy friend** walks smoothly on their own screen, because their own PC moves them. Everyone else sees them as they
  see anyone walk today.
- **Friends' work is protected:**
  - your jobs only use storage while you're in build mode, or within the budget set as you leave;
  - friends' plans only go when someone walks over, and the host checks it (`unplan` and `unwant` need you within reach
    of someone else's plan);
  - area drags never catch a friend's built things.

## Close to other games

- **RimWorld** has blueprints that cost nothing, and settlers who walk over and build them. Its tool for plain marks is also
  called Plan, and its build menu is a strip of categories above a row of pictures. We share the genre idea "plan it, then
  it gets built" and a common tray layout. What's ours:
  - you control **one person, your own character**, not a colony, and you watch them do it at walking pace with real swings;
  - plans are shared between real friends, and anyone can take one on, with "Jo's on it" showing who;
  - nobody hauls: your character uses what's on you and what's nearby;
  - you glide between your own view and a top-down plan of your land, with no separate screen.
- **Factorio** has construction robots that build "ghosts" out of your own pockets, and red marks for things to come down.
  Ours is one person on foot, swinging a hammer.
- **Prison Architect, Going Medieval and Timberborn** have planned builds done by workers. Ours has no workers: your
  friends are the workers.
- **Sons of the Forest** has blueprints you place and then build by hand. **Valheim** and **Enshrouded** have a
  hammer-driven build menu, which is where we're coming from.
- **The Sims** has a free camera and a bottom tray. It's a common layout for house builders. Ours is drawn in the game's own
  chunky pixel panels and categories.
- **Eco** (which the owner loves for its collaboration) has shared construction too. Ours keeps the owner's rule against
  racing ahead: building costs the same materials and swings as before, at walking pace, and stops when you step away.
- **A Queensland building-site touch (owner).** Take-down marks are an orange spray-painted cross, the way a tradie marks a
  tree or a wall. Your jobs are a job sheet on a clipboard. "Plan" and "Build" stay, as the owner's own words. Plans keep
  today's hatched look.

## For the owner

- **The three Part 1 lines** listed under "Constraints" change when this is approved.
- **Decided on 17 December 2026 (owner):** the orange cross and the clipboard, keeping "Plan" and "Build". Pegs and string
  lines for plans, and renaming the modes, were offered and not chosen.

## Tests (the builder adds to these)

- **Entering and leaving:**
  - B enters build mode, and B or Esc leaves it;
  - sleep, passing out, rescue and being knocked over close it;
  - the camera comes back to your character;
  - Space finds your character;
  - walking, using or swinging something, the hotbar, storage, the phone, the map, crafting, the character screen,
    starting a chat and Z all stop the work.
- **Keep placing:** picking once places again on every click until you right-click or pick something else.
- **Plan and Build:**
  - Plan never adds a job.
  - Build adds one for every plan placed, a friend's plan clicked, a drag over plans, and a half-built thing clicked.
- **Jobs:**
  - they run in the order given, nearest first within a batch, floors before walls;
  - a short job waits with its reason and tries again when storage near it fills, only in build mode;
  - two characters on one plan pay once;
  - a job built by someone else drops off;
  - a stuck walk gives up with "Can't get there";
  - a room with no door doesn't shut your character in;
  - leaving build mode keeps a budget, and a friend refilling storage doesn't let it spend more;
  - five minutes idle pauses the list after a 30-second countdown, camera moves count as being there, and a key starts it
    again;
  - a "Can't get there" job doesn't retry on the timer;
  - your character never stands on the piece it's building;
  - hosting another game empties the list.
- **Taking down:**
  - an area drag never catches a friend's built things;
  - a friend's plan can't be cleared from afar, by a click or a drag, with `unplan` or `unwant`, even by a PC that asks the
    host directly;
  - clearing a floor plan leaves anyone's planned build on the same tile;
  - with your character indoors, walls of other buildings can still be pointed at.
- **Answers:** a job's "Too far" goes to the list, not the pointer.
- **The hammer:**
  - no hammer box;
  - left click outside build mode doesn't build;
  - the hammer still shows when building;
  - `held` and `work` still say `"hammer"`;
  - an old save with half-finished builds loads, and they can be finished.
- **The M map:** placing and clearing from it do nothing.
- **Camera:**
  - top-down glides there and back;
  - Q/E turn in top-down, and WASD pans along the screen;
  - the camera stays inside `MapView.AREA`;
  - the cutaway is off in top-down;
  - tiles are whole pixels straight down.
- **Take-down marks (step 3):**
  - placed and cleared;
  - gone when the thing is removed or moved, kept when something's stored in it;
  - saved and sent to someone joining;
  - an old save with no `marks` field loads;
  - a bad mark doesn't stop a save opening.
- **Screen:** the tray and jobs list fit at 1090×617 with no text overflow, and all of it is pixel text.
- **Seen working in the game:**
  - pictures of the tray in Plan and in Build;
  - pictures of top-down, still and mid-glide;
  - a friend watching a character build a room from a list.

## Left to the builder

- **The keys inside the tray,** and whether Tab is the right key for Plan/Build.
- **How the markers look:** the job mark, the character marker, the edge arrow, the orange cross and the clipboard, all
  within the dithered pixel dusk style the owner approved.
- **How often waiting jobs try again,** and how "nearest" is measured: walking distance or straight line.
- **The exact zoom levels added for top-down,** after checking frame time with the forest on screen.
- **The camera code for square tiles.** Known so far:
  - `Iso.SLOPE` becomes a variable;
  - straight down needs its own up vector for `Basis.looking_at`;
  - `Iso.pixels_per_unit` is rounded for diagonal tiles, so square tiles need their own rounding;
  - `Main.turn_camera` ends with `turn_to(int)`, which would wipe the eighth turn;
  - `Iso.right`, `Iso.up` and the WASD directions use whole turns.
- **How the edge arrow and Space behave while the camera is gliding.**

## Build order

1. **Build mode with Plan and Build, and the hammer gone.** It has to land in one piece, because taking the hammer away
   without jobs would leave no way to build. It covers:
   - the tray, entering and leaving, and the roaming camera with the character marker and Space;
   - every building open to the pointer, and keep-placing;
   - jobs with walking, building, finishing and taking down;
   - Move, Roof and table-top things, from where your character stands, as today;
   - the Off hand slot;
   - the map no longer building.
2. **The top-down view and seeing friends.** It covers the glide, square tiles, the extra zoom, no cutaway, thinned
   treetops, friends' names from above, the edge arrow, and "Jo's on it". This comes straight after step 1, because it's
   half of what the owner asked for.
   - **Steps 1 and 2 go into main together** (my call, after review). Otherwise, between them, far-off planning would only be
     in the slanted view, behind trees and front walls, with the map no longer able to do it.
3. **Take-down marks in Plan mode.** They're new saved state, so they come last.

## Reviews

A builder check and three reviewers, each a fresh agent, read the first draft on 17 December 2026. Their claims were checked
against the code before acting on them.

**Changed because of them:**
- **Reach.** Things from the menu need `REACH` and a clear line, not `BUILD_REACH`.
- **Answers.** Jobs are keyed by place and checked against the state, and their answers go to the list.
- **Bulk jobs.** Dragging over plans that are already there adds them all.
- **Half-built things** can be finished.
- **Leaving build mode.** Your character now finishes only what it can pay for. Retrying is only while you're in build mode.
  It stops when you're idle, and on sleep and rescue (both refined after the fourth review). Jobs are cleared when you
  leave the land.
- **Area take-down** never catches a friend's built things, and a friend's plans can't be wiped from afar.
- **Walling yourself in** is checked before the last wall.
- **Move** stays within reach.
- **Roof hiding** moved into step 1.
- **Order.** The list keeps the order you gave it.
- **Plan and Build** are told apart everywhere: the pointer, the tint, and opening on Build.
- **Finding people.** Your character has a marker in both views, an edge arrow and Space, and friends have names from above.
- **"Jo's on it"** moved into step 2.
- **Counts.** The tray shows have/need counts, and the "too far" reasons are specific.
- **Number keys** no longer pick categories. Clicking the tray is enough.
- **Take-down marks** are cleared when their thing changes, never block a save, and start empty in old saves.
- **Part 1.** The line about "clicking from above" is added to the lines the owner needs to approve.

**Changed after the fourth review (checking the fixes):**
- **`unplan` and `unwant` let anyone clear anyone's plans from anywhere.** Now the host only clears someone else's plan
  when you're within reach of it. `unplan` also stops sweeping up planned builds.
- **"Only what it can pay for" now means a budget** fixed as you leave, and the list of actions that stop work is spelt out.
- **Being idle pauses the list** instead of ending the work, and the reason given is corrected. A fifth check then made it
  five minutes with a countdown, counting camera moves as being there.
- **"Can't get there" doesn't retry on the timer.**
- **Build mode opens every building to the pointer,** ignoring both roofs and the room you're in.
- **Your character never stands on the piece it's building.**
- **Take-down marks survive a build being updated,** and only go when it's removed or moved.
- **`place` is in the list of requests.** The map's B line is reworded, and `heading` is kept out of saves.
- **Step 1 is smaller.** Move, Roof and table-top things work from where you stand, with a reach ring. The edge arrow moves
  to step 2. Steps 1 and 2 go into main together.

**Where I disagreed:**
- **Pausing.** One reviewer said today's build menu pauses solo play, so build mode should too. It doesn't: only the Esc menu
  pauses (`Main._process`, `around.has_menu()`), so nothing changes there.

**Not done:**
- **Long moves (carrying a built thing across the land),** and walking over to move things or put roofs on. These are left
  for later. Long moves need new saved state.
- **A note in chat when a job takes from shared storage.** It's no longer needed, now that jobs only use storage while you're
  in build mode, or within the budget set as you leave.
