# Nexos

A light Linux system with a Mac-style desktop. It runs Linux apps, Android apps and many Windows apps.

![Nexos starting up](docs/preview.gif)

## Get it

**In VirtualBox (Windows):** download [Run-Nexos-in-VirtualBox.cmd](https://github.com/andpersan/nexos/releases/latest/download/Run-Nexos-in-VirtualBox.cmd) and double-click it. It downloads Nexos, sets up the virtual machine and starts it.

**On a real PC:** download [Nexos.iso](https://github.com/andpersan/nexos/releases/latest/download/Nexos.iso) and put it on a USB stick with [Rufus](https://rufus.ie). You can try it without changing anything on the PC. Back up your files before you install it, because "Erase disk" really does erase everything.

More help is in [README.txt](release/README.txt).

## Make it yours

Pick a look in **Settings > Appearance** to change the whole desktop at once, or change each part yourself: dock, menu bar, windows, colors, wallpapers, widgets and screen corners. **Ctrl + Shift + Esc** opens the Task Manager, **Super + Shift + 5** takes pictures and films the screen, **Super + V** shows everything you copied, and **Super + .** opens the emoji.

## Nesu and your phone

**Nesu** is the assistant. Click its icon in the menu bar, press **Super + N**, or turn on **Settings > Nesu > "Hey Nesu"** and just say it. It opens apps, changes settings, sets timers and reminders, answers questions, and calls and texts for you. Speech is understood on the computer itself; only questions for the web, the weather and the Store go out, as text.

**Settings > Phone** links your phone, so you can call and text with your own number. Android links over Wi-Fi with the free app [KDE Connect](https://kdeconnect.kde.org); iPhone and Android can link over Bluetooth.

In VirtualBox, Nesu needs **Devices > Audio > Audio Input**, and a phone needs **Devices > Network > Network Settings > Attached to: Bridged Adapter**.

## Moving in, and keeping your files safe

**Nexos Transfer** moves your files from one computer to another on a USB stick or a hard drive. On a Windows PC, run [Nexos.Transfer.exe](https://github.com/andpersan/nexos/releases/latest/download/Nexos.Transfer.exe): it packs your files for Nexos, and it can also open a drive that was packed on Nexos and get back just the files you tick. Nexos asks about it when you set it up, and it's in the launcher later.

**Backups** saves every version of your files to another drive (with [restic](https://restic.net)). **Nearby** sends files to phones and computers on the same network, together with the free app [LocalSend](https://localsend.org). **Phone Screen** shows an Android phone in a window (with [scrcpy](https://github.com/Genymobile/scrcpy)). **Passwords** keeps your passwords in one encrypted file on this computer. There's no way in without the main password, so don't forget it.

## Updates

Nexos looks for new versions here and tells you when there's one. Install it in **Settings > Updates**. Every update is signed, and Nexos refuses anything that isn't.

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
| `overlay/` | Files that go into the system as they are, sent with every update |
| `sys/` | Settings that only go onto a new disc |
| `windows/` | Nexos Transfer for Windows (C#) |
| `packages/` | Which Debian packages are included |
| `scripts/` | The build |

To build it yourself you need Debian 13 or Ubuntu 24.04 and about 15 GB of free space:

```
sudo apt install mmdebstrap debian-archive-keyring squashfs-tools xorriso mtools dosfstools
sudo scripts/make-dev.sh     # once
sudo scripts/build-iso.sh    # makes out/Nexos.iso
```

## What it's made of

Nexos's own code, icons, wallpapers and sounds were made for this project. It's built on Debian 13 and includes Wayfire, Firefox ESR, Waydroid, Thunar and many other open-source programs under their own licences. The window effects in `wayfire-plugins/` build on Wayfire, which uses the MIT licence. Nesu's voice isn't part of Nexos: it's downloaded when you turn it on, and is made of [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) (Apache 2.0), NVIDIA's Parakeet speech recognition (CC BY 4.0), Silero VAD (MIT), the Piper voice "Kristin" and eSpeak NG (GPL). `shell/third_party` holds the one header needed to use it.
