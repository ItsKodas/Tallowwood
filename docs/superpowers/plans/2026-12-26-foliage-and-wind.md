# Wind and plants that move: how it's being built

**For:** `docs/superpowers/specs/2026-12-26-foliage-and-wind-design.md`, approved 26 December 2026. Built in one session on `claude/foliage`, on top of `claude/seasons-merge`, with fresh reviewers at the end. The owner asked for no new tests and no whole suite: files a change touches are run, and everything's looked at in the running game.

## What's settled

- **`rules/wind.gd`** `Wind.at(state, hour) -> {force, way}`. Force is 0 to 1, way one of four unit vectors. All static, no save, nothing sent.
- **`view/breeze.gd`** `Breeze`, one node Main steps in every place: the clock, the easing, the setting, and later trails, leaves and streaks. Sets the shader globals `wind` (way, force, clock) and `blades_shown`.
- **`view/wind.gdshaderinc`** `gust_at`, `lean_at`, `sway`, and `pushed_at` from step 4. Gust phases use the clock times a constant, only.
- **`view/blades.gdshader`** for grass, weeds, flowers, and the tufts by walls and in worn soil. **How long a plant is comes from its height scale**, so no plant needs data of its own, and town, the hill and the yard work as they are.
- **`view/blades.gd`** `Blades` makes the meshes: UV is a blade's foot, UV2 how far up it and how far out, and the colour's alpha which half of the blades it's in.
- **Trees, bushes, saplings and crops** all sway in `tree.gdshader` (and holes and the picked outline with them), by `tall`, which is 0 for anything that keeps still.
- **The setting** is `Breeze.choice` (`full`, `less`, `still`), kept with `ViewSettings`.
- **`state.sprouted`** `{cell: day}`, step 5.

## Steps

- [ ] 1. Wind, trees, bushes, saplings, wattles, sounds, the setting
- [ ] 2. Grass, weeds, flowers, tufts, crops, the tile mark in place of the outline
- [ ] 3. Town and the mine's hill: jacarandas' loose leaves, slopes, every season
- [ ] 4. Trails, leaves, fluff, streaks, smoke, then short grass
- [ ] 5. Growing
- [ ] Measured after each: processor and graphics apart, old and new in one run, slowest 1%
- [ ] Reviewed by fresh agents, fixed, fixes checked
- [ ] Docs, then merged once the seasons are in main
