import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import "../common"
Window {
    id: w
    property string what: "volume"
    property real on: 0
    function show(k) { what = k; on = 1; t.restart() }
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop
    LS.Window.margins.top: 14
    LS.Window.exclusionZone: 0
    LS.Window.scope: "nexos-glass-osd"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    width: 260; height: 56; color: "transparent"; visible: on > 0
    Behavior on on { NumberAnimation { duration: Theme.t(180); easing.type: Easing.OutCubic } }
    Timer { id: t; interval: 1300; onTriggered: w.on = 0 }
    Component.onCompleted: Sys.inputRegion(w, [])
    Glass { anchors.fill: parent; radius: 28; opacity: w.on; scale: .9 + .1 * w.on
        Sym { x: 20; anchors.verticalCenter: parent.verticalCenter; s: 21; name: w.what === "sun" ? "sun" : Sys.muted || Sys.volume === 0 ? "volume-mute" : Sys.volume < 45 ? "volume-low" : "volume" }
        Bar { x: 54; width: parent.width - 78; height: 7; anchors.verticalCenter: parent.verticalCenter; fill: Theme.text; value: w.what === "sun" ? Sys.brightness / 100 : Sys.muted ? 0 : Sys.volume / 100 } }
}
