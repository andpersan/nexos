import QtQuick
Rectangle {
    id: b
    property string text
    property string icon
    property bool primary: false
    property bool danger: false
    property bool flat: false
    signal clicked()
    implicitHeight: 30; implicitWidth: r.implicitWidth + 26; radius: 8
    opacity: enabled ? 1 : 0.45
    color: primary ? (m.pressed ? Qt.darker(Theme.accent, 1.15) : m.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent)
        : danger ? (m.pressed ? Qt.darker(Theme.bad, 1.15) : Theme.bad)
        : m.pressed ? Theme.press : m.containsMouse ? Theme.hover : flat ? "transparent" : (Theme.dark ? "#1FFFFFFF" : "#FFFFFF")
    border.width: primary || danger || flat ? 0 : 1; border.color: Theme.dark ? "#1CFFFFFF" : "#1F000000"
    Behavior on color { ColorAnimation { duration: 90 } }
    scale: m.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    Row {
        id: r; anchors.centerIn: parent; spacing: 7
        Sym { visible: b.icon; name: b.icon; s: 16; color: l.color; anchors.verticalCenter: parent.verticalCenter }
        Txt { id: l; visible: b.text; text: b.text; font.weight: Font.Medium; color: b.primary || b.danger ? "#FFFFFF" : Theme.text; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
    Accessible.role: Accessible.Button; Accessible.name: b.text
}
