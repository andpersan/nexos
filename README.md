# Nexos

A light Linux system with a Mac-style desktop. It runs Linux apps, Android apps and many Windows apps.

![Nexos starting up](docs/preview.gif)

## Get it

**In VirtualBox (Windows):** download [Run-Nexos-in-VirtualBox.cmd](https://github.com/andpersan/nexos/releases/latest/download/Run-Nexos-in-VirtualBox.cmd) and double-click it. It downloads Nexos, sets up the virtual machine and starts it.

**On a real PC:** download [Nexos.iso](https://github.com/andpersan/nexos/releases/latest/download/Nexos.iso) and put it on a USB stick with [Rufus](https://rufus.ie). You can try it without changing anything on the PC. Back up your files before you install it, because "Erase disk" really does erase everything.

More help is in [README.txt](release/README.txt).

## Make it yours

Pick a look in **Settings > Appearance** to change the whole desktop at once, or change each part yourself: dock, menu bar, windows, colors, wallpapers, widgets and screen corners. **Ctrl + Shift + Esc** opens the Task Manager, **Super + Shift + 5** takes pictures and films the screen, **Super + V** shows everything you copied, and **Super + .** opens the emoji, letters and signs.
## Every letter there is
Nexos shows every character of [Unicode 18](https://www.unicode.org/versions/Unicode18.0.0/): the writing of every language, old scripts like hieroglyphs and cuneiform, math, music and symbols. **Characters** finds any of them by name ("euro"), by meaning ("water" finds 水) or by number ("U+20AC"), and **Super + .** types one right where you are. About 6 in 100 have no free drawing yet, nearly all of them ancient Chinese seal script that was only added in 2026. They show as a small box with their number. For accents on a normal keyboard, pick a key under **Settings > Keyboard > Key for accents**: press it, then ' and e, and you get é.

## Everyday things
- **Printing:** printers on your network or on a cable show up by themselves. Right-click a file in Files and pick **Print**, or press **Ctrl + P**. Older printers that need a driver are found with **Settings > Printers > Find it**.
- **Copy Text:** **Super + Shift + 6** copies the text in any part of the screen. It happens on the computer itself. English is included, and 44 more languages can be downloaded.
- **Block ads:** a switch in **Settings > Network** blocks ads and trackers in every app, and adult, gambling or social sites if you like.
- **Storage** shows what takes up space and finds big files, doubles and pictures that look alike. Nothing is deleted before you pick it.
- **Animations:** windows can open and close in 20 more ways, like flames, an old TV or dust in the wind.

## Games
**Games** shows everything you can play in one place: Steam, Epic, GOG, Roblox, Minecraft, Android and the Store. A Windows game that isn't on Steam works, too: double-click its .exe file and press **It's a game**. While a game is in front, **Game Mode** gives it full speed and keeps notifications away. **Super + G** switches it by hand, and Settings > Games can show the frames per second.
## Make and share apps
**App Maker** builds games and small apps from pictures, rules like "when the fox touches the key, open the door", and code if you want it. Put what you made into your apps, or press **Finish > Send it to the Store**.
Anybody can put their own app, game or look into the Store: open **Store > Send yours in**. Linux programs, Windows programs, Android apps, web pages and App Maker projects all work. Each one is checked, a person says yes, and then every Nexos computer can get it. They run in a box of their own, away from your files.
## More people
**Settings > Users** adds people with their own files and look, and a guest whose things are deleted when they log out. **Settings > Screen Time** shows how long you used which app, and sets a time limit and a bedtime for children.
## Nesu and your phone

**Nesu** is the assistant. Click its icon in the menu bar, press **Super + N**, or turn on **Settings > Nesu > "Hey Nesu"** and just say it. It opens apps, changes settings, sets timers and reminders, answers questions, and calls and texts for you. Speech is understood on the computer itself; only questions for the web, the weather and the Store go out, as text.

**Settings > Phone** links your phone, so you can call and text with your own number. Android links over Wi-Fi with the free app [KDE Connect](https://kdeconnect.kde.org); iPhone and Android can link over Bluetooth.

In VirtualBox, Nesu needs **Devices > Audio > Audio Input**, and a phone needs **Devices > Network > Network Settings > Attached to: Bridged Adapter**.

## Moving in, and keeping your files safe

**Nexos Transfer** moves your files from one computer to another on a USB stick or a hard drive. On a Windows PC, run [Nexos.Transfer.exe](https://github.com/andpersan/nexos/releases/latest/download/Nexos.Transfer.exe): it packs your files for Nexos, and it can also open a drive that was packed on Nexos and get back just the files you tick. Nexos asks about it when you set it up, and it's in the launcher later.

**Backups** saves every version of your files to another drive (with [restic](https://restic.net)). **Nearby** sends files to phones and computers on the same network, together with the free app [LocalSend](https://localsend.org). **Phone Screen** shows an iPhone or iPad (with [UxPlay](https://github.com/FDH2/UxPlay)) or an Android phone in a window (with [scrcpy](https://github.com/Genymobile/scrcpy)). **Passwords** keeps your passwords in one encrypted file on this computer. There's no way in without the main password, so don't forget it.

## Updates

Nexos looks for new versions here and tells you when there's one. Install it in **Settings > Updates**. Every update is signed, and Nexos refuses anything that isn't.

Before each update, Nexos keeps a copy of the system. If something doesn't work afterwards, go back in **Settings > Updates**, or pick **Go back** in the menu when the computer starts. Your own files aren't touched.

## Running the Store (for the owner of this repository)
Apps and looks arrive as **Issues**. A check looks at the file first and writes what it found under the issue.
1. Open an issue with the label **ready**. Under its text it says how to try the app in Nexos first (**Store > Send yours in > Try number ...**).
2. If you like it, add the label **approved** on the right side. It's in the Store a minute later, and the issue closes by itself.
3. To take something out again, add the label **removed**.

Only people who can write to this repository can say yes. Reviews arrive as issues, too, and are added by themselves; the label **removed** takes one out. The catalog is in the branch `store`.
## Making a new version

1. Change what you like (the list below says where things are).
2. Raise the number in `VERSION`, and write what's new in `NOTES.md`.
3. Open **Actions > Release Nexos** and press **Run workflow**.

GitHub then builds the disc, puts it under Releases, and sends the update to every computer running Nexos. The signing key is kept in the repository secret `NEXOS_SIGNING_KEY`.

| Folder | What's in it |
| --- | --- |
| `shell/` | Menu bar, dock, launcher, search, settings, store, Nesu and Phone (C++ and QML). What Nesu understands is in `shell/qml/shell/nesu.js` |
| `wayfire-plugins/` | Window title bars and the open, close and minimize animations (C++) |
| `assets/` | Programs that draw the icons, wallpapers and boot animation, and make the sounds |
| `fonts/` | The fonts for everything Debian's own fonts can't show, with where they're from |
| `extras/` | Which programs of other projects are built as downloads, and from which source |
| `overlay/` | Files that go into the system as they are, sent with every update |
| `sys/` | Settings that only go onto a new disc |
| `store/` | The program that checks what people send in for the Store |
| `windows/` | Nexos Transfer for Windows (C#) |
| `packages/` | Which Debian packages are included |
| `scripts/` | The build |

To build it yourself you need Debian 13 or Ubuntu 24.04 and about 15 GB of free space:

```
sudo apt install mmdebstrap debian-archive-keyring squashfs-tools xorriso mtools dosfstools
sudo scripts/make-dev.sh     # once
sudo scripts/build-iso.sh    # makes out/Nexos.iso
sudo scripts/make-extras.sh  # the downloads that aren't on the disc
```

## What it's made of

Nexos's own code, icons, wallpapers and sounds were made for this project. It's built on Debian 13 and includes Wayfire, Firefox ESR, Waydroid, Thunar and many other open-source programs under their own licences. The window effects in `wayfire-plugins/` build on Wayfire, which uses the MIT licence.

These projects are behind the newest parts. Thank you!

| Project | What Nexos uses it for | Licence |
| --- | --- | --- |
| [Burn My Windows](https://github.com/Schneegans/Burn-My-Windows) | The effects when windows open and close. The files are in `overlay/usr/share/nexos/effects/`, with small changes for Wayfire | GPL 3 or later, some pictures CC BY 4.0 |
| [CUPS](https://github.com/OpenPrinting/cups) and [Avahi](https://github.com/avahi/avahi) | Printing | Apache 2.0, LGPL 2.1 |
| [Tesseract](https://github.com/tesseract-ocr/tesseract) | Reading the text in pictures | Apache 2.0 |
| [UxPlay](https://github.com/FDH2/UxPlay) | iPhone and iPad screens (a download) | GPL 3 |
| [StevenBlack/hosts](https://github.com/StevenBlack/hosts) | The list of ad servers (a download) | MIT |
| [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) and [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom) | Windows games without Steam (a download) | GPL 3, BSD and others |
| [Czkawka](https://github.com/qarmin/czkawka) | Finding doubles and look-alikes (a download) | MIT |
| [WiVRn](https://github.com/WiVRn/WiVRn) | VR headsets (a download from Flathub) | GPL 3 |
| [LxgwSeal](https://github.com/lxgw/LxgwSeal) | Seal script characters | OFL 1.1 | Nesu's voice isn't part of Nexos: it's downloaded when you turn it on, and is made of [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) (Apache 2.0), NVIDIA's Parakeet speech recognition (CC BY 4.0), Silero VAD (MIT), the Piper voice "Kristin" and eSpeak NG (GPL). `shell/third_party` holds the one header needed to use it. The fonts in `fonts/` come from Noto, Jigmo, NewGardiner, LXGW Seal and GNU Unifont (SIL Open Font License and CC0, see [fonts/README.md](fonts/README.md)). The names and meanings of characters and emoji come from the Unicode Character Database, Unihan and CLDR (© Unicode, Inc., [Unicode License](https://www.unicode.org/license.txt)).
