import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import "../common"
Window {
    id: w
    required property var shell
    readonly property int size: Config.dockSize
    readonly property int cell: size + 12
    readonly property real zoom: Config.dockMagnify && !Theme.still ? Config.dockZoom : 1
    readonly property bool hide: Config.dockAutohide || (!!shell.win && shell.win.fullscreen)
    property bool peek: false
    LS.Window.layer: LS.Window.LayerTop
    LS.Window.anchors: LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: Config.dockAutohide ? 0 : size + 26
    LS.Window.scope: "nexos-glass-dock"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    width: Screen.width; height: Math.round(size * Math.max(1.7, Config.dockZoom)) + 74; visible: true; color: "transparent"

    // ---- contents
    ListModel { id: dm }
    property var centers: []
    property real restTotal: 0
    property bool trashFull: false
    function widthOf(kind) { return kind === "sep" ? 17 : cell }
    function sync() {
        const want = [], seen = {}
        for (const id of Config.dockApps) { if (seen[id] || (!Apps.get(id).id)) continue; seen[id] = 1; want.push(["app", id]) }
        if (Sys.live && Apps.get("nexos-install").id && !seen["nexos-install"]) { seen["nexos-install"] = 1; want.push(["app", "nexos-install"]) }
        const extra = []
        for (const x of (Windows ? Windows.list : [])) { const id = Apps.idForWindow(x.appId) || "win:" + x.appId; if (!seen[id]) { seen[id] = 1; extra.push(["app", id]) } }
        if (extra.length) want.push(["sep", "sep1"], ...extra)
        want.push(["sep", "sep2"], ["trash", "trash"])
        for (let i = dm.count - 1; i >= 0; i--) if (!want.some(x => x[1] === dm.get(i).key)) dm.remove(i)
        for (let i = 0; i < want.length; i++) {
            let j = -1; for (let k = i; k < dm.count; k++) if (dm.get(k).key === want[i][1]) { j = k; break }
            if (j < 0) dm.insert(i, { kind: want[i][0], key: want[i][1] }); else if (j !== i) dm.move(j, i, 1)
        }
        measure()
    }
    function measure() { let x = 0; const c = []; for (let i = 0; i < dm.count; i++) { const n = widthOf(dm.get(i).kind); c.push(x + n / 2); x += n } centers = c; restTotal = x; rects.restart() }
    onSizeChanged: measure()
    Timer { id: rects; interval: 220; onTriggered: { // tell windows where their icon is, for the genie effect
        const x0 = (w.width - w.restTotal) / 2
        for (let i = 0; i < dm.count; i++) if (dm.get(i).kind === "app") for (const t of w.shell.windowsOf(dm.get(i).key)) t.setIconRect(w, x0 + w.centers[i] - w.size / 2, w.height - w.size - 16, w.size, w.size) } }
    Connections { target: Windows; function onListChanged() { w.sync() } }
    Connections { target: Apps; function onChanged() { w.sync() } }
    Connections { target: Config; function onChanged(k) { if (k === "dockApps") w.sync() } }
    Timer { interval: 4000; running: true; repeat: true; triggeredOnStart: true; onTriggered: Sys.run(["sh", "-c", "ls -A \"$HOME/.local/share/Trash/files\" 2>/dev/null | head -1"], (c, o) => w.trashFull = o.trim() !== "") }
    Component.onCompleted: { sync(); region() }

    // ---- pointer
    property real mx: -9999
    property real mag: 0
    Behavior on mag { NumberAnimation { duration: 130; easing.type: Easing.OutQuad } }
    property int hover: -1
    property real slide: !shell.ready ? 1 : hide && !peek && mag === 0 && !shell.popup.startsWith("dock") ? 1 : 0
    Behavior on slide { NumberAnimation { duration: Theme.t(w.shell.ready && !Config.dockAutohide ? 700 : 260); easing.type: Easing.OutCubic } }
    function region() {
        if (slide > 0.5) { Sys.inputRegion(w, [Qt.rect(width / 2 - 300, height - 3, 600, 3)]); return }
        const h = mag > 0 ? size * (1 + (zoom - 1) * mag) + 26 : size + 24
        Sys.inputRegion(w, [Qt.rect(back.x - 4, height - h, back.width + 8, h)])
    }
    onSlideChanged: region()
    onMagChanged: region()
    onWidthChanged: { region(); rects.restart() }

    Glass { id: back; radius: Math.min(22, w.size * .42); height: w.size + 18; width: row.width + 18; x: (w.width - width) / 2; y: w.height - height - 7 + w.slide * (height + 20); onWidthChanged: w.region() }
    Row {
        id: row; x: (w.width - width) / 2; anchors.bottom: back.bottom; anchors.bottomMargin: 0; height: w.height
        Repeater {
            id: rep; model: dm
            Item {
                id: d; required property int index; required property string kind; required property string key
                readonly property var app: { Apps.list; return Apps.get(key) }
                readonly property var wins: { Windows ? Windows.list : 0; return w.shell.windowsOf(key) }
                readonly property bool sep: kind === "sep"
                readonly property string label: kind === "trash" ? "Trash" : app.name || (wins.length ? wins[0].title : key)
                readonly property string icon: kind === "trash" ? (w.trashFull ? "nexos-trash-full" : "nexos-trash") : app.icon || (wins.length ? wins[0].appId : "")
                readonly property real dist: Math.abs(w.mx - ((w.width - w.restTotal) / 2 + (w.centers[index] || 0)))
                readonly property real f: 1 + (w.zoom - 1) * w.mag * (Math.cos(Math.PI * Math.min(1, dist / (w.cell * 2.6))) + 1) / 2
                property real born: 0
                Component.onCompleted: born = 1
                Behavior on born { NumberAnimation { duration: Theme.t(w.shell.ready ? 320 : 0); easing.type: Easing.OutBack } }
                // icons spring up one after the other when the desktop appears
                property real rise: w.shell.ready ? 0 : 1
                Behavior on rise { SequentialAnimation { PauseAnimation { duration: Theme.t(260 + d.index * 55) } NumberAnimation { duration: Theme.t(560); easing.type: Easing.OutBack; easing.overshoot: 1.6 } } }
                width: (sep ? w.widthOf("sep") : w.cell * f) * born; height: w.height
                Rectangle { visible: d.sep; width: 1; height: w.size * .72; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 9 + w.size * .16; color: Theme.dark ? "#3DFFFFFF" : "#33000000" }
                Item {
                    id: ic; visible: !d.sep; width: w.size * d.f; height: width; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
                    anchors.bottomMargin: 10 + hop - d.rise * (w.size + 50); property real hop: 0; scale: d.born
                    opacity: drag.key === d.key && drag.out ? .45 : 1
                    AppIcon { anchors.fill: parent; s: w.size * Math.max(1.2, w.zoom); width: parent.width; height: parent.height; icon: d.icon }
                    Rectangle { anchors.fill: parent; anchors.margins: parent.width * .06; radius: width * .24; color: "#000000"; opacity: ma.pressed && w.hover === d.index && !drag.key ? .28 : 0 }
                    SequentialAnimation on hop { running: !!w.shell.bouncing[d.key] && !Theme.still; loops: Animation.Infinite; alwaysRunToEnd: true
                        NumberAnimation { to: w.size * .52; duration: 280; easing.type: Easing.OutQuad } NumberAnimation { to: 0; duration: 300; easing.type: Easing.InQuad } PauseAnimation { duration: 60 } }
                }
                Rectangle { visible: d.wins.length > 0 && !d.sep; width: 4.5; height: 4.5; radius: 2.3; color: Theme.dark ? "#D9FFFFFF" : "#A6000000"; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 3.5; opacity: d.rise > .5 ? 0 : 1 }
                Rectangle { // name bubble
                    visible: opacity > 0; opacity: w.hover === d.index && !d.sep && !w.shell.popup && !drag.key ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 90 } }
                    anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: ic.top; anchors.bottomMargin: 9; width: lt.implicitWidth + 22; height: 27; radius: 8; color: Theme.dark ? "#EB2B2F3A" : "#F2FBFCFE"; border.width: 1; border.color: Theme.rim
                    Txt { id: lt; anchors.centerIn: parent; text: d.label; font.weight: Font.Medium; elide: Text.ElideNone }
                }
            }
        }
    }
    QtObject { id: drag; property string key: ""; property bool out: false; property real sx: 0; property real sy: 0 }
    MouseArea {
        id: ma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        function pick(x) { const p = mapToItem(row, x, 0).x; let a = 0; for (let i = 0; i < rep.count; i++) { const it = rep.itemAt(i); if (!it) continue; if (p >= it.x && p < it.x + it.width) return i } return -1 }
        onEntered: { w.peek = true; if (w.slide < .5) w.mag = 1 }
        onExited: { if (!pressed) { w.peek = false; w.mag = 0; w.hover = -1 } }
        onPositionChanged: e => {
            w.mx = e.x; if (w.slide < .5) w.mag = 1; w.hover = pick(e.x)
            if (pressed && !drag.key && pressedButtons & Qt.LeftButton && Math.abs(e.x - drag.sx) + Math.abs(e.y - drag.sy) > 14) { const i = pick(drag.sx); if (i >= 0 && Config.dockApps.indexOf(dm.get(i).key) >= 0) drag.key = dm.get(i).key }
            if (drag.key) { drag.out = e.y < w.height - w.size * 1.6 - 30; const j = w.hover
                if (!drag.out && j >= 0 && dm.get(j).kind === "app" && dm.get(j).key !== drag.key) { const l = Config.dockApps.slice(), to = l.indexOf(dm.get(j).key), from = l.indexOf(drag.key); if (to >= 0 && from >= 0) { l.splice(from, 1); l.splice(to, 0, drag.key); Config.set("dockApps", l) } } }
        }
        onPressed: e => { drag.sx = e.x; drag.sy = e.y }
        onReleased: e => { if (drag.key) { if (drag.out) { Config.set("dockApps", Config.dockApps.filter(x => x !== drag.key)); if (Config.uiSounds) Sys.sound("trash") } }
            dragEnd.restart(); if (!containsMouse) { w.peek = false; w.mag = 0; w.hover = -1 } }
        Timer { id: dragEnd; interval: 1; onTriggered: { drag.key = ""; drag.out = false } }
        onClicked: e => {
            const i = pick(e.x); if (i < 0 || drag.key) return
            const it = rep.itemAt(i); if (it.sep) return
            const cx = it.mapToItem(null, it.width / 2, 0).x
            if (e.button === Qt.RightButton) { w.shell.toggle("dock", cx, { key: it.key, kind: it.kind }); return }
            w.shell.popup = ""
            if (it.kind === "trash") { Sys.spawn(["thunar", "trash:///"]); return }
            if (it.key === "nexos-launcher") { w.shell.command("launcher"); return }
            w.shell.launcher = false; w.shell.search = false
            const ws = it.wins
            if (!ws.length || e.button === Qt.MiddleButton) { w.shell.start(it.key); return }
            const act = ws.find(x => x.active)
            if (act && ws.length === 1 && Config.clickMinimize) act.setMinimized(true)
            else if (act) ws[(ws.indexOf(act) + 1) % ws.length].activate()
            else for (const x of ws) x.activate()
        }
    }
}
