import QtQuick
import "../common"
// What happens when you double-click an app file: .apk, .exe, .msi, .deb, .AppImage or .flatpakref
AppWindow {
    id: w; compact: true; width: 440; height: 292; minimumWidth: width; maximumWidth: width; minimumHeight: height; maximumHeight: height; title: "Install"
    readonly property bool removing: Args[0] === "--remove"; readonly property string file: removing ? "" : Args[0] || ""; readonly property string appId: removing ? Args[1] || "" : ""
    readonly property string name: file.split("/").pop(); readonly property string ext: name.split(".").pop().toLowerCase(); readonly property var app: appId ? Apps.get(appId) : ({})
    property string phase: "ask"; property string note: ""; property real pct: -1; property string need: ""
    readonly property var kind: removing ? ["Uninstall " + (app.name || appId) + "?", app.kind === "Windows" ? "Pick it in the list of Windows programs that opens next." : app.kind === "Android" ? "The Android app and its data will be deleted." : "The app will be removed from this computer.", app.icon || "nexos-store", "Uninstall"] : ({
        apk: ["Install this Android app?", "It will open in its own window, like any other app.", "nexos-android", "Install"], deb: ["Install this package?", "Only install packages from people you trust. They can change anything on your computer.", "nexos-store", "Install"],
        exe: ["Open this Windows program?", "Nexos runs it with Wine. Only open programs you trust.", "nexos-windows", "Open"], msi: ["Run this Windows installer?", "Nexos runs it with Wine. Only open programs you trust.", "nexos-windows", "Open"],
        appimage: ["Add this app?", "It's copied to your Applications folder and added to Apps.", "nexos-store", "Add"], flatpakref: ["Install this app?", "", "nexos-store", "Install"] })[ext] || ["Nexos doesn't know this kind of file", "", "nexos-store", ""]
    function run(cmd, label, then) { phase = "work"; note = label; pct = -1; let out = ""; Sys.stream(cmd, t => { out = (out + t).slice(-3000); const l = t.replace(/\r/g, "\n").split("\n").filter(x => x.trim()); if (l.length) note = l[l.length - 1].trim().slice(0, 110) }, c => { if (c === 0) then ? then() : done("Done"); else if (c === 3) { need = "android"; phase = "need"; note = "Android isn't set up yet." } else fail(c === 126 ? "Cancelled." : out.trim().split("\n").pop().slice(0, 160) || "That didn't work.") }) }
    function done(t) { phase = "done"; note = t } function fail(t) { phase = "fail"; note = t }
    function wine() { Sys.run(["setsid", "-f", "nexos-windows", file]); w.close() }
    function go() {
        if (removing) {
            if (appId.startsWith("waydroid.")) return run(["waydroid", "app", "remove", appId.slice(9)], "Removing…", () => { Sys.run(["rm", "-f", app.path]); done("It's gone.") })
            if (app.path.indexOf("/flatpak/") >= 0) return run(["flatpak", "uninstall", "-y", "--noninteractive", appId], "Removing…", () => done("It's gone."))
            if (app.kind === "Windows") { Sys.run(["setsid", "-f", "nexos-windows", "uninstall"]); return w.close() }
            if (app.path.indexOf(Sys.home) === 0) return Sys.run(["rm", "-f", app.path], () => done("It's gone from Apps."))
            return Sys.run(["dpkg", "-S", app.path], (c, o) => c ? fail("This app is part of Nexos.") : run(["pkexec", "/usr/libexec/nexos-helper", "deb-remove", o.split(":")[0]], "Asking for permission…", () => done("It's gone.")))
        }
        if (ext === "apk") run(["nexos-android", "install", file], "Starting Android…", () => done("Find it in Apps."))
        else if (ext === "deb") run(["pkexec", "/usr/libexec/nexos-helper", "deb-install", file], "Asking for permission…", () => done("Find it in Apps."))
        else if (ext === "exe" || ext === "msi") Sys.run(["which", "wine"], c => { if (c) { need = "wine"; phase = "need"; note = "To run Windows programs, Nexos needs Wine (about 350 MB)." } else wine() })
        else if (ext === "flatpakref") run(["flatpak", "install", "--user", "-y", "--noninteractive", file], "Installing…", () => done("Find it in Apps."))
        else if (ext === "appimage") { const base = name.replace(/\.appimage$/i, "").replace(/[^\w.-]+/g, "-")
            run(["bash", "-c", "set -e; mkdir -p \"$HOME/Applications\" \"$HOME/.local/share/applications\" \"$HOME/.local/share/icons\"; T=\"$HOME/Applications/$2.AppImage\"; [ \"$1\" -ef \"$T\" ] || cp -f -- \"$1\" \"$T\"; chmod +x \"$T\"; D=$(mktemp -d); cd \"$D\"; \"$T\" --appimage-extract '*.desktop' >/dev/null 2>&1 || true; \"$T\" --appimage-extract .DirIcon >/dev/null 2>&1 || true; \"$T\" --appimage-extract '*.png' >/dev/null 2>&1 || true; \"$T\" --appimage-extract '*.svg' >/dev/null 2>&1 || true; N=$(sed -n 's/^Name=//p' squashfs-root/*.desktop 2>/dev/null | head -1); I=$(ls squashfs-root/*.svg squashfs-root/*.png 2>/dev/null | head -1); ICON=nexos-store; [ -n \"$I\" ] && { ICON=\"$HOME/.local/share/icons/$2.${I##*.}\"; cp -L \"$I\" \"$ICON\"; }; printf '[Desktop Entry]\\nType=Application\\nName=%s\\nExec=\"%s\" %%U\\nIcon=%s\\nCategories=Utility;\\n' \"${N:-$2}\" \"$T\" \"$ICON\" > \"$HOME/.local/share/applications/$2.desktop\"; rm -rf \"$D\"", "x", file, base], "Adding…", () => { done("Find it in Apps."); Apps.launch(base) }) }
    }
    AppIcon { id: ic; x: 26; y: 52; s: 76; icon: w.kind[2] }
    Column { x: 122; y: 54; width: parent.width - 146; spacing: 7
        Txt { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; font.pixelSize: 17; font.weight: Font.Bold; text: w.phase === "done" ? (w.removing ? "Removed" : "Installed") : w.phase === "fail" ? "That didn't work" : w.phase === "need" ? "One more thing" : w.kind[0] }
        Txt { visible: w.phase === "ask" && !w.removing; width: parent.width; elide: Text.ElideMiddle; text: w.name; font.weight: Font.Medium }
        Txt { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 4; color: Theme.sub; text: w.phase === "ask" ? w.kind[1] : w.note } }
    Bar { visible: w.phase === "work"; x: 26; y: 186; width: parent.width - 52; busy: true }
    Row { anchors.right: parent.right; anchors.rightMargin: 22; anchors.bottom: parent.bottom; anchors.bottomMargin: 20; spacing: 10
        Btn { text: w.phase === "ask" || w.phase === "need" ? "Cancel" : "Close"; implicitHeight: 32; onClicked: w.close() }
        Btn { visible: w.phase === "ask" && w.kind[3]; primary: !w.removing; danger: w.removing; text: w.kind[3]; implicitHeight: 32; onClicked: w.go() }
        Btn { visible: w.phase === "need"; primary: true; text: w.need === "wine" ? "Install Wine" : "Set up Android"; implicitHeight: 32; onClicked: { if (w.need === "wine") w.run(["pkexec", "/usr/libexec/nexos-helper", "wine-install"], "Asking for permission…", () => w.wine()); else { Sys.spawn(["nexos", "settings", "android"]); w.close() } } } }
}
