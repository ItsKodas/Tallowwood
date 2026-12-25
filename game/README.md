# Tallowwood

A co-op Australian truck-stop game. You and your friends start with an axe, a pickaxe and a scythe on wild land beside an old
Queensland highway. Clear it, farm it, build on it, and sell whatever you like to whoever pulls in. Up to ten can play together,
and it works on your own too.

It's an early version. Tallowwood is a gum tree that grows around the Glass House Mountains.

## Playing

1. Download the zip from [Releases](https://github.com/ItsKodas/Tallowwood/releases) and unzip all of it into a folder.
2. Open `Tallowwood.exe` in there. It needs the files beside it, so keep them together. It's for Windows. Windows may warn
   you because the game isn't signed. If you're happy to go on, press More info, then Run anyway.

**With friends:** one of you presses Co-op, then Host. Press Esc, then Invite friends, and send the join code. Everyone else
presses Co-op, pastes the code and presses Join. You all need the same version. If Windows asks about the firewall, the host
needs to allow it.

Your router opens by itself if it has UPnP turned on. If not, the Invite friends page says which port to forward.

**Your internet address:** a join code has the host's public IP address inside it, so only send it to people you trust. If the
router doesn't know that address, the game asks `api.ipify.org` for it.

## Versions

What's changed is in [CHANGELOG.md](CHANGELOG.md).

## Opening the project

It's made with [Godot](https://godotengine.org) 4.8. Open `project.godot` in it.

## Country

The Glass House Mountains are on the Country of the Jinibara and Kabi Kabi peoples.

## Rights

All rights reserved for now, apart from the two files under `view/radio/` that carry a Mozilla Public License 2.0 notice
(`aac.gd` and `aac_tables.gd`), which stay under that license. You're welcome to play it and read the code, but please ask
before using any of the rest. Godot has its own license, in `GODOT-LICENSE.txt` with each release.

## Credits

The radio's AAC decoder is ported to GDScript from the AAC decoder in [Symphonia](https://github.com/pdeljanov/Symphonia),
by The Project Symphonia Developers, with code first written for the NihAV project by Kostya Shishkov. It is under the Mozilla
Public License 2.0, at https://mozilla.org/MPL/2.0/. Its source is in this repo, in `view/radio/`.

The radio plays Triple J, Double J, Triple J Unearthed, ABC Classic, ABC Classic 2, ABC Jazz and ABC Country, SBS Chill and
SBS PopAsia, and 104.9 Sunshine FM, over the internet. Those streams belong to the stations, not to Tallowwood.
