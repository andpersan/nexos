import QtQuick
import QtQuick.Effects
// A picture with rounded corners
Item {
    id: p
    property string source
    property int radius: 12
    property int px: 480
    Image { id: im; anchors.fill: parent; source: p.source; sourceSize.width: p.px; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: GraphicsInfo.api === GraphicsInfo.Software }
    Rectangle { id: mk; anchors.fill: parent; radius: p.radius; visible: false; layer.enabled: true; layer.smooth: true }
    MultiEffect { visible: GraphicsInfo.api !== GraphicsInfo.Software; anchors.fill: parent; source: im; maskEnabled: true; maskSource: mk; maskThresholdMin: .5; maskSpreadAtMin: 1 }
}
