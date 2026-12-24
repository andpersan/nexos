#!/bin/sh
# compile the shell and copy everything into the development system
cd "$(dirname "$(readlink -f "$0")")/.."
scripts/chroot.sh build/dev sh -c 'cmake -S /src/shell -B /tmp/sb -G Ninja -DCMAKE_BUILD_TYPE=MinSizeRel >/tmp/cm.log 2>&1 || { tail -20 /tmp/cm.log; exit 1; }; ninja -C /tmp/sb 2>&1 | grep -E "error|FAILED" | head -30; install -s -m755 /tmp/sb/nexos /usr/bin/nexos' || exit 1
cp -a overlay/. build/dev/
ls -la build/dev/usr/bin/nexos
