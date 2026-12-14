# Versions

Every release of Dusk One, newest first. Everyone playing together needs the same version, and the title screen says which
one you've got.

## 0.3.0 (not out yet)

- Real buildings, with floors, walls you can walk between, and doors that open by themselves. Roofs, windows and lights
  come next.
- Make planks, bricks and your own hammer at a workbench.
- Draw a building first, for free. Drag to draw it one by one, Shift and drag for a line, or Ctrl + Shift and drag for an
  area. Everyone sees the plan, and anyone can build it, a piece at a time.
- The bench says what your plans still need, and makes it in one click.
- Plan anything else from the build menu too, when you don't have what it takes yet.
- Walls near you drop down when you're inside.
- Saves from earlier versions still open. Once you've played one here, older versions can't open it.

## 0.2.0 (not out yet)

- Paths join up with each other, and with the gravel beside the highway.
- At a sign, choose how many of each thing to keep. Drivers never take those.
- Make any storage private, so drivers can't buy from it.
- Click storage to open it, and right click to put in what's in your hand. F puts in everything that matches what's there.
  E or Esc closes it.
- Shift and click moves or adds 10 at once, and Ctrl + Shift and click 100.
- On your own, the game pauses while the menu's open.
- A new, calmer song at dusk when you've got nothing for sale.
- Cars, caravans and trucks pull in and out smoothly, and leave each other room.

## 0.1.0 (15 December 2026)

The first release. It's an early look at the start of the game, so there's nothing to spend your money on yet.

- Clear wild bushland beside the highway for wood, stone and more.
- Build storage, signs, beds, paths, fences and comforts.
- Put out a sign saying what you sell, and drivers pull in to buy it. They're busiest at dusk.
- Sleep at night, then see how the day went.
- Play on your own, or with up to ten people, using a join code.
- Full screen with F11 or Alt + Enter.

## Making a new release

1. Change `config/version` in `project.godot`. The last number goes up for fixes, and the middle one for anything new.
2. Add what changed to the top of this list.
3. If this is a fresh copy, get it ready: `godot --headless --path . --import`
4. Run the tests: `godot --headless --path . -s tests/run.gd`
5. Make the license file, and the `dist` folder: `godot --headless --path . -s tools/make_license.gd`
6. Export it: `godot --headless --path . --export-release "Dusk One" "dist/Dusk One.exe"`
7. Zip both from `dist`, and put the zip on a GitHub release tagged with the version, like `v0.1.0`.
