#!/bin/bash
# Build the programs in extras/VERSIONS as packages, inside build/dev:  make-extras.sh [package...]
# NEXOS_SRC=<folder> takes the sources from <folder>/<package> instead of the internet.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."; X=build/extras; mkdir -p $X; export SOURCE_DATE_EPOCH=1798675200
inside() { scripts/chroot.sh build/dev env ${https_proxy:+https_proxy="$https_proxy"} SOURCE_DATE_EPOCH=$SOURCE_DATE_EPOCH "$@"; }
need() { inside sh -c 'export DEBIAN_FRONTEND=noninteractive; dpkg -s "$@" >/dev/null 2>&1 || { apt-get update -qq; apt-get install -y -qq --no-install-recommends "$@" >/dev/null; }' sh "$@"; }
get() { # <package> <tag> <commit> <address>
  local S=$4 i; [ -z "${NEXOS_SRC:-}" ] || S="file://$NEXOS_SRC/$1"; rm -rf "${X:?}/$1"
  for i in 1 2 3; do git -c advice.detachedHead=false clone -q --depth 1 --branch "$2" "$S" "$X/$1" && break; [ $i -lt 3 ] || { echo "$1 can't be reached"; exit 1; }; rm -rf "${X:?}/$1"; sleep 15; done
  [ "$(git -C "$X/$1" rev-parse HEAD)" = "$3" ] || { echo "$1: this isn't the source that was checked"; exit 1; }; }
pack() { # <package> <version> <arch> <source> <licence file> <what it needs> <one line about it>. The files are in $X/<package>.deb
  local D=$X/$1.deb; mkdir -p $D/DEBIAN $D/usr/share/doc/$1; { printf 'Built for Nexos from %s, tag %s, commit %s\n\n' "$4" "$TAG" "$COMMIT"; cat "$5"; } > $D/usr/share/doc/$1/copyright
  printf 'Package: %s\nVersion: %s\nArchitecture: %s\nMaintainer: Nexos <nexos@localhost>\nSection: misc\nPriority: optional\nHomepage: %s\nDepends: %s\n%sDescription: %s\n' "$1" "$2" "$3" "$4" "$6" "${MORE:-}" "$7" > $D/DEBIAN/control
  chown -R root:root $D; chmod -R u=rwX,go=rX $D; find $D -exec touch -hd @$SOURCE_DATE_EPOCH {} +; dpkg-deb -Zxz --build $D build/${1}_${2}_$3.deb | tail -1; rm -rf "${D:?}"; }
libs() { inside sh -c 'mkdir -p /tmp/sd/debian; cd /tmp/sd; echo "Source: x" > debian/control; dpkg-shlibdeps -O --ignore-missing-info "$1" 2>/dev/null | sed "s/^shlibs:Depends=//"' sh "/src/$1"; }

while read -r P V A TAG COMMIT URL; do
  case "$P" in ''|'#'*) continue;; esac; [ $# = 0 ] || [[ " $* " == *" $P "* ]] || continue
  echo "== $P $V"; get "$P" "$TAG" "$COMMIT" "$URL"; S=$X/$P; D=$X/$P.deb; rm -rf "${D:?}"; mkdir -p $D/usr/bin; MORE=
  case "$P" in
    nexos-uxplay) # iPhone and iPad screens
      need cmake pkg-config g++ libssl-dev libplist-dev libavahi-compat-libdnssd-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev libx11-dev libdbus-1-dev
      inside sh -ec 'cd /src/'$S'; cmake -B b -DCMAKE_BUILD_TYPE=Release -DNO_MARCH_NATIVE=ON -DCMAKE_INSTALL_PREFIX=/usr >/dev/null; cmake --build b -j"$(nproc)" >b.log 2>&1 || { tail -40 b.log; exit 1; }; strip b/uxplay'
      install -m755 $S/b/uxplay $D/usr/bin/uxplay; MORE=$'Conflicts: uxplay\nReplaces: uxplay\nProvides: uxplay\n'
      pack $P $V $A $URL $S/LICENSE "$(libs $S/b/uxplay), avahi-daemon, gstreamer1.0-plugins-base, gstreamer1.0-plugins-good, gstreamer1.0-plugins-bad, gstreamer1.0-libav, gstreamer1.0-x, gstreamer1.0-gl" "Shows the screen of an iPhone or iPad (UxPlay)";;
    nexos-umu) # Windows games with Proton, without Steam
      L=$D/usr/lib/nexos-umu; mkdir -p $L; cp -r $S/umu $L/; rm -rf "${L:?}/umu/umu_test.py" "${L:?}/umu/umu_test_plugins.py" "${L:?}/umu/umu-run.in" "${L:?}/umu/umu-launcher/umu-run.in"
      printf '#!/bin/sh\nexec env PYTHONPATH=/usr/lib/nexos-umu python3 -m umu "$@"\n' > $D/usr/bin/umu-run; mkdir -p $L/umu/umu-launcher; cp $D/usr/bin/umu-run $L/umu/umu-launcher/umu-run; chmod 755 $D/usr/bin/umu-run $L/umu/umu-launcher/umu-run
      grep -q '^if __name__' $L/umu/__main__.py || { echo "umu starts in another way now"; exit 1; }; MORE=$'Recommends: python3-truststore\nConflicts: umu-launcher, python3-umu-launcher\n'
      pack $P $V $A $URL $S/LICENSE "python3 (>= 3.11), python3-xlib, python3-urllib3, python3-cbor2, python3-xxhash, python3-pyzstd, bubblewrap" "Runs Windows games with Proton (umu-launcher)";;
    nexos-czkawka) # doubles and look-alikes, for Storage
      need cargo rustc gcc libc6-dev; [ -e /root/.ccr/ca-bundle.crt ] && cp /root/.ccr/ca-bundle.crt $S/ca.crt || cp /etc/ssl/certs/ca-certificates.crt $S/ca.crt
      inside sh -ec 'cd /src/'$S'; export CARGO_HOME=/src/'$X'/cargo CARGO_HTTP_CAINFO=/src/'$S'/ca.crt CARGO_PROFILE_RELEASE_STRIP=symbols CARGO_PROFILE_RELEASE_DEBUG=0 RUSTFLAGS="--remap-path-prefix=/src='$P' --remap-path-prefix=/usr=usr"; for i in 1 2 3; do cargo fetch -q --locked && break; sleep 10; done; cargo build -q --release --locked --offline -p czkawka_cli'
      install -m755 $S/target/release/czkawka_cli $D/usr/bin/czkawka_cli; pack $P $V $A $URL $S/czkawka_cli/LICENSE_MIT "$(libs $S/target/release/czkawka_cli)" "Finds doubles and pictures that look alike (Czkawka)";;
    *) echo "I don't know how to build $P"; exit 1;;
  esac
  rm -rf "${S:?}"
done < extras/VERSIONS
ls -la build/nexos-*.deb
