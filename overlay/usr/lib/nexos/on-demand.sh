#!/bin/sh
# Printing doesn't have to run all the time. CUPS and Avahi start when something asks for them, and CUPS ends again when there's nothing to print.
systemctl disable --now cups.service avahi-daemon.service
systemctl enable cups.socket cups.path avahi-daemon.socket
sed -i 's/^WebInterface .*/WebInterface No/' /etc/cups/cupsd.conf   # with its web page on, CUPS never goes to sleep. Settings > Printers does the same
ln -sf /usr/lib/systemd/system/avahi-daemon.service /etc/systemd/system/dbus-org.freedesktop.Avahi.service
[ -d /run/systemd/system ] || exit 0
systemctl daemon-reload; systemctl start cups.socket cups.path avahi-daemon.socket
