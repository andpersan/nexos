import QtQuick
Item {
    id: s; property color color: Theme.accent; width: 24; height: 24
    Repeater { model: 4; Rectangle { required property int index; width: s.width * .26; height: width; radius: width / 2; color: s.color; x: s.width / 2 - width / 2 + Math.cos(index * Math.PI / 2) * s.width * .36; y: s.height / 2 - height / 2 + Math.sin(index * Math.PI / 2) * s.height * .36; opacity: 1 - index * .2 } }
    RotationAnimation on rotation { running: s.visible; from: 0; to: 360; duration: 900; loops: Animation.Infinite; easing.type: Easing.InOutCubic }
}
