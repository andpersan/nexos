import QtQuick
import QtQuick.Shapes
// The Nexos mark. draw: 0..1 traces the line; nodes pop in along the way.
Item {
    id: g
    property real draw: 1
    property color node: "#FFFFFF"
    property color line: "#D1FFFFFF"
    property bool aurora: false
    width: 160; height: 160
    readonly property real k: width / 320
    readonly property var pts: [[60, 260], [60, 60], [260, 260], [260, 60]]
    readonly property real l1: 200
    readonly property real l2: 282.8
    readonly property real total: 682.8
    function at(i) { return i === 0 ? 0 : i === 1 ? l1 / total : i === 2 ? (l1 + l2) / total : 1 }
    Shape {
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer; visible: g.draw > 0.002
        ShapePath {
            fillColor: "transparent"; strokeColor: g.aurora ? "#B34FB6FF" : g.line; strokeWidth: 46 * g.k; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            startX: g.pts[0][0] * g.k; startY: g.pts[0][1] * g.k
            PathLine { readonly property real f: Math.min(1, g.draw * g.total / g.l1); x: g.pts[0][0] * g.k; y: (260 - 200 * f) * g.k }
            PathLine { readonly property real f: Math.max(0, Math.min(1, (g.draw * g.total - g.l1) / g.l2)); x: (60 + 200 * f) * g.k; y: (f > 0 ? 60 + 200 * f : 260 - 200 * Math.min(1, g.draw * g.total / g.l1)) * g.k }
            PathLine { readonly property real f: Math.max(0, Math.min(1, (g.draw * g.total - g.l1 - g.l2) / 200)); readonly property real f2: Math.max(0, Math.min(1, (g.draw * g.total - g.l1) / g.l2))
                x: (60 + 200 * f2) * g.k; y: (f > 0 ? 260 - 200 * f : f2 > 0 ? 60 + 200 * f2 : 260 - 200 * Math.min(1, g.draw * g.total / g.l1)) * g.k }
        }
    }
    Repeater {
        model: 4
        Rectangle { required property int index; readonly property real on: Math.max(0, Math.min(1, (g.draw - g.at(index) * 0.89) * 9.1))
            width: 76 * g.k; height: width; radius: width / 2; x: g.pts[index][0] * g.k - width / 2; y: g.pts[index][1] * g.k - width / 2
            color: g.aurora ? ["#38C8E0", "#5CF2C8", "#7A6BFF", "#38A8FF"][index] : g.node; scale: on < 1 ? on * (1.9 - 0.9 * on) : 1; antialiasing: true }
    }
}
