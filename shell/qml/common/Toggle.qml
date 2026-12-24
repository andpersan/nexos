import QtQuick
Rectangle {
    id: t
    property bool on: false
    signal toggled(bool on)
    width: 42; height: 25; radius: 12.5
    color: on ? Theme.accent : (Theme.dark ? "#4A4F5E" : "#CDD2DC")
    Behavior on color { ColorAnimation { duration: 160 } }
    Rectangle { width: m.pressed ? 25 : 21; height: 21; radius: 10.5; y: 2; x: t.on ? t.width - width - 2 : 2; color: "#FFFFFF"; border.width: 1; border.color: "#14000000"
        Behavior on x { NumberAnimation { duration: Theme.t(200); easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
        Behavior on width { NumberAnimation { duration: 100 } } }
    MouseArea { id: m; anchors.fill: parent; anchors.margins: -4; onClicked: t.toggled(!t.on) }
    Accessible.role: Accessible.CheckBox; Accessible.checked: on
}
