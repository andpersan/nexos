import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import "../common"
Window {
    id: w
    required property var shell
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorRight
    LS.Window.exclusionZone: 0
    LS.Window.scope: "nexos-glass-toast"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    width: 372; height: 520; color: "transparent"; visible: tm.count > 0 && shell.popup !== "notes" && shell.popup !== "control"
    ListModel { id: tm; dynamicRoles: false }
    property var data_: ({})
    function add(n) { data_[n.id] = n; for (let i = 0; i < tm.count; i++) if (tm.get(i).nid === n.id) { tm.remove(i); break } tm.insert(0, { nid: n.id }); while (tm.count > 4) tm.remove(tm.count - 1); reg.restart() }
    function drop(id) { for (let i = 0; i < tm.count; i++) if (tm.get(i).nid === id) tm.remove(i); reg.restart() }
    Timer { id: reg; interval: 30; onTriggered: Sys.inputRegion(w, [Qt.rect(0, 0, w.width, Math.min(w.height, col.height + 20))]) }
    onVisibleChanged: reg.restart()
    Column {
        id: col; x: 6; y: 10; width: 352; spacing: 9; onHeightChanged: reg.restart()
        add: Transition { NumberAnimation { property: "x"; from: 380; to: 0; duration: Theme.t(420); easing.type: Easing.OutBack; easing.overshoot: .7 } }
        move: Transition { NumberAnimation { property: "y"; duration: Theme.t(260); easing.type: Easing.OutCubic } }
        Repeater { model: tm
            Note { id: nn; required property int nid; note: w.data_[nid] || ({}); shell: w.shell; width: col.width
                function leave() { out.start() }
                onGone: out.start()
                Timer { interval: nn.note.urgency === 2 ? 3600000 : nn.note.timeout > 0 ? nn.note.timeout : 5500; running: true; onTriggered: out.start() }
                ParallelAnimation { id: out; NumberAnimation { target: nn; property: "x"; to: 380; duration: Theme.t(260); easing.type: Easing.InCubic } NumberAnimation { target: nn; property: "opacity"; to: 0; duration: Theme.t(260) } onFinished: w.drop(nn.nid) } } }
    }
}
