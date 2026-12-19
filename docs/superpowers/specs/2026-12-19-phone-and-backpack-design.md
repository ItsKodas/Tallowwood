# Phone and backpack on one screen

> **Rolled back, 19 December 2026.** The owner tried it and asked for the pairing to be undone: Tab (or P) now opens the
> phone alone and I opens the backpack screen as before. Only the phone's bottom bar (Task 1: back arrow, home button,
> Close) was kept. This file stays as the record of what was tried.

Owner's request, 19 December 2026. Approved in conversation the same day.

## Why

The owner opens their backpack and their phone a lot, often one straight after the other. Today they're two screens: Tab
(or I) shows me and my backpack, and P shows the phone, and only one can be open. The owner wants one screen with both, opened
with Tab, and a phone that looks and works more like a phone.

Their words: "what if we paired up the phone and tab menu together? make the backpack and all that a bit slimmer vertically,
then put the vertical phone to the right of it, when the phone goes landscape the backpack ui hides", "then the keybind can
be tab", "Tab should open both the character/backpack and phone side by side, ideally make the backpack more vertical than
horizontal and make it thinner", "Make the bottom home button look more like a button than text on a buton", and "make the
back button a back icon to the left of the home button".

## Goals

- Tab (or I) opens one screen: a tall, narrow column with me and my backpack on the left, and the phone, upright, on its right.
- When an app turns the phone sideways (Parking, Storage), the column hides and the phone has the room. Coming back to an
  upright app or the home screen brings the column back.
- The phone's bottom bar has a round home button drawn like a phone's, and a back arrow to its left.

## Not goals

- No new apps, and no change to what any app does.
- No change to the backpack's rules: its size, dragging, Shift-click to send across, the worn slot.
- No change to crafting, which keeps its own screen on C.
- Nothing about changing clothes. The character slots work (another session) may hang a clothes picker off the worn slot
  later. This design must leave the worn slot where a picker can attach to it.

## Anti-goals

- The screen must not cover so much that the land and the hotbar disappear at the smallest window (1090 x 617 is the smallest
  the game is tested at). The hotbar has to stay visible, since stacks are dragged between it and the backpack.
- Nothing under the mouse may jump while the screen is open, apart from the phone turning sideways, which already animates.
- The game's look: pixel text through `Chunky`, the panel colours and edges the game already uses.

## Constraints

- Everything here is on my own screen. Nothing new is saved or sent between PCs, so joining midway and old saves aren't
  affected.
- The Esc menu work (another session, branch for "Esc menu overhaul") is turning keys into rebindable actions and rewriting
  every key label, including the character screen's "Close Tab" and the phone's "Close P". This is built after that work
  merges into main, on top of its actions and key labels.
- Today `Main.panel` is one panel. Code in `main.gd` checks `panel is PhonePanel` and `panel is CharacterPanel` in many
  places (placing, the Storage app's map and its keys, Set up from a storage build, the staff "pick a post" flow, drag
  targets, closing on walking away). All of those must keep working.

## Approaches

1. **One new panel that holds both (chosen).** A new panel holds a narrow character column and the existing phone. `Main`
   opens that one panel. Code that needs the phone asks for the phone inside it. It's the one way that keeps "one panel open
   at a time", which the rest of `Main` (Esc, close, placing, `_hands_free`) relies on.
2. **Two panels open at once.** `Main` would allow a phone panel and a character panel together. That touches every place
   that assumes one panel, Esc and closing among them, and is far more likely to break something.
3. **The phone drawn inside the character panel.** The phone is a full panel with its own turning, scrolling and fitting.
   Folding it into the character panel would mean rewriting it.

## The design

### Opening and closing

- **Tab and I** (the Esc menu work's "backpack" action) open the screen, and close it if it's open. They always open it
  **upright**: on the last app if that app is upright, otherwise on the home screen. So Tab always shows the backpack.
  *(My call, from both reviews: otherwise Tab after using Storage would hide the backpack every time.)*
- **P** (the "phone" action) and the HUD's **Phone** button open the same screen on the last app, sideways or not, as P does
  today, and close it if it's open.
- Tab never sits me down; F does that, as today. (The comment above `toggle_character` saying "E: sits me down" is stale.)
- One **Close**, with the key cap, closes the whole screen. Esc closes it, as it closes any panel now. Where it sits is under
  "The phone" below.
- Anything that opens the phone at an app opens this screen at that app: the Set up button on storage (Storage app,
  sideways), the Business app from a sign, Contacts after a chat.
- Walking, building and the rest keep working with the screen open, exactly as they do with the phone or backpack open now.

### The left column

- From the top: the backpack's name and fill ("Small backpack 0/8"), then a row of the four clothes boxes (Hat, Shirt,
  Pants and Boots) stacked down the left of me, me (the portrait, turnable as now), and the Backpack box on my right; then
  the backpack grid, 4 slots across, then the Crafting button. *(The owner asked on 19 December for the clothes to stay
  stacked beside the character, as on the old backpack screen, instead of in a row under me. The clothes picker the
  character slots work plans hangs off the four clothes boxes, which stay together.)*
- The boxes' names (Hat, Shirt, Pants, Boots, Backpack) and the hint ("Drag things around...") show on hover: each name
  starts its box's tooltip ("Shirt: Work shirt", or just "Hat" with nothing on), and the hint is the grid's tooltip, under
  a stack's name. *(The owner's choice, 19 December: with captions and the hint written out, the stacked clothes didn't
  fit at 1090 x 617.)*
- As wide as the wider of the 4-slot grid and the row of clothes, me and the Backpack box, plus the panel's padding.
- I'm as tall as the clothes stack. A short window shrinks the clothes boxes (19 chunky pixels, down to 10 at most) before
  anything else, so the column fits beside the phone at 1090 x 617 with the biggest backpack (16 slots, 4 rows).
- The column always keeps room for 4 rows of the grid, so swapping to a bigger backpack on this screen never moves anything
  under the mouse.

### The phone

- Upright, to the right of the column, its top level with the column's top. It keeps its current width.
- **Bottom bar:** a round home button drawn like a real phone's (a ring, no words), centred under the screen, a back arrow
  (an icon, no words) on its left, and the screen's one **Close**, with its key cap, on its right. *(My call: the bar is the
  only part that's always on screen, upright and sideways, so Close can never vanish.)*
  - Home goes to the home screen.
  - Back does what each app's "Back" does today: up one screen inside an app, and to the home screen from an app's first
    screen. On the home screen it does nothing and looks faded.
  - The "Back" buttons at the top of each app (`PhonePanel.head`) go, and the title stays. *(My call: two backs would be
    confusing.)* Storage has no head: its Back is the first button of its tab row (`storage_app.gd` `_tabs()`), and that
    row's height is measured from it, so it needs re-measuring once Back goes.
  - The arrow keeps pointing left when the phone turns sideways.
  - "Close P" becomes the bar's Close, which closes the whole screen.
- **Sideways:** when an app turns the phone, the left column hides and the phone takes the room it has today when sideways.
  The bottom bar turns with the phone, as the slot and Close do now.
- **Careful:** the phone animates its own rotation and scale while it turns (`phone_panel.gd` `_show_turn`). If the new panel
  holds it in a Godot `Container`, the container may reset that rotation each time it lays out. Place the phone by hand, or
  keep it out of a sorting container, and check the turn in the game.

### Placing

- The screen is centred in the room above the hotbar, the way the character screen is now.
- Upright: column and phone side by side. Sideways: the phone alone, placed exactly as the sideways phone is today (under
  the clock in the corner).

### Hand-ins with other work

- Drag targets: the backpack grid and the worn boxes are drag targets while the column shows, and the hotbar and off hand as
  always. While the phone is sideways and the column hidden, the backpack isn't a target, and Shift-clicking a hotbar stack
  does what it does with no backpack open.
- The news beside an upright phone (`around.gd`, which checks `_main.panel is PhonePanel`) goes beside the new screen.
- The Storage app's map and its keys (WASD looks round the map) work as now, sideways.
- Picking a staff member's post closes the screen, as it closes the phone today.

## Found by the checks and settled

- Both checks (a builder's and a player-side review) found: Tab opening on a sideways app; Close vanishing sideways; the
  screen jumping after a backpack swap; not fitting at 1090 x 617; the clothes boxes not placed; the HUD Phone button and the
  news placement not mentioned; Storage's Back; the container rotation risk; and that Tab never sat anyone down. All are
  settled above.
- Similar screens elsewhere (Subnautica's PDA, Schedule I's phone, Minecraft's inventory figure, phones in Animal Crossing and
  GTA V) share the genre idea only; none has an upright phone beside a backpack column that steps aside when the phone turns.
- The Esc menu work's key actions ("backpack": Tab and I; "phone": P) are on an unmerged branch. The plan is written once
  that work is in main.

## Left to the builder

- The class names and where the new panel lives (`view/panels/`).
- The exact pixel sizes, within the constraints above, checked at 1090 x 617 and a large window.
- How the home and back icons are drawn, in the style of the game's other pixel icons (`view/screen/icon_pictures.gd`).
- The tests: every flow in "Opening and closing" and "Hand-ins", the sideways switch, and that nothing about Tab's seat
  behaviour or the phone's apps changed.
