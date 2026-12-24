#!/usr/bin/env python3
"""Lay out the Nexos icon theme, with the standard names other programs ask for."""
import os, shutil, sys
R=__import__("os").path.dirname(__import__("os").path.dirname(__import__("os").path.abspath(__file__))); src=R+"/assets/icons"; out=R+"/overlay/usr/share/icons/Nexos"
shutil.rmtree(out,ignore_errors=True)
alias={"apps":{"nexos-files":["org.xfce.thunar","system-file-manager","Thunar","thunar","file-manager"],"nexos-terminal":["foot","utilities-terminal","terminal"],"nexos-text":["org.xfce.mousepad","accessories-text-editor","mousepad","text-editor"],"nexos-photos":["org.xfce.ristretto","ristretto","image-viewer","eog"],"nexos-video":["io.github.celluloid_player.Celluloid","celluloid","mpv","multimedia-video-player"],"nexos-settings":["preferences-system","systemsettings","preferences-desktop"],"nexos-calculator":["accessories-calculator"],"nexos-monitor":["utilities-system-monitor"],"nexos-store":["system-software-install","software-store"],"nexos-android":["waydroid"],"nexos-windows":["wine"],"nexos-install":["calamares"],"nexos-screenshot":["applets-screenshooter"],"nexos-archive":["org.gnome.FileRoller","file-roller","ark"]},
"places":{"folder":["inode-directory","folder-new"],"folder-download":["folder-downloads"],"user-desktop":["folder-desktop"],"folder-remote":["network-server","network-workgroup"],"go-home":["user-home-open"],"drive-harddisk":["drive-harddisk-system"],"media-optical":["drive-optical","media-optical-dvd"],"drive-removable-media":["drive-removable-media-usb","media-removable"]},
"mimes":{"text-x-generic":["text-plain","text-markdown","text-x-log","application-json","text-csv"],"text-x-script":["text-x-python","application-x-shellscript","text-x-csrc","text-x-c++src","text-css","application-javascript","text-x-java"],"package-x-generic":["application-zip","application-x-tar","application-x-compressed-tar","application-gzip","application-x-7z-compressed","application-vnd.debian.binary-package","application-x-deb","application-x-rar"],"application-x-executable":["application-x-ms-dos-executable","application-x-msdownload","application-vnd.microsoft.portable-executable","application-x-msi","application-x-iso9660-appimage","application-vnd.appimage"],"x-office-document":["application-vnd.oasis.opendocument.text","application-msword","application-vnd.openxmlformats-officedocument.wordprocessingml.document"],"x-office-spreadsheet":["application-vnd.ms-excel","application-vnd.openxmlformats-officedocument.spreadsheetml.sheet","application-vnd.oasis.opendocument.spreadsheet"],"x-office-presentation":["application-vnd.ms-powerpoint","application-vnd.openxmlformats-officedocument.presentationml.presentation","application-vnd.oasis.opendocument.presentation"],"text-html":["application-xhtml+xml"],"font-x-generic":["font-ttf","font-otf"]}}
dirs=[]
import subprocess
SIZES=(16,24,32,48,64,128,256)
for k,ctx in(("apps","Applications"),("places","Places"),("mimes","MimeTypes")):
    for z in SIZES:
        d=f"{z}x{z}/{k if k!='mimes' else 'mimetypes'}"; dirs.append((d,ctx,z)); os.makedirs(f"{out}/{d}")
        for f in sorted(os.listdir(f"{src}/{k}")): subprocess.check_call(["rsvg-convert","-w",str(z),"-h",str(z),f"{src}/{k}/{f}","-o",f"{out}/{d}/{f[:-4]}.png"])
        for a,names in alias[k].items():
            for n in names:
                if not os.path.exists(f"{out}/{d}/{n}.png"): os.symlink(a+".png",f"{out}/{d}/{n}.png")
        if k=="places":
            for n,a in(("user-trash","nexos-trash"),("user-trash-full","nexos-trash-full")): subprocess.check_call(["rsvg-convert","-w",str(z),"-h",str(z),f"{src}/apps/{a}.svg","-o",f"{out}/{d}/{n}.png"])
with open(out+"/index.theme","w") as f:
    f.write("[Icon Theme]\nName=Nexos\nComment=Nexos icons\nInherits=Adwaita,hicolor\nDirectories="+",".join(d for d,_,_ in dirs)+"\n")
    for d,c,z in dirs: f.write(f"\n[{d}]\nSize={z}\nType={'Scalable' if z==256 else 'Threshold'}\nMinSize={z if z<256 else 200}\nMaxSize={z if z<256 else 1024}\nContext={c}\n")
print("icon theme ready")
