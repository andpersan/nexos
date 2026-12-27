import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import Nexos.Native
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
    Binding { target: Sys; property: "everySecond"; value: Config.clockSeconds === true }
    readonly property string look: Config.barStyle || "glass"       // glass, solid or clear
    readonly property string paper: Theme.wallpaper
    // On a see-through bar the text has to suit the wallpaper behind it
    readonly property bool lightText: look === "clear" ? Sys.lightTop(paper) < .5 : Theme.dark
    readonly property color fg: lightText ? "#F4F6FA" : "#1C2028"
    readonly property color hov: lightText ? "#26FFFFFF" : "#12000000"
    // how busy the computer is, if you want to see it
    Loader { id: load; active: Config.barLoad === true; sourceComponent: Tasks { list: false; interval: 3000 } }
    Item {
        width: parent.width; height: 30; y: w.shell.ready ? 0 : -34; opacity: w.shell.ready ? 1 : 0
        Behavior on y { SequentialAnimation { PauseAnimation { duration: Theme.t(150) } NumberAnimation { duration: Theme.t(650); easing.type: Easing.OutBack; easing.overshoot: 0.8 } } }
        Behavior on opacity { NumberAnimation { duration: 250 } }
        Rectangle { visible: w.look !== "clear"; anchors.fill: parent; color: w.look === "solid" ? (Theme.dark ? "#16181F" : "#F4F5F9") : Theme.dark ? (Theme.solid ? "#F01A1D25" : "#7A12151C") : (Theme.solid ? "#F2F7F8FB" : "#8CF7F8FC") }
        Rectangle { visible: w.look !== "clear"; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
        component Top: Rectangle {
            id: t; property string name; property string label; property bool bold: false; property string sym
            height: 24; radius: 6; width: (t.sym || t.name === "logo" ? 34 : tl.implicitWidth + 20); anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            color: w.shell.popup === name && name ? (w.lightText ? "#38FFFFFF" : "#22000000") : tm.containsMouse ? w.hov : "transparent"
            Txt { id: tl; visible: !t.sym && t.name !== "logo"; anchors.centerIn: parent; text: t.label; color: w.fg; font.weight: t.bold ? Font.Bold : Font.Medium }
            Sym { visible: t.sym; name: t.sym; color: w.fg; s: 17; anchors.centerIn: parent }
            Logo { visible: t.name === "logo"; width: 19; height: 19; anchors.centerIn: parent; node: w.fg; line: Theme.a(w.fg, 0.72) }
            signal hit()
            onHit: w.shell.toggle(name, mapToItem(null, 0, 0).x)
            MouseArea { id: tm; anchors.fill: parent; anchors.topMargin: -3; anchors.bottomMargin: -3; hoverEnabled: true; onPressed: t.hit()
                onEntered: if (w.menuOpen && t.name && !t.sym && w.shell.popup !== t.name) { w.shell.popupX = t.mapToItem(null, 0, 0).x; w.shell.popup = t.name } }
        }
        Row {
            x: 8; height: 30; spacing: 1
            Top { name: "logo" }
            Top { name: "app"; label: w.shell.activeName; bold: true }
            Top { visible: Config.barMenus !== false; name: "file"; label: "File" }
            Top { name: "edit"; label: "Edit"; visible: !!w.shell.win && Config.barMenus !== false }
            Top { visible: Config.barMenus !== false; name: "view"; label: "View" }
            Top { visible: Config.barMenus !== false; name: "go"; label: "Go" }
            Top { name: "window"; label: "Window"; visible: !!w.shell.win && Config.barMenus !== false }
            Top { visible: Config.barMenus !== false; name: "help"; label: "Help" }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 8; height: 30; spacing: 1
            Rectangle { // processor and memory
                visible: Config.barLoad === true && !!load.item; height: 24; radius: 6; width: lr.width + 16; anchors.verticalCenter: parent.verticalCenter; color: lm.containsMouse ? w.hov : "transparent"
                Row { id: lr; anchors.centerIn: parent; spacing: 7
                    Repeater { model: [["cpu", "cpu"], ["memory", "mem"]]
                        Row { required property var modelData; readonly property real v: load.item ? load.item.now[modelData[1]] || 0 : 0; spacing: 4; anchors.verticalCenter: parent.verticalCenter; Sym { name: modelData[0]; s: 15; color: w.fg; anchors.verticalCenter: parent.verticalCenter } Txt { width: 28; text: Math.round(parent.v * 100) + "%"; color: parent.v > .9 ? Theme.bad : w.fg; font.pixelSize: 12; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter } } } }
                MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; onClicked: Sys.spawn(["nexos", "monitor", "perf"]) } }
            Rectangle { // filming: click to stop
                visible: !!w.shell.recording && Config.pill === false; height: 22; radius: 11; width: fr.width + 20; anchors.verticalCenter: parent.verticalCenter; color: fm.containsMouse ? Qt.darker(Theme.bad, 1.12) : Theme.bad
                property int s: 0; Timer { interval: 500; repeat: true; triggeredOnStart: true; running: parent.visible; onTriggered: parent.s = w.shell.recording ? Math.floor((Date.now() - w.shell.recording.since) / 1000) : 0 }
                Row { id: fr; anchors.centerIn: parent; spacing: 6; Rectangle { width: 9; height: 9; radius: 2; color: "#FFFFFF"; anchors.verticalCenter: parent.verticalCenter } Txt { text: Math.floor(fr.parent.s / 60) + ":" + ("0" + fr.parent.s % 60).slice(-2); color: "#FFFFFF"; font.pixelSize: 12; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter } }
                MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; onClicked: w.shell.stopRecord() } Accessible.name: "Stop recording" }
            Rectangle { // battery
                visible: Sys.hasBattery; height: 24; radius: 6; width: bl.width + 14; color: "transparent"; anchors.verticalCenter: parent.verticalCenter
                Row { id: bl; anchors.centerIn: parent; spacing: 6
                    Txt { visible: Config.batteryPercent; color: w.fg; text: Sys.battery + "%"; font.pixelSize: 12; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
                    Item { width: 26; height: 13; anchors.verticalCenter: parent.verticalCenter
                        Rectangle { width: 23; height: 13; radius: 4; color: "transparent"; border.width: 1.2; border.color: Theme.a(w.fg, .55)
                            Rectangle { x: 2.2; y: 2.2; height: 8.6; radius: 2; width: 18.6 * Sys.battery / 100; color: Sys.charging ? Theme.good : Sys.battery <= 15 ? Theme.bad : w.fg } }
                        Rectangle { x: 24; y: 4; width: 2; height: 5; radius: 1; color: Theme.a(w.fg, .55) } } }
                MouseArea { anchors.fill: parent; onClicked: w.shell.settings("power") }
            }
            Top { visible: Config.barNetwork !== false; sym: Sys.net.type === "ethernet" ? "ethernet" : Sys.net.type === "wifi" ? "wifi" : "wifi-off"; onHit: w.shell.settings("network"); name: "" }
            Top { id: nb; visible: Config.nesu !== false && Config.barNesu !== false; sym: "nesu"; name: ""; onHit: w.shell.command("nesu")
                Rectangle { visible: w.shell.nesu.waiting; x: parent.width - 11; y: 4; width: 5; height: 5; radius: 2.5; color: Theme.accent } }
            Top { visible: Config.barSearch !== false; sym: "search"; name: ""; onHit: w.shell.command("search") }
            Top { sym: "control"; name: "control" }
            Top { visible: Config.barClock !== "center"; name: "notes"; label: { Sys.now; const d = Config.clockDate ? "ddd MMM d  " : ""; return Sys.fmt(Sys.now, d + (Config.clock24 ? "HH:mm" : "h:mm") + (Config.clockSeconds ? ":ss" : "") + (Config.clock24 ? "" : " AP")) } }
        }
        Item { visible: Config.barClock === "center"; anchors.centerIn: parent; width: cc.width; height: 30; Top { id: cc; name: "notes"; label: { Sys.now; const d = Config.clockDate ? "ddd MMM d  " : ""; return Sys.fmt(Sys.now, d + (Config.clock24 ? "HH:mm" : "h:mm") + (Config.clockSeconds ? ":ss" : "") + (Config.clock24 ? "" : " AP")) } } }
    }
}
