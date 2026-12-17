# Service bell: make any spot a counter

Approved by the owner on 16 December 2026 ("Yes, build it").

## Why

The owner asked for "a bell that can be placed anywhere (such as in a serving window) so that you can turn anything into a
counter and queue customers". Today only the counter build makes a serving spot, and it can't sit in a serving window's
opening or on a table. A bell lets players serve from wherever suits their place: a hatch, a picnic table at a market, a crate.

## What it is

- **The bell** is a small build, in the B menu's Kitchen tab, for 2 planks. It's drawn as a little brass service bell.
- **Where it goes:** like a radio. On the ground anywhere, on a picnic table, prep table, counter or crate top, or on the
  ledge of a serving window, timber window or stone window. One thing per ledge, the same as radios. It travels with its table,
  and whoever takes the table or window down gets the bell back (the same rules as radios, `rules/tops.gd`).
- **Its front** is where the queue forms, in a line straight out from it, up to 5 people, exactly like a counter's queue. Turn
  it with R before placing. On a window ledge its front always faces out of the building, so customers queue outside and you
  serve from inside. On a table its front is whichever way it was turned.
- **Serving** works exactly as at a counter:
  - it needs a menu board within 4 tiles of its front, and a clear front (nothing built across the first queue spot; on a
    ledge the window itself is the opening);
  - whoever stands just behind it serves: a player by clicking the bell with the plate in hand, or staff with the Counter job,
    who walk to the spot behind it;
  - the drivers' choice to stop for food, patience, giving up, paying and going to sit all stay as they are.
- **The ding** that plays when someone's waiting and nobody's serving comes from the bell itself (the counter's ding stays
  where it is).
- **A bell on a counter** adds nothing: the counter already serves, so it's still one queue.

## Not in it

- No new sound beyond placing the existing ding at the bell.
- No change to what's sold or how dishes are made.
- No sign or road-sign changes.

## Approaches

1. **A bell that turns any spot into a counter (chosen).** Works anywhere, reuses the radio's tops-and-ledges system and the
   counter's queue code.
2. A serving window that serves by itself. Narrower: only windows.
3. Counters allowed on ledges and tables. Narrower, and a counter in a window looks wrong.

## For the builder

- Treat a serving spot as "a counter or a bell" everywhere the code now means "a counter": `rules/dishes.gd` (front, queue
  spots, behind, open front, why closed, menu board), `sim/traffic.gd` (open counters, queue, give up, served),
  `sim/kitchen.gd` (serve, hand over), `sim/staff.gd` (counter job), `view/main.gd` (click to serve), the ding in
  `view/land_sounds.gd`.
- A bell's middle is its `at` (or its cell's middle); its front angle comes from its turn or angle, or, on a ledge, from the
  ledge's outward side.
- The queue must stand on walkable ground; a bell on a ledge has its first queue spot just outside the window.
- Multiplayer: the host decides everything as now; old saves have no bells and load unchanged.
- Tests for: a bell on the ground, on a table and on a serving-window ledge each taking a queue and being served by a player
  and by staff; a bell with no menu board or a blocked front stays closed; a bell on a counter makes no second queue; taking
  the window down hands the bell back and the queue gives up.
