# The download is a proper game folder

The owner, 23 December 2026: "I think we should consider expanding the games executable, right now its all in the one exe, having
assets and files visible in the downloaded game would be a better look". Shown three ways, they picked: "yes, build the open music
and sounds folders".

## What people get

```
Tallowwood.exe        104 MB   Godot itself, the same in every version until Godot or the icon changes
Tallowwood.pck          3 MB   the game: code, shaders, icon
music\                 47 MB   21 songs
sounds\                 4 MB   281 sounds
GODOT-LICENSE.txt
libgodotsteam.windows.template_release.x86_64.dll
steam_api64.dll
```

The zip is still `Tallowwood-<version>-windows.zip`, with `Tallowwood.exe` at the top of it. Saves stay where they were.

## Approaches

1. **An exe and one pack.** Hardly any work, but it's two big files, not a folder of things to look at.
2. **An exe and packs by kind in a data folder.** Tidy, and nobody can open them.
3. **Open music and sounds folders (picked).** The art's drawn by code, so songs and sounds are all there is to show. Anyone can
   play them, and a Steam update shouldn't need to fetch them again.

Leaving it as one exe was put to the owner too. It's the simplest to send to a friend and can't lose a file.

## How it works

- `AudioFiles` opens the `.ogg` files from beside the exe, or from the project while it's being made. It's the same way in both, so the
  tests cover what's played.
- One that's missing or broken is silent, and the title screen says so and what to do. Godot itself says so if `Tallowwood.pck` is
  missing.
- Swapping a song changes it for that PC alone. Nothing about the game's rules is in those folders, so it can't put players out of step.
- `game/tools/build.ps1` makes the folder, checks every file's there and nothing else is, and zips it. `steam/upload.ps1` uses the same
  folder and the same check.

## Worth saying in the next release's notes

Unzip the whole thing into a new folder first. Opening `Tallowwood.exe` from inside the zip used to work, and doesn't now.

## Not in this

Loose code or art, mod support, an installer, or signing the exe.
