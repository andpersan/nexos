#!/bin/sh
# Build nexos-desktop.deb (the desktop, apps, themes and window effects) inside the development system
set -e
cd "$(dirname "$(readlink -f "$0")")/.."; V=$(cat VERSION); D=build/deb; rm -rf $D; mkdir -p $D/DEBIAN $D/usr/lib/x86_64-linux-gnu/wayfire $D/usr/share/wayfire/metadata $D/usr/share/doc/nexos-desktop
scripts/chroot.sh build/dev sh -ec 'cmake -S /src/shell -B /tmp/sb -G Ninja -DCMAKE_BUILD_TYPE=MinSizeRel >/tmp/cm.log 2>&1; ninja -C /tmp/sb | tail -1; [ -d /tmp/wb ] || meson setup /tmp/wb /src/wayfire-plugins --prefix=/usr >/dev/null; ninja -C /tmp/wb | tail -1
  install -s -m755 /tmp/sb/nexos /src/build/deb-nexos; install -s -m644 /tmp/sb/libnexos-softgl.so /src/build/deb-softgl.so; for p in decor anim; do install -s -m644 /tmp/wb/libnexos-$p.so /src/build/deb-$p.so; done
  mkdir -p /tmp/sd/debian; cd /tmp/sd; echo "Source: x" > debian/control; dpkg-shlibdeps -O --ignore-missing-info /src/build/deb-nexos /src/build/deb-decor.so /src/build/deb-anim.so 2>/dev/null | sed "s/^shlibs:Depends=//" > /src/build/shlibs'
cp -a overlay/. $D/; for d in Desktop Documents Downloads Music Pictures Videos; do mkdir -p $D/etc/skel/$d; done; install -m755 build/deb-nexos $D/usr/bin/nexos; install -D -m644 build/deb-softgl.so $D/usr/lib/nexos/libnexos-softgl.so; for p in decor anim; do install -m644 build/deb-$p.so $D/usr/lib/x86_64-linux-gnu/wayfire/libnexos-$p.so; done; cp wayfire-plugins/metadata/*.xml $D/usr/share/wayfire/metadata/
printf 'Nexos desktop\nWindow effects build on Wayfire (MIT licence):\n' > $D/usr/share/doc/nexos-desktop/copyright; cat wayfire-plugins/LICENSE.wayfire >> $D/usr/share/doc/nexos-desktop/copyright
Q=$(grep -E '^qml6|^qt6' packages/runtime.list | tr '\n' ' ' | tr -s ' ' | sed 's/ $//; s/ /, /g')
cat > $D/DEBIAN/control <<C
Package: nexos-desktop
Version: $V
Architecture: amd64
Maintainer: Nexos <nexos@localhost>
Section: x11
Priority: optional
Depends: $(cat build/shlibs), $Q, wayfire (>= 0.9), wayfire (<< 0.10), labwc, xinit, xserver-xorg-core, xserver-xorg-legacy, xserver-xorg-video-fbdev, xserver-xorg-input-libinput, greetd, plymouth, plymouth-label, swaylock, swayidle, grim, slurp, wf-recorder, ffmpeg, libsodium23, restic, wl-clipboard, wtype, wlr-randr, wlsunset, jq, playerctl, brightnessctl, network-manager, pulseaudio-utils, wireplumber, pipewire-bin, libspa-0.2-bluetooth, bluez, bluez-obexd, openssl, python3, foot, thunar, libnotify-bin, fonts-inter, fonts-jetbrains-mono, nexos-fonts (>= 18), adwaita-icon-theme, mate-polkit, xdg-user-dirs, xdg-utils, flatpak, bubblewrap, passwd, polkitd, pkexec, curl, busybox, dnsmasq-base, cups, cups-client, cups-ipp-utils, ipp-usb, avahi-daemon, libnss-mdns, poppler-utils, tesseract-ocr
Description: The Nexos desktop
 Menu bar, dock, launcher, search, control center, settings, store and window effects.
C
(cd $D && find etc -type f | sed 's#^#/#') > $D/DEBIAN/conffiles
cat > $D/DEBIAN/postinst <<'C'
#!/bin/sh
set -e
if [ "$1" = configure ]; then
  glib-compile-schemas /usr/share/glib-2.0/schemas >/dev/null 2>&1 || true
  gtk-update-icon-cache -qf /usr/share/icons/Nexos >/dev/null 2>&1 || true
  update-desktop-database -q /usr/share/nexos/applications >/dev/null 2>&1 || true
  # screen time for children, if somebody uses it
  systemctl daemon-reload >/dev/null 2>&1 || true; systemctl try-restart nexos-people.service >/dev/null 2>&1 || true
  [ -z "$2" ] && plymouth-set-default-theme nexos >/dev/null 2>&1 || true
  # Nexos's own name and version, in place of Debian's (set aside when the disc is made)
  if [ -f /usr/lib/os-release.debian ]; then cp --remove-destination /usr/lib/nexos/os-release /usr/lib/os-release; fi
  # Not needed at every start: these come up by themselves when something asks for them
  if [ -n "$2" ] && dpkg --compare-versions "$2" lt 1.3; then systemctl disable accounts-daemon.service udisks2.service lxc-monitord.service >/dev/null 2>&1 || true; fi
  if [ -n "$2" ] && dpkg --compare-versions "$2" lt 1.7; then /usr/lib/nexos/on-demand.sh >/dev/null 2>&1 || true; systemctl enable nexos-undo-finish.service >/dev/null 2>&1 || true; fi
  [ "$(stat -c %u /)" = 0 ] || chown root:root /   # discs before 1.3.2 left the top folder to somebody else
  # after an update: put a changed boot animation and boot menu in place
  if [ -n "$2" ] && [ -f /boot/grub/grub.cfg ]; then update-initramfs -u >/dev/null 2>&1 || true; update-grub >/dev/null 2>&1 || true; fi
fi
C
sed -i "s/@VERSION@/$V/g" $D/etc/calamares/branding/nexos/branding.desc
printf 'PRETTY_NAME="Nexos %s"\nNAME="Nexos"\nVERSION_ID="%s"\nVERSION="%s"\nVERSION_CODENAME=trixie\nID=nexos\nID_LIKE=debian\nHOME_URL="https://github.com/andpersan/nexos"\n' $V $V $V > $D/usr/lib/nexos/os-release
printf '#!/bin/sh\nset -e\n' > $D/DEBIAN/prerm; chmod 755 $D/DEBIAN/postinst $D/DEBIAN/prerm; find $D -name __pycache__ -prune -exec rm -r {} +; chown -R root:root $D; find $D -type d -exec chmod 755 {} +
dpkg-deb -Zxz --build $D build/nexos-desktop_${V}_amd64.deb | tail -1; ls -la build/*.deb; cut -c1-300 build/shlibs
