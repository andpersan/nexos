import QtQuick
import QtQuick.Controls.Basic
// Drop-down list. options: [[value, label], ...]
Rectangle {
    id: p
    property var options: []
    property var value
    signal picked(var v)
    readonly property string label: { for (const o of options) if (String(o[0]) === String(value)) return o[1]; return "" }
    implicitWidth: 170; implicitHeight: 30; radius: 8; color: m.containsMouse ? Theme.hover : (Theme.dark ? "#1FFFFFFF" : "#FFFFFF"); border.width: 1; border.color: Theme.dark ? "#1CFFFFFF" : "#1F000000"
    Txt { anchors.fill: parent; anchors.leftMargin: 11; anchors.rightMargin: 28; text: p.label }
    Sym { name: "chevron-down"; s: 12; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; color: Theme.sub }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: pop.open() }
    Popup {
        id: pop; width: Math.max(p.width, 190); y: p.height + 4; padding: 5; margins: 8; height: Math.min(300, lv.contentHeight + 10)
        x: p.width - width
        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 110 } NumberAnimation { property: "scale"; from: 0.95; to: 1; duration: 140; easing.type: Easing.OutCubic } }
        exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 90 } }
        background: Rectangle { radius: 10; color: Theme.card; border.width: 1; border.color: Theme.dark ? "#33FFFFFF" : "#26000000" }
        contentItem: ListView {
            id: lv; clip: true; model: p.options; implicitHeight: contentHeight; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar {}
            delegate: Rectangle { required property var modelData; width: ListView.view.width; height: 28; radius: 6; color: ma.containsMouse ? Theme.accent : "transparent"
                Sym { visible: String(modelData[0]) === String(p.value); name: "check"; s: 13; x: 7; anchors.verticalCenter: parent.verticalCenter; color: ma.containsMouse ? "#FFFFFF" : Theme.accent }
                Txt { x: 26; width: parent.width - 32; height: parent.height; text: modelData[1]; color: ma.containsMouse ? "#FFFFFF" : Theme.text }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: { pop.close(); p.picked(modelData[0]) } } }
        }
    }
}
