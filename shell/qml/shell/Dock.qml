import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import "../common"
// The dock. "Along" is the direction the icons run in, "across" is towards the middle of the screen.
Window {
    id: w
    required property var shell
    readonly property string side: Config.dockSide === "left" || Config.dockSide === "right" ? Config.dockSide : "bottom"
    readonly property bool vert: side !== "bottom"
    readonly property string look: Config.dockStyle || "float"            // float, edge (a full bar) or clear
    readonly property bool edge: look === "edge"
    readonly property int gap: Math.max(4, Config.dockGap)
    readonly property int off: edge ? 0 : 7                               // distance from the screen's edge
    // Many open apps on a small screen: the icons shrink so that all of them fit
    readonly property int room: (vert ? Screen.height - 60 : Screen.width) - 40 - seps * 17
    readonly property int size: Math.max(20, Math.min(Config.dockSize, Math.floor(room / Math.max(1, dm.count - seps)) - gap))
    property int seps: 0
    readonly property int cell: size + gap
    readonly property real zoom: Config.dockMagnify && !Theme.still ? Math.max(1, Math.min(Config.dockZoom, 1 + (length - 24 - restTotal) / (cell * 2.7))) : 1  // never longer than the screen
    readonly property bool hide: Config.dockAutohide || (!!shell.win && shell.win.fullscreen)
    readonly property int bar: size + 18                                  // thickness of the bar
    readonly property real length: vert ? height : width
    readonly property real across: vert ? width : height
    property bool peek: false
    LS.Window.layer: LS.Window.LayerTop
    LS.Window.anchors: side === "left" ? LS.Window.AnchorLeft | LS.Window.AnchorTop | LS.Window.AnchorBottom : side === "right" ? LS.Window.AnchorRight | LS.Window.AnchorTop | LS.Window.AnchorBottom : LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: Config.dockAutohide ? 0 : bar + off + (edge ? 0 : 1)
    LS.Window.scope: "nexos-glass-dock"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    readonly property int thick: Math.round(size * Math.max(1.7, zoom)) + (vert ? 230 : 74)
    width: vert ? thick : Screen.width; height: vert ? Screen.height - 30 : thick; visible: true; color: "transparent"

    // ---- contents
    ListModel { id: dm }
    property var centers: []
    property real restTotal: 0
    readonly property bool trashFull: Sys.trashFull
    function sync() {
        const want = [], seen = {}
        for (const id of Config.dockApps) { if (seen[id] || (!Apps.get(id).id)) continue; seen[id] = 1; want.push(["app", id]) }
        if (Sys.live && Apps.get("nexos-install").id && !seen["nexos-install"]) { seen["nexos-install"] = 1; want.push(["app", "nexos-install"]) }
        const extra = []
        for (const x of (Windows ? Windows.list : [])) { const id = Apps.idForWindow(x.appId) || "win:" + x.appId; if (!seen[id]) { seen[id] = 1; extra.push(["app", id]) } }
        if (extra.length) want.push(["sep", "sep1"], ...extra)
        const tail = (Config.dockFolders || []).filter(f => Sys.exists(shell.dirPath(f.p))).map(f => ["dir", "dir:" + f.p]); if (Config.dockTrash !== false) tail.push(["trash", "trash"])
        if (tail.length) want.push(["sep", "sep2"], ...tail)
        for (let i = dm.count - 1; i >= 0; i--) if (!want.some(x => x[1] === dm.get(i).key)) dm.remove(i)
        for (let i = 0; i < want.length; i++) {
            let j = -1; for (let k = i; k < dm.count; k++) if (dm.get(k).key === want[i][1]) { j = k; break }
            if (j < 0) dm.insert(i, { kind: want[i][0], key: want[i][1] }); else if (j !== i) dm.move(j, i, 1)
        }
        seps = want.filter(x => x[0] === "sep").length
        measure()
    }
    function measure() { let x = 0; const c = []; for (let i = 0; i < dm.count; i++) { const n = dm.get(i).kind === "sep" ? 17 : cell; c.push(x + n / 2); x += n } centers = c; restTotal = x; rects.restart() }
    onCellChanged: measure()
    onSideChanged: { region(); rects.restart() }
    onLookChanged: { region(); rects.restart() }
    Timer { id: rects; interval: 220; onTriggered: { // tell windows where their icon is, for the genie effect
        const x0 = (w.length - w.restTotal) / 2, m = w.off + 9
        for (let i = 0; i < dm.count; i++) if (dm.get(i).kind === "app") for (const t of w.shell.windowsOf(dm.get(i).key)) { const a = x0 + w.centers[i] - w.size / 2, c = w.side === "left" ? m : w.across - w.size - m; t.setIconRect(w, w.vert ? c : a, w.vert ? a : c, w.size, w.size) } } }
    Connections { target: Windows; function onListChanged() { w.sync() } }
    Connections { target: Apps; function onChanged() { w.sync() } }
    Connections { target: Config; function onChanged(k) { if (k === "dockApps" || k === "dockTrash" || k === "dockFolders") w.sync() } }
    Component.onCompleted: { sync(); region() }

    // ---- pointer
    property real mp: -9999                                                // where it is, along the dock
    property real mag: 0
    Behavior on mag { NumberAnimation { duration: 130; easing.type: Easing.OutQuad } }
    property int hover: -1
    property real slide: !shell.ready ? 1 : hide && !peek && mag === 0 && !shell.popup.startsWith("dock") ? 1 : 0
    Behavior on slide { NumberAnimation { duration: Theme.t(w.shell.ready && !Config.dockAutohide ? 700 : 260); easing.type: Easing.OutCubic } }
    // Only this part of the see-through window takes clicks. a = along, t = thickness from the screen's edge
    function strip(a, n, t) { return side === "bottom" ? Qt.rect(a, height - t, n, t) : side === "left" ? Qt.rect(0, a, t, n) : Qt.rect(width - t, a, t, n) }
    function region() {
        if (slide > 0.5) { Sys.inputRegion(w, [strip(length / 2 - 300, 600, 3)]); return }
        const t = mag > 0 ? size * (1 + (zoom - 1) * mag) + 19 + off : bar + off, a = vert ? back.y : back.x, n = vert ? back.height : back.width
        Sys.inputRegion(w, [strip(a - 4, n + 8, t)])
    }
    onSlideChanged: region()
    onMagChanged: region()
    onLengthChanged: { region(); rects.restart() }

    Glass { id: back; visible: w.look !== "clear"; radius: w.edge ? 0 : Math.min(22, w.size * .42); border.width: w.edge ? 0 : 1; rimmed: !w.edge
        readonly property real n: w.edge ? w.length : (w.vert ? row.height : row.width) + 18
        readonly property real out: w.off + w.bar + w.slide * -(w.bar + 20)
        width: w.vert ? w.bar : n; height: w.vert ? n : w.bar
        x: w.side === "left" ? out - width : w.side === "right" ? w.width - out : (w.width - width) / 2
        y: w.vert ? (w.height - height) / 2 : w.height - out
        onNChanged: w.region()
        Rectangle { visible: w.edge; color: Theme.line; x: w.side === "left" ? parent.width - 1 : 0; width: w.vert ? 1 : parent.width; height: w.vert ? parent.height : 1 } }
    Grid {
        id: row; columns: w.vert ? 1 : -1; rows: w.vert ? -1 : 1; flow: w.vert ? Grid.TopToBottom : Grid.LeftToRight
        x: w.vert ? 0 : (w.width - width) / 2; y: w.vert ? (w.height - height) / 2 : 0
        Repeater {
            id: rep; model: dm
            Item {
                id: d; required property int index; required property string kind; required property string key
                readonly property var app: { Apps.list; return Apps.get(key) }
                readonly property var wins: { Windows ? Windows.list : 0; return w.shell.windowsOf(key) }
                readonly property bool sep: kind === "sep"
                readonly property string label: kind === "trash" ? "Trash" : kind === "dir" ? w.shell.dirName(key.slice(4)) : app.name || (wins.length ? wins[0].title : key)
                readonly property string icon: kind === "trash" ? (w.trashFull ? "nexos-trash-full" : "nexos-trash") : kind === "dir" ? w.shell.dirIcon(key.slice(4)) : app.icon || (wins.length ? wins[0].appId : "")
                readonly property real dist: Math.abs(w.mp - ((w.length - w.restTotal) / 2 + (w.centers[index] || 0)))
                readonly property real f: 1 + (w.zoom - 1) * w.mag * (Math.cos(Math.PI * Math.min(1, dist / (w.cell * 2.6))) + 1) / 2
                property real born: 0
                Component.onCompleted: born = 1
                Behavior on born { NumberAnimation { duration: Theme.t(w.shell.ready ? 320 : 0); easing.type: Easing.OutBack } }
                // icons spring up one after the other when the desktop appears
                property real rise: w.shell.ready ? 0 : 1
                Behavior on rise { SequentialAnimation { PauseAnimation { duration: Theme.t(260 + d.index * 55) } NumberAnimation { duration: Theme.t(560); easing.type: Easing.OutBack; easing.overshoot: 1.6 } } }
                readonly property real len: (sep ? 17 : w.cell * f) * born
                // puts something of thickness t at distance o from the screen's edge
                function px(t, o) { return w.side === "bottom" ? (width - t) / 2 : w.side === "left" ? o : width - o - t }
                function py(t, o) { return w.vert ? (height - t) / 2 : height - o - t }
                width: w.vert ? w.width : len; height: w.vert ? len : w.height
                Rectangle { visible: d.sep; width: w.vert ? w.size * .72 : 1; height: w.vert ? 1 : w.size * .72; x: d.px(width, w.off + (w.bar - width) / 2 - d.rise * (w.size + 50)); y: d.py(height, w.off + (w.bar - height) / 2 - d.rise * (w.size + 50)); color: Theme.dark ? "#3DFFFFFF" : "#33000000" }
                Item {
                    id: ic; visible: !d.sep; width: w.size * d.f; height: width; property real hop: 0; scale: d.born
                    readonly property real at: w.off + 9 + hop - d.rise * (w.size + 50); x: d.px(width, at); y: d.py(height, at)
                    opacity: drag.key === d.key && drag.out ? .45 : 1
                    AppIcon { anchors.fill: parent; s: w.size * Math.max(1.2, w.zoom); width: parent.width; height: parent.height; icon: d.icon }
                    Rectangle { anchors.fill: parent; anchors.margins: parent.width * .06; radius: width * .24; color: "#000000"; opacity: ma.pressed && w.hover === d.index && !drag.key ? .28 : 0 }
                    SequentialAnimation on hop { running: !!w.shell.bouncing[d.key] && !Theme.still; loops: Animation.Infinite; alwaysRunToEnd: true
                        NumberAnimation { to: w.size * .52; duration: 280; easing.type: Easing.OutQuad } NumberAnimation { to: 0; duration: 300; easing.type: Easing.InQuad } PauseAnimation { duration: 60 } }
                }
                Rectangle { // marks an open app
                    readonly property bool line: Config.dockMark === "line"; readonly property bool front: d.wins.some(x => x.active)
                    visible: d.wins.length > 0 && !d.sep && Config.dockMark !== "none"; opacity: d.rise > .5 ? 0 : 1; radius: 2.3
                    readonly property real a: line ? (front ? w.size * .5 : w.size * .22) : 4.5; readonly property real t: line ? 3 : 4.5
                    width: w.vert ? t : a; height: w.vert ? a : t; color: line ? (front ? Theme.accent : Theme.a(Theme.text, .5)) : Theme.dark || w.look === "clear" ? "#D9FFFFFF" : "#A6000000"
                    x: d.px(width, w.off + (line ? 2 : 2.5)); y: d.py(height, w.off + (line ? 2 : 2.5)) }
                Rectangle { // name bubble
                    visible: opacity > 0; opacity: w.hover === d.index && !d.sep && !w.shell.popup && !drag.key ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 90 } }
                    width: Math.min(210, lt.implicitWidth + 22); height: 27; radius: 8; color: Theme.dark ? "#EB2B2F3A" : "#F2FBFCFE"; border.width: 1; border.color: Theme.rim
                    x: w.side === "bottom" ? (d.width - width) / 2 : w.side === "left" ? ic.x + ic.width + 10 : ic.x - width - 10; y: w.vert ? (d.height - height) / 2 : ic.y - height - 9
                    Txt { id: lt; anchors.centerIn: parent; width: Math.min(implicitWidth, 190); text: d.label; font.weight: Font.Medium }
                }
            }
        }
    }
    DropArea { // things dragged out of Files: onto an app opens them with it, onto the Trash throws them away, a folder anywhere else stays in the dock
        id: da; anchors.fill: parent; keys: ["text/uri-list"]
        function files(d) { return d.urls.map(u => decodeURIComponent(String(u))).filter(u => u.startsWith("file:///")).map(u => u.slice(7).replace(/(.)\/+$/, "$1")) }
        function on(d) { w.mp = ma.al(d); if (w.slide < .5) w.mag = 1; else w.peek = true; w.hover = ma.pick(ma.al(d)) }
        function done() { w.hover = -1; w.mag = 0; w.peek = false }
        onEntered: d => { w.peek = true; on(d) } onPositionChanged: d => on(d); onExited: done()
        onDropped: d => { const l = files(d), i = ma.pick(ma.al(d)), it = i >= 0 ? rep.itemAt(i) : null; done(); if (!l.length) return; d.accept(Qt.CopyAction)
            if (it && it.kind === "trash") { Sys.run(["gio", "trash", "--"].concat(l), c => { if (Config.uiSounds) Sys.sound(c ? "notify" : "trash") }); return }
            const dirs = l.filter(f => Sys.exists(f + "/."))
            if (it && it.kind === "app" && !it.key.startsWith("win:") && it.key !== "nexos-launcher" && !dirs.length) { w.shell.start(it.key, l); return }
            const have = Config.dockFolders || [], add = dirs.map(f => f === Sys.home ? "." : f.startsWith(Sys.home + "/") ? f.slice(Sys.home.length + 1) : f).filter(p => !have.some(x => x.p === p)); if (add.length) Config.set("dockFolders", have.concat(add.map(p => ({ p: p, v: "auto" }))))
        } }
    QtObject { id: drag; property string key: ""; property bool out: false; property real sx: 0; property real sy: 0 }
    MouseArea {
        id: ma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        function al(e) { return w.vert ? e.y : e.x }
        function pick(p) { const q = p - (w.vert ? row.y : row.x); for (let i = 0; i < rep.count; i++) { const it = rep.itemAt(i); if (!it) continue; const a = w.vert ? it.y : it.x; if (q >= a && q < a + it.len) return i } return -1 }
        onEntered: { w.peek = true; if (w.slide < .5) w.mag = 1 }
        onExited: { if (!pressed) { w.peek = false; w.mag = 0; w.hover = -1 } }
        onPositionChanged: e => {
            w.mp = al(e); if (w.slide < .5) w.mag = 1; w.hover = pick(al(e))
            if (pressed && !drag.key && pressedButtons & Qt.LeftButton && Math.abs(e.x - drag.sx) + Math.abs(e.y - drag.sy) > 14) { const i = pick(w.vert ? drag.sy : drag.sx); if (i >= 0 && Config.dockApps.indexOf(dm.get(i).key) >= 0) drag.key = dm.get(i).key }
            if (drag.key) { const far = w.side === "bottom" ? w.height - e.y : w.side === "left" ? e.x : w.width - e.x; drag.out = far > w.size * 1.6 + 30; const j = w.hover
                if (!drag.out && j >= 0 && dm.get(j).kind === "app" && dm.get(j).key !== drag.key) { const l = Config.dockApps.slice(), to = l.indexOf(dm.get(j).key), from = l.indexOf(drag.key); if (to >= 0 && from >= 0) { l.splice(from, 1); l.splice(to, 0, drag.key); Config.set("dockApps", l) } } }
        }
        onPressed: e => { drag.sx = e.x; drag.sy = e.y }
        onReleased: e => { if (drag.key) { if (drag.out) { Config.set("dockApps", Config.dockApps.filter(x => x !== drag.key)); if (Config.uiSounds) Sys.sound("trash") } }
            dragEnd.restart(); if (!containsMouse) { w.peek = false; w.mag = 0; w.hover = -1 } }
        Timer { id: dragEnd; interval: 1; onTriggered: { drag.key = ""; drag.out = false } }
        onClicked: e => {
            if (drag.key) return
            const i = pick(al(e)), it = i >= 0 ? rep.itemAt(i) : null
            if (!it || it.sep) { if (e.button === Qt.RightButton) w.shell.toggle("dock", al(e), { key: "", kind: "dock" }); return }
            const mid = it.mapToItem(null, it.width / 2, it.height / 2)
            if (e.button === Qt.RightButton) { w.shell.toggle("dock", w.vert ? mid.y : mid.x, { key: it.key, kind: it.kind }); return }
            w.shell.popup = ""
            if (it.kind === "trash") { Sys.spawn(["thunar", "trash:///"]); return }
            if (it.kind === "dir") { w.shell.stack(it.key.slice(4), w.vert ? mid.y : mid.x); return }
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
