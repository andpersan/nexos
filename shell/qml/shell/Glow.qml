import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import "../common"
// The light that shows a screen corner did something
Window {
    id: w
    property string at: "TL"; property real t: 0
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: (at[0] === "T" ? LS.Window.AnchorTop : LS.Window.AnchorBottom) | (at[1] === "L" ? LS.Window.AnchorLeft : LS.Window.AnchorRight)
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-glow"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    width: 150; height: 150; color: "transparent"; visible: false
    function go(c) { an.stop(); at = c; t = 0; visible = true; Sys.inputRegion(w, []); an.start() }
    NumberAnimation { id: an; target: w; property: "t"; from: 0; to: 1; duration: Theme.t(520); easing.type: Easing.OutCubic; onStopped: w.visible = false }
    Repeater { model: 3; Rectangle { required property int index; readonly property real r: Math.max(0, w.t - index * .12) * (150 - index * 18); width: 2 * r; height: 2 * r; radius: r; x: (w.at[1] === "L" ? 0 : w.width) - r; y: (w.at[0] === "T" ? 0 : w.height) - r; color: Theme.a(Theme.accent, .22 * (1 - w.t)); border.width: 1.5; border.color: Theme.a("#FFFFFF", .5 * (1 - w.t)) } }
}
