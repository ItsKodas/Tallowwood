# Off hand: plates, a flashlight, and H

A small change, asked for by the owner on 17 December 2026 while testing build mode.

## What the owner asked for

- The Off hand slot (where the hammer used to be) holds what you grab, like food dishes.
- A new flashlight. It can go in the Off hand, but it isn't only for the Off hand.
- H uses whatever is in the Off hand, such as turning the flashlight on and off.

## Why

Without the hammer, the Off hand box sits empty and faded. This gives it a job: carrying plates and lighting your way at night,
while your other hand keeps its tool.

## The owner's answers

- **Getting a flashlight: craft it at the workbench.**
- **Taking plates while the flashlight is in the Off hand: the flashlight goes to your bag** (the first free hotbar or backpack
  slot). With no room, you can't take plates, and it says why.

## The design

### The Off hand slot

- It holds one thing: a flashlight, or the plates you're carrying (up to 2, as now).
- Plates always go there when you take them from the fridge, and leave when you serve or put them back. They can't be dragged.
- A flashlight is dragged in and out, between the Off hand, the hotbar and the backpack, like any slot.
- Only the flashlight can go in for now. Anything else dragged there goes back, with a short note: "Only a flashlight goes in
  your Off hand".
- Filled, the box shows its picture at full strength; empty, it's faded as now. Pointing at it says what's there and "H".

### The flashlight

- **Recipe, at the workbench:** 1 glass and 2 sticks, 3 seconds. (My call: glass for the lens and sticks for the body; both are
  cheap and early.)
- It's a single item, like a tool: one per slot.
- **H turns it on and off, only from the Off hand.** In the hotbar or backpack it's just carried. Taking it out of the Off hand
  turns it off. (My call: one key, one place, nothing to remember about which hand.)
- **Lit, it throws a pool of light on the ground a few steps ahead of you, the way lantern posts light the ground**, plus a
  small glow where you stand. It turns as you turn. It only shows at night, like the lanterns. (My call: this uses the game's
  own night lighting, so it matches the dusk look.)
- **Everyone sees it:** friends see the flashlight in your hand and the light it throws.

### Plates

- Taking plates works as now, with one change: if the flashlight is in the Off hand, it moves to your bag first.
- Plates show in your hands as now, and no longer hide when you hold something in the hotbar. A tool stays in your right
  hand; goods in your hand are hidden while you carry plates.
- H with plates does nothing for now.

### What you see

- The flashlight in your left hand: a small dark body with a pale lens.
- Its icon in the slots: pixel art like the others.
- The Off hand box shows "H" while the flashlight's in it, and lights up orange while it's on. (Built this way instead of a
  line on the hint line, which is the game's how-to-play guide and not a list of keys.)
- Held out in the left hand at the waist, so it reads at the game's pixel size.

## Multiplayer and saves

- The Off hand and whether the light is on are kept with each person on the host, and every friend sees them. Joining midway
  works like the rest of a person's state.
- Old saves have an empty Off hand and no light on.
- Each person has their own Off hand; with ten players that's ten small pools of light at most, well under the 48 lights the
  night can show.

## Not in this change

- Anything else in the Off hand (lanterns, tools, other goods).
- Batteries running out.
- H doing anything with plates.

## Left to the builder

- The light's exact distance and size, tuned in a test window at night.
- The flashlight's 3D shape and icon pixels.
