# Crafting screen: picture grid (design A)

Owner's request, 16 December 2026: "the current crafting UI's aren't very good, very confusing and messy". The owner
was shown three mock-ups and picked **A, picture grid**.

## Why

Today's C panel is a long note, two text lists ("By hand", "At the workbench"), two queues on the right and the
plans' needs underneath. It's hard to see what you can make, and amounts depend on Ctrl and Shift, which nobody
finds. Goal: what you can make is clear at a glance, and making some takes one click.

## What the owner saw and picked

- **Left: a grid of item pictures**, one square for each recipe. Picked one has an orange border. If you're short of
  something, the square is greyed with a dashed border.
- **Right: the picked item, shown big.** Its name, "You have N", then "Needs, for each" with each ingredient's
  picture and how many are here. That count is green when there's enough for one and red when not. Then "Makes 2
  planks".
- **An amount row**: − and + buttons, the amount, and a "Most" button.
- **One big button**: "Make 20 planks", the total it'll give.
- **One bar along the bottom** for what's being made: the item, how many, a progress bar and ✕ to stop.

## Calls made here (the owner can change them)

- **Workbench recipes** are always in the grid. Away from a workbench they're greyed, and the right side says "Stand
  by a workbench to make this". This replaces the hidden list.
- **"Most"** sets the amount to as many as you can make with what's here, up to `Making.MOST_AT_ONCE`. If you can
  make none, it's 1.
- **− and +** step by 1. Ctrl, Shift and both still step by 10, 100 and 1,000, as today. The hint for that shows
  only as a tooltip on the buttons.
- **The starting pick** is the first thing you can make, or else the first square. The pick and the amount stay while
  the panel is open.
- **The bottom bar** shows the by-hand queue and, by a workbench, that bench's queue, side by side or one after the
  other. Each entry gets ✕ to stop it, as today.
- **The plans' needs** ("Koda's plan, 6 by 4, still needs 12 planks", with "Make it all") stay, shown by a
  workbench. They become one short line each, above the bottom bar.
- **The long "Uses what's in your backpack…" note goes.** A short faint line under the title says where things come
  from, "Uses your bag, then storage nearby", in the panel's own text style.
- **Nothing changes in the host.** The same `make` request and the same counting (`Homestead.has_of`) are used, so
  multiplayer and saves are untouched.

## Must hold

- Pixel text everywhere (the game's Brush/Chunky text). No he/she/they/them.
- Fits with no overflow at 1090x617 and at the usual window sizes.
- C opens and closes it as now. `main.gd` still treats it as `CraftPanel`.
- Grid squares and buttons don't move under the mouse as counts change.
- Works for every recipe in `Things.RECIPES`, now and when more are added; the grid wraps to more rows.

## Not in this change

The E menu, the prep table, storage and every other panel.
