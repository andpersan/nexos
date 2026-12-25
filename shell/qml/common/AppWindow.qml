import QtQuick
import QtQuick.Window
// Window frame for Nexos apps: no title bar, just the three round buttons over a sidebar
Window {
    id: w
    default property alias content: body.data
    property bool compact: false       // fixed-size windows have no zoom button action
    property color back: Theme.bg
    property int titleH: 44
    flags: Qt.Window | Qt.FramelessWindowHint
    color: back; visible: true
    Behavior on color { ColorAnimation { duration: 200 } }
    Item { id: body; anchors.fill: parent }
    MouseArea { z: -1; anchors.fill: parent; onPressed: w.startSystemMove() }
    MouseArea { height: w.titleH; anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 80 } z: -1; onPressed: w.startSystemMove(); onDoubleClicked: if (!w.compact) btns.zoom() }
    // Room to leave free at the top right when the buttons are there
    readonly property int endPad: Theme.buttonsRight ? 74 : 0
    Row {
        id: btns; x: Theme.buttonsRight ? w.width - width - 16 : 16; y: 16; spacing: 8; z: 100
        function zoom() { w.visibility = w.visibility === Window.Maximized ? Window.Windowed : Window.Maximized }
        HoverHandler { id: hh }
        Repeater {
            model: Theme.buttonsRight ? [1, 2, 0] : [0, 1, 2]
            Rectangle { required property int modelData; readonly property int k: modelData; width: 13; height: 13; radius: 6.5
                readonly property bool dim: k === 2 && w.compact
                readonly property bool sy: Theme.buttons === "symbols"
                readonly property color tone: Theme.buttons === "gray" ? (Theme.dark ? "#7D828E" : "#A9ADB6") : ["#FF665C", "#FFBD38", "#33C961"][k]
                color: sy ? "transparent" : dim || (!w.active && !hh.hovered) ? (Theme.dark ? "#4A4F5C" : "#D3D7DF") : bm.pressed ? Qt.darker(tone, 1.25) : tone; border.width: sy ? 0 : 1; border.color: "#20000000"
                Rectangle { visible: parent.sy && hh.hovered && !parent.dim; anchors.centerIn: parent; width: 19; height: 19; radius: 9.5; color: bm.pressed ? Theme.press : Theme.hover }
                Sym { anchors.centerIn: parent; visible: (hh.hovered || parent.sy) && !parent.dim; name: ["close", "minus", "plus"][parent.k]; s: parent.sy ? 13 : 9; color: parent.sy ? (w.active || hh.hovered ? Theme.text : Theme.sub) : "#99000000" }
                MouseArea { id: bm; anchors.fill: parent; anchors.margins: -3; onClicked: { if (parent.k === 0) w.close(); else if (parent.k === 1) w.showMinimized(); else if (!w.compact) btns.zoom() } } }
        }
    }
    // Resize edges
    Repeater {
        model: w.compact || w.visibility === Window.Maximized ? 0 : 8
        MouseArea { required property int index; z: 200
            readonly property int e: [Qt.LeftEdge, Qt.RightEdge, Qt.TopEdge, Qt.BottomEdge, Qt.LeftEdge | Qt.TopEdge, Qt.RightEdge | Qt.TopEdge, Qt.LeftEdge | Qt.BottomEdge, Qt.RightEdge | Qt.BottomEdge][index]
            readonly property int c: index < 4 ? 5 : 12
            x: e & Qt.RightEdge ? w.width - c : e & Qt.LeftEdge ? 0 : 12; y: e & Qt.BottomEdge ? w.height - c : e & Qt.TopEdge ? 0 : 12
            width: e & (Qt.LeftEdge | Qt.RightEdge) ? c : w.width - 24; height: e & (Qt.TopEdge | Qt.BottomEdge) ? c : w.height - 24
            cursorShape: index < 2 ? Qt.SizeHorCursor : index < 4 ? Qt.SizeVerCursor : index === 4 || index === 7 ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
            onPressed: w.startSystemResize(e) }
    }
    Shortcut { sequences: [StandardKey.Close]; onActivated: w.close() }
    Connections { target: Sys; function onMessage(t) { if (t === "raise") { w.show(); w.raise(); w.requestActivate() } } }
}
