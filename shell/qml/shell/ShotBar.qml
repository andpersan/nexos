import QtQuick
import QtQuick.Window
import org.kde.layershell as LS
import "../common"
// The bar for pictures and videos of the screen
Window {
    id: w
    required property var shell
    property bool open: true
    property real on: 0
    property string mode: Config.shotMode || "full"          // full, window, area, record, recordarea
    readonly property bool film: mode.startsWith("record")
    property int count: 0
    property string menu: ""
    LS.Window.layer: LS.Window.LayerOverlay
    LS.Window.anchors: LS.Window.AnchorBottom
    LS.Window.margins.bottom: 70
    LS.Window.exclusionZone: -1
    LS.Window.scope: "nexos-glass-shot"
    LS.Window.keyboardInteractivity: open && !count ? LS.Window.KeyboardInteractivityExclusive : LS.Window.KeyboardInteractivityNone
    width: 880; height: 330; color: "transparent"; visible: true
    Component.onCompleted: { on = 1; box.forceActiveFocus(); region() }
    onVisibleChanged: if (visible) Qt.callLater(region)
    Behavior on on { NumberAnimation { duration: Theme.t(w.open ? 240 : 100); easing.type: w.open ? Easing.OutBack : Easing.InCubic } }
    function region() { const y = menu ? 0 : height - box.height - 8; Sys.inputRegion(w, [Qt.rect(box.x, y, box.width, height - y)]) }
    onMenuChanged: region()
    function close() { if (!open) return; open = false; on = 0; bye.start() }
    Timer { id: bye; interval: Theme.t(110) + 20; onTriggered: { w.visible = false; w.shell.sheetGone(w) } }
    function go() { Config.set("shotMode", mode); menu = ""; const d = Config.shotDelay || 0; if (d) { count = d; tick.start() } else fire() }
    Timer { id: tick; interval: 1000; repeat: true; onTriggered: if (--w.count <= 0) { stop(); w.fire() } }
    function fire() { const m = mode, s = shell; close(); s.soon(() => m.startsWith("record") ? s.record(m === "recordarea" ? "area" : "full") : Sys.spawn(["nexos-screenshot", m]), 260) }
    readonly property var modes: [["full", "Whole screen", "display"], ["window", "A window", "window"], ["area", "Part of it", "area"], ["text", "Copy text", "scantext"], [], ["record", "Record screen", "record"], ["recordarea", "Record part", "video-cam"]]
    Glass {
        id: box; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - height - 8 + (1 - w.on) * 40; opacity: w.on; radius: 22; height: 78; width: (w.count ? cd.width : row.width) + 28; focus: true; color: Theme.solid ? Theme.glass : Theme.dark ? "#D11E212A" : "#D6F6F8FC"
        onWidthChanged: w.region(); onXChanged: w.region()
        Keys.onEscapePressed: { if (tick.running) { tick.stop(); w.count = 0 } else w.close() } Keys.onReturnPressed: w.go()
        Keys.onLeftPressed: w.step(-1); Keys.onRightPressed: w.step(1)
        MouseArea { anchors.fill: parent; onClicked: w.menu = "" }
        Row { id: cd; visible: w.count > 0; x: 14; height: parent.height; spacing: 12; Txt { width: 44; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; text: w.count; font.pixelSize: 34; font.weight: Font.DemiBold; color: Theme.accent } Btn { anchors.verticalCenter: parent.verticalCenter; text: "Cancel"; onClicked: { tick.stop(); w.count = 0; w.close() } } }
        Row { id: row; visible: !w.count; x: 14; y: 9; spacing: 4
            Rectangle { width: 30; height: 60; color: "transparent"; Rectangle { width: 24; height: 24; radius: 12; anchors.centerIn: parent; color: cx.containsMouse ? Theme.press : Theme.hover; Sym { anchors.centerIn: parent; name: "close"; s: 11 } MouseArea { id: cx; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; onClicked: w.close() } } }
            Repeater { model: w.modes
                Item { id: mi; required property var modelData; width: modelData.length ? 84 : 13; height: 60
                    Rectangle { visible: !mi.modelData.length; anchors.centerIn: parent; width: 1; height: 44; color: Theme.line }
                    Rectangle { visible: !!mi.modelData.length; anchors.fill: parent; radius: 13; readonly property bool on: w.mode === mi.modelData[0]; color: on ? Theme.accent : mm.containsMouse ? Theme.hover : "transparent"
                        Sym { anchors.horizontalCenter: parent.horizontalCenter; y: 9; name: mi.modelData[2] || ""; s: 23; color: parent.on ? "#FFFFFF" : mi.modelData[0] === "record" ? Theme.bad : Theme.text } Txt { y: 37; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: mi.modelData[1] || ""; font.pixelSize: 11; font.weight: Font.Medium; color: parent.on ? "#FFFFFF" : Theme.text }
                        MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; onClicked: w.mode = mi.modelData[0]; onDoubleClicked: w.go() } } } }
            Item { width: 13; height: 60; Rectangle { anchors.centerIn: parent; width: 1; height: 44; color: Theme.line } }
            Rectangle { width: 84; height: 60; radius: 13; color: w.menu || om.containsMouse ? Theme.hover : "transparent"; Sym { anchors.horizontalCenter: parent.horizontalCenter; y: 9; name: "control"; s: 22 } Txt { y: 37; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "Options"; font.pixelSize: 11; font.weight: Font.Medium } MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; onClicked: w.menu = w.menu ? "" : "options" } }
            Btn { y: 13; primary: true; implicitHeight: 34; implicitWidth: 98; text: w.film ? "Record" : w.mode === "text" ? "Copy text" : "Capture"; onClicked: w.go() } } }
    function step(n) { const l = modes.filter(m => m.length).map(m => m[0]); mode = l[(l.indexOf(mode) + n + l.length) % l.length] }
    Glass { visible: w.menu !== ""; width: 250; height: oc.height + 16; anchors.right: box.right; anchors.rightMargin: 20; anchors.bottom: box.top; anchors.bottomMargin: 8; radius: 14; color: Theme.dark ? "#F0242730" : "#F5F8FAFD"
        Column { id: oc; x: 8; y: 8; width: parent.width - 16
            component Head_: Txt { height: 24; leftPadding: 8; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.sub }
            component Opt: Rectangle { id: o; property string k; property var v; property string t; readonly property bool on: (Config[k] ?? "") === v; width: oc.width; height: 28; radius: 7; color: pm.containsMouse ? Theme.hover : "transparent"; Sym { visible: o.on; x: 8; anchors.verticalCenter: parent.verticalCenter; name: "check"; s: 13; color: Theme.accent } Txt { x: 28; height: 28; text: o.t } MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: Config.set(o.k, o.v) } }
            Head_ { text: "Timer" } Opt { k: "shotDelay"; v: 0; t: "None" } Opt { k: "shotDelay"; v: 5; t: "5 seconds" } Opt { k: "shotDelay"; v: 10; t: "10 seconds" }
            Head_ { text: "Sound in recordings" } Opt { k: "shotSound"; v: ""; t: "None" } Opt { k: "shotSound"; v: "computer"; t: "What the computer plays" } Opt { k: "shotSound"; v: "mic"; t: "Microphone" } } }
}
