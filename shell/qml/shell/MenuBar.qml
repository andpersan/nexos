import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import "../common"
Window {
    id: w
    required property var shell
    readonly property bool menuOpen: ["logo", "app", "file", "edit", "view", "go", "window", "help"].indexOf(shell.popup) >= 0
    LS.Window.layer: LS.Window.LayerTop
    LS.Window.anchors: LS.Window.AnchorTop | LS.Window.AnchorLeft | LS.Window.AnchorRight
    LS.Window.exclusionZone: 30
    LS.Window.scope: "nexos-glass-bar"
    LS.Window.keyboardInteractivity: LS.Window.KeyboardInteractivityNone
    width: screen.width; height: 30; visible: true; color: "transparent"
    readonly property bool overWallpaper: !shell.win || !(shell.win.maximized || shell.win.fullscreen)
    Item {
        width: parent.width; height: 30; y: w.shell.ready ? 0 : -34; opacity: w.shell.ready ? 1 : 0
        Behavior on y { SequentialAnimation { PauseAnimation { duration: Theme.t(150) } NumberAnimation { duration: Theme.t(650); easing.type: Easing.OutBack; easing.overshoot: 0.8 } } }
        Behavior on opacity { NumberAnimation { duration: 250 } }
        Rectangle { anchors.fill: parent; color: Theme.dark ? (Theme.solid ? "#F01A1D25" : "#7A12151C") : (Theme.solid ? "#F2F7F8FB" : "#8CF7F8FC") }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
        component Top: Rectangle {
            id: t; property string name; property string label; property bool bold: false; property string sym
            height: 24; radius: 6; width: (t.sym || t.name === "logo" ? 34 : tl.implicitWidth + 20); anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            color: w.shell.popup === name && name ? (Theme.dark ? "#38FFFFFF" : "#22000000") : tm.containsMouse ? Theme.hover : "transparent"
            Txt { id: tl; visible: !t.sym && t.name !== "logo"; anchors.centerIn: parent; text: t.label; font.weight: t.bold ? Font.Bold : Font.Medium }
            Sym { visible: t.sym; name: t.sym; s: 17; anchors.centerIn: parent }
            Logo { visible: t.name === "logo"; width: 19; height: 19; anchors.centerIn: parent; node: Theme.text; line: Theme.a(Theme.text, 0.72) }
            signal hit()
            onHit: w.shell.toggle(name, mapToItem(null, 0, 0).x)
            MouseArea { id: tm; anchors.fill: parent; anchors.topMargin: -3; anchors.bottomMargin: -3; hoverEnabled: true; onPressed: t.hit()
                onEntered: if (w.menuOpen && t.name && !t.sym && w.shell.popup !== t.name) { w.shell.popupX = t.mapToItem(null, 0, 0).x; w.shell.popup = t.name } }
        }
        Row {
            x: 8; height: 30; spacing: 1
            Top { name: "logo" }
            Top { name: "app"; label: w.shell.activeName; bold: true }
            Top { name: "file"; label: "File" }
            Top { name: "edit"; label: "Edit"; visible: !!w.shell.win }
            Top { name: "view"; label: "View" }
            Top { name: "go"; label: "Go" }
            Top { name: "window"; label: "Window"; visible: !!w.shell.win }
            Top { name: "help"; label: "Help" }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 8; height: 30; spacing: 1
            Top { visible: Object.keys(w.shell.bouncing).length > 0 && false }
            Rectangle { // battery
                visible: Sys.hasBattery; height: 24; radius: 6; width: bl.width + 14; color: "transparent"; anchors.verticalCenter: parent.verticalCenter
                Row { id: bl; anchors.centerIn: parent; spacing: 6
                    Txt { visible: Config.batteryPercent; text: Sys.battery + "%"; font.pixelSize: 12; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
                    Item { width: 26; height: 13; anchors.verticalCenter: parent.verticalCenter
                        Rectangle { width: 23; height: 13; radius: 4; color: "transparent"; border.width: 1.2; border.color: Theme.a(Theme.text, .55)
                            Rectangle { x: 2.2; y: 2.2; height: 8.6; radius: 2; width: 18.6 * Sys.battery / 100; color: Sys.charging ? Theme.good : Sys.battery <= 15 ? Theme.bad : Theme.text } }
                        Rectangle { x: 24; y: 4; width: 2; height: 5; radius: 1; color: Theme.a(Theme.text, .55) } } }
                MouseArea { anchors.fill: parent; onClicked: w.shell.settings("power") }
            }
            Top { sym: Sys.net.type === "ethernet" ? "ethernet" : Sys.net.type === "wifi" ? "wifi" : "wifi-off"; onHit: w.shell.settings("network"); name: "" }
            Top { sym: "search"; name: ""; onHit: w.shell.command("search") }
            Top { sym: "control"; name: "control" }
            Top { name: "notes"; label: { Sys.now; const d = Config.clockDate ? "ddd MMM d  " : ""; return Sys.fmt(Sys.now, d + (Config.clock24 ? "HH:mm" : "h:mm") + (Config.clockSeconds ? ":ss" : "") + (Config.clock24 ? "" : " AP")) } }
        }
    }
}
