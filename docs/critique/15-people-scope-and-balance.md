# Livelier people: scope, balance and friends

*Critic, 17 December 2026. The spec read against `main`: traffic.gd, walking.gd, staff.gd, gait.gd, person.gd, figure.gd,
person_look.gd, far_face.gd, looks.gd and rest_talk.gd.*

## Worth protecting

- **The walk comes from numbers.** gait.gd already works this way, so giving each person their own numbers is cheap and the right call.
- **The stretch and the look-around already exist** as idles ("stretch" 2.8 s, "look" 4.2 s). Step 1 mostly reuses them.
- **Body never changes a player's speed.** Players walk at 3.6 cells/s, faster than any stranger's top speed of 2.7. As long as everyone's width stays at today's 0.28, I found nothing in the code where a build or height plays better.
- **Kinds instead of pure chance.** Today rest_talk.gd's `look_of` picks every field at random, and the crowd reads as noise.
- **Builds and hats are shapes, not colours**, which helps colour-blind friends tell people apart.

## Balance: "never costs a sale" isn't true yet

**1. Patience runs while they walk.** traffic.gd sets patience when they get out (90 s, plus 25 for each place back, plus 30 if a seat is free). It counts down during "to_queue" too. Time to walk to a counter:

| Distance | 2.1 (today) | 1.4 | 2.7 |
|---|---|---|---|
| 8 cells | 3.8 s | 5.7 s (+1.9) | 3.0 s |
| 15 cells | 7.1 s | 10.7 s (+3.6) | 5.6 s |
| 22 cells | 10.5 s | 15.7 s (+5.2) | 8.1 s |

On anything but a short walk, a slow old local breaks the 3-second cap before glancing or stretching at all. Truckers "always stretch", which takes 2.8 s on top of today's 0.6 s getting out, and that alone uses up the budget. Truckers are the dusk customers. **Fix:** give each stranger back exactly their extra time (their walk minus a 2.1 walk, plus any stretch). Don't stop counting walking altogether, because that would make everyone 4 to 10 s more patient than today. Hungry truckers stretch after eating, not on the way in.

**2. A slow walker holds up the counter.** The queue is ordered by who got out first, and the counter only takes an order once the person at the front is standing in place. An old local who got out first keeps a tradie who arrived 5 s earlier waiting at an idle counter. **Fix:** order the queue by who reaches it first.

**3. Pausing on the way back holds a parking bay.** Bays are the scarcest thing at dusk ("the last space"). My rough guess is that a food visit lasts 70 to 120 s, so 3 to 5 s of pausing on the way back keeps each bay 3 to 6% longer: about one lost car every couple of full rushes. "Old locals sit longest" does the same to seats. **Fix:** no pausing on the way back while any vehicle is waiting for a bay, and kinds spread sitting time around today's 30 to 90 s without moving the average.

**4. The fast end looks like jogging.** gait.gd decides how bouncy and leaning a walk is from speed alone (a stroll at 1.2, a jog at 3.6). At 2.7 a tradie is 63% of the way to a jog, which is the "jogging tradie" the spec wants to avoid. **Fix:** cap speed at about 2.4, or let each person's walk numbers set the look separately from speed.

**5. Staff aren't covered.** The spec doesn't give staff a speed (today 2.1), and stepping around now applies to them. A slow hire, or one stuck behind a queue between the prep table and the counter, makes dusk service slower. **Fix:** staff keep 2.1, and strangers give way to staff as they do to players.

**6. A still player can block the crowd.** If a friend goes off to make tea while standing in the café doorway, strangers wait and have no way round. **Fix:** after a couple of seconds, a stranger walks through a player who isn't moving, as everyone does today. Also say what happens between players: six friends share a small kitchen. The host sees a player 150 ms late, which is about half a cell at 3.6 cells/s, so small overlaps will happen and are fine.

## Scope: the drawing is bigger than it looks

The good news is that the far-off figure and the close-up one are the same Figure code, so each piece is drawn once and checked twice. The costs:

- **Bodies:** 3 builds × 2 genders = 6 bodies. 12 tops and 6 bottoms on 6 bodies is 108 fits, about 86 of them new. Hand positions for carrying, eating on the lap and resting on a knee (`IN_HAND`, `LAP`, `ON_KNEE` in person.gd) are fixed, so a larger belly swallows them.
- **Face shape is the biggest hidden cost.** All 10 hairstyles, 6 hats, 4 beards and 3 glasses would need fitting to 6 heads, and the far-face pixels are pinned to one head per gender (`EYE`, `TEMPLE`, `FACE_WIDTH`).
- **Eyebrows** far off are 1 to 3 pixels that already show 14 moods. Fine or bushy won't show, and it fights far_face.gd's rules about what reads as a frown.
- **Lines for an older face** at 5 to 15 pixels look like frowns or dirt. far_face.gd itself notes that dark marks close together read as a frown.
- **Dress and skirt:** the legs are separate swinging limbs, so they poke through at a full stride and when sitting. A dress also needs a rule for which bottoms show. With nothing locked, roughly two in five male travellers would be given a dress or skirt by chance, which undercuts "reads as real people". The owner should decide whether strangers follow the same kind of chance rule as beards.
- **Walking stick:** carried goods take both hands, so "never takes the place of something they're carrying" leaves it no hand to go in.

**Cut or defer:** face shape, eyebrows, the older-face lines (white or thinning hair, a stoop and glasses already say "old"), the dress and skirt, the walking stick, and the slim build. Keep the larger build: the owner asked for that one. That leaves 4 bodies, one head per gender, and about 10 tops and 5 bottoms: roughly 60 fits instead of 108, with hats and hair fitted once. **Build kinds (step 3) with today's wardrobe before step 2,** so the crowd reads right early and new clothes are made only where a kind needs them. The town is waiting on this project.

**Memory:** the mesh store (`Blocks.keep`) never throws anything away, and with more choices nearly every stranger is new. A few hundred a night is probably fine, but the stress test should run a whole evening. A cheap fix is for each kind to draw from about 10 fixed outfits.

## Friends

**Helps:** a crowd worth talking about, and richer ways to be described ("the one in the wide-brim hat"). A mirror night where everyone remakes their character is a good shared moment. Old characters stay as they are, provided the first choice in every new list is today's look, because `Looks.clean` falls back to the first one.

**Risk:** strangers wear the same 8 shirt colours as players, and the hi-vis top takes the shirt's colour. A friend in yellow is lost among yellow hi-vis tradies. **Fix:** give the kinds' colours muted or different shades from the 8 player colours. Names over heads (`name_places` in folks.gd) soften this, but don't solve it.

**Small:** farmers and tradies both arrive in utes, and the ute chats were written for one kind of person. If a line clashes with who's saying it, let chat lines name the kind they suit.
