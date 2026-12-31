#!/bin/bash
# Build the Nexos ISO.   build-iso.sh [rootfs|image]   (rootfs = start from nothing, image = only redo the last steps)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."; R=build/rootfs; I=build/iso; V=$(cat VERSION); STAGE=${1:-rootfs}
strip(){ grep -v '^#' "$1" | tr -s ' \n' '\n' | grep . | paste -sd, ; }
in_(){ scripts/chroot.sh $R env DEBIAN_FRONTEND=noninteractive "$@"; }
unmount(){ for m in src tmp run dev/shm dev/pts dev sys proc; do mountpoint -q $R/$m && umount $R/$m || true; done; rmdir $R/src 2>/dev/null || true; }
trap unmount EXIT
scripts/make-deb.sh >/dev/null; scripts/make-fonts-deb.sh >/dev/null; F=$(cat fonts/VERSION)
if [ "$STAGE" = rootfs ]; then
  unmount; rm -rf "${R:?}"
  mmdebstrap --mode=root --variant=minbase --keyring=/usr/share/keyrings/debian-archive-keyring.gpg --aptopt='APT::Install-Recommends "false"' --aptopt='APT::Sandbox::User "root"' \
    $(grep -v '^#' sys/etc/dpkg/dpkg.cfg.d/nexos-small | sed 's/^/--dpkgopt=/') --include="$(strip packages/runtime.list)" trixie $R build/sources.list
  # Android support comes from the Waydroid project's own repository
  curl -sf https://repo.waydro.id/waydroid.gpg -o $R/usr/share/keyrings/waydroid.gpg
  mkdir -p build/waydroid; python3 - <<'P'
import re,subprocess,os
t=subprocess.check_output(["curl","-sf","https://repo.waydro.id/dists/trixie/main/binary-all/Packages"]).decode(); best={}
key=lambda v:[int(x) if x.isdigit() else x for x in re.findall(r"\d+|[a-z]+",v)]
for p in t.split("\n\n"):
    g=lambda k:(re.search(rf"^{k}: (.*)",p,re.M) or [0,""])[1]
    if g("Package") in("waydroid","python3-gbinder","libgbinder","libglibutil") and g("Architecture") in("amd64","all") and (g("Package") not in best or key(g("Version"))>key(best[g("Package")][0])): best[g("Package")]=(g("Version"),g("Filename"),g("SHA256"))
import hashlib
for n,(v,f,h) in best.items():
    o=f"build/waydroid/{n}.deb"; subprocess.check_call(["curl","-sf","-o",o,"https://repo.waydro.id/"+f]); assert hashlib.sha256(open(o,"rb").read()).hexdigest()==h,n; print(n,v)
P
fi
# --- our own parts
cp -a sys/. $R/
in_ sh -c 'apt-get update -qq -o Dir::Etc::sourceparts=-; cp /src/build/waydroid/*.deb /src/build/nexos-desktop_'$V'_amd64.deb /src/build/nexos-fonts_'$F'_all.deb /tmp/; apt-get install -y -qq --reinstall -o Dpkg::Options::=--force-confnew -o Dpkg::Options::=--force-overwrite /tmp/*.deb' 2>&1 | grep -vE "^(Get|Fetched|\(Reading|Preparing|Unpacking|Selecting|Setting|Processing)" || true
cp -a sys/. $R/
echo 'deb [signed-by=/usr/share/keyrings/waydroid.gpg] https://repo.waydro.id/ trixie main' > $R/etc/apt/sources.list.d/waydroid.list
cp build/sources.list $R/etc/apt/sources.list; rm -f $R/etc/apt/sources.list.d/0000*; rm -f $R/etc/apt/apt.conf.d/99mmdebstrap
in_ bash -euc '
  echo nexos > /etc/hostname; printf "127.0.0.1\tlocalhost\n127.0.1.1\tnexos\n::1\tlocalhost ip6-localhost ip6-loopback\n" > /etc/hosts
  sed -i "s/^# *\(en_US.UTF-8\)/\1/" /etc/locale.gen; locale-gen >/dev/null; echo "LANG=en_US.UTF-8" > /etc/default/locale; ln -sf /usr/share/zoneinfo/America/Chicago /etc/localtime; echo America/Chicago > /etc/timezone
  printf "XKBMODEL=\"pc105\"\nXKBLAYOUT=\"us\"\nXKBVARIANT=\"\"\nXKBOPTIONS=\"\"\nBACKSPACE=\"guess\"\n" > /etc/default/keyboard
  # the live user; the installer deletes it again
  id nexos >/dev/null 2>&1 || useradd -m -s /bin/bash -c "Nexos" -G sudo,audio,video,plugdev,netdev,render,cdrom nexos; rm -rf /home/nexos; cp -a /etc/skel /home/nexos; chown -R nexos:nexos /home/nexos; echo "nexos:live" | chpasswd; passwd -l root >/dev/null
  mkdir -p /etc/sudoers.d /etc/polkit-1/rules.d; echo "nexos ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/nexos-live; chmod 440 /etc/sudoers.d/nexos-live
  for d in /usr/lib/os-release /etc/issue; do dpkg-divert --quiet --add --rename --divert $d.debian $d; done
  cp /usr/lib/nexos/os-release /usr/lib/os-release; ln -sf ../usr/lib/os-release /etc/os-release; echo "Nexos \\n \\l" > /etc/issue; : > /etc/motd
  systemctl enable greetd NetworkManager bluetooth systemd-timesyncd >/dev/null 2>&1; systemctl set-default graphical.target >/dev/null 2>&1; systemctl disable accounts-daemon udisks2 lxc-monitord waydroid-container dnsmasq lxc lxc-net NetworkManager-wait-online >/dev/null 2>&1 || true; systemctl mask lxc-net lxc >/dev/null 2>&1 || true
  sh /usr/lib/nexos/on-demand.sh >/dev/null 2>&1 || true; systemctl enable nexos-undo-finish.service >/dev/null 2>&1
  systemctl --global enable pipewire pipewire-pulse wireplumber >/dev/null 2>&1 || true; systemctl --global mask filter-chain.service mpris-proxy.service >/dev/null 2>&1 || true
  sed -i "s/^quiet_boot=\"0\"/quiet_boot=\"1\"/" /etc/grub.d/10_linux
  sed -i "s/GRUB_DISTRIBUTOR} GNU.Linux\"/GRUB_DISTRIBUTOR}\"/" /etc/grub.d/10_linux
  plymouth-set-default-theme nexos; glib-compile-schemas /usr/share/glib-2.0/schemas; gtk-update-icon-cache -qf /usr/share/icons/Nexos 2>/dev/null || true; update-desktop-database -q /usr/share/nexos/applications || true
  mkdir -p /boot/grub/fonts; for s in 14 16 18; do grub-mkfont -s $s -n "Inter" -o /usr/share/grub/themes/nexos/inter$s.pf2 /usr/share/fonts/opentype/inter/Inter-Regular.otf 2>/dev/null; done
  printf "[initial_session]\ncommand = \"nexos-session\"\nuser = \"nexos\"\n" >> /etc/greetd/config.toml
  mkdir -p /etc/initramfs-tools/conf.d; echo "FRAMEBUFFER=y" > /etc/initramfs-tools/conf.d/nexos; echo "COMPRESS=zstd" >> /etc/initramfs-tools/conf.d/nexos
  grep -q vmwgfx /etc/initramfs-tools/modules || printf "vmwgfx\nvboxvideo\nvirtio_gpu\nbochs\nsimpledrm\n" >> /etc/initramfs-tools/modules
  update-initramfs -c -k all >/tmp/ir.log 2>&1 || update-initramfs -u -k all >/tmp/ir.log 2>&1; tail -2 /tmp/ir.log
  apt-get -y autoremove --purge >/dev/null; apt-get clean; rm -rf /var/lib/apt/lists/* /var/cache/{debconf/*-old,fontconfig/*,man} /var/log/*.log /var/log/apt/* /root/.bash_history /usr/share/doc-base; fc-cache -f; touch /etc/.updated /var/.updated; : > /etc/machine-id; rm -f /var/lib/dbus/machine-id
'
unmount
: > $R/etc/resolv.conf   # the network fills this in
# --- disc
rm -rf $I; mkdir -p $I/{live,boot/grub/fonts,boot/grub/theme,EFI/BOOT,EFI/debian,.disk}
K=$(ls $R/boot/vmlinuz-* | sort -V | tail -1); cp $K $I/live/vmlinuz; cp ${K/vmlinuz/initrd.img} $I/live/initrd
echo "Nexos $V $(date +%F)" > $I/.disk/info
chown root:root $R   # on GitHub this folder belongs to the build account, and it becomes /
mksquashfs $R $I/live/filesystem.squashfs -noappend -comp zstd -Xcompression-level ${ZL:-19} -b 1M -no-progress -wildcards -e 'boot/initrd.img*' 'proc/*' 'sys/*' 'dev/*' 'run/*' 'tmp/*' 'usr/bin/qemu*' | grep -E "^Filesystem size|Exportable" || true
G=$I/boot/grub; cp $R/usr/share/grub/themes/nexos/* $G/theme/; mv $G/theme/*.pf2 $G/fonts/; cp $R/usr/share/grub/unicode.pf2 $G/fonts/ 2>/dev/null || true
mkdir -p $G/i386-pc $G/x86_64-efi; cp $R/usr/lib/grub/i386-pc/*.{mod,lst} $G/i386-pc/; cp $R/usr/lib/grub/x86_64-efi/*.{mod,lst} $G/x86_64-efi/
cat > $G/grub.cfg <<'G'
set default=0
set timeout=6
search --no-floppy --set=root --file /.disk/info
if loadfont /boot/grub/fonts/inter16.pf2 ; then
  loadfont /boot/grub/fonts/inter14.pf2
  loadfont /boot/grub/fonts/inter18.pf2
else
  loadfont unicode
fi
set gfxmode=1280x800x32,1280x720x32,1024x768x32,1280x800,1024x768,auto
insmod all_video
insmod gfxterm
insmod png
insmod gfxterm_background
terminal_output gfxterm
set theme=/boot/grub/theme/theme.txt
background_color "#0A1020"
set gfxpayload=keep
set opts="boot=live quiet splash loglevel=3 vt.global_cursor_default=0"
# VirtualBox sometimes loses a wake-up signal between processor cores and Linux freezes while starting; see /etc/default/grub.d/nexos.cfg
insmod smbios
smbios --type 1 --get-string 5 --set product
set vb=""
if [ "$product" = "VirtualBox" ]; then set vb="nox2apic rcupdate.rcu_normal=1"; fi
menuentry "Start Nexos" { linux /live/vmlinuz $opts $vb
  initrd /live/initrd }
menuentry "Start Nexos (simple graphics)" { linux /live/vmlinuz $opts $vb nexos.safe nomodeset
  initrd /live/initrd }
menuentry "Start Nexos (show messages)" { linux /live/vmlinuz boot=live $vb
  initrd /live/initrd }
if [ "$grub_platform" = "efi" ]; then
  menuentry "Computer setup (UEFI)" { fwsetup }
else
  menuentry "Start from the hard disk" { set root=(hd0)
    chainloader +1 }
fi
G
printf 'search --no-floppy --set=root --file /.disk/info\nset prefix=($root)/boot/grub\nconfigfile ($root)/boot/grub/grub.cfg\n' > $I/EFI/debian/grub.cfg
cp $R/usr/lib/shim/shimx64.efi.signed $I/EFI/BOOT/BOOTX64.EFI; cp $R/usr/lib/shim/mmx64.efi.signed $I/EFI/BOOT/mmx64.efi 2>/dev/null || cp $R/usr/lib/shim/mmx64.efi $I/EFI/BOOT/mmx64.efi; cp $R/usr/lib/grub/x86_64-efi-signed/gcdx64.efi.signed $I/EFI/BOOT/grubx64.efi
rm -f build/efi.img; truncate -s 8M build/efi.img; mkfs.vfat -n NEXOSEFI build/efi.img >/dev/null; mcopy -s -i build/efi.img $I/EFI ::/; cp build/efi.img $G/efi.img
mkdir -p build/gt; printf 'search --no-floppy --set=root --file /.disk/info\nset prefix=($root)/boot/grub\n' > $R/tmp/early.cfg
chroot $R grub-mkimage -O i386-pc-eltorito -p /boot/grub -c /tmp/early.cfg -o /tmp/bios.img biosdisk iso9660 search search_fs_file normal configfile linux part_gpt part_msdos fat ext2 all_video gfxterm png gfxmenu test echo
cp $R/tmp/bios.img $G/bios.img; cp $R/usr/lib/grub/i386-pc/boot_hybrid.img build/; rm -f $R/tmp/{early.cfg,bios.img}
(cd $I && find . -type f ! -name md5sum.txt ! -name boot.cat ! -name bios.img -print0 | xargs -0 md5sum > md5sum.txt)
mkdir -p out; rm -f out/Nexos.iso
xorriso -as mkisofs -quiet -r -J -joliet-long -iso-level 3 -V NEXOS -o out/Nexos.iso --grub2-mbr build/boot_hybrid.img -partition_offset 16 --mbr-force-bootable \
  -append_partition 2 28732ac11ff8d211ba4b00a0c93ec93b build/efi.img -appended_part_as_gpt -c boot/grub/boot.cat -b boot/grub/bios.img -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info \
  -eltorito-alt-boot -e --interval:appended_partition_2:all:: -no-emul-boot $I
ls -la out/ $I/live; du -sh $R
