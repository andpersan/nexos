import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import "../common"
// A panel over the desktop that exists only while it's open. Click next to it, or press Esc, and it's gone.
Window {
    id: w
    required property var shell
    default property alias content: box.data
    property alias panel: box
    property bool open: true
    property real on: 0
    property var after: null                // runs once the panel is gone and the keyboard is back where it was
    signal shown()
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-glass-sheet"
    LS.Window.keyboardInteractivity: open ? LS.Window.KeyboardInteractivityExclusive : LS.Window.KeyboardInteractivityNone
    width: Screen.width; height: Screen.height; color: "transparent"; visible: true
    Component.onCompleted: { on = 1; shown() }
    Behavior on on { NumberAnimation { duration: Theme.t(w.open ? 200 : 120); easing.type: w.open ? Easing.OutBack : Easing.InCubic; easing.overshoot: .7 } }
    function close(then) { if (!open) return; after = then || null; open = false; on = 0; bye.start() }
    Timer { id: bye; interval: Theme.t(140) + 20; onTriggered: { w.visible = false; const f = w.after; w.shell.sheetGone(w); if (f) w.shell.soon(f) } }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: w.close() }
    Glass { id: box; anchors.horizontalCenter: parent.horizontalCenter; y: Math.max(40, (parent.height - height) * .42); radius: 20; opacity: w.on; scale: .95 + .05 * w.on; color: Theme.solid ? Theme.glass : Theme.dark ? "#D11E212A" : "#D6F6F8FC"; MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons } }
    Shortcut { sequences: ["Escape"]; onActivated: w.close() }
}
