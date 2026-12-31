#!/bin/bash
# Turn the built Nexos packages into a signed update source in out/updates.
# GNUPGHOME has to point at the "Nexos updates" signing key.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
V=$(cat VERSION); D=out/updates; DEBS="nexos-desktop_${V}_amd64.deb nexos-fonts_$(cat fonts/VERSION)_all.deb $(awk '!/^#/ && NF { print $1 "_" $2 "_" $3 ".deb" }' extras/VERSIONS | tr '\n' ' ')"
mkdir -p $D; rm -f $D/*.deb $D/Packages $D/Release $D/InRelease $D/notes.txt
for f in $DEBS; do cp build/$f $D/$f; dpkg-deb -f $D/$f; echo "Filename: $f"; echo "Size: $(stat -c %s $D/$f)"; echo "SHA256: $(sha256sum $D/$f | cut -d' ' -f1)"; echo; done > $D/Packages
cp NOTES.md $D/notes.txt
{
  printf 'Origin: Nexos\nLabel: Nexos\nSuite: stable\nCodename: nexos\nArchitectures: amd64\nDate: %s\nDescription: New versions of Nexos\n' "$(LC_ALL=C date -Ru)"
  echo "SHA256:"; echo " $(sha256sum $D/Packages | cut -d' ' -f1) $(stat -c %s $D/Packages) Packages"
} > $D/Release
gpg --batch --yes --quiet --pinentry-mode loopback --digest-algo SHA512 --clearsign -o $D/InRelease $D/Release
gpgv --quiet --keyring ./overlay/usr/share/keyrings/nexos.gpg $D/InRelease 2>/dev/null >/dev/null || { echo "The signature doesn't match the key inside Nexos, so computers would refuse this update."; exit 1; }
printf '# Nexos updates\n\nNexos computers read this branch to find new versions. Please leave it to the build.\n' > $D/README.md
ls -la $D
