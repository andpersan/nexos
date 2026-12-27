import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import Nexos.Native
import "../common"
// A child's screen time is over. nexos-people signs them out a few minutes later, whatever happens here.
Window {
    id: w
    required property var shell
    property bool asking: false; property string note: ""; property int rest: 0
    readonly property var up: shell.timeUp || ({}); readonly property bool bed: up.why === "bed" || up.why === "early"
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-time"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityExclusive
    width: Screen.width; height: Screen.height; color: "transparent"; visible: !asking
    function close() { visible = false; shell.sheetGone(w) }
    Timer { interval: 500; repeat: true; triggeredOnStart: true; running: true; onTriggered: w.rest = Math.max(0, Math.round(((w.up.till || 0) - Date.now()) / 1000)) }
    // the password window can't be in front of this, so this steps aside for it, but not for long
    Timer { id: back; interval: 90000; onTriggered: w.asking = false }
    function ask(m) { asking = true; note = ""; back.restart(); Sys.run(["pkexec", "/usr/libexec/nexos-helper", "time-more", Sys.user, String(m)], c => { back.stop(); w.asking = false; w.note = c ? "That didn't work. An administrator's password is needed." : "One moment…" }) }
    Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: w.bed ? "#1A1240" : "#0F2A5C" } GradientStop { position: 1; color: w.bed ? "#3B2370" : "#2467C9" } } opacity: 0; NumberAnimation on opacity { to: 1; duration: Theme.t(500) }
        Repeater { model: w.bed && !Theme.still ? 40 : 0; Rectangle { required property int index; readonly property real q: Math.abs(Math.sin(index * 78.233) * 43758.5) % 1; readonly property real r: Math.abs(Math.sin(index * 12.9898) * 43758.5) % 1; x: q * w.width; y: r * w.height * .7; width: 2 + q * 2; height: width; radius: width / 2; color: "#FFFFFF"; opacity: .3 + r * .6 } } }
    MouseArea { anchors.fill: parent; hoverEnabled: true }
    Column { anchors.centerIn: parent; spacing: 16
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: w.bed ? "🌙" : "⏳"; font.family: "Noto Color Emoji"; font.pixelSize: 88 }
        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: w.up.why === "early" ? "It's still too early" : w.bed ? "Bedtime" : "That's it for today"; color: "#FFFFFF"; font.pixelSize: 42; font.weight: Font.Bold }
        Txt { anchors.horizontalCenter: parent.horizontalCenter; horizontalAlignment: Text.AlignHCenter; color: "#D6E2FF"; font.pixelSize: 17; text: w.bed ? "The computer is resting now. See you later!" : "Your screen time is used up. See you tomorrow!" }
        Txt { anchors.horizontalCenter: parent.horizontalCenter; color: "#B9CBF5"; font.pixelSize: 14; text: "Signing out in " + Math.floor(w.rest / 60) + ":" + ("0" + w.rest % 60).slice(-2) + ". Your open windows close then." }
        Item { width: 1; height: 8 }
        Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 12; Repeater { model: [[15, "15 more minutes"], [60, "One more hour"], [0, "Log out"]]; Rectangle { id: b; required property var modelData; width: bt.implicitWidth + 40; height: 44; radius: 22; color: bm.containsMouse ? "#4DFFFFFF" : "#2EFFFFFF"; Txt { id: bt; anchors.centerIn: parent; text: b.modelData[1]; color: "#FFFFFF"; font.pixelSize: 14; font.weight: Font.DemiBold } MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: b.modelData[0] ? w.ask(b.modelData[0]) : w.shell.doPower("logout") } } } }
        Txt { anchors.horizontalCenter: parent.horizontalCenter; color: "#B9CBF5"; font.pixelSize: 12; text: w.note || "More time needs a parent's password." } }
}
