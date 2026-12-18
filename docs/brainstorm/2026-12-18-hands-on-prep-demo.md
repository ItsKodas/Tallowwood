# Hands-on prep: the demo

Built overnight on 18 December 2026, while the owner slept. The owner's words before bed: "Have a demo ready for me when
i wake up, just go with what you think, ill tweak anything i want to change later."

**Update, later on 18 December:** the owner played this first version and found it too simple. It was reworked as the owner
set it (chop each food, drag pieces into the bowl, stack each serving on the pile, staff slowed to 45 seconds), then piles
showing each piece left and servings flying into the fridge, and merged into local main at the owner's word. The spec has
the current design; the description below is of the first version.

The design wasn't approved yet at first. It lives in `docs/superpowers/specs/2026-12-18-hands-on-prep-design.md`, and the plan in
`docs/superpowers/plans/2026-12-18-hands-on-prep.md`. Everything is on the branch `claude/hands-on-prep`, in the worktree
`.claude/worktrees/hands-on-prep`. Nothing is merged into main and nothing is pushed.

## How to play it

From the worktree's `game` folder:

    godot --path . -s res://tools/prep_demo.gd

It starts a game in its own save folder (`user://prep_demo/`), so your own saves aren't touched. It names the place,
starts day 1, and puts the following beside you:

- a prep table,
- two fridges,
- three crates of produce and fruit,
- a hotbar of lettuce, tomatoes, radishes, bread, wraps and pumpkins.

Walk up to the prep table and press F.

To watch it make every dish by itself and save pictures, add `-- watch` to the end.

The two demo scripts are kept in `docs/brainstorm/hands-on-prep-demo/`, outside `game/`, so they don't go to GitHub. To
run them, copy both into `game/tools/` first (and don't commit them there).

## What you'll see

A strip along the bottom of the screen, above the hotbar. The road and the counter stay in view.

- **Left:** what you can make, and how many plates each makes. What a dish takes shows when you hover over it, and
  dishes you can't make are faint.
- **Middle:** the board, with three steps across the top: 1 Chop, 2 Put together, 3 Pack.
  - **Chop:** click four times anywhere. A pencil tick marks each cut.
  - **Put together:** depends on the dish.
    - Salad: hold the button down to toss it.
    - Sandwich: click to stack bread, lettuce, tomato and bread, following the docket.
    - Wrap: drag up to roll it.
    - Fruit cup: drag along the cups to spoon it in.
  - **Pack:** drag along the row of plates. Each one gets a yellow sticker with your name.
- **Right:** the fridge, the number of plates, and the Stop and Done (Esc) buttons.

When you've packed, the plates slide into the fridge and the same dish starts again by itself. It keeps going until
you press Stop, run out of something, or walk away.

Your character chops at the table with a knife while you work, so friends can see it. Friends also hear a quiet knife
on the board.

Staff still use the old waiting bar. A player who walks up takes over from them.

## Calls I made that you may want to change

- **Keep going is automatic.** After each lot, the same dish starts again by itself. It's never a button.
- **Doing it by hand is about feel, not money.** A lot can't finish in under 2.5 seconds. Finishing early waits out
  the 2.5 seconds instead of being refused. A lot left alone for 60 seconds ends.
- **The list shows what a dish takes only on hover,** so the list fits in the strip. It used to be on the button.
- **The board goes straight from one step to the next,** with no slide between chopping and putting together.
- **Staff don't walk to the table.** That was left for later.
- **The knife is small at this camera distance.** You can see the lean and the chopping, but the blade itself is hard to
  make out.

## What the reviewers found

Three critics reviewed the design: originality, fun and balance, and scope and multiplayer. Their fixes are in the spec.

A fresh reviewer then checked the whole branch.

- **Critical, fixed:** keep going broke for every friend who wasn't the host. The host's changes reach a friend one at a
  time, so the strip gave up between lots and left the table held. The strip now waits until all of the changes have
  arrived. Closing it frees the table even between lots. Two new tests play the strip as a friend would see it.
- **Minor, not fixed** (left for you to decide):
  - A friend who picks dish A, presses Stop, and quickly picks dish B can see B's board cleared by A's late "no".
  - Packing everything in under 2.5 seconds, then pressing Done or Esc straight away, loses that lot.
  - A cheating client could hold a table for longer than 60 seconds.
  - On a very busy host (more than 100 changes in one moment, split and delayed on the way), a friend's strip can still
    drop back to the list between lots. Closing it, or picking the dish again, puts it right.

A second fresh reviewer checked the fix. They undid it in a scratch copy and saw the new tests fail, so the tests do
catch the bug.

The full suite passed before the fix (1628 tests) and after it (1630 tests, with the two new ones). After the fix, the
demo made all four dishes by itself, and they all went into the fridge.

Pictures: `hands-on-prep-shots/in-the-game.png` (the whole screen) and `hands-on-prep-shots/every-step.png` (each step of
every dish).
