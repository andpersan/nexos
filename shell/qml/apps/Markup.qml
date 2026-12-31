import QtQuick
import QtQuick.Controls.Basic
import Nexos.Native
import "../common"
// Draw on a picture:   nexos markup <file>
AppWindow {
    id: w; width: 1060; height: 720; minimumWidth: 720; minimumHeight: 460; title: "Markup"
    readonly property string file: Args[0] || ""
    property bool saved: true; property string note: ""
    readonly property var tools: [["pen", "Pen"], ["marker", "Marker"], ["arrow", "Arrow"], ["line", "Line"], ["square", "Box"], ["circle", "Circle"], ["letter", "Text"], ["hide", "Hide"], ["crop", "Crop"]]
    function done(t) { note = t; nt.restart() }
    function save() { if (sk.save(file)) { saved = true; done("Saved") } else done("Couldn't save it here") }
    function copy(then) { const t = Sys.env("XDG_RUNTIME_DIR") + "/nexos-markup.png"; if (sk.save(t)) Sys.run(["sh", "-c", "wl-copy --type image/png < \"$1\"", "sh", t], () => { if (then) then() }); done("Copied") }
    function print_() { typing.finish(); const t = Sys.env("XDG_RUNTIME_DIR") + "/" + w.file.split("/").pop().replace(/\.[^.]*$/, "") + ".png"; if (sk.save(t)) Sys.spawn(["nexos", "print", t]) }
    Shortcut { sequences: [StandardKey.Print]; onActivated: w.print_() }
    Timer { id: nt; interval: 2200; onTriggered: w.note = "" }
    Rectangle { width: parent.width; height: 56; color: Theme.side; Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line } MouseArea { anchors.fill: parent; onPressed: w.startSystemMove() }
        Row { x: Theme.buttonsRight ? 14 : 92; anchors.verticalCenter: parent.verticalCenter; spacing: 3
            Repeater { model: w.tools; Rectangle { id: t; required property var modelData; readonly property bool on: sk.tool === modelData[0]; width: 38; height: 36; radius: 9; color: on ? Theme.accent : tm.containsMouse ? Theme.hover : "transparent"; Sym { anchors.centerIn: parent; name: t.modelData[0]; s: 19; color: t.on ? "#FFFFFF" : Theme.text } MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: { typing.finish(); sk.tool = t.modelData[0] } } Rectangle { visible: tm.containsMouse; z: 9; y: 40; anchors.horizontalCenter: parent.horizontalCenter; width: tt.implicitWidth + 16; height: 24; radius: 7; color: Theme.dark ? "#3A3F4D" : "#262B36"; Txt { id: tt; anchors.centerIn: parent; text: t.modelData[1]; color: "#FFFFFF"; font.pixelSize: 11 } } } }
            Item { width: 10; height: 1 }
            Repeater { model: ["#EB4D4B", "#EF9A1D", "#F7D046", "#22B573", "#2F7DF6", "#7A5CF5", "#FFFFFF", "#15181F"]; Rectangle { required property string modelData; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; radius: 11; color: modelData; border.width: 1; border.color: "#40808080"; Rectangle { visible: String(sk.color).toLowerCase() === parent.modelData.toLowerCase(); anchors.fill: parent; anchors.margins: -3; radius: 14; color: "transparent"; border.width: 2; border.color: Theme.accent } MouseArea { anchors.fill: parent; anchors.margins: -2; onClicked: sk.color = parent.modelData } } }
            Item { width: 8; height: 1 }
            Repeater { model: [1, 2, 3.4]; Rectangle { required property real modelData; width: 26; height: 36; radius: 8; color: sk.thick === modelData ? Theme.press : "transparent"; Rectangle { anchors.centerIn: parent; width: 5 + parent.modelData * 3; height: width; radius: width / 2; color: Theme.text } MouseArea { anchors.fill: parent; onClicked: sk.thick = parent.modelData } } } }
        Row { anchors.right: parent.right; anchors.rightMargin: 14 + w.endPad; anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Btn { flat: true; implicitWidth: 34; icon: "undo"; enabled: sk.canUndo; onClicked: sk.undo() } Btn { flat: true; implicitWidth: 34; icon: "redo"; enabled: sk.canRedo; onClicked: sk.redo() }
            Btn { flat: true; implicitWidth: 34; icon: "printer"; onClicked: w.print_() } Btn { text: "Copy"; onClicked: { typing.finish(); w.copy() } } Btn { primary: true; text: "Save"; enabled: !w.saved; onClicked: { typing.finish(); w.save() } } } }
    Rectangle { y: 56; width: parent.width; height: parent.height - 56; color: Theme.dark ? "#14161B" : "#DDE1E9"
        Sketch { id: sk; anchors.fill: parent; anchors.margins: 22; source: w.file; tool: "pen"; color: "#EB4D4B"; thick: 2
            onDrawn: w.saved = !canUndo
            onWantText: (x, y) => { typing.finish(); typing.px = x; typing.py = y; typing.text = ""; typing.visible = true; typing.forceActiveFocus() }
            TextEdit { id: typing; property real px: 0; property real py: 0; visible: false; x: px; y: py; font.family: "Inter"; font.weight: Font.DemiBold; color: sk.color; selectByMouse: true
                font.pixelSize: Math.max(8, Math.round((sk.thick * 1.9 + 1.5) * Math.max(1, Math.max(sk.size.width, sk.size.height) / 1000) * 6 * sk.zoom))
                function finish() { if (!visible) return; visible = false; sk.write(px, py, text); text = "" }
                Keys.onEscapePressed: { text = ""; visible = false } onActiveFocusChanged: if (!activeFocus) finish()
                Rectangle { anchors.fill: parent; anchors.margins: -5; color: "transparent"; border.width: 1; border.color: Theme.accent; radius: 4 } } }
        Txt { visible: sk.size.width < 1; anchors.centerIn: parent; text: "There's no picture to draw on."; color: Theme.sub } }
    Rectangle { visible: w.note !== ""; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 26; width: nx.implicitWidth + 34; height: 36; radius: 18; color: Theme.dark ? "#F03A3F4D" : "#F0262B36"; Txt { id: nx; anchors.centerIn: parent; text: w.note; color: "#FFFFFF"; font.weight: Font.Medium } }
    Shortcut { sequences: [StandardKey.Undo]; onActivated: sk.undo() } Shortcut { sequences: [StandardKey.Redo]; onActivated: sk.redo() } Shortcut { sequences: [StandardKey.Save]; onActivated: { typing.finish(); w.save() } } Shortcut { enabled: !typing.visible; sequences: [StandardKey.Copy]; onActivated: w.copy() }
}
