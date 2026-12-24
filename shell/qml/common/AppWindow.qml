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
    Row {
        id: btns; x: 16; y: 16; spacing: 8; z: 100
        function zoom() { w.visibility = w.visibility === Window.Maximized ? Window.Windowed : Window.Maximized }
        HoverHandler { id: hh }
        Repeater {
            model: [["#FF665C", "close"], ["#FFBD38", "minus"], ["#33C961", "plus"]]
            Rectangle { required property var modelData; required property int index; width: 13; height: 13; radius: 6.5
                readonly property bool dim: index === 2 && w.compact
                color: dim || (!w.active && !hh.hovered) ? (Theme.dark ? "#4A4F5C" : "#D3D7DF") : bm.pressed ? Qt.darker(modelData[0], 1.25) : modelData[0]; border.width: 1; border.color: "#20000000"
                Sym { anchors.centerIn: parent; visible: hh.hovered && !parent.dim; name: modelData[1]; s: 9; color: "#99000000" }
                MouseArea { id: bm; anchors.fill: parent; anchors.margins: -3; onClicked: { if (index === 0) w.close(); else if (index === 1) w.showMinimized(); else if (!w.compact) btns.zoom() } } }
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
