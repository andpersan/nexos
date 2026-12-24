import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import "../common"
Window {
    id: w
    required property var shell
    property real on: shell.power ? 1 : 0
    property string kind: "shutdown"
    Connections { target: w.shell; function onPowerChanged() { if (w.shell.power) { w.kind = w.shell.power; w.left = 60 } } }
    property int left: 60
    Timer { interval: 1000; repeat: true; running: w.shell.power !== ""; onTriggered: if (--w.left <= 0) w.shell.doPower(w.kind) }
    Behavior on on { NumberAnimation { duration: Theme.t(200); easing.type: Easing.OutCubic } }
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorBottom | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-glass-power"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityExclusive
    width: Screen.width; height: Screen.height; color: "transparent"; visible: on > .01
    readonly property string verb: ({ shutdown: "Shut Down", restart: "Restart", logout: "Log Out" })[kind] || ""
    Rectangle { anchors.fill: parent; color: "#66060A14"; opacity: w.on; MouseArea { anchors.fill: parent; onClicked: w.shell.power = "" } }
    Glass {
        width: 380; height: 232; radius: 24; anchors.centerIn: parent; opacity: w.on; scale: .92 + .08 * w.on; focus: true; MouseArea { anchors.fill: parent }
        Keys.onEscapePressed: w.shell.power = ""; Keys.onReturnPressed: w.shell.doPower(w.kind)
        onVisibleChanged: if (visible) forceActiveFocus()
        AppIcon { s: 56; icon: "nexos"; anchors.horizontalCenter: parent.horizontalCenter; y: 20 }
        Txt { y: 86; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 16; font.weight: Font.DemiBold; text: ({ shutdown: "Shut down this computer?", restart: "Restart this computer?", logout: "Log out now?" })[w.kind] || "" }
        Txt { y: 112; width: parent.width - 40; x: 20; horizontalAlignment: Text.AlignHCenter; color: Theme.sub; wrapMode: Text.WordWrap; font.pixelSize: 12; text: "This happens by itself in " + w.left + " seconds. Save your work first." }
        Row { anchors.horizontalCenter: parent.horizontalCenter; y: 148; spacing: 10
            Btn { text: "Cancel"; implicitWidth: 100; implicitHeight: 34; onClicked: w.shell.power = "" }
            Btn { visible: w.kind === "shutdown"; text: "Restart"; implicitWidth: 100; implicitHeight: 34; onClicked: w.shell.doPower("restart") }
            Btn { primary: true; text: w.verb; implicitWidth: 104; implicitHeight: 34; onClicked: w.shell.doPower(w.kind) } }
        Row { anchors.horizontalCenter: parent.horizontalCenter; y: 194; spacing: 18; visible: w.kind !== "logout"
            Repeater { model: [["Sleep", "sleep"], ["Lock", "lock"], ["Log out", "logout"]]; Txt { required property var modelData; text: modelData[0]; color: Theme.accent; font.weight: Font.Medium; MouseArea { anchors.fill: parent; anchors.margins: -5; onClicked: { if (modelData[1] === "lock") { w.shell.power = ""; w.shell.lock() } else w.shell.doPower(modelData[1]) } } } } }
    }
}
