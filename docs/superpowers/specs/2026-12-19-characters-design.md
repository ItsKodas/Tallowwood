# Characters on the title screen

Status: draft for the owner's approval, 19 December 2026.

## Why

The owner, 19 December 2026:

> With the character creation, instead of it being bound to a save, can your character itself have its own area on the
> main menu to customize it and set your name, you can have multiple character slots as well, clothes and xp etc will be
> save dependant

and, a little later: *"basically i want to be able to use the same character on any save, and edit it for any save"*.

Today you make your character on the New and Co-op screens, and the first time you arrive somewhere, the save keeps a
copy of you. From then on the save wins: come back looking different and you're told "You look how you did last time
you were here." A save knows you by a secret this PC keeps (the token), so one PC is one person in every save.

The owner wants a character to be **yours**: made and changed in one place on the title screen, the same person in
every save you take it to, your own or a friend's. Changing it in the menu changes it everywhere. Only what belongs to
a game stays in that game.

## What the owner decided

- **A character is one person in every save.** Loading a save with a different character makes that character a
  different person there, with their own hotbar and backpack. The other character's things wait for them, as anyone
  who's away does today.
- **Editing a character in the menu changes it in every save,** your own and friends'.
- **Renaming a character renames them everywhere.** The next time that character arrives in a save, the host renames
  them there, for everyone. If someone else there already has the name, they become "Sam 2", as joining does today.
- **The title screen gets a fourth sign** for characters, in the row with New, Load and Co-op (mockup A).
- **The Characters screen and "Playing as"** are as in the mockups (below), which the owner said looked right.
- **Changing clothes inside a game will be on the Tab panel, but not in this job.** Leave the Tab panel alone. Until then
  a save keeps the outfit a character arrived in.
- **Each character has its own secret (approach 1).**

## Goals

- Up to 6 characters on this PC, made, changed, renamed and deleted from the title screen.
- One of them is the one you're **playing as**. New, Co-op, Load and every way of joining (typed, join code, Discord,
  Steam) use that one.
- In every save, a character's name and body are the ones from the menu. Their clothes, hotbar, backpack, water, and
  in time their XP, are that save's.
- Everyone who has played before finds their character waiting, as slot 1, and is still themselves in every old save
  and every friend's game.

## Non-goals

- Changing clothes inside a game (later, on the Tab panel). No mirror.
- XP. It doesn't exist yet. When it does, it goes on the person in `state.people`, which already stays with the save and
  moves with a rename.
- Characters on more than one PC (Steam Cloud carries the file, see Steam Cloud below, but there's no account system).
- Any change to the Tab panel. It's being redesigned in another session (Tab opens the backpack and phone together).

## Anti-goals

- Anyone losing their place in an old save or a friend's game because of this update.
- A friend's game seeing anything but a normal arrival when someone joins midway, with 4 to 10 players.
- A rename that leaves the old name behind somewhere in a save, so something stops working for that person.
- A new save format. Steam's 0.5.0 already can't open format 4, and nothing here needs format 5.

## Approaches considered

| | How a save knows a character | Trade-off |
|---|---|---|
| **1 (chosen)** | Each character has its own token. Slot 1, made from what this PC remembers, keeps this PC's existing token | Old saves and friends' games know slot 1 with nothing converted. The `hello` message, the save's `tokens` and the Steam "been here before" check keep their shape. No save format change |
| 2 | One token per PC, plus a character number in `hello` and in the save | The save's `tokens` changes shape, so a new save format, and changes at the door, the Steam check and the save list, for nothing anyone would see |

One side effect of 1: the host refuses a `hello` with its own token (`SAME_PC`). Two copies of the game sharing one
folder could now join each other as two different characters. That's harmless, and `--copy=2` works as before.

## What counts as what

New constants in `Looks`, splitting today's `Looks.CHOICES` in two. Every field is in exactly one.

- **`Looks.BODY`, kept by the character, the same in every save:** `gender`, `skin`, `build`, `height`, `hair`,
  `hair_color`, `eyes`, `nose`, `mouth`, `beard`, `glasses`. With the name.
- **`Looks.CLOTHES`, kept by each save:** `hat`, `top`, `color`, `pants`, `pants_color`.

The character also keeps a **first outfit**: a value for each `CLOTHES` field. It's what they wear the first time they
arrive in a save. After that the save keeps its own.

`color` is the shirt's colour and how players tell each other apart. It stays as today: the host gives someone new a
colour nobody here has (`_free_color`), and keeps `own_color` for when they're back.

Glasses are with the body because they're on the creator's Face page and part of how someone looks, not something you'd
change for work. Hair is body too. Both can move to clothes later if the Tab panel's clothes page wants them.

## How it looks

### The title screen

A fourth sign in the row: **New, Load, Co-op, Characters**. The sign opens the Characters screen. Its tooltip is "Make
and change your characters".

The word is **CHARACTERS** (the owner's pick, 19 December). In the big sign letters (11 wide, 3 apart) it needs about
145 of the picture's 427 small pixels, so:

- The Characters sign is wider than the others, as wide as its word needs. New, Load and Co-op stay as they are.
- The row of four fills the width along the bottom, centred.
- **Exit moves to the top right corner,** the same small sign. The "newer version" button is top left, so they don't
  meet.
- `SignLetters` gets an `R` (it has `ACDEHIKLNOPSTUWX1-`).
- Nothing overlaps at the smallest window, and the credit and version along the bottom edge still fit under the row
  (today's `_fit` hides the version when there isn't room).

### The Characters screen

The same stage as today's creator: your character beside the highway, big, on the left. Down the right, a panel:

```
Your characters
[face] Sam ♂        Playing as
[face] Mia ♀        Played 2 saves
[face] Big Dave ♂   New
[ + New character ]
[Play as] [✎ Change] [🗑] [Back]
```

- Each row is a small head picture (`LookShot`), the name, and the Male or Female icon from the creator. Never "they".
- Pointing at a row shows that character on the stage. Clicking selects it. **Play as** makes it the one you play and
  goes back to wherever you came from.
- The faint line under each name: "Playing as" for the current one, otherwise how many saves on this PC they've been in
  ("Played 2 saves", "Played 1 save"), or "New".
- **+ New character** opens the maker on a surprise look, with an empty name. It's hidden once there are 6.
- **Change** opens the maker for the selected character.
- **Delete** asks first: "Delete Mia? Mia stays in the saves she's played, but you can't play her there again." (he/she
  from the character's gender.) Deleting the one you play as makes the first left the one you play as. Deleting the last
  one is allowed: New and Co-op then open the maker first.
- **Back**, and Esc, go back to where you came from.

### Making or changing a character

Today's creator (`Creator`), with three changes:

- The **Clothes** tab is now **First outfit**. Its tooltip: "What you wear the first time you visit a save. Each save
  keeps its own after that."
- Along the bottom: **Done** and **Cancel**, instead of Start, Host and Join.
- Done with an empty name says "Choose a name first" and stays.

Done saves the character to the file. Body and name changes apply in every save the next time that character arrives
there. Cancel leaves it as it was.

### New, Co-op and Load

The full creator is gone from New and Co-op. In its place, above the way in:

```
[face] Playing as Sam ♂     [Change]
[🔥 Start] [Back]                       (New)
[🔥 Host] [Port ___] [Back]             (Co-op)
[Join code or IP address____] [Join]
```

Your character stands on the stage. **Change** opens the Characters screen and comes back here afterwards, with
anything typed into the address and port boxes still there.

With no characters yet, pressing New or Co-op opens the maker first (with Done and Back), and Done goes on to the New or
Co-op screen.

**Load** keeps its list of saves, with the same "Playing as" row above it instead of today's name box. Pointing at a
save shows this character as they'd be there: their body, with that save's clothes. A save they've never been in says
**New here** on its button, and shows them in their first outfit.

## How it works

### The characters file

`Characters` (new, `view/around/characters.gd`, a `RefCounted` with static functions like `Remembered`) keeps them in
one file, `characters`, in `Session.folder`, written with `Saves.write` so a crash never leaves half a file:

```
{"characters": [{"id": String, "token": String, "name": String, "look": {every Looks.CHOICES field}}, ...],
 "playing": id}
```

- `look` holds the body and the first outfit together: a whole look, as `Looks.clean()` makes it, without the name.
- `id` is random hex, only for telling characters apart in this file.
- `token` is the character's secret, made like `Saves.token()` (32 random bytes, hex). Every token in the file is
  checked with `Saves.is_token()` when read. A character with a bad token is dropped.
- At most 6 (`Characters.MOST`). Names go through `Looks.clean()`, and an empty name is never saved.
- Reading checks everything, as `Session._is_usable()` does for saves, and a file that can't be read is kept aside as
  `characters_unopened`, never written over silently.
- It's in `Session.folder`, not `user://`, because it holds tokens: a `--copy=2` has its own characters, as it has its
  own token today.

**From before (slot 1).** The first time this version reads the folder and there's no `characters` file:

- If `connection_test.cfg` has a name (`Remembered.read(folder).look.name != ""`), slot 1 is that name and look, with
  `token = Saves.token(folder)`, this PC's token. It's the one played as.
- Otherwise there are no characters yet.

Every old save and friend's game this PC has been in knows slot 1's token, so slot 1 is the same person there as
before, with nothing converted.

**`Remembered` stays** for the address, password and port. Once the `characters` file exists, it stops writing a look
or name, so what's left in `connection_test.cfg` is always slot 1 as it was before this version. *(Builder's call: if
it went on writing whoever is played as, a lost `characters` file would rebuild slot 1 from another character's name
and look, with slot 1's token, and rename slot 1 in every save.)*

**A damaged or missing file.** Every write keeps the one before as `characters.old`. If `characters` can't be read, it's
kept aside as `characters_unopened` and `characters.old` is tried. If that can't be read either, slot 1 is rebuilt from
`connection_test.cfg` and this PC's token, as for someone from before; any other characters are lost, and the
Characters screen says so once ("Some characters couldn't be read."). *(Builder's call.)*

### Steam Cloud

Auto-Cloud carries files under `Godot/app_userdata/Plan Ahead`, in five rows set on Steamworks on 17 December. The
`characters` file has to be in one of them, or a second PC gets the old token (slot 1) but none of the other
characters. **Owner check:** whether the existing rows already cover a file called `characters` in that folder, or a new
row is needed. The builder doesn't change Steamworks.

### Hosting and joining

Nothing new goes over the wire. `hello` still carries `{version, token, look}`. The token is now the token of the
character being played as, and `look` is their whole look (body, name and first outfit). `Session.host()` takes the
same `look` and uses the character's token instead of `Saves.token(folder)`.

- `Session` gets a `token` it uses wherever it uses `Saves.token(folder)` today (`host()`, the `hello` in
  `_hear_host`, `stored_look_in()`). `Around` sets it from the character being played as before hosting or joining.
  `Saves.token(folder)` itself stays: it's slot 1's token and the fallback for tests.

In `Session._let_in(peer, token, look)`, on the host, for the look that came:

- **Someone new here** (their token isn't in `_tokens`): as today. The whole look, so they arrive in their first outfit,
  and a free name and colour.
- **Someone back:**
  - Every `Looks.BODY` field comes from what they brought.
  - Every `Looks.CLOTHES` field comes from what the save kept. A field the save never had (an older save) comes from
    what they brought, as `Looks.fill_from` does today.
  - Colour: as today (`own_color`, `_free_color`).
  - Name: `wanted = Looks.unused_name(brought name, everyone else's names)`. If `wanted` isn't their name in this save,
    they're renamed to it before `arrive()` (see Renaming). So "Sam 2", whose character is called "Sam", stays "Sam 2"
    while someone else is "Sam" there, and becomes "Sam" once that's free.

The `welcome` then carries the new name as `player`, as it already carries a changed name today.

On the joiner's PC, `Around._on_joined` says:

- "You're Sam 2 here." when the name differs from the character's, as today.
- Nothing about looks. "You look how you did last time you were here." goes, since your body now always comes with you.

### Renaming

A rename is one change, `{"do": "renamed", "from": "Sam", "to": "Samuel"}`. `Homestead.apply()` handles it on every PC
with a static `People.rename(state, from, to)` (new, in `rules/`), so everyone's copy of `state` ends up the same.

`People.rename` moves every place in `state` that holds a player's name, as a key or a value, from `from` to `to`. The
list is in the next section. A player's name and a staff member's name can be the same, so it can't search and replace
by text: it goes field by field, and only where the field means a player.

On the host, `Homestead.rename_person(from, to)` makes the change, and also moves what only the host keeps (`today`,
`_spots`, helpers' own records), and `Session` moves `_tokens`, `_places` and `_peer_of`.

Renaming only ever happens when someone arrives, so the person being renamed is away (or being cut off for coming back
on a new connection). Nobody is renamed while they're walking about.

Everyone else in the game hears it: news on their PCs, "Sam is Samuel now.", from `Around._on_changed`. The view drops
anything it kept under the old name (see the list).

**Keeping it complete.** A test plays a game with three players doing everything that stores a name (plans, marks,
string lights, orders, crafting, hiring, phone contacts, carrying, prepping, sleeping in a bed, sitting), saves, renames
one of them to a name nothing else uses, and searches the whole saved state, the host's records and `today` for the old
name. Any left is a failure. New systems that store a player's name have to add themselves to `People.rename`, or this
test fails. The code map says so.

### Every place that holds a player's name

From a search of the code on 19 December 2026 (main at `ff55f26`). The builder checks it again against the code they
build on: anything added since goes in too.

**In `state`, keyed by a player's name:**

- `people` (keep the order of the keys: `Session` sends players as their index in `state.people.keys()`, so rebuild
  the dictionary in the same order rather than erase and add at the end), and `people[to].look.name`.
- `contacts`, `phone.swapped`, `phone.rang`, `heard`, `work` (players' string keys; workbenches are ints), `heading`,
  `carrying`, `prepping` (players and staff share these keys).
- `report.drew`, `report.built`, `report.praised`.

**In `state`, holding a player's name as a value:**

- `.by` on `plans`, `wanted`, `marks`, `roofs`, `builds`, `builds[].takes`, `strings`, `soil`, `orders` and `zones`.
- `builds[].tuned_by`, and `builds[].served_by` (players or staff).
- `.drew` and `.built` on `floors` and `walls`.
- `no_parking` values, `regulars[].heard_by` (lists), `phone.callers` values.
- `report.has_paid`, `report.passed_out` and `report.stored_for` (lists).

**In `today` (saved beside `state`, host only):** `been_here`, `has_paid` (lists), `drew`, `built`, `praised` (keys).

**Host only, not saved:** `Homestead._spots`, `_swung`, `_came_late`; `Rescue.calls[].name`; `Crowd._players` and the
walkers' `held_by` and `through` (`"player " + name`); `Traffic.shoppers[].chatting` and `Traffic.vehicles[].by`.

**In `Session` (host):** `_tokens` and `_places` (both saved: a save missing a player in either can't be opened), and
`_peer_of`.

**Not players:** `staff` keys and `report.staff_left` are staff names, and `applicant.name` a stranger's. They're never
renamed.

**On every PC's view:** `Folks` (`_people`, `_walks`, `_looks`, `_dressing`, `_sliding`, `_bedding`, `_met`), `Hiding`,
`LandSounds`, the overlay's `_sayings` and `Talk`. Simplest is for each to forget the old name on `renamed` and let the
next change draw them again. They're away when renamed, so most hold nothing for them.

**What goes wrong if one is missed** (why the sweep test matters): a player's crafting in `work` is dropped on the next
load; a save missing a player in `tokens` or `places` won't open; crops whose `soil.by` isn't in `today.been_here` stop
growing overnight.

**Players and staff with the same name.** Today a joining player's name is only checked against `people`, and staff
names avoid players'. So a player can arrive with a staff member's name, and `prepping` and `served_by` can't tell them
apart. From now on, a player's name avoids staff names too (`Looks.unused_name` is given `people` and `staff` keys,
on joining and on renaming). For an old save where they already clash, `People.rename` leaves `prepping` and
`served_by` alone if the old name is also a staff member's. Both are cleared on load anyway, and the player is away.

### Old saves

- A save from before this version needs nothing new. Its people already have whole looks.
- The first time slot 1 comes back to an old save, its body becomes slot 1's body, which is the look this PC last
  picked. Anyone who picked different looks in different saves sees them become one. Their clothes stay as each save
  kept them. That's what the owner asked for.
- A friend who hasn't updated can't join anyway: versions must match exactly.
- The save format stays 4. Nothing in a save changes shape: a rename only changes names, and a body only changes values.

### Loading a save as a different character

A save knows its people by token (`tokens`, `{name: token}`). A character whose token isn't there arrives as someone new: a free name, their
first outfit, a fresh hotbar and backpack, and a starting spot, exactly as a friend joining for the first time does
today. The character this PC played before is still in the save, away, with all their things, until that character
comes back.

The Load list shows **New here** for such a save, so this is never a surprise. A save with someone from this PC in it
but under another character is not otherwise marked.

### Playing alone with more than one character

`Around._start` opens a loaded save to friends if more than one person is in it. A save played by two of this PC's
characters would then lose its pause. From now on, only people whose token isn't one of this PC's characters count as
friends, there and in the Load list's "With …" tooltip, which lists everyone but marks nothing. *(Builder's call.)*

### Joining

Every way in reads the character being played as: typed address or code, Discord's Join, Steam's Join and invite. With
no characters yet, those open the Co-op screen, which opens the maker first, and say "Make your character, then press
Join." (today's `NAME_FIRST`, reworded).

## Tests

- `Looks.BODY` and `Looks.CLOTHES` together are exactly `Looks.CHOICES`, with no field in both.
- `Characters`: reading an empty folder; making slot 1 from an old `connection_test.cfg`, with this PC's token; no slot 1
  without a name; adding up to 6 and no more; deleting (including the one played as, and the last); a damaged file is
  kept aside and not written over; bad tokens and bad looks dropped; a `--copy=2` folder separate.
- `Session._let_in`: someone back keeps the save's clothes and colour and gets their new body; someone new gets their
  first outfit; renaming on arrival, with "Sam 2" staying "Sam 2" while "Sam" is taken; a character new to a save is a
  new person there and the old one stays away with their things.
- `People.rename`: every field in the list, plus the whole-game sweep above; renaming to a name a staff member has
  leaves the staff member alone; a joiner who arrives after a rename gets the renamed state; a second PC applying the
  change ends up with the same state as the host.
- The Characters screen and the creator fit the smallest window at every UI size, as `test_creator.gd` checks today.
- The title's four signs, Exit in its corner and the newer-version button don't overlap at the smallest window, and
  every letter on the signs can be written.
- In a game window: make two characters, play a save as each, rename one and load again, and see two copies on one PC
  (`--copy=2`) join with a renamed character while a third is in the game.

## Clashes with other work

- **The Esc menu overhaul** (another session) changes the title screen and Esc menu for Settings tabs and rebindable
  keys. This job touches `TitleScreen._init` and `_fit` for the fourth sign. Merge whichever lands second carefully.
- **The Tab panel redesign** is planned after the Esc menu work. This job leaves `CharacterPanel` alone.

## Left to the builder

- The look of the Characters screen's rows, within the mockup and the game's pixel style (`Chunky`, pixel text only).
- How `Around` keeps where to go back to from Characters.
- Exact wording of tooltips, except those given above.

## Calls made while writing this up

These weren't decided by the owner. Check them while reading:

- Glasses and hair go with the body, not the clothes.
- Up to 6 characters.
- The Characters screen's wording ("Playing as", "Played 2 saves", "New", the delete question, "New here" on Load).
- `connection_test.cfg` stops getting a look once the characters file exists, and the characters file keeps a backup
  (see The characters file).
- Only people from other PCs make a loaded save a game with friends.
- A player's name now avoids staff names too.
- Others in the game see "Sam is Samuel now." when someone arrives renamed.
- "You look how you did last time you were here." goes.
- The Steam Cloud rows are the owner's to check.
