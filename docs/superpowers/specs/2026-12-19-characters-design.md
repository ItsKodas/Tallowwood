# Characters on the title screen

Status: draft for the owner's approval, 19 December 2026. Reviewed by four fresh reviewers (multiplayer, old saves,
other games and scope, broken against the code); their fixes are in, and a fifth reviewer checked the fixes.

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

The word is **CHARACTERS**, in the row (the owner's pick, 19 December, from a drawing to scale at the smallest window).
The title picture is 427 small pixels wide at 1280×720 but only about 366 at the smallest window (`TitleView.COLUMNS`),
and the top right corner has the music button. So:

- **New, Load and Co-op get slimmer:** about 75 wide instead of 83 (CO-OP's letters need 67), with the same big letters.
- **CHARACTERS uses the small sign letters** (`SignButton.SMALL`'s 7×7, the size Exit uses) on a board as tall as the
  others, about 96 wide.
- The row of four is centred along the bottom, with about 5 between signs.
- **Exit moves to the top left corner,** the same small sign, opposite the music button. The "newer version" button,
  which is top left today, goes just under Exit.
- `SignLetters` gets an `R` in both sizes (it has `ACDEHIKLNOPSTUWX1-`).
- At the smallest window and every window up to 4K, nothing overlaps: the four signs, Exit, the newer-version button,
  the music button and its drop-down, and the credit and version along the bottom edge (today's `_fit` already hides the
  version when there isn't room). The builder may adjust the widths and gaps above to make that true.

### The Characters screen

The same stage as today's creator: your character beside the highway, big, on the left. Down the right, a panel:

```
Your characters
[face] Sam ♂        Playing as
[face] Mia ♀
[face] Big Dave ♂
[ + New character ]
[Play as] [✎ Change] [🗑] [Back]
```

- Each row is a small head picture (`LookShot`), the name, and the Male or Female icon from the creator. Never "they".
- Pointing at a row shows that character on the stage. Clicking selects it. **Play as** makes it the one you play and
  goes back to wherever you came from.
- A faint "Playing as" under the current one. *(The reviewers suggested cutting a "Played 2 saves" line: it means
  reading every save for every character, for little gain.)*
- **+ New character** opens the maker on a surprise look, with an empty name, as a new character (`is_new` true, so
  picking Male or Female still changes the starting hair until hair is picked). It's hidden once there are 6.
- **Change** opens the maker for the selected character.
- **Delete** asks first: "Delete Mia? Mia stays in the saves she's played, but you can't play her there again." (he/she
  from the character's gender.) Deleting the one you play as makes the first left the one you play as. Deleting the last
  one is allowed: New and Co-op then open the maker first.
- **Back**, and Esc, go back to where you came from.

The Characters screen is its own screen in `Around` (a new `showing` value, `"characters"`), with the stage up, like
`"opening"`. The maker is shown inside it. Esc in the maker is Cancel; Esc in the list is Back. A Join from Discord or
Steam that arrives while you're on the Characters screen waits until you leave it (Play as or Back), then acts. The
exception is the maker opened for a waiting join (see Joining): its Done is Join, and its Cancel drops the waiting join
and goes to the title.

If you leave the Characters screen with no characters left (you deleted the last one), Back goes to the title, not to
the screen you came from.

### Making or changing a character

Today's creator (`Creator`), with three changes:

- The **Clothes** tab's word becomes **Outfit** (it shows the page's name as words, and the tabs only just fit), and
  the top of that page has a faint line: "What you wear the first time you visit a save. Each save keeps its own
  after that."
- Along the bottom: **Done** and **Cancel**, instead of Start, Host and Join. When a join is waiting for a character
  (someone new, from a Discord or Steam Join), Done reads **Join** and goes straight in.
- Done with an empty name (checked with `Looks.tidy`, since `Looks.clean("")` gives "Mate") says "Choose a name first"
  and stays.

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
exactly what was typed into the address and port boxes still there. `Around` keeps the raw text in memory for this
(today's `_keep_typed` drops a half-typed address and a bad port on purpose, and still does when going back to the
title).

With no characters yet, pressing New, Load or Co-op opens the maker first (with Done and Cancel), Done goes on to that
screen, and Cancel goes back to the title.

**Load** keeps its list of saves, with the same "Playing as" row above it instead of today's name box. Pointing at a
save shows this character as they'd be there, with the name they'll have there: their body, with that save's clothes.
On a save this character has never been in, the button's line starts **New here**, it shows them in their first
outfit, and if another of this PC's characters is in it, it says so: "New here. Sam's in this one."

## How it works

### The characters file

`Characters` (new, `view/around/characters.gd`, a `RefCounted` with static functions like `Remembered`) keeps them in
one file, `characters`, in `Session.folder`, written with `Saves.write` so a crash never leaves half a file:

```
{"format": 1,
 "characters": [{"id": String, "token": String, "name": String, "look": {Looks fields}}, ...],
 "playing": id,
 "retired": [tokens of deleted characters]}
```

- `look` holds the body and the first outfit together, without the name. It's kept **as it was stored**, and cleaned
  with `Looks.clean()` only when it's used, as saves do with `stored_look_in`. A character is never dropped because its
  look has a choice this build doesn't know: an older build (the owner switches between dev and Steam builds, and both
  use the same folder) would otherwise drop it and lose its token for good. Unknown fields in the file are kept.
- `id` is random hex, only for telling characters apart in this file.
- `token` is the character's secret: 16 random bytes as hex (`Saves.TOKEN_BYTES`), made by the same code as
  `Saves.token()` (pull that into a `Saves.new_token()`). A character whose token fails `Saves.is_token()` is the only
  thing ever dropped on reading.
- At most 6 can be made (`Characters.MOST`), but a longer list is never cut on reading.
- `retired` keeps the tokens of deleted characters, so their places in saves still count as this PC's (see Playing
  alone with more than one character), and so slot 1's token is never handed out again.
- `format` is 1. A build that finds a higher format reads it, but never writes it. Its Characters screen can't make,
  change or delete, and says "These characters were made by a newer version." Play as still works, kept only in memory
  until the game closes. This is also where anything kept per
  character across saves would go one day.
- Written with `Saves.write`, so a crash never leaves half a file. Every write first keeps the file before as
  `characters.old`.
- It's in `Session.folder`, not `user://`, because it holds tokens: a `--copy=2` has its own characters, as it has its
  own token today.

**Missing or damaged.** First `Saves.keep_only_copy(path)`, which swaps in a whole `characters.new` left by a crash in
the middle of a write. Then "missing" is `not FileAccess.file_exists()`, never `Saves.read() == {}`, because a damaged
file also reads as `{}`.

- **Damaged:** kept aside as `characters_unopened` (a second damaged one as `characters_unopened_2`, and so on, never
  written over), and `characters.old` is read instead and written straight back as `characters`. If that's
  damaged too, it's as if the file were missing, and the Characters screen says once "Some characters couldn't be
  read."
- **Missing** (the first time this version runs, or both damaged): see below.

**This PC's token goes to the first character.** This PC's `token` file is how every old save and friend's game knows
whoever played on this PC before. When there's no characters file, and the token isn't in `retired`:

1. If `connection_test.cfg` has a name, the first character is that name and look, with `token = Saves.token(folder)`.
2. Otherwise, if a save in this folder has that token, the first character is the name and look it kept for them (the
   newest such save). This covers someone who only ever used Load, whose cfg has no name.
3. Otherwise there are no characters yet.

At any time, a newly made character gets `Saves.token(folder)` if no character and nothing in `retired` holds it, and
a fresh token otherwise.

Slot 1 is then the same person as before in every old save and friend's game, with nothing converted.

**`Remembered` keeps** the address, password and port, and stops changing the look and name. `Remembered.save` today
writes a fresh file, so it changes to load the file that's there and set only `address`, `password` and `port`. The
three places that call it (`Around._keep_typed`, `_ask_password` and `_remember`) stop passing a look. What's left in
`connection_test.cfg` is always the look and name from before this version: an older build (0.5.0) still finds you, and
the rebuild above never takes another character's name for slot 1's token.

### Steam Cloud

Auto-Cloud carries files under `Godot/app_userdata/Plan Ahead`, in five rows set on Steamworks on 17 December. The
`characters` file has to be in one of them, or a second PC gets the old token (slot 1) but none of the other
characters, which can't then come back. **Owner check:** whether the existing rows already cover a file called
`characters` (and `characters.old`) in that folder, or a new row is needed. The builder doesn't change Steamworks. Steam
keeps one side if two PCs change the file while offline.

### Hosting and joining

`hello` still carries `{version, token, look}`. The token is now the character's, and `look` is their whole look
(name, body and first outfit), always: never a look read back from a save (today `Around._host` sends
`Opening.look_in(save)`, which would keep the old name and body; `look_in` is now only for the stage and the save
list).

- `Session.host()`, `join()` and `join_steam()` take the character's token as a parameter, beside the look, and keep it
  for the `hello` (sent in `_on_opened`) and for `_tokens[me]`. Nothing reads a token that was set some time before.
- `Session.my_token` is the character being played as, for `stored_look_in()` and `look_in()` on the Load list. It's
  set from `Characters` when the game starts, and again on Play as, delete and Done.
- `Saves.token(folder)` stays: slot 1's token, and what tests use when they don't say.
- Every place that reads `Remembered.read(...).look` to join or host reads the character being played as instead
  (`Around._make` for "opening", `_join_from_steam`, `_join_from_discord`).
- The `welcome` gets `is_new` (true when the host made a new person for them). Versions must match exactly, so this
  costs nothing. The joiner's PC uses it for the news below.

In `Session._let_in(peer, token, look)`, on the host, for the look that came:

- **Someone new here** (their token isn't in `_tokens`): as today. The whole look, so they arrive in their first outfit,
  and a free name and colour.
- **Someone back:**
  - Every `Looks.BODY` field comes from what they brought.
  - Every `Looks.CLOTHES` field comes from what the save kept. A field the save never had (an older save) comes from
    what they brought, as `Looks.fill_from` does today.
  - Colour: as today (`own_color`, `_free_color`).
  - Name: if the brought name is exactly their name here, nothing changes (so an old save where a player shares a
    name with staff isn't disturbed). Otherwise `wanted = Looks.unused_name(brought name, everyone else's names, staff
    names and a waiting applicant's name)`, and if `wanted` isn't their name here, they're renamed to it before
    `arrive()` (see Renaming). So "Sam 2", whose character is called "Sam", stays "Sam 2" while someone else is "Sam"
    there, and becomes "Sam" once that's free.
- **Someone back on a new connection** while their old one is still there: `_let_in` cuts the old connection as today,
  and now also calls `world.go_away(player)` before anything else, so they're properly away (nothing carried, no bed,
  seat or heading) before they're renamed. Today the cut connection's `_on_closed` can't find them, and they'd stay
  `here`.

The `welcome` then carries the new name as `player`, as it already carries a changed name today.

On the joiner's PC, `Around._on_joined` says:

- "You're Sam 2 here." when the name differs from the character's, as today.
- "First time here as Mia." when `is_new` is true and this PC has more than one character, so playing as the wrong one
  is never silent. *(The reviewers suggested a "Join as" choice before every join instead; that's a step more at the
  start of every night, so it's not in this design. See the reviewers' notes.)*
- Nothing about looks. "You look how you did last time you were here." goes, since your body now always comes with you.

### Renaming

A rename is one change, `{"do": "renamed", "from": "Sam", "to": "Samuel"}`. `Homestead.apply()` handles it on every PC
with a static `People.rename(state, from, to)` (new, in `rules/`), so everyone's copy of `state` ends up the same.

**It must be safe to apply twice.** The arriving player's `welcome` already holds the renamed `state`, and the waiting
changes, the rename among them, then go to them as well (`_hear_knock` says "having them twice does no harm", which is
true of every change so far). Worse, two arrivals can be let in during one step: Sam is renamed Samuel, and a friend
whose character is "Sam" takes the freed name, so the friend's welcome holds both. So `People.rename` does nothing unless
`from` is in `people` and `to` isn't.

**A welcomed PC never gets changes older than its welcome.** The guard above isn't enough on its own: on a reconnect,
`go_away` queues a `person` change for "Sam" before the rename, and `apply` for `person` adds the key if it's missing.
Replayed after the welcome, it would put a ghost "Sam" back on the renamed player's PC, at the end of `people`, and
everyone's positions (sent by index) would be off by one there. So `_hear_knock`, after `_let_in` and before sending the
welcome, sends every waiting change to everyone but the new peer (and emits `changed` on the host for them), as
`_tell_changes` does. The welcome's `state` already has them. Test: a reconnect with a rename leaves the renamed
player's `state` the same as the host's.

`People.rename` moves every place in `state` that holds a player's name, as a key or a value, from `from` to `to`. The
list is in the next section. A player's name and a staff member's name can be the same, so it can't search and replace
by text: it goes field by field, and only where the field means a player.

On the host, `Homestead.rename_person(from, to)` makes the change, and also moves what only the host keeps (`today`,
`_spots`, helpers' own records), and `Session` moves `_tokens`, `_places` and `_peer_of`.

Renaming only ever happens when someone arrives, after `go_away` (see Someone back on a new connection), so the person
being renamed is always away. Nobody is renamed while they're walking about.

Everyone else in the game hears it: news on their PCs, "Sam is Samuel now.", from `Around._on_changed`, except on the
renamed player's own PC (`change.to == Session.me`). The view drops anything it kept under the old name (see the
list).

**Keeping it complete.** A test plays a game with three players doing everything that stores a name (plans, marks,
string lights, orders, crafting, hiring, phone contacts, carrying, prepping, sleeping in a bed, sitting), saves, renames
one of them to a name nothing else uses, and searches the whole saved state, the host's records and `today` for the old
name. It matches whole keys and whole string values, never parts of text ("Sam" is inside "Samuel"), and the old name
belongs to no staff member, applicant or stranger in that game. Any left is a failure. New systems that store a player's name have to add themselves to `People.rename`, or this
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

- `.by` on `plans`, `wanted`, `marks`, `roofs`, `builds`, `builds[].takes`, `strings`, `soil`, `orders` and `zones`,
  and on every job in `work[].jobs` (a workbench's jobs know who asked, and the tools made go to them).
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
renamed. A player's new name avoids them all.

**On every PC's view:** `Folks` (`_people`, `_walks`, `_looks`, `_dressing`, `_sliding`, `_bedding`, `_met`), `Hiding`,
`LandSounds`, the overlay's `_sayings` and `Talk`. Simplest is for each to forget the old name on `renamed` and let the
next change draw them again. They're away when renamed, so most hold nothing for them.

**What goes wrong if one is missed** (why the sweep test matters): a player's crafting in `work` is dropped on the next
load; a save missing a player in `tokens` or `places` won't open; crops whose `soil.by` isn't in `today.been_here` stop
growing overnight.

**Players and staff with the same name.** Today a joining player's name is only checked against `people`, and staff
names avoid players'. So a player can arrive with a staff member's name, and `prepping` and `served_by` can't tell them
apart. From now on, a new player's name, and a new name on renaming, avoids staff names and a waiting applicant's name
too. A player who's back under the same name keeps it, even if it clashes. For an old save where they already clash, `People.rename` leaves `prepping` and
`served_by` alone if the old name is also a staff member's. Both are cleared on load anyway, and the player is away.

### Old saves

- A save from before this version needs nothing new. Its people already have whole looks.
- The first time slot 1 comes back to an old save, its body becomes slot 1's body, which is the look this PC last
  picked. Anyone who picked different looks in different saves sees them become one. Their clothes stay as each save
  kept them. That's what the owner asked for.
- The same goes for names: anyone whose name in a save differs from slot 1's name (say they typed "Sammy" one night) is
  renamed there on their first return, and their friends see "Sammy is Sam now." The Load list shows the name you'll
  have, and the release notes say so. "Sam 2"-style names from a clash stay as long as the clash does.
- A friend who hasn't updated can't join anyway: versions must match exactly.
- The save format stays 4. Nothing in a save changes shape: a rename only changes names, and a body only changes values.

### Loading a save as a different character

A save knows its people by token (`tokens`, `{name: token}`). A character whose token isn't there arrives as someone new: a free name, their
first outfit, a fresh hotbar and backpack, and a starting spot, exactly as a friend joining for the first time does
today. The character this PC played before is still in the save, away, with all their things, until that character
comes back.

The Load list shows **New here** for such a save, and names any other of this PC's characters who's in it, so this is
never a surprise.

Each character who's been in a save stays there, away, and keeps a claim on their shirt colour (`own_color`) as anyone
does today. With 8 colours and up to 10 players, a few stray characters in a friend's save mean newcomers share colours
sooner. That's today's rule for anyone who visits once; this design doesn't change it.

### Playing alone with more than one character

Two places decide that a loaded save is a game with friends because more than one person is in it: `Around._start`
(open it to friends) and `Around._on_joined` (if it isn't open, warn and keep trying `open_up()`). A save played by two
of this PC's characters would then open to the internet and lose its pause. From now on both use one `Session` helper
that counts only people whose token isn't one of this PC's characters, live or `retired`. `Around` passes this PC's
tokens in; `Session` never reads the view's `Characters`. *(Builder's call.)*

Each new character in a solo save also gets the starting tools and an empty backpack. Six characters in one save is six
sets. Tools can't be sold, so that's left alone; anything later that counts people should count PCs.

### Joining

Every way in reads the character being played as: typed address or code, Discord's Join, Steam's Join and invite.

With no characters yet, a Discord or Steam Join opens the maker, says "Make your character, then press Join." (today's
`NAME_FIRST`, reworded), and Done reads **Join** and goes straight in. `Around` holds the waiting address or Steam way
itself, not on the Co-op screen, and doesn't go through `open_way` (which clears `_steam_way`). Today
`_join_from_discord` calls `(screen as Opening).set_address()` right after `open_way`, which would fail if the maker is
showing.

When the host's Steam check refuses someone who isn't the host's Steam friend (`NOT_FRIEND`) and this PC has more than
one character, the advice adds: "You might be known there as another of your characters."

## Tests

- `Looks.BODY` and `Looks.CLOTHES` together are exactly `Looks.CHOICES`, with no field in both.
- `Characters`: reading an empty folder; making slot 1 from an old `connection_test.cfg`, with this PC's token; slot 1
  from a save when the cfg has no name; the first character made taking this PC's token; adding up to 6 and no more;
  deleting (the one played as, and the last) and `retired`; a damaged file kept aside and not written over, and
  `characters.old` used; a crash leaving only `characters.new` loses nothing; a look with an unknown choice kept as it was; a newer `format` read but not written; bad
  tokens dropped; `Remembered.save` keeping the look that's there; a `--copy=2` folder separate.
- `Session._let_in`: someone back keeps the save's clothes and colour and gets their new body; someone new gets their
  first outfit; renaming on arrival, with "Sam 2" staying "Sam 2" while "Sam" is taken; someone back under the same
  name that clashes with staff keeps it; a character new to a save is a new person there and the old one stays away
  with their things; someone back on a new connection is sent away before being renamed; `is_new` in the welcome.
- The "with friends" helper: a save with two of this PC's characters, live or retired, hosts closed and stays closed.
- `People.rename`: every field in the list, plus the whole-game sweep above; applied twice does nothing the second
  time; two arrivals in one step (Sam renamed Samuel, then a friend arriving as "Sam") leave every PC the same; a
  joiner who arrives after a rename gets the renamed state; a second PC applying the change ends up with the same state
  as the host; the key order of `people` is kept.
- The flows in `Around`: Change from Co-op and back with typed text kept; a Discord and a Steam Join with no
  characters; a Join that arrives on the Characters screen; New, Load and Co-op with no characters.
- Tests that change because the old behaviour was the point: in `test_session.gd`,
  `test_whoever_comes_back_looks_the_same` and `test_later_rejoins_keep_the_world_look`; `test_steam_join.gd` and
  `test_discord_join.gd` (they use the Opening's name box); `test_creator.gd` (the constructor);
  `test_title.gd` (the new sign word). `tools/trailer/stage.gd`'s `clean_up` also removes the characters files.
- The Characters screen and the creator fit the smallest window at every UI size, as `test_creator.gd` checks today.
- The title's four signs, Exit in its corner, the newer-version button and the music button don't overlap at the
  smallest window or the biggest, and every letter on the signs can be written in its size.
- In a game window: make two characters, play a save as each, rename one and load again, and see two copies on one PC
  (`--copy=2`) join with a renamed character while a third is in the game.

## Build order

The reviewers pointed out that renaming everywhere is most of the risk. Build it as its own step, last, so everything
else can be tested first:

1. `Looks.BODY` and `CLOTHES`, the characters file and its migration, `Session` taking a token, and the body coming
   with you (`_let_in`). Old saves and joining keep working, with names as today.
2. The title sign, the Characters screen, the maker's changes, "Playing as" on New, Co-op and Load, and the join flows.
3. Renaming everywhere: `People.rename`, the host's side, the view, the news, and the sweep test.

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
- The Characters screen's wording ("Playing as", the delete question, "New here" on Load, "First time here as Mia.").
- The Clothes tab's word becomes Outfit, with a line explaining it.
- `connection_test.cfg` stops getting a look, the characters file keeps a backup and a format number, and this PC's
  token goes to the first character, from the cfg or a save (see The characters file).
- Only people from other PCs, counting deleted characters as this PC's, make a loaded save a game with friends.
- A new name avoids staff and applicant names too; someone back under the same name keeps it.
- Done reads Join when a Discord or Steam Join is waiting for a character.
- No "Join as" choice before joining (see Joining).
- Others in the game see "Sam is Samuel now." when someone arrives renamed.
- "You look how you did last time you were here." goes.
- The Steam Cloud rows are the owner's to check.
