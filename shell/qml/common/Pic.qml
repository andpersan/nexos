import QtQuick
import QtQuick.Window
// A picture with rounded corners, loaded at exactly the size it is shown
Item {
    id: p
    property string source
    property int radius: 12
    readonly property real dpr: Screen.devicePixelRatio
    Image { anchors.fill: parent; asynchronous: true; sourceSize: Qt.size(p.width * p.dpr, p.height * p.dpr)
        source: p.source && p.width > 1 && p.height > 1 ? "image://pic/" + Math.round(p.radius * p.dpr) + "/" + Math.round(p.width * p.dpr) + "/" + Math.round(p.height * p.dpr) + "/" + encodeURIComponent(p.source.replace(/^file:\/\//, "")) : "" }
}
