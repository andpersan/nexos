import QtQuick
Item {
    id: s
    property real value: 0      // 0..1
    property string icon
    property bool fat: false
    signal moved(real v)
    signal done()
    implicitHeight: fat ? 28 : 22; implicitWidth: 200
    Rectangle {
        id: track; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: s.fat ? 26 : 5; radius: height / 2
        color: s.fat ? (Theme.dark ? "#33FFFFFF" : "#24000000") : (Theme.dark ? "#3DFFFFFF" : "#24000000"); clip: false
        Rectangle { height: parent.height; radius: height / 2; width: s.fat ? Math.max(height, knob.x + knob.width) : knob.x + knob.width / 2; color: s.fat ? "#FFFFFF" : Theme.accent }
        Sym { visible: s.fat && s.icon; name: s.icon; s: 16; x: 7; anchors.verticalCenter: parent.verticalCenter; color: "#5A6275" }
    }
    Rectangle { id: knob; width: s.fat ? 26 : 19; height: width; radius: width / 2; anchors.verticalCenter: parent.verticalCenter; x: Math.max(0, Math.min(1, s.value)) * (s.width - width); color: "#FFFFFF"; border.width: 1; border.color: "#22000000" }
    MouseArea {
        anchors.fill: parent; anchors.margins: -5; preventStealing: true
        function go(x) { s.moved(Math.max(0, Math.min(1, (x - 5 - knob.width / 2) / (s.width - knob.width)))) }
        onPressed: e => go(e.x); onPositionChanged: e => go(e.x); onReleased: s.done()
        onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.04 : -0.04))))
    }
}
