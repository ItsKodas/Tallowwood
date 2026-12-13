# One Dusk: can we all connect?

This is a tiny test before the real game. One person hosts, everyone else joins them, and you walk colored boxes around together for ten minutes. It tells us whether all our PCs can reach each other.

You need a Windows PC and about 15 minutes. If you're joining, read the next part. If you're the host, skip to "If you're the host".

## If you're joining

The host will send you three things: this zip, the name and password of a private network, and later an address that looks like `26.12.34.56`.

1. **Unzip it.** Right-click the zip, choose **Extract All**, then **Extract**. A new folder opens.
2. **Get Radmin VPN.** It's free and makes our PCs act as if they were in the same house. Go to [www.radmin-vpn.com](https://www.radmin-vpn.com/), press **Free Download**, then open the file and follow the steps.
3. **Join our network.** In Radmin VPN, press **Join network**. Type the network name and password the host sent you, then press **Join**. The host's PC shows up in the list.
4. **Open "One Dusk connection test"** in the folder from step 1. Windows will probably warn you. The next part says why, and what to press.
5. **Join the host.** Type your name, pick a color, type the host's address and press **Join**.
6. **Walk around** with WASD or the arrow keys for ten minutes. If you lose the connection, press **Try again**. You'll get your old box back.
7. **Finish up.** Press **Leave**. Once the host says we're done testing, right-click our network's name in Radmin VPN and leave the network.

## Why Windows warns you

Windows shows a blue box saying "Windows protected your PC" for programs it hasn't seen before that aren't signed. A signature proves who made a program. Ours isn't signed, because signing costs money and this is a small test for five people.

If the zip came straight from the host, press **More info**, then **Run anyway**. If you're not sure where it came from, don't run it. Ask the host first.

If the message says **Smart App Control** blocked it, there's no button to let one program through. Don't switch Smart App Control off for this. Tell the host instead.

Please don't turn off your antivirus or firewall for this test. Nobody needs to.

## Is the network safe?

People on the same Radmin network can reach each other's PCs, a bit like being on the same home Wi-Fi. That's how the game connects. It also means anyone on the network could try to open folders you share.

- Use only the private network the host made for us. Don't join the public gaming networks in Radmin VPN for this.
- Don't pass the network name or password on to anyone else.
- Leave the network when we're done testing.

## If you're the host

1. **Get Radmin VPN**, the same way as in step 2 above.
2. **Make a private network.** Press **Create network**. Pick a name, and a long password you don't use anywhere else. Press **Create**.
3. **Send your four friends** the zip, the network name and the password, in a private message to each. If the zip is too big to attach, put it on Google Drive or OneDrive and share the link with only them.
4. **Unzip your own copy** somewhere it can stay, such as Documents. Open "One Dusk connection test", type your name, pick a color and press **Host**. Windows will probably warn you first, as "Why Windows warns you" explains.
5. **Say yes to the firewall question.** The first time, Windows asks whether to let this program use public and private networks. Allow both, because Windows may count the VPN as a public network. This lets in only this program. Your firewall stays on.
6. **Send everyone your address.** It's on the right, under "Radmin VPN". Press **Copy** and paste it to your friends.
7. **Stay together for ten minutes.** Everyone should see everyone move. On the right, under 100 ms is good, under 200 is okay, and more than that is poor.
8. **Keep the results.** Before you stop hosting, press **Copy results** and paste them somewhere safe.
9. **Finish up.** When we're done testing, tell everyone to leave the network and leave it yourself. Then open the firewall list (the steps are just below) and untick the program.

## If you missed the firewall question

If you closed the question or pressed Cancel, Windows remembers that as "no" and doesn't ask again. Nobody can join until you change it:

1. Open the Start menu, type `Windows Security` and open it.
2. Choose **Firewall & network protection**, then **Allow an app through firewall**.
3. Press **Change settings**. Windows may ask for an administrator's password.
4. Find "One Dusk connection test". It may be in small letters and end in ".exe". Tick the box beside it, and tick both **Private** and **Public**. If it isn't there, press **Allow another app**, find the program in the folder you unzipped, and add it first.
5. Press **OK**, then go back to the game and ask your friends to press **Try again**.

Windows remembers this for the folder the program is in. When there's a new version, put it in the same folder in place of the old one. For anyone who wants the detail, the game receives on UDP 24680.

## It didn't work

| What you see | What to do |
|---|---|
| "Can't reach" the host, for one person | Check that Radmin VPN is on, shows our network, and lists the host's PC. Ask the host to press **Copy** and send the address again. Then press **Try again**. |
| "Can't reach" the host, for everyone | The host follows "If you missed the firewall question". If the host has another antivirus with its own firewall, allow the program there too. Don't turn it off. |
| "Different versions" | Someone has an old zip. Everyone uses the newest one from the host. |
| The host sees no "Radmin VPN" address | Turn Radmin VPN on and wait a few seconds. The address shows up by itself. |
| Radmin VPN says "Service not started" | Press the round button in Radmin VPN. |
| "This PC can't host yet" | Another copy is still open. Close it and press **Host** again. |
| Your delay is poor | Use a network cable instead of Wi-Fi if you can, and pause downloads and streaming. |
| The program vanished, or your antivirus blocked it | Leave the antivirus on. Tell the host what it's called and what it said. |
| Smart App Control blocked it | Leave it on and tell the host. |
| Still stuck | Try the backup below. |

## The backup: Tailscale

If Radmin VPN won't work for someone, everyone can use Tailscale instead. It's free for up to six people, but each of you needs to sign in with an account, such as a Google or Microsoft one.

1. **Host:** go to [tailscale.com/download](https://tailscale.com/download), install Tailscale, and log in.
2. **Host:** open the [Users page](https://login.tailscale.com/admin/users), choose **Invite external users**, then **Copy invite link**. Make one link for each friend and send it to only them.
3. **Friends:** open your link, sign in, then install Tailscale and log in on your PC.
4. **Host:** press **Host** in the game as before. Your address is now under "Tailscale" and starts with 100.
5. **Friends:** type that address and press **Join**.

The same care applies: people on the network can reach each other's PCs, so invite only us. When we're done testing, the host removes everyone on the Users page.
