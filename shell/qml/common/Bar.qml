import QtQuick
Rectangle { id: b; property real value: 0; property color fill: Theme.accent; property bool busy: false; height: 6; radius: 3; color: Theme.dark ? "#2EFFFFFF" : "#1F000000"; clip: true
    Rectangle { visible: !b.busy; height: parent.height; radius: 3; width: Math.max(height, parent.width * Math.max(0, Math.min(1, b.value))); color: b.fill; Behavior on width { NumberAnimation { duration: 220 } } }
    Rectangle { visible: b.busy; height: parent.height; radius: 3; width: parent.width * .3; color: b.fill; SequentialAnimation on x { running: b.busy && b.visible; loops: Animation.Infinite; NumberAnimation { from: -b.width * .3; to: b.width; duration: 1200; easing.type: Easing.InOutQuad } } } }
