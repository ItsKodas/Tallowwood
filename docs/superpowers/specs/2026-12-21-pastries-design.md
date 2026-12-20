# Pastries and pies: design (food slice 2), after two critics

Owner, 21 Dec 2026: "pastries would be amazing, making the dough and into shapes, filling it with any ingridients for unique outcomes", "pies, etc", "go with your ideas, consult the agents for balance and critisim etc to see the best".
Owner's standing rule: every made thing works for any path (shelf, honesty box, hotbox/restaurant, storage, eating).
Builds on slice 1 (wheat → hand mill → flour → oven → loaves).

## Decisions
1. **Dough** at the prep table: 2 flour + 1 butter → butter dough, or 2 flour + water (free) → plain dough. Plain dough's pastries are worth 0.9×. Butter is bought from town until there are cows.
2. **Shapes, first slice:** pie, pasty and sausage roll. Turnovers and tarts come later.
3. **Fillings:** a set list of about 8 food items: pumpkin, potato, tomato, chicken (wings), lettuce, strawberry, pineapple and radish, plus later meats and cheese. A pastry takes 1 filling (sausage roll), 1–2 (pasty) or 1–3 (pie). Order doesn't matter, and the same filling may be used twice.
4. **Items:** when the game starts it generates one real item id per shape and filling set from the list, like `pastry_pie_chicken_pumpkin`, with a name ("Chicken & pumpkin pie"), price, tags, age and icon. Slots stay {item, count}, so storage, shelves, ages, saves and the network all work unchanged. The ids are stable, and old saves just don't have them.
5. **Batch, like dishes:** shaping makes a batch (sausage rolls 6, pasties 4, pies 4) on a tray, which the oven bakes in 1 game hour and which burns half an hour after it's done.
6. **Value per pastry** = the sum of min(filling price, 10) × shape (roll 1.3, pasty 1.4, pie 1.5), plus a flat pairing bonus (+2 classic, +4 loved, nothing for odd, never negative), plus 3 for sausage rolls. Scaled so a batch is worth about 1.3–1.5× its raw crops plus the dough. The 10-a-filling cap stops "pineapple everything". Each shape has 2–3 classic pairings, so none wins every time. Builder: recompute against dishes and raw selling, and write the numbers down.
7. **Live preview:** the prep table shows the name and value before you commit, so friends can call out ideas. No hidden trial-and-error cost.
8. **Shared discovery log:** pairings found are per save, shared by everyone, so late joiners see them. Driver favourites come later.
9. **Look:** the sprite comes from the shape, with 1–2 filling colour dots; the full name shows on hover.
10. **Any path:** sells on shelves and in honesty boxes, is served hot from the hotbox as an order, and can be stored (it ages) or eaten.
11. **Staff:** Prep follows a standing recipe set on the prep table, and loads and unloads the oven, the same way as the fryer.

## Critics' disagreement
Data model: the balance critic wanted one "pastry" item carrying {shape, fillings}. The design critic checked the code: slots are {item, count} only, so that means reworking stacking, shelves, ages, saves and messages. Chosen: generated real ids (decision 4), which give "any filling from the list" without the rework.

## Too close to other games
Zelda (any-ingredient cooking with hidden bonuses), Stardew (fixed recipes, loved gifts), Potion Craft (discovery), Overcooked (assemble). We avoid hidden effect-stacking and timed assembly. What's ours: shape plus filling naming, the shared shop economy, and any path.

## Later
Turnovers, tarts, sweet glazes, meat and cheese from animals, driver favourites, and free-form combinations past the list.
