# Tap F to open, hold F to put away

Approved by the owner on 17 December 2026 ("Yes, build it"). This is a small change, so the design is short.

## Why

The owner said: "if I go behind a wall and just press F whilst facing the storage, it will open it instead of me struggling to click it behind of storages."

F already picks whatever my character is facing and can reach, even when the camera can't see it. But on storage, F put matching items in rather than opening it. So storage hidden behind a wall could only be opened with a fiddly click.

## What

- **Tap F** uses whatever I'm facing. Storage, shelves, crates and stockpiles open. Everything else works as before: pallets open, fridges, tanks, bells and seats.
- **Hold F** on storage I'm facing:
  - a small ring fills over about half a second, drawn over the storage;
  - when the ring is full, what matches goes in, the same as the "Put in what matches" button;
  - on a pallet, I take everything instead;
  - letting go early counts as a tap.
- **With storage open:**
  - tap F closes it;
  - hold F does the same as above, and the ring is drawn beside the button that does it;
  - that button's key now says "Hold F".
- Walking away, opening something else, or the storage going away all cancel a hold.
- How to play says so, and so does the changelog.

## Approaches

- **Hold on the key, chosen:** this is what the owner asked for. Tap and hold share one key, and the ring shows that holding does something.
- **A different key for put-away:** rejected. The owner asked for hold F, and the keys are already crowded (Q, E, C, Tab, B, M, R, X, G and Z are taken).
- **Act on press, and treat a hold as an extra:** rejected. Opening on press and then putting things in would open the panel every time.

## Left to the builder

- The exact hold time. Start at 0.5 s.
- The ring's look. It should be chunky and pixel-sized, like the rest of the interface.

## Multiplayer and saves

This only changes input on my own screen. It uses the existing `store_matching` and `fetch` asks, so nothing new is sent between players and saves don't change.
