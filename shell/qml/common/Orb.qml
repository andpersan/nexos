import QtQuick
// Nesu: soft light behind glass. mood is idle, listening, thinking or speaking; level is how loud it is right now (0..1)
Item {
    id: o
    property int s: 56
    property string mood: "idle"
    property real level: 0
    property bool moving: visible
    width: s; height: s
    property real beat: 0
    SequentialAnimation on beat { running: o.moving && !Theme.still && (o.mood === "speaking" || o.mood === "idle"); loops: Animation.Infinite; NumberAnimation { from: 0; to: 1; duration: o.mood === "speaking" ? 260 : 2100; easing.type: Easing.InOutSine } NumberAnimation { to: 0; duration: o.mood === "speaking" ? 340 : 2100; easing.type: Easing.InOutSine } }
    property real loud: level
    Behavior on loud { NumberAnimation { duration: 110 } }
    readonly property real grow: mood === "listening" ? .86 + loud * .2 : mood === "speaking" ? .93 + beat * .08 : mood === "thinking" ? .88 : .92 + beat * .03
    Item { anchors.fill: parent; scale: o.grow; Behavior on scale { NumberAnimation { duration: 90 } }
        Image { id: a; anchors.fill: parent; source: "qrc:/logo/orb-a.png"; smooth: true; mipmap: true; sourceSize: Qt.size(o.s * 2, o.s * 2) }
        Image { id: b; anchors.fill: parent; source: "qrc:/logo/orb-b.png"; smooth: true; mipmap: true; sourceSize: Qt.size(o.s * 2, o.s * 2); opacity: .55 + .45 * (o.mood === "listening" ? o.loud : o.beat) }
        Image { anchors.fill: parent; source: "qrc:/logo/orb-c.png"; smooth: true; mipmap: true; sourceSize: Qt.size(o.s * 2, o.s * 2) }
    }
    RotationAnimation { target: a; property: "rotation"; running: o.moving && !Theme.still; loops: Animation.Infinite; from: a.rotation; to: a.rotation + 360; duration: o.mood === "thinking" ? 900 : o.mood === "idle" ? 9000 : 3600; onDurationChanged: if (running) restart() }
    RotationAnimation { target: b; property: "rotation"; running: o.moving && !Theme.still; loops: Animation.Infinite; from: b.rotation; to: b.rotation - 360; duration: o.mood === "thinking" ? 1300 : o.mood === "idle" ? 13000 : 5200; onDurationChanged: if (running) restart() }
}
