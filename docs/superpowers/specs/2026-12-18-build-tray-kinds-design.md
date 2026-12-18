# Build tray: one card per shape, C cycles the kind, a Place/Take down switch, and a "holding" card

Approved by the owner on 18 Dec 2026 in chat. This is a short design for a small change.

## Why

The Buildings tab lists 10 cards side by side, one for every shape and material. The owner wants them grouped by shape, with a quick key to change the material, so the tray is shorter and quicker to use. They also want the Place/Take down pair to read as one switch on X, and an indicator of what's picked.

## What the owner asked for (their words, summarised)

- Group the cards by shape: Floor (wood, stone), Wall (wood, stone), Window, Door, Serving window.
- **C** in build mode cycles quickly through the available materials.
- **X** toggles between Place and Take down. The UI shows it as a toggle switch.
- Windows: C cycles through **all four** kinds (timber, stone, timber glass, stone glass). This was the owner's answer.
- Somewhere on screen, in a corner, an indicator of what's picked, if anything. It shows the **name, the icon, and how many are left buildable**.

## The design

- **Buildings tab: 5 cards, in this order:** Floor, Wall, Window, Door, Serving window.
  - Floor = `timber_floor`, `stone_floor`.
  - Wall = `timber_wall`, `stone_wall`.
  - Window = `timber_window`, `stone_window`, `timber_glass_window`, `stone_glass_window`, in that cycle order.
  - Door = `door`. Serving window = `serving_window`.
- **Kind chips.** A card with more than one kind shows small chips along its bottom, one per kind, with the picked one lit. Clicking a chip picks that kind; it doesn't start drawing. Clicking the card itself starts drawing the picked kind, as cards do now.
- **The card follows the pick.** Its picture, its "x N" count and its cost row are the picked kind's. Its name is the shape ("Window"). Its tooltip gives the full name and cost ("Stone glass window: 2 bricks, 1 pane of glass").
- **The pick is remembered** per shape while the game runs, as the open tab is now (`static var`). It isn't saved.
- **C** in build mode:
  - Drawing a piece that has kinds: C moves to the next kind and draws with it from the next piece on. The card's chips follow.
  - Anything else (nothing in hand, Take down, Move, Roof, things from the other tabs, door, serving window): C does nothing.
- **Place/Take down switch.** One control replaces the two buttons. It has two halves, Place and Take down, and a knob that sits on the lit half, with the X key cap. Clicking it, or pressing X, flips it, as X does now.
  - Move and Roof stay as their own buttons. While either is on, neither half is lit, and X goes to Take down, as now.
  - On the short (icon-only) row it shows the plus and bin icons.
- **The "holding" card.** It sits in the bottom-left corner just above the tray, where the key hint row is now, and replaces that row.
  - It shows the picture of what's picked, its full name, and how many I can still build ("x N", red at 0), with the same count rule as the tray cards.
  - Under that: the kind chips, if it has kinds, and the keys that work on it: R Turn, C Kind, Shift, and the door's R "Opens another way", carried over from the old hint row.
  - In Take down it shows the bin and "Take down".
  - With nothing picked, it's hidden. It shows in build mode only.

## Not touched

The pieces underneath stay as they are: same ids, costs, saves, plans and messages between players. Only the tray, keys and corner card change, all local to each player. Other tabs keep one card per build.

## Approaches considered

1. **One card per shape, with kind chips on it, and C (chosen).** One click to start building; the kind is visible on the card.
2. Click a shape to open a second row of its kinds. Rejected: an extra click every time, and the tray grows taller.
3. R swaps the material. Rejected: R already turns things and opens doors the other way; the code says on purpose that R doesn't swap materials.

## Left to the builder

The exact look of the chips (small item icons or swatches), the switch's knob drawing, and the card's size and padding, all in the existing Chunky pixel style. Tests for the cards, the cycle, C mid-drawing, the switch, and the holding card. Then see it working in the game.
