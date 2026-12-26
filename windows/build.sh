#!/bin/sh
# Builds "Nexos Transfer.exe" with mono's C# compiler (apt install mono-mcs libmono-system-windows-forms4.0-cil libmono-system-web-extensions4.0-cil)
cd "$(dirname "$0")"; O="../overlay/usr/share/nexos/transfer"; mkdir -p "$O" ../build
I=../overlay/usr/share/icons/Nexos; convert $I/256x256/apps/nexos-transfer.png $I/128x128/apps/nexos-transfer.png $I/64x64/apps/nexos-transfer.png $I/48x48/apps/nexos-transfer.png $I/32x32/apps/nexos-transfer.png $I/16x16/apps/nexos-transfer.png ../build/transfer.ico
mcs -langversion:7 -optimize+ -target:winexe -platform:anycpu -win32icon:../build/transfer.ico -resource:$I/256x256/apps/nexos-transfer.png,icon.png -r:System.Windows.Forms.dll -r:System.Drawing.dll -r:System.Web.Extensions.dll -out:"$O/Nexos Transfer.exe" Transfer.cs
