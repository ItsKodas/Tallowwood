# Storage markers

Owner's request, 19 December 2026: "when holding a material in my hand like grass, if storage is setup, it should put a small
indicator over the storage that currently hold that item". The design below was approved in conversation the same day ("Go
ahead").

## Why

With several stockpiles, crates and shelves about, it's hard to see where a material is kept. Holding it should answer
"where's the rest of this?" at a glance.

## The design

- While I hold a stack in my hand (the picked hotbar box, not the Off hand), every storage that holds some of that item shows
  a small marker above it: the item's icon and how many it holds, on a small dark tag like the workbench and counter tags.
- Storage means finished builds with slots that aren't goods on the ground (`Zones.is_storage`): stockpiles, crates,
  shelves, fridges and the rest. Loose piles and pallets don't get one.
- Only storage I can see (`Main.can_see`, so not behind a roof I'm outside of).
- Hidden in build mode and while a panel is open, so it never sits on top of other work.
- Only on my own screen. Nothing is saved or sent between PCs, so joining midway and old saves aren't affected.

## Approaches

1. **Draw it in the Overlay (chosen):** it already draws tags over workbenches and counters each frame from `Session.state`.
2. A 3D marker per build: more nodes to keep in step with builds coming and going, for no gain.

## Left to the builder

The tag's exact height and look, matching the counter and workbench tags.
