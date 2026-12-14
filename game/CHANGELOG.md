# Versions

Every release of Dusk One, newest first. Everyone playing together needs the same version, and the title screen says which
one you've got.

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
3. Run the tests: `godot --headless --path . -s tests/run.gd`
4. Export it: `godot --headless --path . --export-release "Dusk One" "dist/Dusk One.exe"`
5. Make the license file: `godot --headless --path . -s tools/make_license.gd`
6. Zip both from `dist`, and put the zip on a GitHub release tagged with the version, like `v0.1.0`.
