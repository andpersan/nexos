import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import org.kde.layershell as LS
import "../common"
// What's inside a folder of the dock: the newest things fan out of its icon, or show up as a grid.
Window {
    id: w
    required property var shell
    readonly property var dock: shell.dock
    readonly property var dir: shell.stackDir          // { p, v }
    readonly property string path: shell.dirPath(dir.p)
    readonly property real at: shell.stackAt           // the middle of the icon, along the dock
    readonly property int edge: dock.bar + dock.off
    property var all: []
    property bool open: true
    property real on: 0
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-glass-stack"
    LS.Window.keyboardInteractivity: open ? LS.Window.KeyboardInteractivityExclusive : LS.Window.KeyboardInteractivityNone
    width: Screen.width; height: Screen.height; color: "transparent"; visible: true
    Component.onCompleted: Sys.run(["find", path, "-mindepth", "1", "-maxdepth", "1", "-not", "-name", ".*", "-not", "-name", "*.part", "-not", "-name", "*.crdownload", "-printf", "%T@\t%Y\t%f\n"], (c, o) => {
        w.all = o.split("\n").filter(x => x).map(x => { const f = x.split("\t"); return { t: Number(f[0]), dir: f[1] === "d", name: f.slice(2).join("\t") } }).sort((a, b) => b.t - a.t).slice(0, 120); w.on = 1 })
    Behavior on on { NumberAnimation { duration: Theme.t(w.open ? 330 : 140); easing.type: w.open ? Easing.OutBack : Easing.InCubic; easing.overshoot: .8 } }
    function close() { if (!open) return; open = false; on = 0; bye.start() }
    Timer { id: bye; interval: Theme.t(150) + 20; onTriggered: { w.visible = false; w.shell.sheetGone(w) } }
    function use(f) { close(); Sys.spawn(["xdg-open", f ? path + "/" + f.name : path]) }
    function icon(f) { const e = f.name.split(".").pop().toLowerCase(); return f.dir ? "folder" : /^(png|jpe?g|webp|gif|svg|bmp)$/.test(e) ? path + "/" + f.name : ({ pdf: "application-pdf", txt: "text-x-generic", md: "text-x-generic", mp3: "audio-x-generic", ogg: "audio-x-generic", wav: "audio-x-generic", flac: "audio-x-generic", mp4: "video-x-generic", mkv: "video-x-generic", webm: "video-x-generic", zip: "package-x-generic", gz: "package-x-generic", xz: "package-x-generic", apk: "application-vnd.android.package-archive", exe: "application-x-executable", msi: "application-x-executable", appimage: "application-x-executable", deb: "package-x-generic", iso: "media-optical", docx: "x-office-document", odt: "x-office-document", xlsx: "x-office-spreadsheet", ods: "x-office-spreadsheet", pptx: "x-office-presentation", odp: "x-office-presentation", html: "text-html" })[e] || "unknown" }
    readonly property int fit: Math.min(8, Math.floor((height - edge - 130) / 62))
    readonly property bool fan: dir.v === "fan" || (dir.v !== "grid" && !dock.vert && all.length <= fit) ? !dock.vert && all.length > 0 : false
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: w.close() }
    Item { anchors.fill: parent; focus: true; Keys.onEscapePressed: w.close() }
    // ---- the fan
    readonly property real bend: at + 330 > width ? -1 : 1
    Repeater { model: w.fan ? w.all.slice(0, w.fit).concat([{ more: true, name: w.all.length > w.fit ? w.all.length - w.fit + " more in Files" : "Open in Files" }]) : []
        Item { id: f; required property var modelData; required property int index
            readonly property real k: Math.max(0, Math.min(1.12, w.on * (1 + index * .05)))
            x: w.at + w.bend * index * index * 1.9 * k; y: w.height - w.edge - 12 - (index * 62 + 32) * k; opacity: Math.min(1, w.on * 1.6); rotation: w.bend * index * 1.15 * k; width: 0; height: 0
            AppIcon { visible: !f.modelData.more; x: -26; y: -26; s: 52; icon: f.modelData.more ? "" : w.icon(f.modelData); scale: m.pressed ? .9 : 1 }
            Rectangle { visible: !!f.modelData.more; x: -21; y: -21; width: 42; height: 42; radius: 21; color: Theme.dark ? "#F03A3F4D" : "#F5FFFFFF"; border.width: 1; border.color: Theme.rim; Sym { anchors.centerIn: parent; name: "folder"; s: 19 } }
            Rectangle { id: lb; readonly property bool leftSide: w.bend > 0; x: leftSide ? -36 - width : 36; y: -14; width: ltx.width + 20; height: 28; radius: 9; color: m.containsMouse ? Theme.accent : Theme.dark ? "#F02B2F3A" : "#F5FBFCFE"; border.width: 1; border.color: Theme.rim; Txt { id: ltx; anchors.centerIn: parent; width: Math.min(implicitWidth, 250); elide: Text.ElideMiddle; text: f.modelData.name; font.weight: Font.Medium; color: m.containsMouse ? "#FFFFFF" : Theme.text } }
            MouseArea { id: m; x: lb.leftSide ? lb.x : -30; y: -30; width: lb.width + 66; height: 60; hoverEnabled: true; onClicked: w.use(f.modelData.more ? null : f.modelData) } } }
    // ---- the grid
    Glass { id: gd; visible: !w.fan && w.on > 0; opacity: Math.min(1, w.on); scale: .9 + .1 * w.on; radius: 20; color: Theme.solid ? Theme.glass : Theme.dark ? "#D11E212A" : "#D6F6F8FC"
        transformOrigin: w.dock.vert ? (w.dock.side === "left" ? Item.Left : Item.Right) : Item.Bottom
        readonly property int cols: Math.max(3, Math.min(6, w.all.length)); readonly property int rows: Math.max(1, Math.min(Math.floor((w.height - w.edge - 170) / 108), Math.ceil(w.all.length / cols)))
        width: cols * 104 + 24; height: rows * 108 + 64
        x: w.dock.vert ? (w.dock.side === "left" ? w.edge + 12 : w.width - w.edge - 12 - width) : Math.max(10, Math.min(w.width - width - 10, w.at - width / 2)); y: w.dock.vert ? Math.max(40, Math.min(w.height - height - 10, w.height - w.dock.height + w.at - height / 2)) : w.height - w.edge - 12 - height
        MouseArea { anchors.fill: parent }
        Txt { x: 18; y: 15; text: w.shell.dirName(w.dir.p); font.pixelSize: 15; font.weight: Font.DemiBold }
        Btn { anchors.right: parent.right; anchors.rightMargin: 12; y: 10; flat: true; text: "Open in Files"; onClicked: w.use(null) }
        Txt { visible: !w.all.length; y: 90; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "Nothing in here yet"; color: Theme.sub }
        GridView { x: 12; y: 50; width: parent.width - 24; height: parent.height - 58; clip: true; cellWidth: 104; cellHeight: 108; model: w.all; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {}
            delegate: Item { id: g; required property var modelData; width: 104; height: 108
                Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 12; color: gm.containsMouse ? Theme.hover : "transparent" }
                AppIcon { x: 24; y: 9; s: 56; icon: w.icon(g.modelData); scale: gm.pressed ? .92 : 1 }
                Txt { x: 6; y: 69; width: 92; horizontalAlignment: Text.AlignHCenter; text: g.modelData.name; font.pixelSize: 11; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; onClicked: w.use(g.modelData) } } } }
}
