import QtQuick
// The frosted panel used by the dock, menus and control center (the window manager blurs what's behind it)
Rectangle {
    property bool rimmed: true
    color: Theme.glass; radius: 16; border.width: 1; border.color: Theme.rim
    Rectangle { visible: parent.rimmed; anchors.fill: parent; anchors.margins: 1; radius: parent.radius - 1; color: "transparent"; border.width: 1; border.color: Theme.edge }
}
