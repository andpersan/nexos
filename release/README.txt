NEXOS
=====

Nexos is a light Linux system with a Mac-style desktop that runs Linux,
Android and many Windows apps. It's built on Debian 13.

TRY IT IN VIRTUALBOX
--------------------
1. Install VirtualBox 7 from virtualbox.org if you don't have it.
2. Double-click "Run-Nexos-in-VirtualBox.cmd". It downloads Nexos (about 1 GB),
   makes the machine and starts it.
   If Windows shows a blue warning, click "More info", then "Run anyway".

Making the machine by hand instead:
  Type Linux, version Debian (64-bit). Memory 4096 MB. Processors 2 or more.
  Disk 25 GB or more. Display: Graphics Controller VMSVGA, Video Memory 128 MB.
  System > Pointing Device: USB Tablet.

TRY OR INSTALL IT ON A REAL PC
------------------------------
1. Download Nexos.iso from github.com/andpersan/nexos/releases and put it on a
   USB stick (4 GB or more) with Rufus (rufus.ie) or balenaEtcher.
   Everything on the stick is erased.
2. Start the PC from the stick (usually F12, F10 or Esc right after switching on).
3. Look around. Nothing on the PC changes until you click Install Nexos.
4. BACK UP YOUR FILES before installing. "Erase disk" really does erase everything.

The live disc signs in by itself. If it ever asks: user nexos, password live.

UPDATES
-------
Nexos tells you when a new version is out. Install it in Settings > Updates.

Before each update Nexos keeps a copy of the system. If something is broken
afterwards, go back in Settings > Updates, or pick "Go back" in the menu that
shows when the computer starts. Your files aren't touched.

PRINTING
--------
Turn the printer on and connect it to the same network, or plug it in. It shows
up by itself. Right-click a file and pick Print, or press Ctrl+P.
In VirtualBox, set Devices > Network > Network Settings > Attached to to
"Bridged Adapter" first, or Nexos can't see printers and phones in your home.

MOVING YOUR FILES FROM ANOTHER COMPUTER
---------------------------------------
You need a USB stick or a hard drive.
From Windows: run "Nexos.Transfer.exe" on the Windows PC (it's on the same page
as Nexos) and let it pack your files onto the drive. Then plug the drive into
the Nexos computer and open Transfer > "Get my things from another computer".
From Nexos: open Transfer > "Take my things to another computer". The Windows
program is put on the drive too, so on a Windows PC you can open the drive,
start it, and get back only what you tick.
If Windows shows a blue warning, click "More info", then "Run anyway".
In VirtualBox: Devices > USB, then tick the stick.

GAMES
-----
Games shows everything you can play, also from Steam, Epic and GOG. When a game
is in front, Game Mode starts by itself. Super+G switches it by hand.

MAKE AN APP, SHARE AN APP
-------------------------
App Maker builds games and small apps without code. Finish > Put it into Apps
keeps it, Finish > Send it to the Store shares it. For anything else you made,
open Store > Send yours in. You need a free GitHub account for that. Every app
is checked, and a person says yes before it shows up.

SEVERAL PEOPLE
--------------
Settings > Users adds people and a guest. Settings > Screen Time shows how long
each app was used and sets limits and a bedtime for children.

BACKUPS AND PASSWORDS
---------------------
Backups saves your files to another drive by itself while it's plugged in.
Passwords locks everything with one main password. Nobody can reset it, not
even Nexos, so write it down somewhere safe.

NESU, THE ASSISTANT
-------------------
Click its icon at the top right or press Super+N and type or say what you
want. To call it by name, turn on "Hey Nesu" in Settings > Nesu. It downloads
its voice once (about 135 MB). What you say never leaves the computer.
In VirtualBox: Devices > Audio > Audio Input has to be ticked.

CALLING AND TEXTING
-------------------
Settings > Phone links your phone, and calls and texts go through your own
number. Android: install the free app KDE Connect on the phone, same Wi-Fi.
iPhone or Android: over Bluetooth.
In VirtualBox the phone can only find Nexos after Devices > Network >
Network Settings > Attached to: Bridged Adapter.

ANDROID APPS
------------
Settings > Android Apps > Set up Android. It downloads about 1 GB and needs
3.5 GB free, so install Nexos to a disk first. Then double-click any .apk,
or install the F-Droid store with one click.
Apps made only for phone (ARM) processors don't run.

WINDOWS APPS
------------
Double-click an .exe. The first time, Nexos offers to install Wine.
For games, use Steam from the Store. Online games with anti-cheat often
refuse to run on Linux.

HANDY KEYS (Super is the Windows key)
-------------------------------------
Super+Space  search            Super+A    all apps
Super+Tab    all windows       Alt+Tab    switch window
Super+N      Nesu              Super+T    terminal
Super+Q      close             Super+M    minimize
Super+arrows half screen       Super+L    lock
Super+Shift+4  picture of part of the screen
Super+Shift+5  pictures and films of the screen
Super+V      things you copied  Super+.    emoji, letters, signs
In VirtualBox, Windows may catch the Super key. Input > Keyboard >
Keyboard Settings has "Auto Capture Keyboard".

IF THE SCREEN STAYS BLACK
-------------------------
Restart and choose "simple graphics" in the boot menu. It works without any
graphics driver, but there are fewer window animations.
In VirtualBox you can also shut Nexos down and change Settings > Display >
Graphics Controller to VBoxSVGA. Keep 3D Acceleration off.

WHAT'S INSIDE
-------------
Nexos's own code, icons, wallpapers and sounds were made for this project.
It also includes Debian, Wayfire, Firefox ESR, Waydroid, Thunar and many other
open-source programs under their own licences (/usr/share/doc on the system).
