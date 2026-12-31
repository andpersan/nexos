#!/bin/sh
# Build nexos-fonts.deb. It only changes when fonts/VERSION does, so computers don't download it again with every new Nexos.
set -e
cd "$(dirname "$(readlink -f "$0")")/.."; V=$(cat fonts/VERSION); D=build/deb-fonts; rm -rf $D; mkdir -p $D/DEBIAN $D/usr/share/fonts/truetype/nexos $D/etc/fonts/conf.d $D/usr/share/doc/nexos-fonts
for f in fonts/*.ttf.xz; do xz -dc "$f" > "$D/usr/share/fonts/truetype/nexos/$(basename "$f" .xz)"; done
cp fonts/61-nexos-fonts.conf $D/etc/fonts/conf.d/; cp fonts/README.md $D/usr/share/doc/nexos-fonts/copyright; cat fonts/OFL.txt >> $D/usr/share/doc/nexos-fonts/copyright; echo /etc/fonts/conf.d/61-nexos-fonts.conf > $D/DEBIAN/conffiles
cat > $D/DEBIAN/control <<C
Package: nexos-fonts
Version: $V
Architecture: all
Maintainer: Nexos <nexos@localhost>
Section: fonts
Priority: optional
Depends: fontconfig, fonts-noto-core, fonts-noto-color-emoji, fonts-droid-fallback, fonts-dejavu-core
Description: Every character of Unicode $V
 Letters, signs and symbols that no Debian font package has.
C
chown -R root:root $D; find $D -type d -exec chmod 755 {} +; find $D -type f -exec chmod 644 {} +; export SOURCE_DATE_EPOCH=1798675200; find $D -exec touch -d @$SOURCE_DATE_EPOCH {} +
dpkg-deb -Zxz --build $D build/nexos-fonts_${V}_all.deb | tail -1; rm -rf $D
