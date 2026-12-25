import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import Nexos.Native
import "../common"
// The startup reveal. It picks up exactly where the boot screen left off: the glowing mark on dark blue.
Window {
    id: w
    required property var shell
    property real hole: 0        // the opening in the dark, as a fraction of the screen diagonal
    property real glow: 0
    readonly property real diag: Math.hypot(width, height)
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-intro"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    width: Screen.width; height: Screen.height; color: "transparent"; visible: false
    function play() { shell.ready = false; hole = 0; glow = 0; mark.scale = 1; mark.opacity = 1; mark.draw = 1; hello.opacity = 0; visible = true; anim.restart() }
    readonly property bool soft: mark.GraphicsInfo.api === GraphicsInfo.Software
    Loader { anchors.fill: parent; active: w.visible && w.soft; sourceComponent: Iris { hole: w.hole } }
    Item { visible: !w.soft; anchors.fill: parent
        Rectangle { // dark sheet with a growing round opening
            anchors.centerIn: parent; readonly property real b: w.diag; readonly property real d: w.hole * w.diag * 1.06
            width: d + 2 * b; height: width; radius: width / 2; color: w.hole > 0 ? "transparent" : "#0A1020"; border.width: b; border.color: "#0A1020"; antialiasing: true
        }
        Repeater { // rings of light that ride the edge of the opening
            model: [["#5CF2C8", 0.000, 5], ["#38A8FF", 0.060, 4], ["#7A6BFF", 0.125, 3]]
            Rectangle { required property var modelData; anchors.centerIn: parent; width: Math.max(0, w.hole * w.diag * 1.06 - modelData[1] * w.diag * Math.min(1, w.hole * 3)); height: width; radius: width / 2; color: "transparent"; border.width: modelData[2] + 9 * w.hole; border.color: modelData[0]; opacity: w.hole > 0.01 ? .85 * (1 - w.hole) : 0; antialiasing: true }
        }
    }
    Image { source: "qrc:/logo/glow.png"; anchors.centerIn: parent; width: 620; height: 620; opacity: w.glow * (1 - w.hole); scale: .6 + w.glow * .4 }
    Logo { id: mark; aurora: true; width: 150; height: 150; anchors.centerIn: parent }
    Text { id: hello; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height / 2 + 112; text: Sys.live ? "Welcome to Nexos" : "Welcome back"; color: "#E8F0FF"; font.family: Theme.font; font.pixelSize: 24; font.weight: Font.Medium; opacity: 0 }
    SequentialAnimation {
        id: anim
        PauseAnimation { duration: 200 }
        ScriptAction { script: if (Config.startupSound) Sys.sound("startup") }
        ParallelAnimation {
            SequentialAnimation { NumberAnimation { target: mark; property: "scale"; to: .9; duration: 260; easing.type: Easing.InOutQuad } NumberAnimation { target: mark; property: "scale"; to: 1.12; duration: 420; easing.type: Easing.OutBack } }
            NumberAnimation { target: w; property: "glow"; from: 0; to: 1; duration: 680; easing.type: Easing.OutCubic }
            SequentialAnimation { PauseAnimation { duration: 180 } NumberAnimation { target: hello; property: "opacity"; to: 1; duration: 380 } }
        }
        PauseAnimation { duration: 420 }
        ParallelAnimation {
            NumberAnimation { target: w; property: "hole"; from: 0; to: 1; duration: 1050; easing.type: Easing.InOutCubic }
            NumberAnimation { target: mark; property: "scale"; to: 2.6; duration: 620; easing.type: Easing.InCubic }
            NumberAnimation { target: mark; property: "opacity"; to: 0; duration: 480; easing.type: Easing.InQuad }
            NumberAnimation { target: hello; property: "opacity"; to: 0; duration: 220 }
            SequentialAnimation { PauseAnimation { duration: 430 } ScriptAction { script: w.shell.ready = true } }
        }
        ScriptAction { script: { w.visible = false; if (!Config.welcomeDone) Sys.spawn(["nexos", "welcome"]) } }
    }
}
