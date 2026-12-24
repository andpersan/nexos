#!/bin/sh
# usage: chroot.sh <root> command...   (mounts what programs need, project visible at /src)
P=$(dirname "$(dirname "$(readlink -f "$0")")"); R=$(readlink -f "$1"); shift
for m in proc sys dev dev/pts dev/shm; do mountpoint -q $R/$m || mount --bind /$m $R/$m; done
mountpoint -q $R/run || mount -t tmpfs tmpfs $R/run; mountpoint -q $R/tmp || mount -t tmpfs tmpfs $R/tmp
mkdir -p $R/src; mountpoint -q $R/src || mount --bind "$P" "$R/src"
exec env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin HOME=/root LANG=C.UTF-8 TERM=xterm chroot $R "$@"
